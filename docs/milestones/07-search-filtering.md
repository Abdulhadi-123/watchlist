# M7: Search and filtering of our catalog

## Goal

Browse stays fast and useful as the catalog grows. Instead of loading every title at once, the app loads 20 at
a time and fetches more as you scroll. You can search the titles you already have (typos allowed), filter by
Movies/Shows, genre and year, and sort by name, newest release or recently added. Searching also shows TMDB
results below your catalog matches, so you can still import new titles (M6). Decisions are in ADR-0012.

Done when "ofice" finds The Office, the Comedy chip narrows the list to comedies, scrolling to the bottom loads
the next page, and asking for 51 titles per page answers 400.

## API

```
GET /api/v1/titles?q=office&kind=SHOW&genre=Comedy&year=2005&sort=NEWEST&page=0&size=20
GET /api/v1/genres                              ["Action","Comedy",...] genres used by at least one title
```

| Parameter | Values | Default |
| --- | --- | --- |
| `q` | text, up to 100 characters | none |
| `kind` | `MOVIE`, `SHOW` | both |
| `genre` | a genre name, case-insensitive | any |
| `year` | 1870–2100, by release (or first air) date | any |
| `sort` | `RELEVANCE`, `NAME`, `NEWEST`, `ADDED` | `RELEVANCE` when `q` is set, else `NAME` |
| `page` | 0-based | 0 |
| `size` | 1–50 | 20 |

The response is a page:

```json
{"items":[{"id":12,"kind":"SHOW","name":"The Office",...}],"page":0,"size":20,"totalItems":1,"totalPages":1}
```

This replaces the plain array `GET /titles` returned before M7. Title details now include `genres`.

## Concepts introduced

### 1. Pagination: offset vs keyset

**Offset** pagination asks for "20 rows, skipping the first 40": `limit 20 offset 40`. It is simple, can jump
to any page and pairs naturally with a total count. Its costs: the database still walks the 40 skipped rows
(deep pages get slower), and if a row is inserted while you scroll, the next page can repeat or skip one.

**Keyset** (cursor) pagination asks for "20 rows after the last one I saw":
`where (lower(name), id) > ('the office', 12) order by lower(name), id limit 20`. It is fast at any depth and
stable under inserts, but cannot jump to page 7, has no cheap total, and needs a cursor per sort order.

We use offset (ADR-0012): the catalog is thousands of rows, and totals are useful. Two details matter either
way:

- **A deterministic order.** `order by lower(name)` alone is not enough: two titles named "Home" can swap places
  between requests and one appears on two pages. Every sort in `CatalogQueryRepository.orderBy` ends with the id.
- **A size cap.** `@Max(50)` on `size` in `TitleController`: without it, `size=1000000` returns the whole table.

### 2. Building a query from optional filters

`CatalogQueryRepository.where` adds one condition per filter that is set, and each value goes in as a named
parameter (`:kind`, `:year`), never pasted into the SQL string. Pasting user text into SQL is SQL injection.
The count query and the page query share the same WHERE clause, so `totalItems` always matches what paging
returns. `TitleService.listTitles` skips the page query when the page is past the end.

Why plain SQL (`JdbcClient`) instead of JPA here: the search uses PostgreSQL operators (`<%`,
`word_similarity`) that JPQL does not know. Simple lookups by id stay in Spring Data repositories.

The `year` filter is a date range (`release_date >= 2005-01-01 and < 2006-01-01`) instead of
`extract(year from release_date) = 2005`, because a function on the column hides it from the
`release_date` index.

### 3. Indexes and `EXPLAIN ANALYZE`

An index is a sorted side structure that lets PostgreSQL find rows without reading the whole table. V7 adds:

| Index | Serves |
| --- | --- |
| `idx_titles_name_trgm` (GIN, `lower(name) gin_trgm_ops`) | `q` (both `like` and `<%`) |
| `idx_titles_release_date` | `year` range, `sort=NEWEST` |
| `idx_titles_created_at` | `sort=ADDED` |
| `idx_title_genres_genre` | `genre` (the primary key covers the other direction) |

Check what the planner does with a query:

```sql
docker compose exec db psql -U tvtime -d tvtime
EXPLAIN ANALYZE SELECT id, name FROM titles WHERE lower(name) LIKE '%office%' OR 'ofice' <% lower(name);
```

Look for `Bitmap Index Scan on idx_titles_name_trgm` versus `Seq Scan on titles`. On a small table the planner
often picks a sequential scan anyway, because reading a few pages is cheaper than using the index. That is
correct behavior, not a missing index. Run `SET enable_seqscan = off;` in the same session to see the index plan.

Indexes are not free: each insert or update also updates every index, and they take disk space. Add them for
queries you actually run.

