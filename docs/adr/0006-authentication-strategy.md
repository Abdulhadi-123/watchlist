# ADR-0006: Authentication with short-lived JWT access tokens and rotated refresh tokens

- Status: Accepted
- Date: 2026-11-27

## Context

The API must know which user is calling so that each user sees only their own library and watch
history. The Flutter app runs on phones and desktops, so the session has to survive app restarts,
and a stolen token must not give long-term access.

Options considered:

- **Server-side sessions with cookies.** Simple to revoke, but cookies fit browsers poorly on mobile
  and require CSRF protection. Every request also needs a session-store lookup.
- **One long-lived JWT.** Stateless and simple, but it cannot be revoked before it expires. A stolen
  token works until then.
- **Short-lived JWT access token + long-lived refresh token.** The access token is stateless and
  verified without a database lookup. The refresh token is stored server-side, so it can be revoked
  and rotated.

## Decision

1. **Access token:** a JWT (HS256, signed with `JWT_SECRET`) with `sub` = user id and `email`.
   Lifetime **15 minutes**. Sent as `Authorization: Bearer ...`. Not stored by the server.
2. **Refresh token:** 256 bits of randomness, Base64URL encoded, lifetime **7 days** (changed from 30 days by the developer, 2026-11-27). The server
   stores only its **SHA-256 hash** in `refresh_tokens`. A leaked database cannot be used to log in.
   SHA-256 is enough here, unlike for passwords, because the input is random and has no low entropy to
   guess.
3. **Rotation:** every refresh returns a new refresh token and revokes the old one. Tokens from one
   login share a `family_id`.
4. **Reuse detection:** presenting an already-revoked refresh token revokes the entire family. A
   reused token means it was probably copied, so both the attacker's and the user's tokens are
   invalidated and the user must sign in again.
5. **Passwords:** BCrypt via Spring Security's `PasswordEncoder`. Passwords are limited to 72 bytes,
   which is BCrypt's input limit, so longer passwords are rejected rather than silently truncated.
6. **Errors:** wrong password and unknown email return the same 401 message, so the endpoint does not
   reveal which emails are registered.
7. **Stateless API:** CSRF is disabled and sessions are `STATELESS`. There is no cookie, so there is
   nothing for CSRF to forge.
8. **Client storage:** the refresh token is kept in the platform secure store (`flutter_secure_storage`:
   Keychain or Keystore on mobile). The access token is kept only in memory. Linux desktop keeps the
   refresh token in memory too, see ADR-0007.
9. **Config:** `JWT_SECRET` has no default. The app fails at startup without it. The dev launcher
   (`scripts/dev-backend.sh`) generates a random secret per run if none is set.

## Consequences

- Easier: every protected request is verified locally, with no database call.
- Easier: a stolen refresh token is detected the next time either copy is used, and the family is
  revoked.
- Harder: revoking one access token before its 15-minute expiry is not possible. The window is short,
  and we accept it. A deny-list would reintroduce state.
- Harder: rotation makes concurrent refreshes dangerous. The Flutter client therefore shares one
  in-flight refresh (see `SessionController.refreshAccessToken`), or two parallel refreshes would look
  like reuse and log the user out.
- Harder: `noRollbackFor` is required on `AuthService.refresh`. Without it, the family revocation is
  rolled back together with the rejected request.
- Trade-off: no timing-equalization for unknown emails. A real attacker could tell apart "email
  unknown" from "wrong password" by response time. Accepted for now; it can be fixed with a dummy
  BCrypt check later.
- Trade-off: no rate limiting on `/login` yet. This belongs with the deployment work in M11.
- Trade-off: HS256 means the same secret signs and verifies. Fine for a single backend. If other
  services need to verify tokens, switch to RS256 with a published public key.
