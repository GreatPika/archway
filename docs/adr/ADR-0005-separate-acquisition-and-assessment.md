# ADR-0005: Separate evidence collection from policy assessment

- Status: superseded
- Date: 2026-11-29
- Implementation state: implemented
- Current owners:
  - lib/src/inspection/corpus.dart
  - lib/src/core/assessment/project_evidence.dart
  - lib/src/core/assessment/assessment.dart
  - lib/src/core/assessment/report.dart
- Supersedes: none
- Superseded by: ADR-0011
- Retired on: none

## Context

Compiler exclusions can hide selected files. Ambiguous contexts can still yield
reliable dependencies.

## Decision

Enumerate scope independently, freeze context candidates and assign each file
once. Assess acquired facts separately from assignment and coverage.

## Rationale

Deriving the corpus from compiler successes would make missing coverage
invisible. Dropping every ambiguous file could erase a known violation.

## Consequences

A report can contain both violations and incomplete coverage. Assessment must
work without querying a live compiler.

## Current owners and enforcement

[Assignment tests](../../test/inspection/assignment_test.dart) and [report tests](../../test/inspection/report_integration_test.dart) cover the two
outcomes.
