---
name: lead-unit-by-unit
description: Use when the user asks to implement an accepted Change Contract. An ordinary accepted plan does not trigger this workflow.
---

# Lead Unit By Unit

Run repository-relative `.agents/` commands from the target repository Git root.

This workflow executes an accepted formal Change Contract. Resolve `PLAN_FILE`
to that artifact before starting; an ordinary plan or to-do list is insufficient.
Apply [Independent Role Dispatch](references/role-dispatch.md) to every worker
and reviewer spawn below, including recovery and contract amendments.
Named roles below denote assignments; the dispatch rule also permits their
clean generic-child fallback when a role is not registered.

## Start With A Goal

Before any implementation action, ensure this thread has an active `/goal` for
the accepted `PLAN_FILE`. If no Goal exists, create it from this objective. If a
different unfinished Goal exists, stop and ask the user to resolve it; do not
replace or reinterpret it. Do not set a token budget unless the user supplied
one.

```text
/goal Execute the accepted Change Contract at PLAN_FILE completely, unit by
unit, through verified lifecycle closure.

Own the outcome of the entire contract. Before dispatching each unit or review
fix, choose the best defensible owner-level path: the simplest architecture-clean
solution that fully satisfies the contract, preserves compatibility and shared
invariants, and meets the resolved evidence obligations. Give the unit_worker
concrete direction while retaining every architectural and cross-unit decision.

Spawn every `unit_worker`, `code_reviewer`, and `lead_code_reviewer` with
`fork_turns="none"`. They must start with a clean context and must not inherit
this chat's history; this includes a recovery `unit_worker`. Do not print
handoffs or assignments in the lead chat. Send them directly to the target
`unit_worker`, `code_reviewer` or `lead_code_reviewer`.

Before each review, measure the diff by added and deleted lines. Assign about
800 changed lines per code_reviewer, allowing up to 900 to preserve logical
boundaries. Split larger diffs into logical zones and spawn one code_reviewer
per zone. Cover every changed line and assign cross-zone interactions explicitly.

For final review, have lead_code_reviewer partition the entire committed diff,
spawn code_reviewers for its zones, and consolidate and deduplicate their
verified findings before reporting to the lead agent. Route accepted blocking
findings to the responsible unit workers.

Repeat review only for zones with findings and zones affected by fixes. A zone
with no findings needs no further review while its code and relevant
dependencies remain unchanged. Preserve zone boundaries, reviewed revisions,
findings, and dispositions across passes so unchanged zones retain their review
results. Findings already rejected or accepted as advisory do not by themselves
require another pass.

Analyze every review finding through [$receiving-code-review](../receiving-code-review/SKILL.md) before
making a decision or instructing a worker. For every accepted blocking finding,
give the worker a concrete owner-level resolution rather than raw review text:
the problem class, owning boundary or module, required fix level, constraints,
first inspection targets, and verification to rerun.

Do not expand the contract or spend effort on speculative or practically
unreachable edge cases. Size the work to the demonstrated risk, expected
frequency, impact, and maintenance cost; do not pursue formal perfection.

Follow the target project's performance constraints. Inspect expected data sizes and hot paths before accepting repeated scans or costly operations; choose the simplest complexity that meets those constraints.

Complete only after every unit is separately committed with current
verification, every zone of the full committed range has current final review
coverage, every finding is dispositioned, terminal change-verification
passes, and the plan is moved to history.

If the contract conflicts with repository authorities or no defensible in-scope
path remains, stop with the evidence, attempted paths, exact blocker, and the
decision needed to continue.
```

Keep this Goal active until `Final Review And Closure` proves every completion clause.

## Invariants

- Keep one active `unit_worker` per active unit for implementation, review
  fixes, verification repairs, and unit-attributable final fixes. Keep each
  agent id.
- Schedule units from their `Depends On` DAG. Run ready units in parallel only
  when every dependency is committed and their write scopes, generated or
  shared artifacts, changed owners and public surfaces, verification inputs,
  results and side effects, and required decisions are independent. If
  independence is not established, run them sequentially.
- Because workers share one working tree, never allow overlapping writes.
  Freeze a unit while each review pass is running; only its worker may change it
  between passes for accepted fixes. Serialize staging and commits with explicit
  unit-owned paths, and recompute safe concurrency after every fix or commit.
- Prefer the registered `unit_worker` role. When it is unavailable, dispatch a
  clean generic child under Independent Role Dispatch with the same unit,
  write scope, evidence obligations, and recovery continuity.
- Verify any alternative proposed by the worker and send an accept-or-reject
  decision with rationale before work diverges from the approved direction.
