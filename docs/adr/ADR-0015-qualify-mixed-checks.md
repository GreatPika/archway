# ADR-0015: Qualify mixed checks

- Status: accepted
- Date: 2026-12-30
- Implementation state: implemented
- Current owners:
  - contracts/json
  - lib/src/bootstrap
  - lib/src/cli
  - lib/src/policy_loading
  - lib/src/core/plan
  - lib/src/core/assessment
  - lib/src/adapters/dart
  - lib/src/adapters/guarded_node
  - lib/src/adapters/guarded_scip
  - lib/src/adapters/scip
  - lib/src/adapters/typescript
  - tool/typescript
  - tool/ci
  - tool/explorer
  - lib/src/setup
  - lib/src/execution
  - lib/src/inspection
  - lib/src/runtime
  - lib/src/observations
  - lib/src/io
- Supersedes: ADR-0014
- Superseded by: none
- Retired on: none

## Context

Native TypeScript removed Node10 and can resolve the same target through
Bundler. Compiling the static SCIP/protobuf graph costs time before Dart
enters main.

## Decision

Retain [ADR-0014](ADR-0014-replace-public-contracts.md#decision), including
migration and all inherited terms, with these qualification changes.

Use independent TypeScript 5.9.3 only for simple ES2020/Node10 without
modern exports. Require explicit Node10. Use native 7.1.2 otherwise.
Neither compiler is an inspection prerequisite.

Only source startup and whole-command timings may reflect the same measured
extra pre-main compilation of that graph once per `dart run` invocation
(about 280 ms on macOS ARM64 with Dart 3.14.2).
Accept only the submillisecond AOT median increases measured for this
integration on that host, with no allowance for future regressions.

## Rationale

Matching targets can hide resolver changes. Source compilation does not
predict installed performance.

## Consequences

Report raw paired medians and p95 by workload. No fixed discount or pooling.
Reject all other reproducible slowdowns, including excess, post-main work,
acquisition, installed and AOT runs.

## Current owners and enforcement

Keep [qualification](../../tool/ci/README.md) aligned with
[composition](../../lib/src/cli/cli.dart).
