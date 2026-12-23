---
name: lead-unit-by-unit
description: Use when the user asks to implement an accepted Change Contract. An ordinary accepted plan does not trigger this workflow.
---

# Lead Unit By Unit

Lead sets `PLAN_FILE` to the absolute path of the accepted formal Change
Contract. An ordinary plan or to-do list is insufficient.

## Start With A Goal

Before any implementation action, ensure this thread has an active `/goal` for
the accepted `PLAN_FILE`. If no Goal exists, create it from this objective. If a
different unfinished Goal exists, stop and ask the user to resolve it; do not
replace or reinterpret it. Do not set a token budget unless the user supplied
one.

```text
/goal Execute the accepted Change Contract at PLAN_FILE under $lead-unit-by-unit.
After each compaction, reread .agents/skills/lead-unit-by-unit/SKILL.md in full.
Stay within scope and preserve compatibility and shared invariants. Complete
only after each unit has a separate verified commit, the full committed range
has current full final review coverage, every finding has a disposition, all
blocking findings are resolved, the plan is in history, terminal verification
passes and lifecycle closure is committed.
```

Keep the Goal active through closure. If the contract conflicts with repository
authorities or no defensible in-scope path remains, stop with file-level
evidence, attempted paths, the exact blocker and the decision needed.

## Invariants

- Lead enforces the accepted architecture, sets write scopes and coordinates
  units. The `worker` chooses local implementations and fixes independently.
- Delegate by repository-local role name. Each agent receives its own role
  instructions at launch and loads its own skills as needed. Send assignments
  and handoffs directly in the agent message. Keep them out of the lead chat
  and out of files, including temporary files.
- Spawn every `worker` (including recovery), `code_reviewer` and
  `lead_code_reviewer` with `fork_turns="none"`.
- Retain one `worker` and its id per unit through final repairs.
- Schedule units from their `Depends On` DAG. Run ready units in parallel only
  when every dependency is committed and their write scopes, generated or
  shared artifacts, changed owners and public surfaces, verification inputs,
  results and side effects, and required decisions are independent. Even in
  separate checkouts, wait for a unit's commit before using or overlapping
  its pending changes. If independence is uncertain, run sequentially.
- Never overlap writes or change review inputs during a pass. Only Lead stages
  and commits, serially by explicit owned paths. After each fix or commit,
  recompute ready independent units from the DAG and current tree.
- Resolve cross-unit issues and scope questions within the contract. Verify
  the evidence and explain the decision before affected work resumes.

Handle worker recovery without asking the user for an operational decision. If
a unit worker is unavailable, resume it when possible. If it is deleted or
unrecoverable, spawn one replacement `worker` with the current Unit Loop
assignment, tree state, changed files, verification state, findings, dispositions and
remaining task. Preserve the approved write scope and architectural decisions.

## Evidence And Contract Boundary

Use Serena LSP under the [repository inspection rules](../../rules/repository-inspection.md)
to establish code relationships for implementation.

Read the accepted plan and linked design or research before dispatch.
The `worker` derives verification obligations directly from the contract.
Lead checks coverage at intake.

If evidence invalidates a binding contract assumption, stop affected work
and identify the conflict by file. An accepted behavior change is not itself
a conflict. Amend only as follows.

### Bounded Contract Amendment

When implementation exposes a new failure family that may require a permanent
test, fixture, structural rule, source scanner, or independent coverage concern,
pause only that work. Verify the reported failure mode. If the plan has moved,
first undo only your pending closure edits, restoring the unchecked active plan
and its absolute `PLAN_FILE`. Update only:

- the affected Acceptance Outcome, split only for an independent guarantee;
- its existing or new `Verification Matrix` row;
- the central admission entry required by `ADD` or `EXTEND_COVERAGE`.

Preserve the lookup from outcome through Matrix evidence to admission. Before
work resumes, lint any amended contract. For each edited artifact, get `PASS`
from a fresh `contract_reviewer` for the contract or `design_reviewer` for the
linked design. Send the artifact path and diff for a `consistency-only` review
against the rest of that artifact. Further edits invalidate its verdict.
After approval, tell affected workers to reread the amended obligations
before resuming. Reopen any review affected by the amendment.

Do not use this amendment to change the accepted goal, behavior, owner, boundary,
compatibility, source of truth, implementation scope, or verification beyond the
affected failure family. If any must change, stop and report the contradiction or
missing decision.

## Review Zones

Lead applies these rules to unit diffs. `lead_code_reviewer` applies them to
the entire committed range for final review. Use Serena LSP under the
[repository inspection rules](../../rules/repository-inspection.md) to trace
relationships within and across zones.

- Measure the initial diff and each new or reopened zone by added plus deleted
  lines. For 1–800 lines, use one zone and one reviewer for the entire diff,
  even across unrelated files, commits or units. Above 800, target 800 per
  zone, allowing up to 900 for logical boundaries. Split larger files as needed.
  Cover every changed line once and explicitly assign each cross-zone interaction.
- Spawn a fresh `code_reviewer` per zone requiring review. Supply the absolute
  plan path, stage, unit diff or committed range, zone boundary and interactions.
  Give both size and limit in diff lines (additions + deletions). Include
  relevant evidence or accessible references, new decisions and prior findings
  with dispositions.
- Wait for reviewer completion before accepting coverage or staging changes.
  Apply any corrections from the stop-hook audit.
- Record each zone's boundary, revision or working-tree state, result, full or
  partial coverage, unresolved checks and verified findings, including empty
  results. Consolidate duplicates with all impacts and zone references.
  Lead adds dispositions after evaluating findings.
