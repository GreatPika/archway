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

### FU-010 — Match public file intent precedence in the policy oracle

Owner [contracts/json/oracle/policy.dart](../../contracts/json/oracle/policy.dart).

The schema admits `public: ['../file/']`. The production CLI reports
`PUBLIC_PATH_NOT_FILE` at `/nodes/0/public/0`, as required by the
[public file entry contract](../../contracts/json/decision.md#public-file-entry-points).
Both the baseline and refactored oracle report `POLICY_PATH_INVALID` at that
pointer because they normalize the path before checking its trailing separator.

Check raw directory intent before lexical normalization in the independent
oracle. Add a conformance case that asserts `PUBLIC_PATH_NOT_FILE` and the
original pointer when a schema-admitted public entry combines a trailing
separator with a lexical escape.

The cohesion refactor preserved the existing oracle result. Change diagnostic
precedence in a separate oracle correction.

### FU-011 — Use a canonical root in forbidden-path gap fixtures

Owner [test/inspection/forbidden_path_gaps_test.dart](../../test/inspection/forbidden_path_gaps_test.dart).

On macOS, a `TMPDIR` under the `/var` symlink makes six gap cases omit their
expected `STRUCTURE_UNAVAILABLE` diagnostic. The unchanged suite reproduced
all six failures at baseline `3136b22`. All 14 cases passed with a physical
temporary root (`TMPDIR=/private/tmp`) using the same SDK.

Canonicalize the temporary root used by the fixture for `RepositorySelection`
and the matching filesystem override, then exercise both a symlink-spelled and
a physical temporary root. Keep this fixture correction separate from policy
examples. A physical `TMPDIR` enables complete local verification meanwhile.
