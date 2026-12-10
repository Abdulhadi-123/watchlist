# M4: Catalog browsing (titles, seasons, episodes)

## Goal

A signed-in user can open any title from the list, see its details, and for a show browse its seasons
and each season's episodes.

The milestone was planned as "catalog CRUD". The project owner chose to keep M4 **read-only** and let
catalog writes arrive with TMDB import in M6 (ADR-0009). So this milestone is about reading related data
well: REST resource design, DTOs vs entities, `@ManyToOne` mappings, avoiding N+1 queries, typed 404s,
and parameterized Riverpod providers.

Done when the Windows app goes titles list → title detail → season episodes against the real backend,
and anonymous calls are still refused.

## Concepts introduced

### 1. REST resource design: nested URLs

```
GET /api/v1/titles                                        list
GET /api/v1/titles/{id}                                   one title + season summaries
GET /api/v1/titles/{id}/seasons/{seasonNumber}/episodes   episodes of one season
```

- A URL names a **resource**, the HTTP verb names the action. No `/getTitleDetails`.
- Nesting expresses ownership: an episode list only makes sense inside a season of a title.
- Seasons are addressed by **season number**, not database id. "Breaking Bad season 2" is how people and
  TMDB talk; database ids are an internal detail that should not leak into URLs. The unique constraint
  `(title_id, season_number)` from M2 is what makes the number a valid identifier.
- Keep nesting shallow. Two levels is the practical limit before URLs become hard to use.

### 2. DTOs vs entities (again, now with relations)

`Season` and `Episode` entities point at their parent with `@ManyToOne(fetch = LAZY)`. Returning those
entities as JSON would be a mistake:

- Jackson would follow `episode.season.title...` and either trigger extra queries or fail with a
  lazy-loading exception after the transaction closes.
- The JSON shape would be tied to the table layout, so a column rename would break the app.

Instead each endpoint returns a record shaped for the screen: `TitleDetailResponse`,
`SeasonSummaryResponse`, `EpisodeResponse`. The detail response carries an `episodeCount` per season,
something that does not exist as a column at all.

### 3. Mapping only one side of a relation

`Episode` has `@ManyToOne Season`, but `Season` has **no** `@OneToMany List<Episode>`. We only ever go
child → parent or query children by parent id, so the collection side would add complexity (cascade
rules, lazy collections, equals/hashCode traps) for no benefit. Map the side you use.

### 4. The N+1 query problem

The naive way to build the detail screen:

```java
for (Season s : seasonRepository.findByTitleId(id)) {
    long count = episodeRepository.countBySeasonId(s.getId());   // one query per season
}
```

That is 1 query for the seasons plus N for the counts. With 20 seasons, 21 round trips. It is the most
common performance bug in JPA code because it is invisible in the source.

`SeasonRepository.findSummariesByTitleId` does it in **one** query: a `left join` (so seasons with zero
episodes still appear with count 0), `group by`, and a JPQL **constructor expression**
(`select new ...SeasonSummaryResponse(...)`) that builds the DTO directly instead of loading entities.

How to spot N+1: set `spring.jpa.show-sql=true` locally and count the `select` lines per request.

### 5. Read-only transactions

Service methods use `@Transactional(readOnly = true)`. Hibernate then skips dirty checking (it does not
snapshot loaded entities to look for changes), and the intent is documented in the code.

### 6. Typed errors → HTTP status

- `TitleNotFoundException` and `SeasonNotFoundException` are thrown by the service, which knows nothing
  about HTTP.
- `GlobalExceptionHandler` maps them to `404` problem responses (RFC 9457 JSON with a `detail` field).
- Path validation: `@Positive` on the title id and `@PositiveOrZero` on the season number (season 0 is
  "Specials" on TMDB). A violation, or a non-number like `/titles/abc`, becomes `400`.
- The service checks the title first, so "unknown title" and "title exists but no such season" give
  different messages.

### 7. Flutter: typed exceptions from the data layer

`HttpTitleRepository` turns a 404 into `CatalogNotFoundException` (domain layer) carrying the server's
`detail` text. The UI can then say "This title no longer exists" instead of a raw HTTP code, and the
providers can tell a permanent error from a temporary one.

### 8. Flutter: parameterized providers (`family`) and `autoDispose`

