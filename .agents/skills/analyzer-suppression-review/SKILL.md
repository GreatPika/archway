---
name: analyzer-suppression-review
description: Review whether static-analysis suppressions, including lint and metric exceptions, are justified in changes or a scoped audit.
---

# Analyzer Suppression Review

Review suppressions read-only. Read [Static analysis](../../rules/static-analysis.md)
for the shared exception rules. Use diagnostics and measurements as evidence for
suppression decisions.

## Scope

- **Changes:** review suppressions present in the target that are added, changed
  or affected by the comparison, including existing exceptions whose code changed.
- **Audit:** review every static-analysis suppression affecting the requested scope.

Honor an explicit mode. Otherwise use Changes for a diff, unit, commit range or
comparison; Audit for files, directories or symbols; Changes when neither is
supplied. Changes without a target compares HEAD with staged, unstaged and
untracked changes. Resolve other comparison endpoints before reviewing; ask the
caller about missing or contradictory inputs. Audit requires a scope.

## Review

1. Inventory controls suppressing diagnostics or metric measurements in source,
   inherited configuration, command/build options, baselines and server-side
   exceptions affecting the scope, even when reports hide them. Distinguish
   exceptions from ordinary project rule selection. Resolve the analyzer/version,
   native rule/metric identifier, actual scope and effect, and project exception
   requirements. Consult installed-version help or official documentation for
   uncertain tool semantics. Record the source, policy and report state.
2. Apply every relevant shared rule to each suppression. Read its affected
   declaration or file in full. Use Serena LSP to trace the invariants and
   consumers needed to test the reason under the
   [repository inspection rules](../../rules/repository-inspection.md).
   Test it against code, tool behavior and project decisions. A rationale's
   presence is not proof that it is true. Use matching reports or supported
   read-only checks when needed to establish its effect or continued need. Keep
   native definitions and thresholds; missing evidence leaves the decision unresolved.
   Unrelated unsuppressed diagnostics are outside this review.
3. Confirm that source, policy and evidence still match the reviewed state.

## Output

Report mode, scope, comparison for Changes, reviewed state and evidence sources.
In Changes, record removed controls separately from current exception decisions.
For each suppression in the reviewed state, give its location, affected rule/metric
and scope, stated reason, supporting or contradicting evidence, and one decision:

- **JUSTIFIED:** necessity, reason and scope are supported and satisfy the rules.
- **UNJUSTIFIED:** evidence establishes an unnecessary, invalid, undocumented
  or overbroad exception; name the violated rule and correction direction.
- **UNRESOLVED:** identify missing evidence or the required caller decision.

Use `COMPLETE` when the scoped inventory is complete, every suppression has a
resolved decision against unchanged evidence, and removed controls are recorded
for Changes. Unjustified suppressions can remain. Otherwise use `INCOMPLETE`
and retain completed decisions.
A complete review with no suppressions says `No analyzer suppressions in scope.`
