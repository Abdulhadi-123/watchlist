# ADR-0003: Monorepo layout (backend and mobile in one repository)

- Status: Accepted
- Date: 2026-11-26

## Context

The product has a Spring Boot API and a Flutter client that change together:
a new endpoint usually needs a matching model and repository in the app. We
need to decide whether they live in one repository or two.

## Decision

Use one repository with top-level folders `backend/` (Maven), `mobile/`
(Flutter), `docs/` (ADRs and milestones), and a single `CLAUDE.md`.

## Consequences

- Easier: one commit can add an endpoint and its client code. Docs and
  decisions are shared, and the agent gets one context file.
- Easier: a single place for `docker-compose.yml` and CI (from M11).
- Harder: CI needs separate jobs for Maven and Flutter, and each folder keeps
  its own build files and ignore rules.
- Trade-off: independent release cycles are not possible. For a solo
  learning project this is an acceptable cost.
