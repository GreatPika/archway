# ADR-0009: Allow adapter preparation during shared file discovery

- Status: accepted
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
- Superseded by: none
- Retired on: none

## Context

Queries and inspection need the same file and manifest rules before a compiler
is available. Preparing a compiler can take place while inspection discovers
files, provided compiler exclusions cannot change the scope of discovery.

## Decision

The CLI selects the adapter binding and supplies its immutable format to Plan.
Inspection enumerates files using that format. By default it opens the adapter
after discovery. A binding whose construction starts no work may opt into early
opening with `canOpenBeforeTraversal`. With `preparation` available, inspection
can run discovery in an isolate while the adapter prepares the first project
in project ID order. Both operations settle before project admission.

The adapter owns its compiler state. It transfers prepared resources to the
admitted session or discards them if the handoff fails. It reports the inputs
used to establish its facts, including configuration and resolution probes.
Inspection merges those observations into the same ledger as discovery.

## Rationale

Separate compiler state lets discovery proceed independently. A single ledger
lets [original-route verification](ADR-0002-recheck-original-inputs.md) cover
every adapter without teaching the verifier how a language resolves imports.

## Consequences

An adapter can use shared discovery and final verification with no early
preparation. Dart opts into overlap. Its directive scheduling and package
resolution stay in the [Dart adapter](../../lib/src/adapters/dart/).
The ledger may recheck original observations concurrently. The caller applies
results in recorded order. If a worker fails to deliver, the caller repeats
the affected work locally and reports incomplete coverage even after recovery.

## Current owners and enforcement

[Binding tests](../../test/inspection/adapter_boundary_test.dart) exercise
alternate adapters. [Discovery tests](../../test/parallel_inspection_test.dart)
compare serial and overlapping reports. [Replay tests](../../test/parallel_replay_test.dart)
check ordered results and recovery after worker failure.
