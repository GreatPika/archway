# ADR-0004: Use one permission decision for queries and inspection

- Status: accepted
- Date: 2026-11-29
- Implementation state: implemented
- Current owners:
  - lib/src/core/plan/plan.dart
  - lib/src/core/assessment/assessment.dart
- Supersedes: none
- Superseded by: none
- Retired on: none

## Context

A developer can ask about a future file before the compiler can resolve it. A
later check must explain denials using the same policy.

## Decision

Plan returns the verdict, reason and original rule pointer. Inspection supplies
proved endpoints and consumes that decision.

## Rationale

A second rule lookup could choose a different declaration after normalization
or reordering.

## Consequences

Plan must retain original declaration positions. Inspection still decides which
facts are reliable enough to evaluate.

## Current owners and enforcement

[Plan conformance](../../test/plan_conformance_test.dart) and [policy examples](../../test/plan/policy_examples_test.dart) exercise the shared
predicates.
