# ADR-0012: Isolate bounded execution

- Status: superseded
- Date: 2026-12-23
- Implementation state: implemented
- Current owners:
  - lib/src/execution
  - lib/src/inspection
  - lib/src/adapters/dart
- Supersedes: ADR-0011
- Superseded by: ADR-0013
- Retired on: none

## Context

Adapters schedule work directly. Under Inspection, a read scheduler could import
the policy loader or assessment engine using the coordinator's grants.

## Decision

For maintainers adding adapters or changing scheduling, Execution owns the FIFO
file window, operand batches, continuations, pending reads and ranked dispatch.
It is a foundation module with no project dependencies. Adapters supply native
operations, limits and cancellation semantics. Inspection retains sessions,
discovery, origin proofs, include traces and coordination of assessment.

This changes only the owner of bounded execution. All other decisions and
constraints in [ADR-0011](ADR-0011-share-bounded-acquisition.md#decision)
carry forward, including the independent ordering and lifetime rules for
[bounded execution](ADR-0011-share-bounded-acquisition.md#bounded-execution).

## Rationale

A separate grant lets each adapter reuse scheduling without granting the
scheduler access to policy, compiler state or filesystem APIs. Keeping the
five mechanisms together lets batches and pending reads share continuations.

## Consequences

Adapters import Execution directly. Each project keeps its own pending work.
The move introduces no shared queue, new runtime calls or public API changes.

## Current owners and enforcement

When changing [Execution](../../lib/src/execution/) or its consumers, update
the [root policy](../../architecture.yaml) and verify its examples with
`archway validate`. Run `archway check` and the
[adapter tests](../../test/dart_inspection_test.dart) for publication and cancellation.
