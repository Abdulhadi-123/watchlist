# CLAUDE.md

> **Note for the developer (read first, delete nothing here):**
> This file is the persistent memory for coding agents working in this repo.
> Agents do not remember previous sessions. Each new session starts from
> zero, so anything an agent needs to act correctly (how to run the project,
> conventions, past decisions) must be written down here or in `/docs`.
>
> Why keep it updated: as the project grows, a stale CLAUDE.md is worse than
> none, because the agent will confidently follow outdated commands or
> conventions. Update it whenever you change a command, add a folder
> convention, or make a decision that future work must respect. The same file
> doubles as onboarding notes for any human collaborator.

## Project overview

"TV Time" clone: a personal tracker for TV shows and movies. Users search
titles, add them to their library, mark episodes as watched, see what is next,
and (later) follow friends. This is a dual-purpose project: a working app AND
a learning vehicle for a Flutter developer learning Spring Boot. Explain the
*why* behind decisions, not just the *what*.

## Tech stack (see ADR-0001)

- Backend: Spring Boot 4.2 (Java 21, Maven), Spring Web, Spring Data JPA, Flyway, Spring Security (from M3)
- Database: PostgreSQL 16, run via Docker Compose
- Frontend: Flutter (Dart), Riverpod for state and DI (ADR-0002), app lives in `mobile/`
- Auth: JWT access tokens (15 min) + rotated refresh tokens stored as hashes (ADR-0006)
- External data: TMDB API (from M6, ADR-0011): RestClient in `tmdb/`, Caffeine cache, daily popular import
- Catalog search (M7, ADR-0012): offset pages capped at 50, pg_trgm typo-tolerant search, genres via `genres`/`title_genres`
- UI (M8, ADR-0013): dark-only theme in `mobile/lib/presentation/theme/` (tokens in `app_tokens.dart`, `buildAppTheme()`, `TvColors` ThemeExtension via `context.tvColors`); shared widgets (`PosterCard`, `StatusBadge`, `MessageView`...) in `presentation/common/`. No color literals or magic paddings in screens. Title details return `backdropUrl` (TMDB w1280), filled on import.
- Containers: Docker (from M12)

## Folder structure

```
imdb_app/
  CLAUDE.md                 # this file
  docs/
    adr/                    # Architecture Decision Records (NNNN-title.md)
    milestones/             # Teaching docs, one per milestone (XX-name.md)
  backend/                  # Spring Boot app (Maven)
    src/main/java/.../
      controller/           # HTTP layer only: parse request, call service, map to DTO
      service/              # business logic, transactions
      repository/           # Spring Data interfaces
      domain/ (or model/)   # JPA entities
      dto/                  # request/response records (never expose entities)
      config/               # Spring configuration classes
      exception/            # domain exceptions + @RestControllerAdvice handler
      tmdb/                 # TMDB HTTP client + TMDB JSON records (the only code that knows TMDB)
    src/main/resources/
      db/migration/         # Flyway SQL migrations: V1__init.sql, V2__...
  mobile/                   # Flutter app
    lib/
      data/                 # API clients, DTOs, repositories (implementations)
      domain/               # models, repository interfaces, use cases (pure Dart)
      presentation/         # screens, widgets, state holders (Riverpod, ADR-0002)
      core/                 # config, theme, networking, DI wiring
    test/                   # mirrors lib/ structure
  docker-compose.yml        # local Postgres (added in M2)
```

Layering rule (backend): Controller -> Service -> Repository. Controllers never
touch repositories. Services never return entities to controllers when a DTO
is needed.

## Coding standards

- Java: records for DTOs, constructor injection (no field `@Autowired`),
  `Optional` only as return type, no `null` returns from services (throw
  domain exception), validation with `jakarta.validation` annotations on DTOs.
- Dart: null safety on, prefer `final`, `const` constructors where possible,
  feature-first folders inside the layers above.
- Naming: REST resources are plural nouns (`/api/v1/shows`, `/api/v1/shows/{id}/episodes`).
- SQL: snake_case table/column names; every schema change is a Flyway migration.
  Never edit an applied migration; add a new one.
