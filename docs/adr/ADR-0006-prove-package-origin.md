# ADR-0006: Classify dependencies from the resolved package instance

- Status: accepted
- Date: 2026-11-28
- Implementation state: implemented
- Current owners:
  - lib/src/inspection/dart_target_resolver.dart
  - lib/src/inspection/dart_provenance.dart
  - lib/src/inspection/dart_packages.dart
- Supersedes: none
- Superseded by: none
- Retired on: none

## Context

A hosted package can be inside the repository. A local path dependency can be
outside it. Both can use the same import spelling.

## Decision

Join the compiler target to the selected package mapping, manifest and
applicable origin evidence. Apply location rules after classification.

## Rationale

Inferring origin from a path or package name could exempt a local dependency
from architecture checks.

## Consequences

Prepared metadata becomes an inspection input. Conflicting evidence leaves the
affected reference unresolved while independent facts remain usable.

## Current owners and enforcement

[Package origin tests](../../test/dart_package_origins_test.dart) exercise the
[supported joins](../../contracts/compatibility/package-provenance.md#supported-joins).
