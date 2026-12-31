# ADR-0016: Separate language evidence from architectural decisions

- Status: accepted
- Date: 2026-12-31
- Implementation state: implemented
- Current owners:
  - lib/src/core
  - lib/src/inspection
  - lib/src/observations
  - lib/src/runtime
  - lib/src/adapters
  - tool/typescript
- Supersedes: none
- Superseded by: none
- Retired on: none

## Context

Planned and existing files share one architectural policy.

## Decision

- **Core** alone decides ownership and permissions. It checks one dependency
  graph and assesses coverage across languages without language-specific logic.
- **Shared infrastructure** discovers files, limits tool execution and verifies inputs.
- **Adapters** interpret configuration, syntax and packages. They report
  dependencies, declarations and gaps. They never apply architectural policy.

Every adapter except Dart must use **both Tree-sitter and SCIP**.
Tree-sitter locates dependency sites independently of the index.
Use the [shared SCIP implementation](../../lib/src/adapters/scip/scip.dart) to match sites to candidate targets.
Adapters supply additional resolution evidence when needed.
Dart keeps its native analyzer.

## Rationale

SCIP can miss imports. Syntax alone cannot prove targets.

## Consequences

Report unresolved or conflicting targets as gaps. Preserve proven dependencies.
Special cases require a demonstrated error or safety risk that shared
mechanisms cannot address.

## Current owners and enforcement

[Policy](../../architecture.yaml) defines module boundaries.
[Tests](../../test/inspection/adapter_boundary_test.dart) cover the adapter interface.