- Retain unaffected full results and dispositions across reviewer changes.
  Reopen only incomplete zones, zones with blocking findings and zones
  affected by changed code, dependencies, decisions or evidence.
  Advisory or rejected findings alone need no rerun.

## Incomplete Review

Unresolved checks receive no finding disposition. Lead supplies or obtains
missing evidence or decisions from their owners, then reopens the zone.
If blocked, report why and withhold the unit commit or contract closure.

## Review Finding Protocol

Lead applies **REQUIRED SUB-SKILL:** receiving-code-review to each new or
changed finding before deciding or assigning work. Verify shared facts once
per current state. Reassess decisions when their basis changes. Stop if unavailable.

Lead assigns exactly one disposition to every finding received from unit
reviewers or the consolidated final report. Link rejected duplicates to the
original finding.

- `ACCEPTED_BLOCKING`: a confirmed contract, correctness, security,
  compatibility, reliability, diff-introduced maintainability,
  required-evidence, or stable-invariant defect;
- `ACCEPTED_ADVISORY`: a concrete improvement not required for safe completion;
- `REJECTED`: an unverified report, equivalent valid implementation, style or
  private-shape preference, speculative hardening, duplicate, unsupported debt,
  or permanent-artifact request without its required admission evidence.

Never derive blocking status from priority. A permanent-artifact request needs
a concrete failure mode and the exact admission key or specific missing or
incorrect admission. Require no admission basis otherwise.

For each `ACCEPTED_BLOCKING` finding, record the requirement, evidence checked,
technical verdict, owning boundary, rejected local patch when relevant and
verification to rerun.

Do not implement `ACCEPTED_ADVISORY` or `REJECTED` findings merely to close the
review. Do not reject a concrete, evidence-backed, durable report solely for
being outside the contract. Route it through `$change-verification`, deduplicate it, or record it in
`docs/planning/FOLLOW_UPS.md` without interrupting the unit.

## Fix Ownership

Workers resolve local failures autonomously. For review blockers and failures
reaching Lead, serialize affected units before edits. Send each owning `worker`
only its part, with current `PLAN_FILE`, confirmed defect, owning boundary,
constraints and checks. Never forward raw feedback or silently expand scope.

After each repair, invalidate dependent results and repeat intake for affected
obligations. During the Unit Loop, apply steps 4–6 separately to repairs
to committed units. Include those repairs in final review.

## Unit Loop

Track progress and commits in the task. On recovery, reconcile them with the
working tree and commit history, then resume the pending step. Plan checkboxes
stay unchanged until final closure.

1. Select ready units that are neither assigned nor committed. Confirm each
   write scope.
2. Spawn one `worker` per unit. The entire initial message is this single line.
   Substitute only the unit number, absolute contract path and writable paths.

   ```text
   Implement unit N from PLAN_FILE within WRITE_SCOPE. Do not commit.
   ```

3. At intake, check changed files against scope and reported evidence against
   the unit's current profile, outcomes, covering Matrix rows and admissions.
   Return omissions to the same `worker`. For out-of-scope edits, pause
   affected writers. Lead may authorize that `worker` to remove only its own
   unintended edits after confirming authorship and preserving others' work.
   Resolve blockers under `Fix Ownership` or `Bounded Contract Amendment`.
   Withhold review until intake passes.
   Leave code review to independent reviewers. Rerun checks yourself only
   when needed to establish a trustworthy tree.
4. Freeze the unit's files. Apply `Review Zones` to review the unit's changes
   against `PLAN_FILE`. Independent units may undergo review in parallel.
5. Apply `Incomplete Review`, `Review Finding Protocol` and `Fix Ownership`.
   Repeat steps 4–5 only for incomplete or affected zones.
6. Commit each unit under repository rules only after verification passes on
   the latest code, all zones have current full coverage and no blocker remains.
   Record the unit's first and latest commits. Continue until all units are committed.

## Final Review And Closure

After all units are committed, fix `START_COMMIT` at the first implementation
commit. Set `END_COMMIT` to the latest unit or repair commit and advance it
through each subsequent fix commit.

1. Spawn a fresh `lead_code_reviewer` for each pass. Cover the entire range
   on the first pass. Supply the current stage and relevant evidence or
   accessible references. On repeat passes include prior zone results, dispositions,
   fix commits and new evidence or decisions. Keep these records in the task
   without a permanent review ledger.

   ```text
   Review START_COMMIT^..END_COMMIT against PLAN_FILE.
   Apply Review Zones in .agents/skills/lead-unit-by-unit/SKILL.md.
   Return verified findings and coverage for every zone.
   ```

2. Apply `Incomplete Review`, `Review Finding Protocol` and `Fix Ownership`.
   Commit each verified fix separately.
3. Repeat steps 1–2 for incomplete or affected zones until all zones have
   current full coverage, all evidence due at this stage passes and no blocker remains.
4. Mark the units complete and move the plan from `docs/planning/plans/`
   to `docs/history/plans/` under the same filename. Immediately update
   `PLAN_FILE` to its absolute history path and use it in all further assignments,
   including repairs by existing workers. Do not edit
   `docs/planning/README.md` or move a linked active design unless its own
   lifecycle is complete.
5. Run `$change-verification` on the terminal state. Use its matching results
   for the `Verification Gate` and check remaining obligations. Apply
   `Fix Ownership` to failures. Commit verified repairs separately from
   pending closure. Repeat steps 1–3 for zones affected by repairs or new
   evidence. Redo step 4 only if reopened. Repeat terminal verification after
   failures or changes. Lead owns lifecycle checks. Bookkeeping alone needs no zone review.
6. Commit lifecycle closure only with current full review coverage and passing
   terminal verification. Prove each completion clause and mark the Goal complete.
