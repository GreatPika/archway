# ADR-0009: Allow adapter preparation during shared file discovery

- Status: superseded
- Date: 2026-12-20
- Implementation state: implemented
- Current owners:
  - lib/src/cli/cli.dart
  - lib/src/inspection/inspection_adapter_binding.dart
  - lib/src/inspection/inspection.dart
  - lib/src/inspection/corpus.dart
  - lib/src/observations/observed_inputs.dart
  - lib/src/adapters/dart/dart_adapter.dart
- Supersedes: ADR-0001
- Superseded by: ADR-0010
- Retired on: none

## Context

Waiting for file discovery delays compiler setup even when the two are independent.

## Decision

The CLI selects one immutable adapter format for queries and inspection.
Inspection normally opens the adapter after discovery. An adapter that starts
no work on opening may opt into preparing the first project during discovery.
Both operations must finish before admission. The adapter transfers prepared
resources to the session or releases them if admission fails.

## Rationale

The shared format keeps [discovery independent of compiler exclusions](ADR-0005-separate-acquisition-and-assessment.md).
All adapters contribute inputs to [one verification ledger](ADR-0002-recheck-original-inputs.md).

## Consequences

Final verification can run in parallel even without early preparation.
The caller publishes results in recorded order. If a discovery or verification
worker fails to deliver, the caller retries its work locally and reports an incomplete check.

## Current owners and enforcement

[Binding tests](../../test/inspection/adapter_boundary_test.dart) cover alternate formats.
[Discovery](../../test/parallel_inspection_test.dart) and [replay](../../test/parallel_replay_test.dart)
tests cover report equivalence and worker recovery.
