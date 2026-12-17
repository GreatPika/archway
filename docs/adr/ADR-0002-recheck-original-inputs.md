# ADR-0002: Recheck every original input route

- Status: accepted
- Date: 2026-12-14
- Implementation state: implemented
- Current owners:
  - lib/src/observations/observed_inputs.dart
  - lib/src/observations/observations.dart
  - lib/src/inspection/inspection.dart
- Supersedes: none
- Superseded by: none
- Retired on: none

## Context

Two paths can lead to identical bytes. A link can change while the original
destination stays unchanged.

## Decision

Keep original routes and link hops through final verification. Continue
checking after individual failures and report each distinct failure.

## Rationale

Checking only canonical destinations misses retargeting. Stopping at the first
failed read hides independent changes elsewhere.

## Consequences

Each check pays for another pass over recorded evidence. Changes during
collection remain distinguishable from later changes. The result cannot
guarantee an atomic snapshot.

## Current owners and enforcement

The observation ledger retains routes. [Mutation tests](../../test/input_mutations_test.dart) and [replay tests](../../test/observations_test.dart) exercise changes and failed reads.
