---
name: receiving-code-review
description: Use when evaluating review findings before accepting, rejecting or implementing suggested changes.
---

# Receiving Code Review

Read the full review before editing. Assess each finding separately from its proposed fix.

- Check the requirement against current behavior. Reuse current evidence and
  verify missing or conflicting facts at the source. Trace code with Serena LSP
  under the [repository inspection rules](../../rules/repository-inspection.md).
- Consider why the behavior exists, affected callers (including dynamic and
  external consumers), compatibility and side effects. For each unconfirmed finding,
  report the evidence without editing. If none are confirmed, stop there.
- Resolve uncertainties that affect the decision. If evidence is unavailable
  or a suggestion conflicts with a user decision, pause the affected work
  and seek clarification. Continue independent work.

When fixes are authorized, address blockers first. Group findings by root
cause, make the smallest correction in scope and verify each fix and affected
behavior under the active workflow. Reassess decisions when evidence changes.

Outside contracts, workers return verified fixes to the caller.
If review was delegated outside contracts and `AGENTS.md` requires re-review,
the caller must resume the original reviewer or dispatcher via `followup_task`
and await its verdict before completion, even for the caller's own fixes.
