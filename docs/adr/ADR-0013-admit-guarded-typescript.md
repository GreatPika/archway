# ADR-0013: Admit a guarded TypeScript binding

- Status: superseded
- Date: 2026-12-29
- Implementation state: partially implemented
- Current owners:
  - contracts/json
  - lib/src/cli
  - lib/src/policy_loading
  - lib/src/core/plan
  - lib/src/core/assessment
  - lib/src/adapters/dart
  - lib/src/adapters/scip
  - lib/src/adapters/typescript
  - tool/typescript
  - lib/src/execution
  - lib/src/inspection
  - lib/src/runtime
  - lib/src/observations
  - lib/src/io
- Supersedes: ADR-0012
- Superseded by: ADR-0014
- Retired on: none

## Context

A stock SCIP index alone cannot distinguish missing imports from a clean file.

## Decision

Retain [ADR-0012](ADR-0012-isolate-bounded-execution.md#decision), including
Execution’s independent scheduling and all inherited
[ADR-0011](ADR-0011-share-bounded-acquisition.md#decision) constraints except
the following binding, grammar, tool access and public extensions.

CLI may add only a built-in TypeScript binding alongside unchanged Dart.
Keep existing Dart-only v4 commands and default initialization on v6.
Admit v5 Dart, TypeScript or mixed policies, explicit TypeScript initialization,
separate TypeScript setup and `export --actual` (either policy) on v7.
Ship readers before producers. Roll back with the previous release, retained
component and saved v4 policy.

TypeScript owns project semantics and a compiled internal Tree-sitter profile.
Use Dart’s narrow grants plus a pure Dart SCIP adapter joining detached sites
to candidates. It may import only decoding libraries and Plan and Assessment
evidence types. Keep one judgment and prohibit plugins.

Runtime bounds serial children using system Node outside the project with a
closed environment. Guard each child before loading tools. Allow only
digest-verified modules and approved built-ins. Deny network, subprocesses,
workers and native addons. Restrict reads to trusted assets and physically
admitted repository routes. Allow only synchronous whole-file reads, metadata
and access probes, listings and link resolution, with no independent descriptor
access. Only the stock indexer may write its exclusive private output.

## Rationale

Independent syntax exposes coverage gaps while detached evidence keeps
compiler and grammar state outside policy decisions.

## Consequences

TypeScript skips overlapping preparation. Inspection completes discovery,
recovery and preparation before admission and freezes all admissions before
acquisition. Drain and detach sessions before cleanup, assessment and replay.
Discovery or replay delivery failure requires full local recovery and an
incomplete result even after successful recovery.

Keep [Dart IO](ADR-0008-use-dart-io.md) for Archway checks and writes.
Each child compares repeats before returning them. Observations bounds
receipts, compares inputs across phases and
independently replays [original routes](ADR-0002-recheck-original-inputs.md)
including failed attempts. Reject changes, refusals and overflow.

## Current owners and enforcement

As bindings and tools land, update these owners and implementation state
against [CLI composition](../../lib/src/cli/cli.dart) and
[dependency grants](../../architecture.yaml). Verify the [catalog](README.md)
and check imports with `archway check`.
