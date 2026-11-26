# ADR-0005: Flyway owns the schema; Hibernate validates only; dev data is a separate profile

- Status: Accepted
- Date: 2026-11-26

## Context

Two ways to create tables are common in Spring projects:

- `spring.jpa.hibernate.ddl-auto=update` (or `create`): Hibernate generates the
  schema from entity classes. Quick to start, but the schema is a side effect
  of Java code, changes happen silently, and the same database can drift
  between machines.
- Versioned SQL migrations with Flyway: each change is a numbered SQL file that
  runs once and is recorded in `flyway_schema_history`.

We also need sample data for development, but it must not reach production.

## Decision

1. **Flyway owns the schema.** Every change is a new file in
   `backend/src/main/resources/db/migration/` (`V1__`, `V2__`, ...). Applied
   migrations are never edited.
2. **Hibernate only validates.** `spring.jpa.hibernate.ddl-auto=validate`. At
   startup the app fails if an entity does not match the table it maps to.
3. **Dev sample data lives in a separate location** (`db/dev/R__dev_seed.sql`),
   added to Flyway's locations only by the `dev` profile
   (`application-dev.properties`). Production never sees it.
4. **Seed files are repeatable (`R__`) and idempotent** (`ON CONFLICT DO NOTHING`),
   so re-running them is safe.
5. **Open-in-view is disabled** (`spring.jpa.open-in-view=false`). Data is
   loaded inside service transactions, so lazy loading cannot happen silently in
   the web layer.

## Consequences

- Easier: schema history is reviewable in git. A teammate or CI gets the same
  database as production.
- Easier: a mismatch between entity and table shows up at startup, not in a
  production query.
- Harder: every schema change costs a migration file, and we must not "just
  edit V1". Developers will sometimes need to write a second migration to fix
  a first one.
- Harder: `validate` will not create the schema for you. A fresh database needs
  Flyway to run first, which happens automatically at startup.
- Trade-off: repeatable seed files re-run when their content changes. Keep
  seed data out of versioned migrations so it never blocks a real migration.
