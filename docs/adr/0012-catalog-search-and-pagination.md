# ADR-0012: Catalog search with offset pages, trigram matching and normalized genres

- Status: Accepted
- Date: 2026-12-13

## Context

Until M7, `GET /api/v1/titles` returned every title in one JSON array, and Browse rendered it in one list.
The daily TMDB import (ADR-0011) adds about 40 titles a day, and on-demand imports add more, so the list
grows without bound. Users also need to find a title they already have without going to TMDB, and to narrow
the catalog by type, genre and year.

Questions to settle:

1. How the list is split into pages.
2. How text search works, including typos ("ofice").
3. Where genres live.
4. Whether the list endpoint keeps its old shape.

## Decision

**One endpoint, all filters optional:**
`GET /api/v1/titles?q=&kind=&genre=&year=&sort=&page=&size=`. Sort is `RELEVANCE` (default while searching),
`NAME` (default otherwise), `NEWEST` or `ADDED`. `size` defaults to 20 and is capped at 50; invalid values
answer 400. `GET /api/v1/genres` lists the genres used by at least one title, for the filter chips.

**Offset pagination** (`limit/offset`) with a `PageResponse` of `items`, `page`, `size`, `totalItems`,
`totalPages`. Every sort ends with the id, so equal names or dates keep a stable order between pages.

**Trigram search** with PostgreSQL's `pg_trgm`: a title matches when its lowercased name contains the text
(`like '%text%'`) or is close to it word by word (`text <% lower(name)`, word similarity ≥ 0.6). One GIN index
on `lower(name) gin_trgm_ops` serves both. Results are ordered by `word_similarity` when searching.

**Normalized genres:** `genres(id, name unique)` plus a `title_genres(title_id, genre_id)` link table, filled
by the TMDB import (each re-import replaces the title's genres). The seed data gets genres too.

**Breaking change to the list shape:** the endpoint now returns a page object instead of an array. The only
client is our Flutter app, which changes in the same commit, so no versioned endpoint was added.

**Search queries in SQL (`JdbcClient`), not JPA:** `CatalogQueryRepository` builds the WHERE clause from the
filters that are set, always with named parameters. JPQL has no trigram operators.

## Alternatives considered

- **Keyset (cursor) pagination** (`where (name, id) > (:lastName, :lastId)`): stays fast on deep pages and
  never skips or repeats rows when titles are inserted while scrolling. Rejected for now: it cannot jump to a
  page or report a total, needs a different cursor per sort order, and the catalog is thousands of rows, where
  offset is fast enough. Revisit if the catalog reaches hundreds of thousands of titles.
- **PostgreSQL full-text search** (`tsvector`, `to_tsquery`): built for documents (stemming, ranking words in
  long text), but does not tolerate typos, and titles are short names. Trigrams fit names better. Full-text
  could be added later for searching overviews.
- **An external search engine** (Elasticsearch, Meilisearch): more features, but another service to run for a
  catalog PostgreSQL handles easily.
- **Genres as a text array column on titles** (`text[]` with a GIN index): fewer tables, but genre names would
  be duplicated on every title and there is no single list of genres to offer as filters.
- **Keeping the array response and adding `/titles/search`:** two endpoints doing nearly the same thing.

## Consequences

- Browse loads 20 titles at a time and asks for the next page when the user scrolls near the end.
- Two queries per page (count + rows). The count runs the same WHERE clause and could become the slower part
  on a huge catalog; it is skipped for pages past the end.
- Titles imported before M7 have no genres until their next re-import (the daily job refreshes popular
  titles; others refresh when someone imports them again).
- Offset pages can skip or repeat a title if one is inserted while a user is scrolling. Acceptable for a
  catalog that changes a few times a day.
- `pg_trgm` must be available in the database (it ships with PostgreSQL, and the migration creates it).