- Comments: only where the *why* is non-obvious. Keep code compact.
- Secrets: never commit secrets. Use environment variables (`.env` is gitignored).
- `JWT_SECRET` (32+ chars) is required by the backend. `scripts/dev-backend.sh` generates one per run if unset.
- `TMDB_API_TOKEN` (TMDB "API Read Access Token") or `TMDB_API_KEY` (v3 key) is optional: without it search/import answer 503. Put it in the
  gitignored `.env` (template: `.env.example`); `scripts/dev-backend.sh` loads `.env`.
- External APIs: call them outside `@Transactional`; tests use a fake HTTP server (`FakeTmdb`), never the real API.

## Commands

Development moved from WSL to native Windows (ADR-0008). Run commands from Git Bash in the repo root
(`C:\Users\33bbe\OneDrive\Desktop\imdb_app`). Toolchain on this machine:

- Java 21: Android Studio's bundled JBR (`/c/Program Files/Android/Android Studio1/jbr`). The `java` on
  PATH is 27, so always set `JAVA_HOME`. `scripts/dev-backend.sh` picks the JBR automatically.
- Maven: the wrapper (`./mvnw`), no global install.
- Docker Desktop (needed for Postgres and Testcontainers). Start it before the backend or tests.
- Flutter 3.50 at `C:\src\flutter`, with VS Build Tools 2026 (Desktop C++ + ATL) for the Windows target.

```bash
export JAVA_HOME="/c/Program Files/Android/Android Studio1/jbr"
# WSL (legacy): export JAVA_HOME=~/tools/jdk-21.0.13.1+2 and add ~/tools/{apache-maven-3.9.9,flutter}/bin to PATH

# Database (Postgres 16 via docker-compose.yml, port 5432)
docker compose up -d db                       # start; use `docker compose down` to stop

# Backend (Spring Boot 4.2, Maven)
scripts/dev-backend.sh                        # preferred: starts db + backend on 8081 with its own env
cd backend && SPRING_PROFILES_ACTIVE=dev ./mvnw spring-boot:run   # manual alternative; port 8081 (8080 is used by the local GitLab container)
cd backend && ./mvnw test                     # needs Docker running (Testcontainers)
curl localhost:8081/api/v1/titles             # needs a Bearer token; one page: ?q=&kind=&genre=&year=&sort=&page=&size= (M7)
curl localhost:8081/actuator/health           # expect {"status":"UP"}

# Mobile (Flutter 3.50)
cd mobile && flutter pub get
cd mobile && flutter analyze
cd mobile && flutter test                    # if it fails to delete build/native_assets (OneDrive lock): rm -rf build
cd mobile && flutter test --update-goldens test/presentation/goldens   # regenerate golden PNGs after an intended visual change (generate on Windows)
cd mobile && flutter run -d windows           # Windows desktop; API defaults to http://localhost:8081
# Windows build fails with "file INSTALL cannot find build/native_assets/windows": mkdir -p mobile/build/native_assets/windows
cd mobile && flutter run -d linux --dart-define=API_BASE_URL=http://localhost:8081   # WSL only
```

Migrations: `backend/src/main/resources/db/migration/` (V1-V8). Never edit an applied one; add V9+.
Dev sample data: `db/dev/R__dev_seed.sql`, loaded only with the `dev` profile.

Not yet available: Dockerfiles (M12), Android emulator setup (the Windows desktop app is the dev target).

Milestone order after M8 (UI design): M9 notifications, then a generic "Import from other apps" milestone (one import pipeline, one adapter per
source app such as Letterboxd, TV Time, Trakt, IMDb), M10 social, M11 testing, M12 deployment. See `docs/milestones/05-watch-tracking.md`.

## Decisions log

See `docs/adr/`. Read the relevant ADR before changing a settled decision.
Do not silently reverse an Accepted ADR. Write a new ADR that supersedes it.

## Milestone workflow

1. Confirm the milestone plan with the developer before implementation starts.
2. For each milestone: write `docs/milestones/XX-name.md` (concept, how applied
   in this codebase with file refs, pitfalls), implement backend AND frontend,
   verify end-to-end, then summarize and point the developer to the doc.
3. Write an ADR for each significant decision made during the milestone.
4. Update this file when commands, conventions, or structure change.
