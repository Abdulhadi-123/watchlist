# M2: Database design, modeling, and migrations

## Goal

Design the relational schema for the whole product, put it under version
control as migrations, connect the Spring Boot app to it through JPA, and
expose one read-only endpoint (`GET /api/v1/titles`) that the Flutter app
displays. The milestone is "done" when the Flutter app lists titles that come
from the database through the backend.

## Concepts introduced

### 1. Relational modeling and normalization

A normalized schema stores each fact once. Here the hierarchy is:

```
users ─┬─< user_titles >─┬─ titles ──< seasons ──< episodes
       │                  │
       └─< episode_watches >──────────────────────────┘
```

(`─<` means one-to-many; `user_titles` and `episode_watches` are join tables
for many-to-many relationships.)

Key ideas:

- **Season number lives on `seasons`, not on `episodes`.** An episode number
  only makes sense within its season. Storing a "show id" on every episode
  would duplicate data and invite inconsistency.
- **Natural keys are protected by UNIQUE constraints**:
  `(title_id, season_number)`, `(season_id, episode_number)`, and
  `external_id` (the TMDB id).
- **Join tables use a composite primary key** `(user_id, title_id)`. This
  guarantees one library entry per user per title without any application code.

Full reasoning is in ADR-0004.

### 2. Keys: surrogate vs natural

Each table has a surrogate `id BIGINT GENERATED ALWAYS AS IDENTITY`. We do not
use the TMDB id as the primary key, because:

- Titles added by hand have no TMDB id (M6 introduces TMDB; manual titles
  still need an id).
- A TMDB id could change meaning or be reused by the provider.

The TMDB id is kept in `external_id` with a UNIQUE constraint. That gives us
fast lookups during import without making the external system the owner of
our primary keys.

### 3. Constraints as the last line of defence

`V2__create_catalog.sql` includes:

- `CHECK (kind IN ('SHOW','MOVIE'))`: a typo cannot create a third kind.
- `CHECK (episode_number >= 1)`, `CHECK (runtime_minutes > 0)`.
- `ON DELETE CASCADE` on child foreign keys, so deleting a show removes its
  seasons and episodes in one statement.

Java validation (added in M4) gives friendly error messages. The database
constraints still apply when another tool, a script, or a future bug writes
directly. `SchemaConstraintsTest` checks that the database rejects bad rows.

### 4. Schema migrations with Flyway

A migration is a numbered SQL file. Flyway runs each one once, in order, and
records it in `flyway_schema_history` with a checksum. If someone edits an
applied migration, Flyway refuses to start, which is the point.

```
V1__create_users.sql       users
V2__create_catalog.sql     titles, seasons, episodes, index on episodes.air_date
V3__create_tracking.sql    user_titles, episode_watches (+ index on episode_watches.episode_id)
V4__overview_to_text.sql   titles.overview: VARCHAR(2000) -> TEXT, ahead of TMDB import (M6)
R__dev_seed.sql            sample data, dev profile only (repeatable)
```

Rule for the future: never edit `V1`–`V4`. Add `V5__...` instead.

### 5. ORM mapping and schema validation

`domain/Title.java` is a JPA entity mapped to `titles`. Settings:

- `spring.jpa.hibernate.ddl-auto=validate`: Hibernate compares entities to the
  real tables at startup and fails on mismatch. Flyway creates the schema,
  Hibernate checks it.
- `@Enumerated(EnumType.STRING)` stores `SHOW`/`MOVIE` as text. The default
  (`ORDINAL`) stores 0/1, which breaks silently if the enum order changes.

Mapping rule: entities are internal. `dto/TitleResponse` is the public shape,
so columns such as `external_id` and `created_at` stay out of the API.

### 6. Layering in practice

The request path for `GET /api/v1/titles`:

```
TitleController  (HTTP in/out)
  -> TitleService  (@Transactional(readOnly = true), maps entity -> DTO)
    -> TitleRepository  (Spring Data JpaRepository, query derived from method name)
      -> titles table
```

`readOnly = true` tells JPA not to track changes for this transaction, which is
cheaper, and documents intent.

`spring.jpa.open-in-view=false` means the entity is fully loaded inside the
service. If the controller later touched a lazy relation, it would throw an
error instead of quietly issuing a query per row.

### 7. Environment profiles

