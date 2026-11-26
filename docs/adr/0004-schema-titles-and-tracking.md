# ADR-0004: Relational schema for catalog and watch tracking

- Status: Accepted
- Date: 2026-11-26

## Context

The app needs to store shows, movies, seasons, episodes, users, each user's
library, and which episodes each user has watched. Two modeling questions
came up:

1. **Shows and movies.** Do they get separate tables, or one table with a
   `kind` column? Movies have no seasons or episodes, but both are things a
   user adds to a library and tracks.
2. **Watch state.** Should "watched" be a flag on the episode row, or a
   separate table keyed by user and episode?

## Decision

1. **One `titles` table with `kind IN ('SHOW','MOVIE')`.** Seasons and episodes
   reference `titles` only for shows. A movie row has no children. Queries that
   list a user's library, search, or sort by name stay in a single table.
2. **Normalized hierarchy:** `titles` -> `seasons` -> `episodes`. Each child
   has a foreign key to its parent and a unique constraint on
   (parent, number). Season and episode numbers are not repeated on
   `titles`.
3. **Per-user state in join tables.** `user_titles(user_id, title_id)` holds
   the library entry and status. `episode_watches(user_id, episode_id)` holds
   one row per watched episode. Both use a composite primary key, so duplicates
   are impossible.
4. **Constraints in the database**, not only in Java: CHECK for enum-like
   values and positive numbers, UNIQUE for natural keys, and foreign keys with
   ON DELETE CASCADE for ownership (deleting a title removes its seasons, and
   deleting a user removes their library).

## Consequences

- Easier: the library and search queries touch one table. Adding a new kind
  later means extending the CHECK constraint, not creating new tables.
- Easier: "already watched" is a primary key lookup, which makes the
  mark-as-watched operation idempotent (M5).
- Harder: the rule "movies have no episodes" cannot be fully expressed in
  plain SQL without triggers. It is enforced in the service layer from M4,
  and a test will guard it.
- Trade-off: a `titles` table with a `kind` column has some nullable,
  kind-specific columns. We accept that for now. If movies diverge further,
  revisit this ADR and consider a supersede.
- Trade-off: watch rows grow with the number of episodes watched. This is fine
  at personal-tracker scale. The index on `episode_watches(episode_id)` supports
  the reverse lookup.
