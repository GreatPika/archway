# ADR-0010: Compose private inspection bindings

- Status: superseded
- Date: 2026-12-21
- Implementation state: implemented
- Current owners:
  - lib/src/cli/cli.dart
  - lib/src/cli/invocation.dart
  - lib/src/inspection/inspection_adapter_binding.dart
  - lib/src/inspection/inspection.dart
  - lib/src/inspection/corpus.dart
  - lib/src/observations/observed_inputs.dart
- Supersedes: ADR-0009
- Superseded by: ADR-0011
- Retired on: none

## Context

An invocation must combine distinct project formats in one permission graph.
A single selected adapter cannot exercise this boundary.

## Decision

CLI captures bindings once into an immutable collection shared by policy loading
and Inspection. Reject duplicate identities; derive format data and openers from
that collection. Plan holds no runtime handles. Public CLI uses only Dart;
alternate bindings are private.

Inspection uses one discovery, assignment, assessment, graph and report in project
ID order. Open each used binding once on first use. An explicit operational failure
affects its binding at opening or its project at admission. Preserve failed
suppliers' original inputs and continue independent bindings.

Only the first overall project may prepare during discovery, including an empty
view. Require inert opening, paired preparation, isolation and no cancellation;
check the pairing on every opened adapter. Never substitute a later capable binding.
Finish discovery, recovery and preparation before admission; freeze all admissions
before acquisition. Detach all sessions before cleanup; release resources independently.

## Rationale

One binding collection keeps policy and native opening consistent. Shared
assessment preserves [permissions](ADR-0004-share-plan-decisions.md) and
[independent discovery](ADR-0005-separate-acquisition-and-assessment.md).

## Consequences

All suppliers use [one original-input ledger](ADR-0002-recheck-original-inputs.md).
Discovery or replay delivery failures require full local recovery and an incomplete
result. Runtime state is invocation-local; mixed facts have no public wire contract.

## Current owners and enforcement

[Binding tests](../../test/inspection/adapter_boundary_test.dart) cover composition and failure isolation.
[Lifecycle tests](../../test/inspection/session_lifecycle_test.dart) cover cleanup.
[Discovery](../../test/parallel_inspection_test.dart) and [replay](../../test/parallel_replay_test.dart)
tests cover overlap, recovery and original-input verification.