`application-dev.properties` adds the seed location, and only runs with
`SPRING_PROFILES_ACTIVE=dev`. Production gets the same migrations without
sample data. ADR-0005 explains why seed data is kept out of versioned
migrations.

### 8. Frontend: domain model vs wire format

On the Flutter side, `lib/domain/title/media_title.dart` is a plain Dart class,
and `lib/data/title/http_title_repository.dart` converts JSON into it. The
conversion uses `"SHOW"` -> `TitleKind.show` and `"2008-01-20"` -> `DateTime`.
If the API renames a field, only the data layer changes.

We named the domain class `MediaTitle` instead of `Title` because
`material_ui` already exports a widget called `Title`. The analyzer caught the
clash (`ambiguous_import`). Aliasing the import would also work; renaming is
clearer.

## How it is applied in this codebase

| Concept | Where |
|---|---|
| Migrations | `backend/src/main/resources/db/migration/V1__…V3__` |
| Dev seed (repeatable) | `backend/src/main/resources/db/dev/R__dev_seed.sql` |
| Profile wiring | `backend/src/main/resources/application-dev.properties` |
| Schema validation and settings | `backend/src/main/resources/application.properties` |
| JPA entity | `backend/src/main/java/com/tvtime/backend/domain/Title.java` |
| Enum must match CHECK | `backend/src/main/java/com/tvtime/backend/domain/TitleKind.java` |
| Repository | `backend/src/main/java/com/tvtime/backend/repository/TitleRepository.java` |
| Service (readOnly tx) | `backend/src/main/java/com/tvtime/backend/service/TitleService.java` |
| Endpoint | `backend/src/main/java/com/tvtime/backend/controller/TitleController.java` |
| API DTO | `backend/src/main/java/com/tvtime/backend/dto/TitleResponse.java` |
| Endpoint test (real Postgres, seeded data) | `backend/src/test/java/com/tvtime/backend/TitleApiTest.java` |
| Constraint tests (DB rejects bad data) | `backend/src/test/java/com/tvtime/backend/SchemaConstraintsTest.java` |
| Local Postgres | `docker-compose.yml` |
| Flutter domain model | `mobile/lib/domain/title/media_title.dart` |
| Flutter repository (JSON mapping) | `mobile/lib/data/title/http_title_repository.dart` |
| Flutter screen | `mobile/lib/presentation/title/titles_page.dart` |
| Flutter tests | `mobile/test/data/title/…`, `mobile/test/presentation/title/…` |

## Verification performed

- `./mvnw test`: 5 tests pass. This covers the context load, the endpoint with seeded
  data, and three constraint checks. Tests run Flyway against a real
  PostgreSQL 16 container.
- Live: `docker compose up -d db`, then the backend with `SPRING_PROFILES_ACTIVE=dev` on port 8081.
  `GET /api/v1/titles` returned the seeded titles in alphabetical order, and
  `flyway_schema_history` shows versions 1 to 3.
- `flutter analyze`: no issues. `flutter test`: 9 tests pass.
- Live: the Flutter `HttpTitleRepository` returned the same three titles
  from the running backend.

## Common pitfalls

- **Editing an applied migration.** Flyway fails the next startup with a
  checksum mismatch. Add a new version instead.
- **Using `ddl-auto=update` to "fix" a schema.** It hides drift and cannot
  express CHECK constraints or indexes properly. Write a migration.
- **Ordinal enums.** `@Enumerated` without `STRING` stores positions.
- **Forgetting that `open-in-view` is off.** Lazy relations accessed from a
  controller throw `LazyInitializationException`. Fix it by fetching in the
  service, not by turning open-in-view back on.
- **Using `TEXT`/`varchar` mismatches with `validate`.** `overview` was changed to
  `TEXT` in V4, and the entity uses `columnDefinition = "TEXT"` so `validate` agrees.
- **Assuming a unique constraint means no race conditions.** It guarantees
  correctness, but two concurrent inserts still produce one error. The service
  must handle `DataIntegrityViolationException` (M5).
- **Port conflicts.** On this machine, port 8080 is used by the local GitLab container,
  which must stay running. The backend runs on 8081 by default.

## Further reading

- Flyway docs: "Migrations" and "Repeatable migrations".
- "Use The Index, Luke" (online guide to SQL indexing), for the index on `episodes.air_date`.
- Martin Fowler, "Patterns of Enterprise Application Architecture": Data Mapper
  and Repository.
