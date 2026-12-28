---
name: lead-unit-by-unit
description: For Lead when the user asks to implement an accepted Change Contract. An ordinary accepted plan does not trigger this workflow.
---

# Lead Unit By Unit

Lead sets `PLAN_FILE` to the absolute path of the accepted formal Change
Contract. An ordinary plan or to-do list is insufficient.

Use this skill directly from context until compaction. Limit searches to project sources and documentation.
Within `.agents/`, open only the paths specified by the current Lead step.
Delegated agents load their own instructions.

## Start With A Goal

For review or status only, return the requested assessment without starting a Goal or advancing the plan.

Before implementation, ensure this thread has an active `/goal` for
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
  units and commits. Each `worker` owns local implementation, fixes and unit review.
- Delegate by repository-local role name. Send assignments and handoffs
  directly in the agent message. Keep them out of the lead chat
  and out of files, including temporary files.
- Spawn every `worker` (including recovery), `reviewer` and
  `lead_code_reviewer` with `fork_turns="none"`.
- While idle with agents pending, use `wait_agent(timeout_ms=600000)`.
  Reserve interim agent messages for blockers, decisions and task changes.
- Retain each unit's `worker` through final repairs. Resume completed agents
  with `followup_task`. Use `send_message` only while they run.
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
assignment, tree state, changed files and remaining task. Pass available
verification evidence, zones, reviewer IDs, findings and dispositions.
Preserve the approved write scope and architectural decisions. The replacement
rechecks only unconfirmed or invalidated results.

## Evidence And Contract Boundary

Use Serena LSP under the [repository inspection rules](../../rules/repository-inspection.md)
to establish code relationships for implementation.

Read the accepted plan and linked design or research before dispatch.
The `worker` derives verification obligations directly from the contract.
Unit reviewers check evidence completeness and correctness against those obligations.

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
against the rest of that artifact. For later edits apply the `AGENTS.md` re-review rule.
After approval, tell affected workers to reread the amended obligations
before resuming. Reopen any review affected by the amendment.

Do not use this amendment to change the accepted goal, behavior, owner, boundary,
compatibility, source of truth, implementation scope, or verification beyond the
affected failure family. If any must change, stop and report the contradiction or
missing decision.

## Fix Ownership

Workers resolve local failures autonomously. For issues reaching Lead,
Lead serializes affected units before edits and sends each owning `worker`
only its part, with current `PLAN_FILE`, confirmed defect, owning boundary,
constraints and checks. Never forward raw feedback or silently expand scope.

After each repair, invalidate dependent results. During the Unit Loop, workers
handle any required unit re-review. Lead repeats steps 3–4 for each repair.
From final review through closure, Lead labels assignments as final repairs.
Workers verify these fixes and return them for final review only.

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

3. The worker coordinates unit reviewers through full coverage. Lead waits
   for the worker's handoff, leaving review procedures to reviewers.
   Compare changed paths to scope by name. Confirm all
   reviewers finished, all zones have current full coverage, checks due by review
   passed on the current diff, every finding has a disposition and no dispute
   or blocker remains. Do not repeat unit checks at intake unless repository
   rules explicitly require a separate run by Lead.
   Unresolved review checks override full coverage. Return stale results
   and gaps to the same `worker`. For out-of-scope edits, pause affected
   writers. Lead may authorize that worker to remove only its own unintended
   edits after confirming authorship and preserving others' work.
   For escalated findings, apply [Review Findings](REVIEW-FINDINGS.md).
   Resolve escalations under `Fix Ownership` or `Bounded Contract Amendment`.
4. Once the handoff passes step 3, Lead runs only CI due for this unit via
   `$change-verification`. For code failures, apply `Fix Ownership` and
   repeat steps 3–4. Once all due checks pass, accept and commit the unit
   under repository rules. Record its first and latest commits and recompute
   ready units. Repeat until all are committed.

## Final Review And Closure

After all units are committed, resolve the supplied range once to commit hashes
`BASE` and `END`. If omitted, use the parent of the first implementation commit
and the latest unit or repair commit. Keep `BASE` fixed. Advance `END` after
each repair commit.

Zone planning belongs to `lead_code_reviewer`. Lead assesses its report here.

1. If a final report exists, go to step 2. Otherwise call `lead_code_reviewer`
   using its specified task name, wait timeout and exact template with
   `BASE..END` (both hashes), absolute `PLAN_FILE`, stage `final` and unit results
   including required RED (expected vs actual) or direct evidence references.
   Await the report. Request missing child reports via
   `followup_task` on the same agent.
2. Reuse current dispositions in the task. Count only current coverage by
   child `reviewer` agents. Self-review leaves the zone uncovered.
   For findings needing a decision, apply
   [Review Findings](REVIEW-FINDINGS.md), including
   in partial reports. Apply `Fix Ownership` to blockers and commit each
   verified fix separately. Obtain missing inputs for unresolved checks.
   If still missing, report the blocker and withhold closure.
3. Apply the `AGENTS.md` re-review rule to final zones. For reopened zones,
   resume `lead_code_reviewer` with prior results, dispositions, fix commits
   and new inputs. With full coverage, all findings decided and no disputes
   or blockers, run checks due on `END` (including required CI)
   via `$change-verification`. Proceed only when they pass. For code failures,
   apply `Fix Ownership` and repeat affected steps.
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
   evidence. Redo step 4 only if reopened. Rerun only failed checks or checks whose inputs
   changed. Lead owns lifecycle checks. Bookkeeping alone needs no zone review.
6. Commit lifecycle closure only with current full review coverage and passing
   terminal verification. Prove each completion clause and mark the Goal complete.