```dart
final titleDetailProvider = FutureProvider.autoDispose.family<TitleDetail, int>(...);
final episodesProvider =
    FutureProvider.autoDispose.family<List<Episode>, ({int titleId, int seasonNumber})>(...);
```

- **family**: one provider instance per argument. `titleDetailProvider(1)` and `titleDetailProvider(2)`
  have separate state and caches.
- **Record keys**: a family needs one argument. A Dart record bundles two values and compares by value,
  so two separately built `(titleId: 1, seasonNumber: 2)` records hit the same cached provider. A
  mutable class without `==` would create a new provider each time and refetch forever.
- **autoDispose**: when no widget watches the provider (the screen was popped), its state is dropped.
  Without it, every title ever opened would stay in memory for the whole session.
- **retry**: Riverpod 3 retries failed providers automatically. `_retryUnlessNotFound` stops retries for
  `CatalogNotFoundException`, because a 404 will not fix itself.

### 9. Flutter: imperative navigation for drill-down

M3 used state-driven navigation (the auth gate swaps screens based on session state). Drill-down screens
are different: the user decides to go deeper and expects Back to work, so `Navigator.push` with a
`MaterialPageRoute` fits. The list passes the title name along so the app bar is filled while the
detail loads.

## How it is applied in this codebase

Backend (`backend/src/main/java/com/tvtime/backend/`):

- `domain/Season.java`, `domain/Episode.java`: entities over the M2 tables, validated by Hibernate
  `ddl-auto=validate` on startup.
- `repository/SeasonRepository.java`: the single-query season summary, plus lookup by title and number.
- `repository/EpisodeRepository.java`: episodes of a season ordered by number (derived query).
- `service/TitleService.java`: `getTitle` (movies skip the season query) and `listEpisodes`.
- `controller/TitleController.java`: the two new `GET` endpoints with path validation.
- `exception/GlobalExceptionHandler.java`: 404 and 400 mappings.
- `resources/db/dev/R__dev_seed.sql`: two Breaking Bad seasons and one Severance season with episodes.
  It is a repeatable migration, so Flyway re-runs it whenever its checksum changes, and
  `ON CONFLICT DO NOTHING` makes re-runs safe.

Flutter (`mobile/lib/`):

- `domain/title/title_detail.dart`: `TitleDetail`, `SeasonSummary`, `Episode`.
- `domain/title/catalog_exception.dart`: `CatalogNotFoundException`.
- `data/title/http_title_repository.dart`: JSON → domain mapping and 404 handling.
- `core/providers.dart`: `titleDetailProvider`, `episodesProvider`.
- `presentation/title/title_detail_page.dart`, `season_episodes_page.dart`; `titles_page.dart` tiles
  now open the detail page.

## Verification performed

- Backend: `./mvnw test`: 18 tests pass. `CatalogApiTest` (Testcontainers Postgres, dev seed) covers
  season summaries with counts, empty seasons for a movie, episode order, 404 for an unknown title and
  season, 400 for `id=0`, a negative season or a non-numeric id, and 401 without a token.
- Flutter: `flutter analyze` is clean and `flutter test` passes (34 tests). New tests cover the repository
  mapping and 404 handling, the providers (shared cache for equal record keys, no retry on 404), the
  detail page (show, movie, missing title, tap through to episodes) and list → detail navigation.

## Common pitfalls

- Returning entities from controllers. Lazy relations explode during JSON serialization.
- `join` instead of `left join` in the summary query. Seasons with zero episodes silently disappear.
- Forgetting `autoDispose` on a family. Memory grows with every screen opened.
- Using a non-value type (a plain class without `==`/`hashCode`) as a family key.
- Retrying 404s. The user waits through backoff delays for an answer that cannot change.

## Known gaps (for later milestones)

- No catalog writes and no ADMIN role (ADR-0009). Catalog import arrives with TMDB in M6.
- No pagination on `/titles`. Fine for the seed, needed once TMDB import grows the catalog (search, M7).
- No posters or images yet. TMDB provides them in M6.
- Watched state per episode is M5.

## Further reading

- Vlad Mihalcea, "N+1 query problem with JPA and Hibernate".
- Riverpod docs: "Passing arguments to your requests" (family) and "Automatic retry".
- RFC 9457: Problem Details for HTTP APIs.
