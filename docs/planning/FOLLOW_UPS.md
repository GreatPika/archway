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
