---
name: correctness-review
description: Review implementation correctness in changes or a scoped audit, including errors, state and component interactions.
---

# Correctness Review

Review the assigned implementation yourself, read-only, for reachable functional
failures. Return evidence-backed findings and correction directions; the caller
owns repairs and execution needed to resolve missing evidence.

## Scope

- **Changes:** review defects introduced or worsened by the assigned diff, unit
  or commit range, including effects on consumers. Unrelated pre-existing defects
  belong to Audit.
- **Audit:** assess every implementation unit and its behavior in the requested
  scope, including unchanged code.

Honor an explicit mode. Otherwise use Changes for a comparison, unit or commit
range; Audit for files, directories or symbols without a comparison; Changes
when neither is supplied. Resolve the Git repository from the assigned target
and run comparison/state commands there; otherwise use the current repository.
Changes defaults to HEAD versus staged, unstaged and untracked changes, including
renames and deletions. Resolve other endpoints and unit boundaries first; include
the first named commit in an explicitly inclusive range. An unavailable comparison
is unresolved, not empty. Audit requires a scope. Bring missing or conflicting
inputs to the caller while continuing independent checks.

## Review

1. **Establish behavior.** Read applicable project instructions, accepted
   requirements/contracts and invariants, preconditions and supported uses.
   These determine expected behavior; code, tests and implementer reports supply
   mechanisms and evidence, not independent permission to redefine it. Resolve
   the actual runtime/dependency execution model. Decisive conflicts or missing
   product decisions remain unresolved rather than becoming invented requirements.
2. **Establish coverage.** Inspect the full assigned diff in Changes; inventory
   every scoped unit in Audit. Read scoped source and files containing scoped
   declarations in full. Use Serena LSP to trace callers, dependencies and
   state/resource owners under the
   [repository inspection rules](../../rules/repository-inspection.md).
   Check registrations and supported external consumers. Inspect relevant
   project decisions, tests and dependency/runtime documentation to settle
   specific uncertainties. Adjacent sources provide
   evidence without expanding the assignment. Record decisive source states.
3. **Trace failures.** Apply every relevant check below to each scoped behavior.
   Follow supported inputs, state transitions, exits and execution schedules to
   concrete outcomes. For validators and guardrails, use the claimed invariant,
   invalid state and actual entrypoints as the boundary; fixture spelling or
   private parser shape does not define it. Record a supported conclusion,
   justified N/A or decisive unresolved question for each applicable check.
4. **Check freshness.** Confirm decisive source/evidence states before reporting;
   recheck affected conclusions after changes. Distinguish source-backed reasoning
   from observed execution. Return runtime checks to the caller when current
   evidence cannot settle the outcome; an unrun test alone does not invalidate
   a conclusion established directly from source.

## Checks

- **Results and decisions:** trace branches, calculations, conversions, indexing,
  bounds and data selection to the required result. Check supported empty, absent,
  boundary and repeated inputs against actual preconditions. Identify incorrect
  values, missed cases and validation that accepts a forbidden state or rejects
  an allowed one; do not invent handling for inputs outside the contract.
- **Failure handling:** trace error returns, exceptions, cancellation, timeouts,
  retries and fallbacks to their caller-visible result. Find lost errors, false
  success, unintended duplicate effects and recovery that leaves an invalid state.
  Respect accepted rejection, partial success and diagnostic obligations; logging,
  retries and user notification are not universal requirements.
- **State and resource lifecycle:** check initialization, transitions, aliases,
  ownership transfer and the validity of state across relevant exits. Trace
  acquisition, release, cancellation and disposal, including early failure and
  abandoned dependent work. Find stale/disposed access, leaked or prematurely
  released resources, and mutation outside the owner's valid lifetime.
- **Atomicity and publication:** locate irreversible mutations and commit points.
  Verify that fallible work occurs before them or has contract-valid containment,
  compensation or accepted partial-result semantics. Trace state publication,
  notifications and post-commit failures: the reported result must match effects
  already committed. Include rejected and no-op paths, their return/error or
  no-mutation signals, and required observation order.
- **Concurrency and reentrancy:** use the actual execution model to trace relevant
  interleavings, suspension points, callbacks and repeated delivery. Check guard
  placement across the full synchronous callback window, including before/after
  publication and rejected/no-op calls. Find races, deadlocks, stale results,
  lost updates and invalid assumptions that cross those boundaries. Single-threaded
  callbacks can reenter; multi-threading is not presumed.
- **Integration and compatibility:** follow interfaces and representations across
  actual producers and consumers, including runtime/build configuration, events,
  serialization, persistence, caches and migrations. Find mismatched values,
  versions, ordering or validation that breaks a supported path or leaves stale
  state. Trace the real shared owner instead of proposing a local patch that
  leaves its functional defect intact.

## Findings and completion

### Finding evidence

A finding identifies a location, the concrete supported input/state/schedule and
reachable failure path, expected versus actual result, governing requirement or
invariant, affected consumer and correction direction. Verify the affected path;
generic risks or unstated assumptions are insufficient. Separate intentional
behavior changes from bugs. Group findings sharing one root defect and use
descriptive titles without severity labels or confidence scores.

Keep findings about functional failures. Naming/style preferences, hypothetical
future complexity, resource cost without a correctness consequence and test-value
audits belong to their respective reviews. If recommending new or expanded
permanent verification, apply the [testing rules](../../rules/testing.md) and any
governing admission; a bug does not automatically require another permanent test.

### Review report

Report mode, scope, comparison for Changes, governing sources, reviewed state,
coverage, findings and unresolved checks with the evidence or decision needed.
Changes summarizes assessed behavior; Audit accounts for each scoped unit and
its applicable checks, grouping only matching evidence and conclusions. No new
ledger artifact is required.

### Completion

Use `COMPLETE` when every scoped unit is assessed, decisive questions are resolved
and evidence is current; otherwise use `INCOMPLETE`, retaining established findings.
Completion describes the review, not a defect-free implementation: a supported
finding may await repair. A complete review without findings says
`No correctness issues found in scope.`
