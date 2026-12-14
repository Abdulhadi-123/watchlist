# Architecture Decision Records (ADRs)

## What an ADR is

An ADR is a short document that records one significant technical decision,
the context that forced it, and its consequences. Each ADR is a file in this
folder, numbered in order (`0001-...`, `0002-...`).

## The problem it solves

- **Forgotten "why":** six months later nobody remembers why we chose JWT over
  sessions, or PostgreSQL over MongoDB. The code shows *what* exists, not *why*.
- **Re-litigating settled decisions:** without a record, every new contributor
  (or agent) re-debates the same questions and sometimes quietly undoes a
  good decision.
- **Onboarding friction:** an ADR log is a fast reading path through the
  architecture's reasoning.

## Format

```
# ADR-NNNN: Short title in the imperative or as a noun phrase

- Status: Proposed | Accepted | Deprecated | Superseded by ADR-XXXX
- Date: YYYY-MM-DD

## Context
The forces at play: requirements, constraints, alternatives considered.

## Decision
What we decided, stated plainly.

## Consequences
What becomes easier, what becomes harder, and what we accept as a trade-off.
```

## Rules

- ADRs are immutable once Accepted. To change a decision, write a new ADR
  that supersedes the old one and update the old one's status line.
- Write the ADR when the decision is made, not weeks later.
- Keep each ADR focused on one decision.

## Index

| No.  | Title                                  | Status   |
|------|----------------------------------------|----------|
| 0001 | Core tech stack and PostgreSQL choice  | Accepted |
| 0002 | Flutter state management with Riverpod | Accepted |
| 0003 | Monorepo layout                        | Accepted |
| 0004 | Relational schema for catalog and tracking | Accepted |
| 0005 | Flyway migrations, validate-only Hibernate, dev seed profile | Accepted |
| 0006 | Authentication: JWT access + rotated refresh tokens | Accepted |
| 0007 | Linux desktop keeps the session in memory (amends 0006) | Accepted |
| 0008 | Develop natively on Windows instead of WSL | Accepted |
| 0009 | Read-only catalog API until TMDB import | Accepted |
| 0010 | Watch status changes automatically from episode progress | Accepted |
| 0011 | Catalog is filled from TMDB by idempotent imports | Accepted |
| 0012 | Catalog search with offset pages, trigram matching and normalized genres | Accepted |
| 0013 | Dark-only design system on ThemeData and a ThemeExtension | Accepted |
