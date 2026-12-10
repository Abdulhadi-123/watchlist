# M3: Authentication and authorization

## Goal

Users register and sign in. The API identifies the caller on every request and gives each user access
only to their own data. The Flutter app shows a sign-in screen, keeps the session across restarts,
and renews expired access tokens without interrupting the user.

The milestone is done when the Linux desktop app can register, sign in, list titles, and sign out,
with the titles endpoint refusing anonymous calls.

## Concepts introduced

### 1. Authentication vs authorization

- **Authentication** answers "who are you?" Here, the password proves identity and the server issues
  tokens.
- **Authorization** answers "what may you do?" Here, every protected endpoint requires a valid token,
  and later milestones will check ownership of each row.

Keeping these apart in the code matters. `AuthService` authenticates, and the security filter chain
decides which URLs need authentication (see `SecurityConfig`).

### 2. Password storage: hashing, not encryption

A password must never be stored or recoverable. We store a **BCrypt hash**:

- A hash is one-way. You cannot compute the password from it.
- BCrypt adds a random salt, so two users with the same password get different hashes.
- BCrypt is deliberately slow. That slows down offline guessing if the database leaks.

`BCryptPasswordEncoder` in `SecurityConfig` handles this. `AuthService.login` calls
`passwordEncoder.matches`, never a string comparison.

Pitfall: BCrypt only reads the first 72 bytes. A longer password would look valid while part of it is
ignored, so `RegisterRequest` caps passwords at 72.

### 3. Stateless JWT access tokens

A JSON Web Token has three parts: a header, a claims set, and a signature. The server signs it with a
secret (HS256). On each request, the server verifies the signature and reads `sub` (the user id) and
`exp` (expiry). No database lookup is needed, which is why the access token is **stateless**.

- `TokenService.createAccessToken` builds the token with Spring's `JwtEncoder`.
- `spring-boot-starter-oauth2-resource-server` verifies it on every request. The `JwtDecoder` bean is
  in `SecurityConfig`.

Pitfall: a JWT is signed, not encrypted. Anyone can read its claims. Never put secrets in it.

Pitfall: a JWT cannot be revoked before it expires. That is why the lifetime is short (15 minutes).

### 4. Access vs refresh tokens

| | Access token | Refresh token |
|---|---|---|
| Format | Signed JWT | Random opaque string |
| Lifetime | 15 minutes | 7 days |
| Sent on | Every API call | Only to `/auth/refresh` |
| Stored on server | No | Yes, as a SHA-256 hash |
| Can be revoked | No (expires quickly) | Yes |

The short access token limits the damage of a leak. The long refresh token avoids asking the user to
sign in every 15 minutes. It can be revoked, so logout and theft response are possible.

### 5. Refresh token rotation and reuse detection

Each refresh returns a **new** refresh token and marks the old one revoked (`AuthService.refresh`).
Tokens from one login share a `family_id`.

If a revoked token shows up again, someone has probably copied it. The service revokes every token in
that family, so the attacker's copy and the user's current copy both stop working. The user has to
sign in again, which is the safe outcome.

Two details in the code are easy to get wrong:

- The reuse path **throws** an exception to reject the request. Spring rolls back a transaction on an
  exception by default, which would undo the family revocation. `@Transactional(noRollbackFor =
  InvalidRefreshTokenException.class)` keeps it. The test
  `reusingARotatedRefreshTokenRevokesTheWholeFamily` fails without that setting.
- Only the **hash** of the refresh token is stored. A database dump does not contain usable tokens.
  SHA-256 is fine here because the input is 256 random bits, not a human password.

### 6. Security filter chain

Spring Security runs a chain of filters before any controller. `SecurityConfig` configures it:

```
/api/v1/auth/**, /actuator/health   -> permitAll
everything else                     -> must have a valid bearer token, else 401
```

We also turn off session cookies (`STATELESS`) and CSRF. CSRF protects cookie-based sessions, and this
API has none. ADR-0006 records that decision.

### 7. Error responses

`GlobalExceptionHandler` converts domain exceptions to HTTP status codes using `ProblemDetail`
(RFC 9457), a standard error shape. Services throw `InvalidCredentialsException` and do not know about
HTTP. Wrong password and unknown email return the same message, so the endpoint does not reveal which
emails are registered.

### 8. Flutter: secure storage

The refresh token is the long-lived secret, so on mobile it goes in the platform secure store:
Keychain on iOS and macOS, Keystore on Android. `SecureSessionStore` wraps `flutter_secure_storage`.
The access token stays in memory and is lost on restart, which is intended.

Pitfall: on Linux, libsecret needs a running Secret Service (for example GNOME Keyring). Without one,
the app aborted at startup with `LibsecretError`. That is a native crash, so Dart code cannot catch it,
and the Dart tests did not catch it either because they mock the store. Linux desktop therefore uses
`MemorySessionStore` (ADR-0007): the user signs in again after each launch.

The store is selected in one place, `sessionStoreProvider` in `core/providers.dart`, so tests and
platforms can swap implementations without touching the rest of the app.

### 9. Flutter: an authorized HTTP client (decorator pattern)

Individual repositories should not handle tokens. `AuthorizedHttpClient` extends `http.BaseClient` and
wraps the plain client, which is the decorator pattern:

1. Add `Authorization: Bearer <access token>` to the request.
2. If the response is 401, ask the session controller to refresh, then retry the request once.
3. If the refresh fails, throw `AuthException`, which sends the user back to sign-in.

The repositories (`HttpTitleRepository`) use the decorated client and never see tokens. Only
`http.Request` can be replayed, which is fine for the GET-only API.

### 10. Flutter: single-flight refresh

Three parallel requests can all get 401 at once. With rotation, the first refresh succeeds and the
other two present the now-revoked token. That looks like reuse and would revoke the user's session.

`SessionController.refreshAccessToken` stores the in-flight `Future` and returns it to every caller
until it completes. This is the single-flight pattern. The test
`concurrent refreshes share one request, so rotation does not look like reuse` checks it.

### 11. Flutter: state-driven navigation

`SessionController` is a Riverpod `Notifier` holding one of three states: `unknown`, `signedOut`, or
`signedIn`. `AuthGate` watches it and picks the screen. Widgets never check the login state
themselves, so sign-out from anywhere in the app reliably returns to the sign-in screen.

On startup the controller reads the stored refresh token and tries to renew it. Network errors keep
the stored token, so being offline does not sign the user out.

## How it is applied in this codebase

| Concept | Where |
|---|---|
| Filter chain, BCrypt, JWT codec | `backend/.../config/SecurityConfig.java` |
| Token settings (TTL, secret) | `backend/.../config/JwtProperties.java`, `application.properties` |
| Access token and refresh token creation | `backend/.../service/TokenService.java` |
| Register, login, rotation, reuse detection | `backend/.../service/AuthService.java` |
| Refresh token storage (hash only) | `backend/.../domain/RefreshToken.java`, `db/migration/V5__create_refresh_tokens.sql` |
| Auth endpoints | `backend/.../controller/AuthController.java` |
| Domain errors to HTTP | `backend/.../exception/GlobalExceptionHandler.java` |
| Backend tests (flow, reuse, 401, 409) | `backend/src/test/.../AuthApiTest.java`, `TitleApiTest.java` |
| Flutter auth interfaces | `mobile/lib/domain/auth/` |
| Flutter HTTP auth calls | `mobile/lib/data/auth/http_auth_repository.dart` |
| Secure refresh-token storage (mobile) | `mobile/lib/data/auth/secure_session_store.dart` |
| In-memory refresh-token storage (Linux desktop) | `mobile/lib/data/auth/memory_session_store.dart` |
| Bearer header and 401 retry | `mobile/lib/data/auth/authorized_http_client.dart` |
| Session state and single-flight refresh | `mobile/lib/core/auth/session_controller.dart` |
| Sign-in and register screen | `mobile/lib/presentation/auth/auth_page.dart` |
| Screen selection from session state | `mobile/lib/presentation/auth/auth_gate.dart` |
| Flutter tests | `mobile/test/data/auth/`, `mobile/test/core/session_controller_test.dart`, `mobile/test/presentation/auth/` |

## Verification performed

- Backend `./mvnw test`: 11 tests pass. These cover register/login/refresh/logout, rotation, family
  revocation on reuse, duplicate email (409), wrong password (401), case-insensitive email, and 401 on
  `/api/v1/titles` without a token.
- Live curl run against the dev backend:
  - titles without a token: 401
  - register: 201
  - titles with a token: 200
  - refresh (rotation): 200
  - reuse of the old refresh token: 401
  - new refresh token after reuse: 401 (family revoked)
  - wrong password: 401
  - duplicate register: 409
  - database holds 64-character hashes only
- Flutter `flutter analyze`: no issues. `flutter test`: 22 tests pass, covering the bearer header,
  401 retry, failed refresh, single-flight refresh, startup restore, rejected stored token, and form
  errors.
- Linux desktop build (`flutter build linux --debug`) succeeds after installing `libsecret-1-dev`.
- The built app ran for 25 seconds against the live backend without crashing. The first version
  aborted with `LibsecretError` until the Linux store change above.
- Manual check on the Windows desktop app (2026-12-11, see ADR-0008): register, title list, sign-out and
  sign-in all work, and the session survives an app restart (Windows Credential Manager).

## Common pitfalls

- **Forgetting `noRollbackFor`** on the reuse path. The revocation silently disappears.
- **Concurrent refreshes with rotation.** Without single-flight, the user gets logged out at random.
- **Storing the refresh token in plain prefs.** On a rooted or backed-up device, it can be read.
- **Trusting mocked storage tests.** A native plugin can crash in a way mocks never reproduce. Launch the
  real build on each target before calling a platform change done.
- **Treating a JWT as encrypted.** Its claims are visible to anyone holding it.
- **Revealing whether an email exists.** Use one error message for both cases.
- **Using `ddl-auto` to create `refresh_tokens`.** It came from a migration (V5), as ADR-0005 requires.

## Known gaps (for later milestones)

- No rate limiting on `/login` (M11).
- Timing of unknown-email and wrong-password responses differs slightly (see ADR-0006).
- No password reset or email verification.
- Ownership checks on library data arrive with the watch-tracking milestone (M5).

## Further reading

- RFC 7519 (JWT) and RFC 6749 section 1.5 (refresh tokens).
- OWASP Password Storage Cheat Sheet and JWT Cheat Sheet.
- Spring Security reference: OAuth2 Resource Server (JWT).