- Use fresh zone reviewers and a fresh `lead_code_reviewer` for each final pass.
  Pass prior zone results explicitly; a fresh agent does not invalidate them.
- Implement directly only for an unavoidable integration fix with no single
  unit owner, and state why it could not stay with a unit worker.

Handle worker recovery without asking the user for an operational decision. If
a unit worker is unavailable, resume it when possible. If it is deleted or
unrecoverable, spawn one recovery `unit_worker` with the plan, unit number,
working-tree state, changed files, verification state, reviewer findings, and
exact remaining task. It becomes the unit's only active worker.

## Evidence And Contract Boundary

Before assigning work, read the accepted plan and linked design or research
artifacts. For every unchecked unit, resolve its `Verification Profile` and
`Acceptance Outcomes` through the covering `Verification Matrix` rows to their
evidence and `Permanent Artifact Admissions` entries. Supply the witness,
evidence surface, pass signal, constraints, durable impact, artifact target, and
admission references as that unit's evidence obligations.

If repository evidence invalidates the contract's implementation assumptions or
the contract conflicts with mandatory repository constraints, stop with file-level
evidence. The accepted change to current behavior is not itself a conflict.
For structural work, follow the target repository's current owners and gates;
the implementation cannot amend accepted scope. Do not otherwise rewrite the
contract while implementing.

### Bounded Contract Amendment

When implementation exposes a new failure family that may require a permanent
test, fixture, structural rule, source scanner, or independent coverage concern,
require the worker to stop that part and report it. Verify the failure mode and
update only:

- the affected Acceptance Outcome, split only for an independent guarantee;
- its existing or new `Verification Matrix` row;
- the central admission entry required by `ADD` or `EXTEND_COVERAGE`.

Preserve the lookup from outcome through Matrix evidence to admission. Before
work resumes, run the contract linter and obtain one complete `PASS` from a fresh
`contract_reviewer` against the amended contract, its declared sources, and every
source explicitly named by the user. Any contract edit invalidates that verdict.

Do not use this amendment to change the accepted goal, behavior, owner, boundary,
compatibility, source of truth, implementation scope, or verification beyond the
affected failure family. If any must change, stop and report the contradiction or
missing decision.

## Review Finding Protocol

Before any implementation, worker instruction, or integration fix for a review
finding, use **REQUIRED SUB-SKILL:**
[$receiving-code-review](../receiving-code-review/SKILL.md) and apply its
read-understand-verify-evaluate sequence. If it is unavailable, stop at this gate.

Give every individual finding in each reviewer report exactly one disposition:

- `ACCEPTED_BLOCKING`: a confirmed contract, correctness, security,
  compatibility, reliability, diff-introduced maintainability,
  required-evidence, or stable-invariant defect;
- `ACCEPTED_ADVISORY`: a concrete improvement not required for safe completion;
- `REJECTED`: an unverified report, equivalent valid implementation, style or
  private-shape preference, speculative hardening, duplicate, unsupported debt,
  or permanent-artifact request without its required admission evidence.

Never derive blocking status from priority. Accept a permanent-artifact request
only with a concrete failure mode and, when `Permanent artifact required` is
`yes`, an `Admission basis` naming the exact existing admission key or exact
missing/incorrect admission. Omit that basis when the field is `no`.

```text
Admission basis: `<existing-admission-key>`
```

For every `ACCEPTED_BLOCKING` finding, choose the best defensible owner-level fix
path. Record the restated requirement, evidence checked, technical verdict,
owning level, rejected local-patch option when relevant, and verification to
rerun. Then send the responsible worker a step-by-step instruction containing
the problem class, owning boundary or module, required fix level, constraints,
first inspection targets, and verification. Never send raw reviewer feedback as
the work instruction.

Do not implement `ACCEPTED_ADVISORY` or `REJECTED` findings merely to close the
review. Do not reject a concrete, evidence-backed, durable report solely for
being outside the contract. Route it through `Finding disposition` in
`$change-verification`, deduplicate it, or record it in
`docs/planning/FOLLOW_UPS.md` without interrupting the unit.

## Unit Loop

Track progress and commits in the task; reconcile them with repository evidence
on recovery. Plan checkboxes are updated only during final closure.

For the ready units not yet implemented, verified, reviewed, and committed,
select a safely independent set under `Invariants`; a set of one is the required
fallback:

1. Confirm each unit's boundary and resolved evidence obligations. Choose the
   owner-level implementation path required by the active Goal and convert it
   into concrete first steps. Do not delegate architectural or cross-unit
   decisions.
