# ADR-0010: Watch status changes automatically from episode progress

- Status: Accepted
- Date: 2026-12-11

## Context

M5 lets a user keep titles in a library with a status (`WATCHLIST`, `WATCHING`, `COMPLETED`, `DROPPED`,
already constrained by the V3 schema) and check off watched episodes. The two pieces of data can
contradict each other: a show marked `WATCHLIST` with every episode checked, or `COMPLETED` with half of
them unchecked.

New users mostly start by entering shows they watched years ago, often long ones (13 seasons of 20+
episodes). Checking episodes one at a time is not realistic for that, so whole seasons and whole titles
must be markable in one action.

Options considered:

- **A. Automatic.** Episode progress drives the status; the user can still set any status by hand.
- **B. Manual only.** Status and episodes are independent; the user keeps them consistent.

## Decision

Option A (chosen by the project owner). The rules live in one pure class, `WatchStatusRules`:

- After watching anything (episode, season or whole show): `COMPLETED` if every episode of the title is
  watched, otherwise `WATCHING`. A title not yet in the library is added. A `DROPPED` or `WATCHLIST` show
  becomes `WATCHING` again, because watching an episode is the stronger signal.
- After unwatching: a `COMPLETED` show goes back to `WATCHING`; a `COMPLETED` movie goes back to
  `WATCHLIST`. Any other status is left alone. Unwatching never adds a title to the library.
- A show with no episodes in the catalog is never auto-completed.
- Movies have no episodes. "Watched" on a movie (`PUT /me/library/{id}/watched`) sets `COMPLETED`.
- `PUT /me/library/{id}` sets any status by hand. It does not touch episode checkmarks.
- Removing a title from the library also deletes its episode checkmarks.

Bulk actions are single requests executed as one SQL statement each
(`INSERT ... SELECT ... ON CONFLICT DO NOTHING` / `DELETE ... WHERE season/title`):

- `PUT|DELETE /me/library/{titleId}/seasons/{n}/watched`
- `PUT|DELETE /me/library/{titleId}/watched`

Every tracking response returns the resulting status and progress, so clients never compute the rules
themselves.

## Consequences

- Status and progress cannot drift apart through normal use, and clients stay simple.
- A user who checks the last episode of a show they consider unfinished gets `COMPLETED`; they can change
  it by hand. A manual `COMPLETED` on a half-watched show is allowed and stays until the next watch action.
- The rules are one small pure class, unit-tested without Spring (`WatchStatusRulesTest`).
- When future catalog imports (M6) add new episodes to a `COMPLETED` show, its status is not recomputed
  until the user's next watch action. Revisit if "new episodes available" becomes a feature.
