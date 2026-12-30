# ADR-0014: Replace public contracts together

- Status: superseded
- Date: 2026-12-29
- Implementation state: implemented
- Current owners:
  - contracts/json
  - lib/src/bootstrap
  - lib/src/cli
  - lib/src/policy_loading
  - lib/src/core/plan
  - lib/src/core/assessment
  - lib/src/adapters/dart
  - lib/src/adapters/scip
  - lib/src/adapters/typescript
  - tool/typescript
  - tool/explorer
  - lib/src/setup
  - lib/src/execution
  - lib/src/inspection
  - lib/src/runtime
  - lib/src/observations
  - lib/src/io
- Supersedes: ADR-0013
- Superseded by: ADR-0015
- Retired on: none

## Context

A policy error can occur before its version is known. Consumers need a
predictable response even then.

## Decision

Retain every term of [ADR-0013](ADR-0013-admit-guarded-typescript.md#decision)
and its predecessors except generation selection and migration. This includes
the private supplier boundaries, guarded child access, discovery and recovery
barriers, bounded execution, Dart IO and independent replay.

Ship readers first. Switch all commands, starters and repository policy
together to policy v5 and JSON v7 only, including early errors and export
diagnostics. Keep Dart as the default. Enable TypeScript, its explicit
starter and setup together only after guarded acquisition and verified
delivery, then add actual export.

## Rationale

One generation removes fallback decisions from failure paths.

## Consequences

Save the original policy, release and consumers. Adapt consumers, change the
version manually, validate and then check. Restore the saved set and retained
component for rollback. Never convert policies automatically.

## Current owners and enforcement

Update owners and implementation state as bindings land.
Check [composition](../../lib/src/cli/cli.dart) against
[grants](../../architecture.yaml) and [contracts](../../contracts/README.md).
