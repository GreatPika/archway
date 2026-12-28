# ADR-0013: Integrate TypeScript inspection

- Status: accepted
- Date: 2026-12-26
- Implementation state: implemented
- Current owners:
  - lib/src/cli
  - lib/src/policy_loading
  - lib/src/core/plan
  - lib/src/core/assessment
  - lib/src/inspection
  - lib/src/execution
  - lib/src/observations
  - lib/src/runtime
  - lib/src/adapters/dart
  - lib/src/adapters/typescript
  - tool/typescript
- Supersedes: ADR-0012
- Superseded by: none
- Retired on: none

## Context

Prepared TypeScript projects need native compiler evidence within the existing
permission graph and bounded inspection lifecycle.

## Decision

Retain [ADR-0012](ADR-0012-isolate-bounded-execution.md) and its complete inherited
[ADR-0011 decision](ADR-0011-share-bounded-acquisition.md#decision) and consequences,
except their Dart-only composition, installation and version restrictions.
CLI will capture Dart and TypeScript bindings once. Their formats remain detached;
Assessment judges one graph. Execution retains scheduling, Observations original
routes, Inspection sessions and Runtime process supervision without project imports.

The TypeScript supplier uses an authenticated pinned Go compiler process with
embedded libraries and a bounded duplex protocol. Prepared-input access passes
through Observations; compiler meaning and package proofs remain supplier-owned.
Drain issued work, detach sessions and independently verify original routes on
failure too. Preserve completion qualification and committed callback semantics.

Deliver authenticated paired archives, retaining Dart Git installation. Keep public
policy 4, response 6 and Dart-only selection until the coordinated complete switch;
then replace both versions together without a dual reader or helper fallback.

## Rationale

One composition boundary preserves shared decisions; an isolated native compiler
avoids runtime Node, FFI and project code execution.

## Consequences

Compiler and distribution changes require coordinated pins and independent Go
verification. Every unaffected ordering, recovery, cleanup, cost and compatibility
obligation remains binding.

## Current owners and enforcement

[Native build checks](../../tool/typescript/build.py) establish private compiler
delivery. The [accepted contract](../planning/plans/2026-12-26-typescript-adapter-and-distribution.md)
owns integration and release evidence. Public CLI composition captures Dart and
TypeScript together under policy 5 and result 7; the paired distribution supplies
the trusted compiler while Git retains Dart and policy-only support.
Validate history with `python3 tool/validation/verify_adr.py`.