### 4. Trigram vs full-text search

`pg_trgm` splits text into three-letter pieces: "office" becomes `"  o"`, `" of"`, `"off"`, `"ffi"`, `"fic"`,
`"ice"`, `"ce "`. Two strings are similar when they share many pieces, so "ofice" still matches "office". The
`<%` operator checks word similarity: whether the search text is close to some part of the name ("ofice" vs
"the office"). Results are ordered by `word_similarity`, best match first.

Full-text search (`tsvector`) splits text into words, reduces them to stems ("running" → "run"), drops stop
words ("the") and ranks documents. It is the right tool for searching overviews or articles, but it does not
forgive typos. For short names, trigrams fit better.

`like` uses `%` and `_` as wildcards; `CatalogQueryRepository.escapeLike` escapes them, so searching "100%"
looks for that text.

### 5. Genres: a many-to-many relationship

A title has many genres and a genre has many titles. Relational databases model this with a link table:
`title_genres(title_id, genre_id)`, one row per pair, with a composite primary key so a pair cannot repeat.
`genres.name` is unique, so "Drama" exists once and every title points at it. Filtering is an `exists`
subquery; the list of genres for the chips is `GET /genres`.

The TMDB import fills them: `TmdbModels.Movie/Show.genres` → `ImportedTitle.genres` →
`CatalogImportRepository.replaceGenres`, inside the same transaction as the title upsert. `replaceGenres`
inserts unknown genre names, links new ones and unlinks genres TMDB no longer lists. Titles imported before M7
get genres on their next re-import.

### 6. Paging state in Flutter: `AsyncNotifier`

`core/catalog/catalog_controller.dart`:

- `CatalogFilterController` (a `Notifier<TitleQuery>`) holds the chips: kind, genre, year, sort.
- `CatalogController` (an `AsyncNotifier<CatalogList>`) `watch`es the filters and the debounced search text.
  Riverpod reruns `build` whenever one of them changes, so any change starts again at page 0 automatically.
- `loadMore()` fetches the next page and appends it. It does nothing while a page is loading or when there are
  no more pages, so calling it twice is harmless.

**Stale pages:** if you scroll (page 1 starts loading) and then tap "Movies", page 1 of the old list can arrive
after the new list's page 0. `CatalogController` bumps a generation counter in every `build`; `loadMore`
remembers the generation it started in and drops its result if the counter moved. M6 got this for free
because each search was a fresh provider build; appending to an existing list needs it explicitly.

**Endless scrolling:** the last item of the `SliverList.builder` in `titles_page.dart` is a loading row whose
build calls `loadMore`. Slivers build list items lazily, so that row (and the request) only happens when the
user scrolls near the end.

`TitleQuery` (domain) has value equality (`==` and `hashCode`), so tests can verify
`fetchTitles(const TitleQuery(kind: TitleKind.movie))` exactly.

### 7. Two result sources in one list

While searching, Browse is a `CustomScrollView` with sections: "In your catalog" (our paged results, with the
filters applied) and then "More from TMDB" (the M6 search, unchanged, now a non-scrolling section). Tapping a
TMDB result still imports it; afterwards the catalog list, genres and TMDB marks are invalidated.

## Pitfalls

- Never edit V1–V6. V7 adds the genre tables, the extension and the indexes.
- Queries must compare `lower(t.name)`, not `t.name`, or the trigram index (built on `lower(name)`) is unused.
- A page size without a cap is a denial-of-service switch.
- Do not put `SliverToBoxAdapter` around a widget that triggers loading: unlike list items, it is built right
  away, which loads every page in a row. (This happened during M7 and a widget test caught it.)
- Database collation sorts differently from Java's `String.compareTo` ("Sci-Fi & Fantasy" vs "Science
  Fiction"), so tests check names with a case-insensitive comparison or membership, not exact Java order.

## Testing

- Backend: `TitleSearchApiTest` (substring and typo search, literal `%`, combined filters, paging edges,
  each sort, defaults, invalid parameters → 400, genres endpoint, genres in details) and genre import in
  `TmdbApiTest`. 61 backend tests total.
- Flutter: query parameters and page mapping in `http_title_repository_test.dart`; `catalog_controller_test.dart`
  (appending pages, reset on filter change, dropping stale pages, failed next page); `titles_page_test.dart`
  (endless scroll, filter, genre menu, sort menu, genres on the detail page). 70 Flutter tests total.

## What's next

The generic "Import from other apps" milestone (see `05-watch-tracking.md`), which matches rows from Letterboxd,
TV Time, Trakt or IMDb exports to TMDB and reuses `CatalogImportService`. Then M8: notifications.
