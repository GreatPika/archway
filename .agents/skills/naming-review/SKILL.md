---
name: naming-review
description: Review code naming in changes or audit all names in a specified scope.
---

# Naming Review

Review code names read-only. Read [Code naming](../../rules/naming.md) before
starting; it defines C1–C8 and the applicable naming authorities.

## Scope

Use the explicit naming request or coordinator assignment:

- **Changes:** check names affected by the assigned diff, unit or commit range,
  including filenames, names whose meaning changed, and retired public or
  boundary-facing names. Include file renames with no changed lines. Resolve
  the comparison base and target before reviewing.
- **Audit:** check every applicable name in the requested files, directories or
  named positions, including unchanged names.

When no mode is requested, use Changes for a diff, unit, commit range or
comparison; use Audit for files, directories or named positions without a
comparison. If neither mode nor target is supplied, use Changes. Changes without
a target uses current uncommitted changes; Audit without a scope requires
clarification. Ask the caller to resolve missing or contradictory scope or
comparison inputs.

## Review

1. Record the reviewed revision or working-tree state and inventory the scoped
   names under C8. Locate declarations and references with Serena LSP under the
   [repository inspection rules](../../rules/repository-inspection.md). Treat
   distinct declarations or bindings with identical spellings as separate
   positions.
2. Apply every applicable C1–C8 criterion to each position. When a naming decision
   depends on resolving a conflict between intended and implemented behavior,
   or on a structure decision, send the evidence and question to the caller.
   Continue independent naming checks.
3. Before reporting, check that the scoped source still matches the reviewed
   state.

## Output

Report mode, scope, comparison for Changes, reviewed revision or working-tree
state, and `COMPLETE` or `INCOMPLETE`. Use `COMPLETE` only when every scoped
position has an evidence-backed naming decision and the reviewed state remains
unchanged. Otherwise identify unresolved positions, missing evidence or caller
decisions, retaining completed results.

For each reported resolved position, give its location, current name, applicable
C-rule and concrete rationale. Mark optional improvements as such. Identify
filename-only issues by path or rename entry.

- **Changes:** list naming violations and optional improvements with a proposed
  name or fix direction; omit the KEEP inventory. A complete review without
  recommendations says `No naming changes recommended.`
- **Audit:** return C8's full inventory, using `KEEP`/`RENAME` for resolved
  positions and a proposed name for each rename.
