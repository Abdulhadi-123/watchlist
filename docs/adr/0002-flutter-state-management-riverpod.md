# ADR-0002: Flutter state management with Riverpod

- Status: Accepted
- Date: 2026-11-26

## Context

The Flutter client needs to hold state for the library, episode lists,
search results, and auth session, and it must call the backend through a
repository layer. The developer already knows basic `setState` and simple
state handling, so the chosen pattern should teach an intermediate step:
separating UI from business logic and making dependencies swappable in tests.

Options considered:
- **Riverpod:** providers are declared at top level, compile-safe, and
  dependencies are overridden in tests with `ProviderScope(overrides: ...)`.
  Less boilerplate than BLoC.
- **BLoC:** explicit events and states, very popular in larger teams. Strong
  for modelling state machines, but more code per feature.
- **Provider (package) / setState:** simpler, but weaker compile-time safety,
  and dependency injection is harder to test.

## Decision

Use Riverpod (`flutter_riverpod`) for state and dependency injection. Repository
interfaces live in `domain/`, implementations in `data/`, and providers that
wire them together in `core/`. UI widgets read providers and never call HTTP
clients directly.

## Consequences

- Easier: widget and unit tests replace repositories with fakes via
  `ProviderScope` overrides, without a mocking framework.
- Easier: compile-time errors when a provider is missing, rather than a
  runtime crash.
- Harder: provider lifecycles (`autoDispose`, `keepAlive`) need to be
  understood. We will document this in the M1 and M10 milestone docs.
- Trade-off: less enforced structure than BLoC, so folder conventions in
  CLAUDE.md matter more.
