# M6: External API integration (TMDB)

## Goal

Real titles instead of three seed rows. A user searches TMDB from the Browse tab, taps a result, and the
title arrives with all of its seasons and episodes, ready for M5 tracking. A daily job keeps TMDB's popular
titles in the catalog, so it is never empty. Decisions are in ADR-0011.

Done when, with a TMDB token, a user can search "breaking", tap Breaking Bad, see all 5 seasons with
episodes and posters, and check them off; and when, without a token, the app still runs and search explains
that TMDB is not configured.

## API

```
GET  /api/v1/discover/search?query=breaking     TMDB results, each with titleId if already imported
POST /api/v1/titles/import {"kind":"SHOW","tmdbId":1396}   import or refresh; returns our title
```

Titles, title details and library entries now include `posterUrl` (a full image URL, or null).

## Setup

1. Create a free account at themoviedb.org → Settings → API → copy the **API Read Access Token** (or the shorter v3 **API Key**; either works).
2. Copy `.env.example` to `.env` in the repo root and set `TMDB_API_TOKEN=...` (or `TMDB_API_KEY=...` for the v3 key). `.env` is gitignored.
3. `scripts/dev-backend.sh` loads `.env`. On the first start with a token, the popular titles import runs in
   the background (about 40 titles; shows take two TMDB requests each).

## Concepts introduced

### 1. An external API is a boundary

`tmdb/TmdbClient` is the only class that knows TMDB's URLs, JSON and status codes. `tmdb/TmdbModels`
mirrors TMDB's JSON (snake_case, `""` for unknown dates) and never leaves the import code: the service maps
it to `ImportedTitle`, and the API answers with our DTOs. If TMDB changes, or we add another source, only
this package changes. Same idea as the Flutter data layer mapping JSON into domain models.

### 2. `RestClient` and timeouts

Spring's `RestClient` is a fluent HTTP client: `http.get().uri("/tv/{id}", id).retrieve().body(Show.class)`.
URI templates encode the variables, so a search for `tom & jerry` cannot break the URL. The client is built
with a 3 s connect timeout and a 10 s read timeout. Without timeouts, a hung TMDB would hold a Tomcat thread
per waiting request until the server runs out of threads: one slow dependency would take the whole app down.

### 3. Configuration and secrets

`config/TmdbProperties` binds `app.tmdb.*` (base URL, token, timeouts, job settings) the same way
`JwtProperties` does. The credential comes from `TMDB_API_TOKEN` (or `TMDB_API_KEY`). A read access token is a JWT and goes in a Bearer header; a v3 key has no dots and is added as `?api_key=` by a `RestClient` request interceptor. It and is never committed.
Unlike `JWT_SECRET` it is optional: a missing token turns the feature off (503) instead of failing startup,
so tests and new machines work without one.

### 4. Errors from someone else's server

`onStatus` turns TMDB's answers into our exceptions, and `GlobalExceptionHandler` maps them to HTTP:
404 for an unknown TMDB id, **502 Bad Gateway** when TMDB fails ("the server I depend on is broken"),
**503 Service Unavailable** when TMDB is rate limiting or not configured ("try again later").
The app never shows a stack trace or a TMDB error page.

### 5. Rate limits and retrying

TMDB answers `429 Too Many Requests` with a `Retry-After` header when we send too much. `TmdbClient` waits
that long (capped at 5 s) and retries **once**. Retrying forever, or immediately, makes an overloaded server
worse; a second 429 goes back to the app as a 503 with `Retry-After`. The daily job stops at the first
outage instead of hammering TMDB, and continues the next day.

### 6. Caching

`@Cacheable` on `TmdbClient` methods stores results in Caffeine, an in-memory cache, for 10 minutes
(`spring.cache.caffeine.spec`). Typing the same search twice, or importing a title another user just opened,
costs no TMDB request. Two Spring details:

- `@Cacheable` (like `@Transactional`) works through a proxy, so it only applies to calls from *another*
  bean. That is why the cached methods are public methods on `TmdbClient`, called by the services.
- Only successful results are cached; exceptions are not, so a TMDB outage does not stick.

### 7. Fewer requests with `append_to_response`

A show's episodes live per season (`/tv/{id}/season/{n}`). A 13-season show would cost 14 requests.
TMDB's `append_to_response=season/1,season/2,...` returns up to 20 seasons inside one show response, so the
import costs two requests: one for the show (to learn its season numbers) and one per 20 seasons. The
appended keys (`"season/1": {...}`) are dynamic, so that response is read as a Jackson `JsonNode` tree.

### 8. Idempotent import with upserts

