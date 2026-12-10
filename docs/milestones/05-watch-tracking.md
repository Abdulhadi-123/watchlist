# M5: Watch tracking (library, status, watched episodes)

## Goal

A signed-in user keeps a personal library: each title has a status (Watchlist, Watching, Completed,
Dropped) and each episode can be checked as watched. Because most people start by entering shows they
watched long ago, a whole season or a whole show can be marked in one tap. Status follows progress
automatically (ADR-0010).

Done when, in the Windows app, a user can check a season, see the show move to Watching, mark the rest
and see Completed, find it in the My Library tab with a progress bar, and a second user sees none of it.

## API

```
GET    /api/v1/me/library                                      my titles with status and progress
PUT    /api/v1/me/library/{titleId}            {"status": ...} add / change status by hand
DELETE /api/v1/me/library/{titleId}                            remove (and forget checkmarks)
PUT    /api/v1/me/library/{titleId}/watched                    whole show (or the movie) watched
DELETE /api/v1/me/library/{titleId}/watched                    whole show unwatched
PUT    /api/v1/me/library/{titleId}/seasons/{n}/watched        whole season watched
DELETE /api/v1/me/library/{titleId}/seasons/{n}/watched        whole season unwatched
PUT    /api/v1/me/episodes/{episodeId}/watched                 one episode watched
DELETE /api/v1/me/episodes/{episodeId}/watched                 one episode unwatched
```

Every change returns `{titleId, status, watchedEpisodes, totalEpisodes}`. The M4 read endpoints now also
carry the caller's data: `libraryStatus` on a title, `watchedCount` per season, `watched` per episode.

No migration was needed: `user_titles` and `episode_watches` have existed since V3 (M2).

## Concepts introduced

### 1. IDOR and why the URLs say `/me`

