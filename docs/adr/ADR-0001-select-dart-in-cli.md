# ADR-0001: Select the Dart adapter in the CLI

- Status: superseded
- Date: 2026-12-11
- Implementation state: implemented
- Current owners:
  - lib/src/cli/cli.dart
  - lib/src/inspection/inspection_adapter_binding.dart
  - lib/src/adapters/dart/dart_adapter.dart
- Supersedes: none
- Superseded by: ADR-0009
- Retired on: none

## Context

Policy queries must work before project preparation. They still need the same
source extensions and manifest vocabulary as inspection.

## Decision

The CLI selects a binding and gives Plan its immutable format. Inspection opens
the adapter after enumerating the corpus.

## Rationale

Separate defaults could give the same policy different meanings across
commands. Sharing a format keeps compiler sessions out of policy evaluation.

## Consequences

A new format requires explicit integration at the CLI boundary. Alternate
bindings can exercise common logic in isolation.

## Current owners and enforcement

The [root policy](../../architecture.yaml) restricts imports and requires the CLI to depend directly on the Dart adapter.
[Adapter tests](../../test/inspection/adapter_boundary_test.dart) exercise the
format through queries and inspection.