Importing the same title twice must update it, not duplicate it. JPA's "find, then insert or update" needs
a query per row and races: two users importing the same show at once both find nothing, both insert, and
one hits the unique constraint. `repository/CatalogImportRepository` uses PostgreSQL upserts instead:

```sql
insert into titles (kind, external_id, name, ...) values (...)
on conflict (kind, external_id) do update set name = excluded.name, ...
returning id
```

One atomic statement per row. Existing seasons and episodes keep their ids, so users' watch checkmarks
survive a re-import, and new episodes simply appear. `JdbcClient` is Spring's thin SQL API; it is used here
because this is set-based SQL, not object graph editing, and it joins the same transaction as JPA.

V6 changes identity to `UNIQUE (kind, external_id)`, because TMDB's movie 1396 and show 1396 are different
titles.

### 9. Keep network calls out of transactions

`CatalogImportService` first fetches everything from TMDB, then hands the result to
`CatalogWriter.save`, which is `@Transactional`. A transaction holds a database connection; holding one
during a 10-second TMDB call would let a few slow imports exhaust the connection pool (10 connections by
default). `DiscoverService.search` is not transactional for the same reason. `CatalogWriter` is a separate
bean so its `@Transactional` goes through the proxy (see 6).

### 10. Scheduled jobs

`@EnableScheduling` plus `@Scheduled(cron = "${app.tmdb.popular-cron}", zone = "UTC")` runs
`PopularTitlesJob.daily()` at 04:00 UTC. Spring's cron has six fields (second first). `"-"` disables it,
which the tests use. The first import runs at startup with `@Async` + `@EventListener(ApplicationReadyEvent)`,
so the server accepts requests immediately instead of waiting for 40 imports. The job and the import
endpoint share `CatalogImportService`: one import path, one set of rules.

### 11. Testing against a fake server

Tests never call the real TMDB (no network, no token, no flaky results). `FakeTmdb` is a small HTTP server
from the JDK (`com.sun.net.httpserver`) on a random port; `@DynamicPropertySource` points
`app.tmdb.base-url` at it. Tests script its answers, including a 429 followed by a 200, a permanent 429, and
a 500, and count requests to prove caching and batching. The whole Spring stack, Postgres included, runs
for real; only TMDB is faked.

### 12. Flutter: debounced search and stale responses

`core/discover/SearchQueryController` is a `Notifier<String>`. The search field calls `update` on every
keystroke, but the state changes only after a 400 ms pause (a `Timer` that each keystroke restarts), so
typing "breaking" sends one request. Enter searches immediately (`submit`).

`discoverResultsProvider` watches the query. When the query changes while an older request is still in
flight, Riverpod rebuilds the provider and ignores the older future's result, so a slow answer for "bre"
can never replace the answer for "breaking" (tested in `test/core/discover_providers_test.dart`).

Tapping a result that is not in the catalog shows a spinner on that row, calls the import, invalidates
`titlesProvider` and the results (now marked "In catalog"), and opens the existing title page.

### 13. Posters and attribution

The backend stores TMDB's poster path and returns a full URL (`tmdb/TmdbImages`), so the app needs no TMDB
knowledge. `presentation/common/Poster` shows it with `Image.network`, at TMDB's 2:3 ratio, with a
placeholder when there is no poster or loading fails. TMDB's terms require the notice "This product uses the
TMDB API but is not endorsed or certified by TMDB", shown under search results and on title pages with
TMDB data.

## Pitfalls

- Never edit V2 to change the unique constraint; V6 drops and recreates it.
- `R__dev_seed.sql` used `ON CONFLICT (external_id)`; it now says `(kind, external_id)`, or the seed fails.
- `count(w)` vs `count(w.watchedAt)` (M5) still applies to any new progress query.
- Do not put `@Transactional` around code that calls TMDB.
- Do not cache with mutable keys; the search cache key is the lower-cased query plus the page.

## Testing

- Backend: `TmdbApiTest` (12 tests: search, cache, show import with batching and without specials,
  re-import keeping watches, kind-scoped identity, 429 retry, repeated 429, 502, unknown id, validation,
  auth, popular job) and a no-token 503 test in `CatalogApiTest`. 48 backend tests total.
- Flutter: repository mapping and errors, debounce, stale-response handling, import flow, already-imported
  results, error display, clearing the search. 60 Flutter tests total.

## What's next

M7 (search and filtering of our own catalog) as in the original plan, then the generic "Import from other
apps" milestone (see `05-watch-tracking.md`), which will match imported rows to TMDB and reuse
`CatalogImportService`.
