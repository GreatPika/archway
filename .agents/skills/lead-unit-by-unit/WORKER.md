# Contract unit work

## Scope and evidence

Read the accepted contract before acting. For the assigned unit, trace each
`Acceptance Outcome` through all `Verification Matrix` rows whose `Covers`
includes it. Apply each row's witness, evidence surface, pass signal, constraints,
false-positive case and kill signal. Include applicable contract-wide checks
even when listed under another unit. Run each check at its required stage.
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

1. Before any production edit, obtain **all** required reds for the unit,
   including every new or extended durable test and other failing witnesses.
   Separate non-failing baselines and unchanged regressions. A Matrix row
   alone does not require a test.
2. Batch checks only if each expected failure is independently observable.
   Rerun masked or skipped cases separately. Record each command and failure
   under its evidence key.
3. Implement one behavior at a time. Rerun affected checks. One change may
   turn several tests green. Confirm green for each red with the original inputs
   and setup. Count matching verification results toward Matrix obligations
   only on the same code.

For repairs and amendments, apply this order to new or changed obligations
before the corresponding edits. On recovery, verify prior reds against the
same unit, test, behavior, inputs and setup. Never undo working code to force
red or count a later replay as pre-change evidence.

## Durable verification boundary

Respect each row's durable impact and artifact targets. For a new failure
family that may need permanent protection or independent coverage, pause
that part and notify Lead for [Bounded Contract Amendment](SKILL.md#bounded-contract-amendment).

## Completion

Identify the unit. Map evidence keys to results and proof or accessible
references. After fixes, send only updates, including changed files, rerun
commands and results even when still green, and invalidated evidence.
