---
name: cohesion-review
description: Review code cohesion in changes or a scoped audit.
---

# Cohesion Review

Review read-only. Project architecture, language conventions and placement rules
constrain recommendations.

## Scope

- **Changes:** review units affected by the assigned diff, implementation unit or
  commit range, including additions, deletions, moves and containing boundaries.
  Report only problems introduced or worsened by the comparison.
- **Audit:** review every function/class, file/module and directory in the
  requested scope, including unchanged code.

Honor an explicit mode. Otherwise use Changes for a diff, implementation unit,
commit range or comparison; Audit for files, directories or symbols; Changes when
neither is supplied. Changes without a target compares HEAD with staged, unstaged
and untracked source changes. Resolve other comparison endpoints before reviewing;
ask the caller about missing or contradictory inputs. Audit requires a scope.

## Review

1. Inventory scoped units. Use Serena to locate declarations and trace references,
   callers and dependencies. Read scoped source files and files containing scoped
   functions/classes in full. Inspect relevant project decisions to establish
   responsibilities and interactions.
   Record the revision or working-tree state of source files and supporting
   material as you read them.
   Adjacent code supplies evidence without expanding the assigned scope.
2. Apply the relevant checks below to every scoped unit and its relationships.
   Consult history only to resolve a specific uncertainty.
3. Before reporting, confirm that scoped source and supporting material still
   match their recorded review state.

## Checks

- **Function task focus:** keep branches, data flow and side effects focused on
  one coherent task. Flag unrelated jobs combined merely because they run together.
  Keep multi-step orchestration when its steps serve one caller-visible workflow.
- **Class abstraction cohesion:** group members that implement one abstraction.
  Trace their interactions, data, invariants, lifecycle and clients; flag
  independent member clusters forced to carry each other's dependencies or change
  together. Shared
  fields alone are insufficient evidence; stateless classes and records are valid.
- **Module responsibility boundaries:** group related declarations, including
  companions, and hide implementation decisions behind their owning interface.
  Flag unrelated concerns forced together or duplicated knowledge that makes
  changes spread across owners.
  Ordinary API evolution alone is not fragmentation.
- **Directory and package organization:** group related facets under the project's
  domain, subsystem or architectural layout. Trace consumers and imports to
  establish misplaced responsibilities or package splits that force clients to
  combine fragments of one abstraction. Distinguish package boundaries from physical
  directories; apply the project's test/support layout.

A finding requires source locations, evidence of the responsibility mismatch,
its concrete consequence or change scenario, and a restructuring direction whose
benefit outweighs added interfaces, dependencies and effects on state lifetime
and public compatibility. Consider keeping the current boundary as an alternative.
Mark optional improvements as such. Names, size, metrics and co-change frequency
are investigation signals, not findings by themselves. Textual duplication alone
does not justify a shared abstraction.

## Output

Report mode, scope, comparison for Changes, reviewed state, completion status
and findings.
Audit lists each resolved unit, its responsibility and reason to retain or
restructure it; group only units sharing the same demonstrated decision. Identify
unresolved units, missing evidence or caller decisions separately.

Use `COMPLETE` only when every scoped unit has an evidence-backed cohesion
decision and reviewed material matches its recorded state; otherwise use `INCOMPLETE`,
retaining completed results. A complete review without recommendations says
`No cohesion changes recommended.`
