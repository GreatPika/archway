# Follow-ups

This file records concrete, accepted future work outside the current outcome.

## Rules

- Fix work required for the current outcome now, or report the exact blocker.
- Before adding an item, check active plans, accepted contracts, current owners,
  and existing follow-ups. Record one owner for each finding.
- Add only a durable, evidence-backed finding with a concrete change, the
  condition that makes it relevant, and the reason for deferral.
- Assign a stable `FU-###` identifier. Keep it stable while the item is open;
  never reuse an identifier for a different finding.
- Remove an item when its owning implementation or contract supersedes it.

## Items

### FU-001 — Align existing Dart code with the imported static-analysis policy

- Change: resolve strict typing and enabled lint findings in the existing Dart
  owners, preserving contract oracles and analyzer integration behavior. Apply
  metric dispositions through `.agents/rules/verification.md` when those owners
  change; metric values alone do not justify structural rewrites.
- Trigger: the imported `analysis_options.yaml` now applies to local analysis and
  the existing package CI analyzer step.
- Evidence: `dart --suppress-analytics analyze` reports 1,823 issues, including
  `for_in_of_invalid_type` at `contracts/assignment/assignment_reference.dart:6`
  and strict dynamic-to-String assignments in `contracts/json/entrypoint_oracle.dart`;
  `dcm analyze . --no-analytics --concise` reports 153 lint warnings. The newly
  imported metrics runner and its tests have no analyzer findings.
- Deferral: this task installs the requested configuration, runner, and check
  policy. Migrating existing production, contract, and test owners requires a
  separate migration with owner-level regression checks; the failing analyzer and DCM checks remain
  visible and are not waived by this record.
