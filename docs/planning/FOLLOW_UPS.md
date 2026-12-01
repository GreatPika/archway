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

### FU-001 — Anchor the metrics reference deadline test to its observation

- Change: measure the reference deadline from an observation owned by the
  command, or remove the scheduler-dependent lower bound while retaining the
  bounded completion and timeout/provenance assertions.
- Trigger: running the source suite under concurrent process/compilation load.
- Evidence: on macOS arm64 with Dart 3.14.0 at
  `a33e4d2bf144d41479dbe85a253e2eacd7fd3a90`,
  `test/tool/dcm_metrics/check_metrics_test.dart` case
  `reference uses earlier deadline for configured 1 seconds` measured 736 ms
  after `waitForReference()`, below its 750 ms lower bound. The command timeout
  already runs while the test waits to observe the child event. The two focused
  deadline cases and a subsequent full source run without concurrent installation
  checks passed; the full repeat recorded 852 passes and 29 skips.
- Deferral: this integration updates the audit branch and installed workflow;
  changing the deadline test requires a separate focused test-quality change.

### FU-002 — Canonicalize temporary roots in native evidence tests

- Change: canonicalize the temporary fixture root before constructing native
  resources or repository selections in `test/dart_provenance_inputs_test.dart`
  and `test/dart_nested_test.dart`; retain their intentional alias controls.
- Trigger: macOS supplies a `TMPDIR` under `/var/folders`, whose `/var` entry
  resolves to `/private/var`.
- Evidence: at `e651410473b948732aa7e98a19a8156e90a7754e` on macOS arm64 with
  Dart 3.13.3, three provenance-input cases fail on extra genuine alias rows,
  and the repeated nested-context case misses IDs because actual descriptors
  use canonical external URIs. The unchanged baseline passes all seven cases
  with `TMPDIR=/private/tmp`; the feature tree reproduces the same distinction.
- Deferral: this is existing fixture-root fragility outside dependency control.
  Current verification uses a canonical temporary root without weakening
  production observation or descriptor semantics.
