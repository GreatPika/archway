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

### FU-011 — Prune directories by exact basename within selected acquisition bounds

Owner [Inspection corpus traversal](../../lib/src/inspection/corpus.dart).

The [current policy](../../docs/spec/requirements.md#policy) selects explicit
repository-relative exclusions. Ordinary source and package discovery each
apply their own exclusions to literal paths. Pruning an exact directory basename
at unknown depths in those bounds requires a separate predicate.

When porting a check that must skip such directories, define an opt-in exact
directory-basename predicate within the selected bounded traversal. Verify
pruning at multiple depths, similar names, and independent ordinary source and
discovery admission. The predicate would change acquisition and completion,
so it needs separate product acceptance.

### FU-012 — Select an immediate directory by a name prefix

Owner [forbidden current-path policy](../../contracts/json/decision.md#configured-forbidden-current-paths).

The current `path.immediate_tokens` predicate matches exact names of the first
directory below a literal container. `path.filename_prefix` checks the final
basename, including descendants. A prefix match on the first directory name
below the container requires a separate predicate.

When porting a check that rejects a configurable family of immediate directory
names, define a bounded opt-in directory-prefix predicate at that container.
Verify matching immediate children, deeper occurrences under a different
immediate child, and similarly named files at the container root. This extends
the closed predicate vocabulary and needs separate product acceptance.
