# ADR-0011: Catalog is filled from TMDB by idempotent imports

- Status: Accepted
- Date: 2026-12-13

## Context

Until M6 the catalog held three seed titles, and ADR-0009 deferred every catalog write to TMDB integration.
Users need real titles with full season and episode lists, without anyone typing them in. TMDB has a free
API with movies, shows, seasons, episodes and posters.

Questions to settle:

1. How titles get into the catalog: only when a user asks, or also automatically.
2. How an imported title is identified, so importing twice does not create a copy.
3. What happens to users' watch data when a title is imported again with changed data.
4. How to treat TMDB as an unreliable dependency (slow, down, rate limited).

## Decision

**Population (chosen by the project owner):** both on demand and pre-filled.

- `GET /api/v1/discover/search?query=` searches TMDB and marks results already in the catalog.
- `POST /api/v1/titles/import {kind, tmdbId}` imports one title, with all seasons and episodes for shows.
- `PopularTitlesJob` imports TMDB's popular movies and shows daily at 04:00 UTC (`app.tmdb.popular-cron`,
  `app.tmdb.popular-pages`, 20 titles per page per kind), and at every startup (changed in M8: it used to run at startup only on an empty catalog, so a
  server that was off at 04:00 never filled up; the default also went from 1 to 10 pages).
  It skips titles synced in the last 20 hours and stops at the first TMDB outage or repeated 429.

**Identity:** a title is `(kind, external_id)`, where `external_id` is the TMDB id. TMDB numbers movies
and shows separately, so V6 replaces the global unique constraint on `external_id` with
`UNIQUE (kind, external_id)`. Seasons are identified by `(title_id, season_number)` and episodes by
`(season_id, episode_number)`, constraints that already existed (V2).

**Re-import is an upsert:** every row is written with `INSERT ... ON CONFLICT DO UPDATE` (via `JdbcClient`
in `CatalogImportRepository`), so existing rows keep their ids and users' `episode_watches` survive.
New episodes are added; names, dates and posters are refreshed. Episodes that disappear from TMDB are not
deleted, because deleting would silently erase users' checkmarks. TMDB's season 0 ("Specials") is not
imported, so finishing the regular seasons can reach Completed (ADR-0010).

**TMDB is a boundary:** only `TmdbClient` talks to TMDB, and it turns every failure into our exceptions:

| TMDB situation | Our answer |
|---|---|
| no `TMDB_API_TOKEN` or `TMDB_API_KEY` configured | 503 "TMDB is not configured" |
| 429 Too Many Requests | wait `Retry-After` (max 5 s) and retry once; second 429 → 503 + `Retry-After` |
| 404 for an id | 404 "That title does not exist on TMDB" |
| other error, timeout, connection refused | 502 Bad Gateway |

Connect timeout 3 s, read timeout 10 s. Search, movie, show and season responses are cached in memory for
10 minutes (Caffeine, max 1000 entries per cache). TMDB requests run outside database transactions.

## Consequences

- Any signed-in user can add titles to the shared catalog. Acceptable for a personal app; revisit with
  roles if the app goes public.
- The catalog grows without manual work, and stays fresh for popular titles. Imported shows that are not
  popular only refresh when someone imports them again.
- A `COMPLETED` show that gains new episodes on re-import keeps its status until the next watch action
  (already noted in ADR-0010).
- Removed TMDB episodes linger in our catalog. Acceptable until it causes confusion.
- The token is optional, so the app and all existing tests run without one.
- The future "Import from other apps" milestone can reuse `CatalogImportService` to match and import titles
  by TMDB id.
