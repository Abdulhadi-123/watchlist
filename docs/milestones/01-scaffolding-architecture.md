# M1: Project scaffolding and architecture

## Goal

Create the skeleton of both sides (Spring Boot backend and Flutter client),
connect them end to end through one call, and put the layering rules in
place before any real feature exists. The milestone is "done" when the
Flutter app shows the backend's health status, read from a live server.

## Concepts introduced

### 1. Monorepo layout

One repository holds `backend/` (Maven), `mobile/` (Flutter), and `docs/`.
Benefits: one place to read the history of a feature that touches both
sides, one `CLAUDE.md` for both, and API changes can land in one commit.
Cost: tooling is split (Maven vs Flutter), so each side needs its own
commands and CI jobs. ADR-0003 records this choice.

### 2. Layered architecture (backend)

Spring Boot's conventional layers, with a one-way dependency rule:

```
HTTP request
  -> controller/   parse input, call a service, map to a DTO (no business rules)
  -> service/      business logic and transactions
  -> repository/   data access (Spring Data interfaces)
  -> domain/       JPA entities
```

Why: each layer can change without rippling into the others. Business rules
live in one place, so they can be tested without starting a web server.
Controllers never reach past the service into a repository.

Milestone 1 only ships the scaffolding. The health endpoint is provided by
Spring Boot Actuator, so we have not written any controller yet.

### 3. Layered architecture (Flutter) and the Repository pattern

The Flutter app is split into three layers, and the arrow of dependency
points inward:

```
presentation/   widgets + Riverpod providers that read state   (depends on domain)
domain/         abstract interfaces + models, pure Dart        (depends on nothing)
data/           HTTP implementations of the domain interfaces  (depends on domain)
core/           composition root: wires data into domain via providers
```

The key file pair is `lib/domain/health/health_repository.dart` (the
abstract `HealthRepository`) and `lib/data/health/http_health_repository.dart`
(the implementation). The UI only knows about the interface.

Why this is an improvement over a beginner approach: a beginner widget calls
`http.get(...)` inside `initState`. That makes the widget impossible to test
without a network and mixes presentation with transport details. With the
Repository pattern, a test swaps in a fake, and changing the backend URL,
protocol, or caching strategy touches only `data/`.

### 4. Dependency injection with Riverpod

Dependencies are declared as providers in `lib/core/providers.dart`:

- `httpClientProvider` owns the `http.Client` and closes it via `ref.onDispose`.
- `healthRepositoryProvider` builds the repository from the client.
- `backendHealthProvider` is a `FutureProvider` that the UI watches.

The widget (`lib/presentation/health/health_page.dart`) calls
`ref.watch(backendHealthProvider)` and renders `AsyncValue` states
(`loading`, `data`, `error`). It never constructs a client itself.

Tests use `ProviderScope(overrides: [healthRepositoryProvider.overrideWithValue(fake)])`.
This is the main reason ADR-0002 chose Riverpod: the override is type-checked
and needs no mocking framework on the production code path.

### 5. Environment configuration (twelve-factor style)

Configuration comes from the environment, not from code edits.

- Backend: `application.properties` uses placeholders such as
  `${DB_URL:jdbc:postgresql://localhost:5432/tvtime}`. The part after the colon
  is the local default. In production, the environment variable wins.
- Flutter: `AppConfig.apiBaseUrl` reads `String.fromEnvironment('API_BASE_URL')`
  at compile time. Override with
  `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8081` on the Android emulator.

Why: the same build artifact can run in dev, staging, and production, and
secrets never get committed.

### 6. Health checks

`/actuator/health` returns `{"status":"UP"}` when the app and its database
connection are healthy. It returns HTTP 503 with `"status":"DOWN"` when a
component fails. The Flutter repository accepts both codes and parses the body,
because a 503 still carries useful information for the UI.

## How it is applied in this codebase

| Concept | Where |
|---|---|
| Monorepo | `backend/`, `mobile/`, `docs/`, `CLAUDE.md` at the root |
| Env config (backend) | `backend/src/main/resources/application.properties` |
| Env config (Flutter) | `mobile/lib/core/config/app_config.dart` |
| Domain interface | `mobile/lib/domain/health/health_repository.dart` |
| HTTP implementation | `mobile/lib/data/health/http_health_repository.dart` |
| Composition root | `mobile/lib/core/providers.dart` |
| UI | `mobile/lib/presentation/health/health_page.dart` |
| Unit test (data layer, fake HTTP client) | `mobile/test/data/health/http_health_repository_test.dart` |
| Widget test (provider override) | `mobile/test/presentation/health/health_page_test.dart` |
| Backend smoke test (Testcontainers) | `backend/src/test/java/com/tvtime/backend/BackendApplicationTests.java` |

## Verification performed

- `flutter analyze`: no issues.
- `flutter test`: 5 tests pass (3 repository, 2 widget).
- `./mvnw test`: context loads against a real PostgreSQL container.
- Live check: backend on port 8081 returned `UP`, and the same
  `HttpHealthRepository` code returned `UP` against it.

## Common pitfalls

- **Port conflicts.** Port 8080 was already in use on the dev machine by an
  unrelated nginx/GitLab service. A stray server answered `302` and an HTML
  body, which looks like a backend bug. Check `ss -ltnp` before debugging.
  Set `PORT=` to choose a different port.
- **Trusting a 200 from the wrong process.** Always check the response body,
  not only that some HTTP server answered.
- **Hard-coding `localhost` on Android.** The emulator's `localhost` is the
  emulator itself. Use `10.0.2.2` for the host machine.
- **Putting business logic in widgets or controllers.** It works until the
  second feature needs the same rule, then it gets copied and drifts.
- **Overriding providers in production code.** Overrides belong in tests.
  Production wiring belongs only in `core/providers.dart`.
- **Mistaking a deprecation for a removal.** `flutter/material.dart` is
  deprecated in favor of `material_ui` in this Flutter version. Check the SDK
  docs before deleting a dependency that looks unfamiliar.

## Further reading

- Repository pattern (Martin Fowler, *PoEAA*).
- The Twelve-Factor App, section III: Config.
- Riverpod docs: "Testing" and "Overrides".
