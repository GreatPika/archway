---
name: requirements-review
description: Review implemented work against accepted requirements and assess verification claims in changes or a scoped audit.
---

# Requirements Review

Review the assigned implementation yourself, read-only, for missing,
misunderstood or unauthorized work and misleading verification claims. Include
standalone guardrails, analyzers, CI gates and other verification artifacts.
Review implementation compliance rather than the readiness of a plan or design.

## Scope

- **Changes:** check obligations due for the assigned work and noncompliance
  introduced or worsened by its diff, unit or commit range, including effects on
  consumers. Missing required work is in scope even when its absence predates
  the diff; unrelated pre-existing violations belong to Audit.
- **Audit:** check all applicable obligations for implemented work in the
  requested scope, including unchanged work.

Honor an explicit mode. Otherwise use Changes for a comparison and Audit for
files, directories, implemented features or standalone artifacts; default to
Changes. Resolve the Git repository from the assigned target and run comparison
commands there. Without a target, use the current repository. Changes defaults
to HEAD versus staged,
unstaged and untracked changes, including deletions and renames. An unavailable
comparison is unresolved; establish an empty diff in the target repository
before treating it as empty. Resolve other comparison endpoints and unit boundaries
before reviewing. Include the first named commit when the request defines an
inclusive range. Audit requires a scope. Ask the caller about missing or
contradictory inputs; continue checks whose inputs are settled.

## Review

1. **Establish requirements.** Use the accepted request and amendments,
   applicable project instructions, accepted plans, contracts, designs and owning
   sources. Follow project authority rules. Separate binding decisions from
   examples and proposals. An implementer's report or tests cannot independently
   authorize a change. A formal plan is optional;
   missing or conflicting decisive authority remains unresolved rather than
   becoming an invented requirement.

   **Active plan discovery:** read applicable active plans directly under
   `docs/planning/plans/`, even when no plan path is supplied.

   **Source-of-truth ownership:** before relying on a plan or contract, identify
   the owning source for each affected durable value and inspect relevant
   consumers for manual mirrors,
   including copied inventories and exact-parity validators. The plan or contract
   alone cannot authorize a mirror: an accepted design must establish its distinct
   owner, lifecycle, consumers, invariant and direct verification. Include a
   pre-existing mirror when the reviewed work consumes, preserves, modifies or
   claims to remove it.

   For a governing PikaSkills Change Contract, read the
   [implementation compliance adapter](references/change-contract.md).
2. **Establish coverage.** Inventory every applicable obligation and verification
   claim within the assigned scope. In Changes, inspect the full assigned diff,
   including untracked files, for work outside that inventory. Use Serena LSP
   to trace references and dependencies under the
   [repository inspection rules](../../rules/repository-inspection.md) when
   identifying affected owners, consumers and interactions. Read scoped source
   files and files containing scoped declarations in full, plus governing
   material and relevant implementation or verification evidence. Record their
   revisions or working-tree states. Adjacent work supplies evidence without
   expanding the assignment; future units are not missing current-unit work.
3. **Assess compliance.** Apply the checks below to every scoped obligation and
   claim. Trace it to implementation and admissible evidence, recording
   satisfaction, violation or an unresolved question. Verify implementer claims
   against those sources.
4. **Check freshness.** Before reporting, confirm that decisive requirements,
   implementation and evidence still match their recorded states. Recheck affected
   conclusions when they changed; retain unresolved checks when current evidence
   is unavailable.

## Checks

- **Required outcomes:** verify the promised result and side conditions at the
  owning boundary, including required negative behavior. Find missing,
  partial or differently interpreted work. Check a specific method or exact
  spelling when governing sources require it; otherwise assess the result and
  constraints.
- **Unapproved changes:** identify material behavior, API, ownership or
  compatibility changes outside accepted scope. Supporting work must preserve
  binding outcomes and constraints.
- **Constraints and integration:** check required owners, sources of truth,
  interfaces, compatibility, ordering and dependencies. Follow affected consumers
  to required migration, retirement, cleanup, documentation and source updates;
  file presence alone does not establish integration.
- **Verification claims:** for each verification artifact or claim, identify the
  promised guarantee, concrete failure, independently observable acceptance
  result, misleading pass signal and evidence constraints. Trace the actual work
  and its human or machine consumer. Flag evidence that can pass while its claimed
  result is false, including self-referential checks and negative fixtures that
  bypass the real production or required verification boundary. A deliberately
  limited check is valid when its claim matches that limit. Check useful value
  beyond keeping another checklist green; small or simple artifacts are not
  defects by themselves. Recommend narrowing an overstated claim or obtaining
  the minimum faithful evidence. Permanent additions must satisfy applicable
  project admission rules.
- **Guardrail bounds:** assess a guardrail, analyzer or scanner against its
  source-owned guarantee, invalid state, entrypoints and evidence constraints,
  with or without a formal contract. A limited recognizer is not defective merely
  because it is not a general code analyzer. Require broader parsing, semantic
  analysis or exhaustive recognition only when the stated guarantee claims it
  or cannot hold without it. A bypass within that guarantee is a defect; imagined
  cases outside it do not authorize expanding the guarantee. Private parser shape,
  regexes and fixture spellings do not define semantic scope.
- **Completion claims:** check completion against implemented work and admissible
  evidence at the current stage. Plans and readiness records do not establish
  completed execution. Request the minimum required evidence, without inventing
  a plan, permanent tests or extra bookkeeping.

**Requirement conflicts:** a prescribed mechanism that contradicts its owning
source or cannot establish the required outcome is a requirement or contract
defect. Identify the conflict
and needed authority; leave replacement product or architecture decisions to the
caller. Keep findings tied to binding requirements or demonstrated verification
claims; omit optional recommendations.

## Findings and completion

Each finding names the governing requirement or verification claim and source
location, the actual deviation, its implementation location or missing owning
surface, the affected consumer or concrete consequence, and a correction direction. For absent work,
cite the requirement and expected boundary without inventing a diff line.
Use descriptive titles without severity labels.

A demonstrably unmet evidence obligation is a deviation. Inaccessible evidence
or ambiguous authority is an unresolved check, not proof of a violation.
A supported violation is resolved for review completion; waiting for its repair
or a confirming test does not make it unresolved.

Report mode, scope, comparison for Changes, requirement sources, reviewed state,
coverage, findings and unresolved checks with the evidence or decision needed.
Changes summarizes covered obligations and claims; Audit lists each and its
resulting implementation/evidence trace. Group only obligations or claims sharing the same
basis and conclusion.

Use `COMPLETE` when every scoped obligation and verification claim is assessed,
decisive questions are resolved and reviewed evidence is current; otherwise use
`INCOMPLETE`, retaining established findings. Completion describes the review,
not compliance. A complete
review without findings says `No requirements or verification-claim issues found in scope.`
