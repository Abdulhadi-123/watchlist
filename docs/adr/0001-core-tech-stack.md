# ADR-0001: Core tech stack and PostgreSQL choice

- Status: Accepted
- Date: 2026-11-26

## Context

We are building a show/movie tracker with a Flutter client and a Spring Boot
backend. The data is relational: users, shows, seasons, episodes, watch
records, and later friendships. Queries will be join-heavy (for example
"next unwatched episode per show for this user"), and integrity matters
(an episode can be watched once per user). The developer is learning Spring
Boot, so the backend stack should be mainstream and well documented.

Database alternatives considered:
- **PostgreSQL:** relational, strong constraints, mature JPA/Flyway support,
  good indexing for search later (trigram / full-text), runs easily in Docker.
- **MySQL/MariaDB:** also relational and viable, but PostgreSQL has richer
  indexing and constraint features we will use in M7.
- **MongoDB:** flexible documents, but the watch-tracking data is relational
  and we would hand-roll the joins and uniqueness guarantees.

## Decision

- Backend: Java 21, Spring Boot 4.2.x, Maven, Spring Web, Spring Data JPA,
  Flyway migrations, Spring Security (from M3).
- Database: PostgreSQL 16, run locally through Docker Compose.
- Frontend: Flutter with a layered structure (data / domain / presentation).
- Auth strategy and state-management choice will each get their own ADR when
  those milestones start.

## Consequences

- Easier: relational modeling with foreign keys and unique constraints
  enforces "one watch record per user per episode" in the database itself.
- Easier: Flyway makes schema history reproducible across machines.
- Harder: JPA has a learning curve (lazy loading, N+1 queries). We will
  document these in the M2 and M4 milestone docs.
- Trade-off: Docker is required for local Postgres. Acceptable because
  Docker is needed anyway for M11.
