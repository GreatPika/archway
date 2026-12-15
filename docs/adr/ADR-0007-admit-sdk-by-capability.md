# ADR-0007: Admit Dart SDKs by language capability

- Status: accepted
- Date: 2026-11-29
- Implementation state: implemented
- Current owners:
  - lib/src/inspection/dart_compatibility.dart
  - lib/src/inspection/dart_runtime.dart
- Supersedes: none
- Superseded by: none
- Retired on: none

## Context

A stable patch release can preserve language support. A newer language can
exceed the parser bundled with Archway.

## Decision

Use the selected stable SDK and the pinned analyzer's language capability to
bound SDK, package and file admission.

## Rationale

A patch allowlist requires edits for compatible releases. Trusting the
installed SDK alone could admit syntax the bundled analyzer cannot interpret.

## Consequences

Changing the analyzer can change admission. Passing the capability check
establishes no platform certification.

## Current owners and enforcement

The compatibility predicate implements the [language bounds](../../contracts/compatibility/decisions.md#execution-and-analysis-compatibility).
[Inspection tests](../../test/dart_inspection_test.dart) cover unsupported
versions.