IDOR (Insecure Direct Object Reference) is the bug where an API trusts an id from the request to decide
*whose* data to touch: `PUT /users/42/library/7` works for anyone who changes 42 to someone else's id.
It is one of the most common real-world API vulnerabilities (OWASP API Security #1, "Broken Object Level
Authorization").

Here no URL contains a user id. The user id comes only from the JWT, which the server signed and Spring
Security has already verified (`CurrentUser.id(jwt)` reads the `sub` claim). Every query is filtered by
that id. There is nothing to tamper with, and `TrackingApiTest.usersOnlySeeTheirOwnProgress` proves a
second user sees an empty library and zero progress.

Ids that remain in URLs (title, season, episode) point at the shared catalog, which every user may read.

### 2. Idempotency, and PUT/DELETE instead of POST

An operation is **idempotent** if doing it twice has the same effect as doing it once. Networks retry:
the app's HTTP client replays a request after refreshing an expired token, and a user may double-tap.

- "Episode 10 is watched" is a fact that is either true or false. Modelling it as a resource that exists
  (`PUT .../watched`) or doesn't (`DELETE .../watched`) makes both calls idempotent by HTTP's definition.
- `POST /watches` would mean "create one more watch", and a retry would try to create a duplicate.
- The database enforces it too: `episode_watches` has primary key `(user_id, episode_id)`, and inserts
  use `ON CONFLICT DO NOTHING`. Setting a status uses an upsert:
  `INSERT ... ON CONFLICT (user_id, title_id) DO UPDATE SET status = excluded.status`.
- Upserts are also safe under concurrency: two devices marking the same episode at the same moment both
  succeed, with one row stored. A "check, then insert" in Java would race.

### 3. A state machine for the status

The status is a small state machine: a fixed set of states and rules for moving between them.

```
               watch (some)                watch (all)
  (none) ──────────────────► WATCHING ─────────────────► COMPLETED
  WATCHLIST ─────────────────►   ▲  ◄──────────────────────┘
  DROPPED ───────────────────►   │       unwatch (show)
                                 │
                   manual: any status at any time (PUT /me/library/{id})
```

The rules are pure functions in `WatchStatusRules` (inputs in, status out, no database), which makes them
trivial to unit-test (`WatchStatusRulesTest`) and keeps `TrackingService` about orchestration only. The
server returns the resulting status in every response, so the app never re-implements the rules.

### 4. Composite primary keys in JPA

Both tracking tables are keyed by two columns. JPA models that with an `@Embeddable` key class
(`UserTitleId`, `EpisodeWatchId`) used as `@EmbeddedId`. The key class must implement `equals` and
`hashCode` by value, because Hibernate uses it to look rows up in its first-level cache.

The entities also map the related `Title`/`Episode` as a read-only `@ManyToOne`
(`insertable = false, updatable = false`) on the same column as the key, so queries can navigate
`ut.title.name` while the key stays the single owner of the column.

### 5. Bulk operations in one statement

Marking a 20-episode season could be 20 requests and 20 inserts. Instead it is one request and one SQL
statement:

```sql
INSERT INTO episode_watches (user_id, episode_id)
SELECT :userId, e.id FROM episodes e WHERE e.season_id = :seasonId
ON CONFLICT DO NOTHING
```

The database does the loop, inside one transaction, so the season is either fully marked or not at all.
These are native queries (`@Query(nativeQuery = true)` + `@Modifying`) because JPQL has no
`INSERT ... SELECT ... ON CONFLICT`.

### 6. Derived data is computed at read time

Progress ("3 of 5") is never stored. It is counted from `episode_watches` when asked for. A stored
percentage would go stale whenever episodes are watched, unwatched, or added to the catalog (M6), and
every write path would have to remember to update it. Counting is cheap with the composite primary key
and `idx_episode_watches_episode`. Store derived data only when measurement shows the read is too slow.

The season summary counts watched episodes with a `LEFT JOIN` in the same query as the episode count, so
the detail screen is still one query, not one per season (N+1, see M4).

Pitfall found by the tests: `count(w)` on the left-joined `EpisodeWatch` (composite id) returned the
episode count, so every season looked fully watched. `count(w.watchedAt)` counts a NOT NULL column that is
null only when no watch row matched, which is the correct count. Aggregate a specific non-null column
when counting outer-joined rows.

### 7. Optimistic updates in Flutter (`AsyncNotifier`)

`titleDetailProvider` and `episodesProvider` became `AsyncNotifier` families (`TitleDetailController`,
`EpisodesController`). They still load data in `build()`, and now also expose actions.

Each action:

1. Saves the current state, then immediately shows the expected result (the checkbox ticks at once).
2. Sends the request.
3. On success, takes the status from the server's answer (it may have changed automatically) and
   invalidates the providers that are now stale (`ref.invalidate`): the season's episode list, the
   title detail, the library tab.
4. On failure, restores the saved state and rethrows; the screen shows "Could not update: ...".

`ref.mounted` is checked after the `await`, because the user may have left the screen while the request
was in flight.

### 8. UI

- **Title detail:** a status chip ("Add to library" / current status) with a menu of the four statuses
  and "Remove from library"; "Mark all watched" / "Mark all unwatched" for shows; a "Watched" toggle for
  movies; one checkbox per season. A partly watched season shows the mixed (tristate) checkbox, and
  tapping it marks the whole season.
- **Season episodes:** one checkbox per episode.
- **My Library tab:** status filter chips, each entry with status, "3/5 episodes" and a progress bar.
- The app is English throughout.

## Testing

- `WatchStatusRulesTest`: the rules as plain unit tests.
- `TrackingApiTest` (Testcontainers Postgres, real HTTP): automatic transitions, season and whole-show
  bulk actions, idempotent repeats, movies, removal, 404s, invalid status (400), anonymous (401), and two
  users isolated from each other.
- `CatalogApiTest` updated for the new fields.
- Flutter: `http_library_repository_test` (verbs, URLs, JSON), `tracking_test` (season/show/episode
  checkboxes, automatic status shown, rollback with error on failure, status menu, movie toggle),
  `library_page_test` (progress, filters, empty states).

## What's next

- **M6: TMDB integration** fills the catalog with real titles, seasons and episodes.
- **Import from other apps (after M6).** Many users arrive with years of history in another tracker. The
  plan is one generic import pipeline with a small adapter per source app, not a one-off Letterboxd
  importer:
  - An adapter reads one app's export file (Letterboxd CSV, TV Time, Trakt, IMDb, ...) and produces
    common import records: title name, year, kind, optional external ids, watched date, status, and for
    shows the watched seasons/episodes.
  - The shared pipeline matches records to TMDB (by external id first, then name + year), shows the user
    what matched and what didn't, then writes through the same bulk tracking operations built in M5.
  - Supporting a new app means writing one adapter.
  - It needs M6 because matching requires TMDB. Letterboxd is movie-only, so show history comes from
    adapters like TV Time or Trakt.