2. Spawn one repository-local `unit_worker` per selected unit and keep each
   agent id. Dispatch each dynamic assignment using the absolute plan path for
   `PLAN_FILE`:

```text
Implement unit N from PLAN_FILE.

Write scope: WRITE_SCOPE
Evidence obligations: RESOLVED_PROFILE_OUTCOMES_MATRIX_AND_ADMISSIONS
Implementation direction: OWNER_LEVEL_PATH_AND_FIRST_STEPS

Use the contract as the source of truth. Do not commit. Report changed files,
verification commands and results, and residual risks or blockers.
```

3. Intake each unit only for coordination: compare its report, files,
   verification, and evidence with the unit boundary. Return wrong scope,
   missing evidence, unreported blockers, or incomplete work to the same worker.
   Do not perform a full code review during intake; preserve independent review.
   If a new failure family appears, use `Bounded Contract Amendment`. Run local
   verification here only when the worker's evidence is missing, stale, or
   needed for a trustworthy tree.
4. Freeze that unit's files, then measure and partition its diff as required by
   the Goal. Reviews for independent units may run in parallel. Spawn a fresh
   `code_reviewer` per zone with `fork_turns="none"`, using
   `review unit N against PLAN_FILE` plus the explicit zone boundary, relevant
   cross-zone interactions, and instruction to return all findings for that
   zone. Use the absolute plan path. Consolidate and deduplicate the reports.
5. Apply `Review Finding Protocol`. Send every accepted blocker to the same unit
   worker at the correct owning level, then rerun affected verification. After
   implementation changes, identify zones requiring another pass under the Goal,
   remeasure their diffs, and spawn fresh zone reviewers with the prior findings
   and dispositions. Retain unaffected zones' results. Repeat until all zones
   have current coverage and no unresolved `ACCEPTED_BLOCKING` finding remains.
   If a fix would cross another active unit's boundary, stop concurrent work at
   that boundary and serialize the affected units.
6. Commit units that completed steps 3–5 one at a time, using only explicit
   unit-owned paths, after required verification passes on the latest code and
   no accepted blocker remains. Use repository commit rules. Record each unit's
   first implementation commit and latest commit.

After every fix or commit, recompute the ready independent set from the DAG and
current working tree.

## Final Review And Closure

After all units are committed:

1. Set `START_COMMIT` to the first unit implementation commit and `END_COMMIT` to
   the latest commit containing all unit work. Spawn one fresh
   `lead_code_reviewer` with `fork_turns="none"`, using:
   `review all unit commits together from START_COMMIT to END_COMMIT against PLAN_FILE`
   Include the Goal's sizing, delegation, and repeat-review rules and the
   Independent Role Dispatch reference explicitly.
   The review range is `START_COMMIT^..END_COMMIT`. Require
   verified, deduplicated findings and each zone's boundary, reviewed revision,
   and result, including zones with no findings. Keep this coordination state
   in the task; do not create a permanent review ledger.
2. Apply `Review Finding Protocol`. Route a unit-attributable blocker to that
   unit's active worker, using worker recovery when required. Handle a genuinely
   cross-unit fix yourself only when it has no single unit owner. Commit each
   accepted final fix in a follow-up commit after affected verification passes.
3. After implementation changes, keep `START_COMMIT` fixed, advance `END_COMMIT`
   through every fix commit, and spawn a fresh `lead_code_reviewer` with the
   updated range, prior zone results, finding dispositions, and fix commits.
   Apply the Goal's repeat-review rules until every zone has current coverage
   and no unresolved `ACCEPTED_BLOCKING` finding remains.
4. Only after the latest final review and all required evidence pass, mark all
   implemented units complete and move the plan with the same filename from
   `docs/planning/plans/` to `docs/history/plans/`. Do not edit
   `docs/planning/README.md` unless its canonical map needs correction. Move a
   linked active design to `docs/history/designs/` with the same filename only
   when its own lifecycle is complete. Resumed work starts a new dated active
   contract or design.
5. Use [$change-verification](../change-verification/SKILL.md) on the terminal state,
   including `python3 .agents/scripts/verify_artifacts.py --root .`
   for artifact placement, index links, and lifecycle routes. Route required fixes
   through the same worker ownership and `Review Finding Protocol`. If a repair
   changes implementation, tests, or other reviewed evidence, commit the repair,
   advance `END_COMMIT`, and repeat steps 2–3 for affected zones before rerunning
   terminal verification. After the move, use the history path as `PLAN_FILE`.
   Pure lifecycle bookkeeping needs its owning verification. Commit the verified
   lifecycle closure only after current review coverage and terminal verification
   pass. Then prove every completion clause in the active Goal and mark it complete.
