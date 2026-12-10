# ADR-0008: Develop natively on Windows instead of WSL

- Status: Accepted
- Date: 2026-12-11
- Amends: ADR-0007 (Linux desktop session storage) is now only relevant when running under WSL

## Context

Milestones 1-3 were built inside WSL (Ubuntu) with a JDK, Maven, and Flutter unpacked in `~/tools`, and
the app was run as a Linux desktop app. The developer now wants to work from Windows directly (editor,
Git Bash, Android Studio already installed there).

Running the Linux app from WSL had two costs: no keyring, so sessions could not persist (ADR-0007),
and a second toolchain to keep in sync with the Windows one.

## Decision

- Develop and run everything natively on Windows from Git Bash.
- Java 21 comes from Android Studio's bundled JBR. Maven runs through the wrapper (`./mvnw`).
- Postgres and Testcontainers run on Docker Desktop (WSL 2 backend).
- The Flutter app gains a `windows/` target. It is the default desktop target for manual testing.
- On Windows, `flutter_secure_storage` stores the session in the Windows Credential Manager, so the
  `SecureSessionStore` from ADR-0006 is used and sessions survive restarts. The in-memory store from
  ADR-0007 stays for Linux only.

## Consequences

- One toolchain instead of two. Persistent login works on desktop.
- Building `flutter_secure_storage_windows` needs the ATL component of Visual Studio Build Tools
  (`atlstr.h`). Without it the Windows build fails at compile time.
- The repo lives in a OneDrive folder. OneDrive can lock files in `mobile/build/`, which makes
  `flutter test` fail to delete a directory. Deleting `mobile/build` fixes it. Moving the repo out of
  OneDrive would remove the problem entirely.
- The `java` on PATH is 27, so `JAVA_HOME` must point at a Java 21 install. `scripts/dev-backend.sh`
  does this automatically.
