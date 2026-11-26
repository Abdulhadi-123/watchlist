# ADR-0007: Linux desktop keeps the session in memory

- Status: Accepted
- Date: 2026-11-27
- Amends: ADR-0006, decision 8 (client storage), for Linux desktop only

## Context

ADR-0006 stores the refresh token with `flutter_secure_storage`. On Android and iOS this uses the
Keystore and Keychain, which are always available.

On Linux, `flutter_secure_storage` uses libsecret, which needs a running Secret Service (for example
GNOME Keyring) to talk to. On this WSL development machine none is running. The first read threw
`LibsecretError` from native code, and the process aborted with no way to catch it from Dart. The app
crashed on startup even though the build succeeded and the Dart tests passed (the tests mock the
store).

Options considered:

1. **Install and run a keyring in WSL** (`gnome-keyring`, `dbus-x11`, and an unlocked keyring session).
   Persistent logins, but fragile setup that breaks whenever the session restarts.
2. **Store the refresh token in a plain file** with restrictive permissions. Simple, but weaker than a
   keyring and not a pattern to ship.
3. **Keep the session in memory on Linux** and ask the user to sign in after each launch.

## Decision

On Linux desktop, use `MemorySessionStore`, which keeps the refresh token in memory only. Android and
iOS keep `SecureSessionStore`. The choice is made in one place, `sessionStoreProvider` in
`core/providers.dart`, using `defaultTargetPlatform`.

## Consequences

- Easier: the Linux app starts without any keyring service, and nothing sensitive is written to disk.
- Easier: the app's behavior on Linux is predictable in CI and on developer machines.
- Harder: the user signs in again after every restart on Linux. This is a development-only target, and
  the sign-in flow is short.
- Trade-off: Linux desktop is not a shipping target yet. If it becomes one, revisit this decision and
  either require a keyring or add a platform-appropriate encrypted store.
- Note: the native crash is not reachable from tests, so the Linux startup path was checked by launching
  the built app against the live backend, which is recorded in the M3 doc.
