# ADR-0003: Bound concurrent Dart acquisition

- Status: superseded
- Date: 2026-12-15
- Implementation state: implemented
- Current owners:
  - lib/src/adapters/dart/dart_adapter.dart
  - lib/src/adapters/dart/directives.dart
- Supersedes: none
- Superseded by: ADR-0011
- Retired on: none

## Context

Independent imports can overlap during filesystem waits. Reading a lazy
analyzer property can itself observe another target.

## Decision

Overlap eligible units within a bounded window in the original context. Access
directives in order within each unit and publish results in admission order.

## Rationale

Unrestricted read-ahead could add inputs after a failed directive. Part
ownership also depends on earlier listings.

## Consequences

Issued work must settle before retirement. Serial barriers limit throughput but
preserve evidence and ordering under cancellation.

## Current owners and enforcement

The [Dart adapter](../../lib/src/adapters/dart/dart_adapter.dart) drains pending
work at serial boundaries. [Directive extraction](../../lib/src/adapters/dart/directives.dart)
controls when lazy compiler state is accessed.
