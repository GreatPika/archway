# ADR-0010: Compose private inspection bindings

- Status: accepted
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
- Superseded by: none
- Retired on: none

## Context

Projects with distinct immutable language vocabularies must contribute to one
permission graph and original-input ledger. Selecting one adapter for the whole
invocation prevents private mixed checks from exercising this boundary.

## Decision

CLI composition supplies one concrete binding collection. Capture its bindings
once, reject duplicate identities through the existing Core format vocabulary,
and retain immutable format and opener projections from those same bindings.
Policy loading and Inspection reuse that vocabulary. Plan retains detached data.
The public CLI still composes only Dart; alternate bindings use private injection.

Inspection processes projects in `comparePlanText` ID order with one discovery,
assignment, assessment and report. Open each used binding once on first use and
retain either its adapter or explicit operational opening failure for the check.
An admission failure affects only that project. Preserve failed suppliers'
original inputs, and continue independent bindings.

Only the first overall project may prepare during discovery, including an empty
view. Require inert opening, paired preparation, isolation and an uncancelled
runtime. Never substitute a later capable binding. Validate the pairing promise
on every opened adapter. Await discovery, its recovery and preparation before
admission. Freeze all admissions before acquisition. Detach every returned handle
before cleanup callbacks, and release resources independently after failures.

## Rationale

Immutable projections keep policy vocabulary and native opening consistent
without runtime handles in Plan. A shared assessment preserves
[permission decisions](ADR-0004-share-plan-decisions.md) across formats and
[independent discovery](ADR-0005-separate-acquisition-and-assessment.md).

## Consequences

All suppliers contribute to [one original-input ledger](ADR-0002-recheck-original-inputs.md).
Discovery and replay delivery failures require full local recovery and an
incomplete result. Runtime state remains invocation-local. Mixed facts remain
private under the current public response contract.

## Current owners and enforcement

[Binding tests](../../test/inspection/adapter_boundary_test.dart) cover shared
decisions, identity, lazy opening and operational failures.
[Lifecycle tests](../../test/inspection/session_lifecycle_test.dart) cover
independent retirement. [Discovery tests](../../test/parallel_inspection_test.dart)
cover first-project eligibility; [replay tests](../../test/parallel_replay_test.dart)
cover recovery and original-input verification.
