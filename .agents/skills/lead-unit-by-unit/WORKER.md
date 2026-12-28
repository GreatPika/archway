# Contract unit work

You own implementation and unit review. A unit is ready for Lead only after
independent `reviewer` agents finish reviewing it.

## Scope and evidence

Read the accepted contract before acting. For the assigned unit, trace each
`Acceptance Outcome` through all `Verification Matrix` rows whose `Covers`
includes it. Apply each row's witness, evidence surface, pass signal, constraints,
false-positive case and kill signal. Include applicable contract-wide checks
even when listed under another unit. Run local checks at their required stage.
Resolve `Permanent Artifact Admissions`.
Recheck affected rows after amendments.

## Verification Profiles

Apply the unit's `Verification Profile`. For profiles omitted below, use the matching
[profile rule](../change-contract/references/contract-rules.md#7-profile-rules).

- BUG_FIX: verify the repaired owner boundary and side conditions. Temporary
  or manual proof requires Matrix permission and cannot replace required coverage.
- BEHAVIOR_CHANGE: demonstrate missing then changed behavior through the highest
  appropriate existing public seam.
- ANALYZER_RULE: prefer existing admitted fixtures. Cover accepted, rejected
  and false-positive cases at the central owner. Add fixtures only for gaps.
- REFACTOR: expand permanent coverage only for an admitted behavioral gap.
- TEST_REFACTOR: preserve, transfer or officially retire detection guarantees
  without locking private implementation.

## Contract Test Order

Before implementation, map every required observation and side condition
to a concrete check under its evidence key. Identify which must fail.

1. If an approved API is absent, first add only a stub preserving old behavior.
   A missing API error (e.g. `AttributeError`) means setup is incomplete.
   Run tests against the callable API. Obtain **all** required behavioral
   reds (expected vs actual) before implementing any behavior.
   Include every new or extended durable test and other failing witnesses.
   Separate non-failing baselines and unchanged regressions. A Matrix row
   alone does not require a test.
2. Batch checks only if each expected failure is independently observable.
   Rerun masked or skipped cases separately. Record each command and failure
   (expected vs actual) under its evidence key.
3. Implement one behavior at a time. Rerun affected checks. One change may
   turn several tests green. Confirm green for each red with the original inputs
   and setup. Use one run for GREEN, Matrix and unit verification where
   it shows each required result on the same code.

For repairs and amendments, apply this order to new or changed obligations
before the corresponding edits. Verify prior reds against the same unit,
test, behavior, inputs and setup. Never undo working code to force red.

If a required red was missed, record the TDD deviation. Export the actual
pre-change revision to a separate temporary directory. Run the current test
there, then on current code with identical inputs and setup. Investigate an
unexpected pass. Send the revision, command, observed failure and green to
Unit Review as recovered behavioral evidence only. A replay never proves
test order.

## Durable verification boundary

Respect each row's durable impact and artifact targets. For a new failure
family that may need permanent protection or independent coverage, pause
that part and notify Lead for a bounded contract amendment.

## Unit Review

Attach results or accessible references to the mapped checks. When Lead labels
an assignment as a final repair, return verified evidence directly to Lead
for final review and skip unit review.

Freeze the full unit diff before `$change-verification`. After fixes, freeze
the updated diff and rerun affected checks.

For initial review, once verification passes, read
`.agents/skills/lead-unit-by-unit/REVIEW-ZONES.md` directly. Measure the
diff, partition it and spawn one `reviewer` per zone with the relevant
evidence, including required red results. Retain each reviewer ID and reuse
it unless unavailable.

After all final reports arrive, handle checks and findings independently.

- Any unresolved check overrides full coverage. Supply missing evidence or decisions.
  Only reviewers open review procedures.
- Only when a finding needs a decision or reassessment, read
  `REVIEW-FINDINGS.md` beside this file. Include findings in partial reports.
  Escalate unresolved disputes and cross-unit issues to Lead.

Fix local blockers and rerun affected checks. For re-review under `AGENTS.md`,
use `followup_task` on the same reviewers once per reopened zone per batch.
Give replacements full assignments.
Require current full coverage, a disposition for every finding and no open
dispute or blocker before handoff.

## Completion

Hand off existing results for unchanged inputs. Only Lead starts or awaits
CI after handoff. Report unit, reviewed state, reviewer IDs, coverage,
decisions, local results, CI due, evidence references and any blockers.
After fixes, send only updates, including changed files, rerun commands and
results even when still green, and invalidated evidence.
