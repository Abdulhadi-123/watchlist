# ADR-0009: Read-only catalog API until TMDB import

- Status: Accepted
- Date: 2026-12-11

## Context

M4 was planned as "catalog CRUD": endpoints to create, edit and delete titles, seasons and episodes.
Somebody has to be allowed to call those endpoints, which means adding an ADMIN role (a V6 migration, a
role claim in the JWT, `@PreAuthorize` checks) and an admin form in the Flutter app.

M6 brings TMDB integration. From then on the catalog is filled by importing TMDB data, keyed by
`titles.external_id`. Records typed in by hand before that would have no TMDB id, would drift from
TMDB's data, and would need a merge strategy.

Options considered:

- **A. Admin-only CRUD now.** Teaches roles and write validation early, but builds a manual editing
  path that M6 largely replaces.
- **B. Read-only API now, writes arrive with TMDB import in M6.** The catalog stays the dev seed
  until M6.

## Decision

Option B (chosen by the project owner). M4 ships only read endpoints, all requiring a signed-in user:

- `GET /api/v1/titles`: the list (already existed).
- `GET /api/v1/titles/{id}`: title detail with season summaries and episode counts. Movies return an
  empty `seasons` list.
- `GET /api/v1/titles/{id}/seasons/{seasonNumber}/episodes`: one season's episodes, ordered.

Seasons are addressed by their number within the title, not by database id, because that is how
people and TMDB refer to them.

No ADMIN role is added. The dev seed (`R__dev_seed.sql`) was expanded so the screens have data.

## Consequences

- No duplicate catalog-writing path to delete or reconcile in M6.
- Roles and write-side validation (`@Valid` request bodies, 403 handling) are taught later instead
  (validation on path variables is covered in M4).
- Until M6, adding a title means editing the dev seed or SQL by hand.
- If M6 still needs manual corrections, an ADMIN role can be added then, superseding this ADR.
