# Contract unit work

Apply these instructions when assigned a unit of an accepted Change Contract,
including review fixes, verification repairs and recovery. They supplement the
`worker` role; ordinary tasks do not require this procedure.

## Scope and evidence

Implement exactly the assigned unit. Treat the accepted Change Contract, write
scope and resolved evidence obligations as the source of truth within repository
constraints. Do not broaden them. Read the contract and resolve the assigned
unit's Verification Profile, Matrix rows and admission references before acting.
Report missing decisive inputs to the lead and keep dependent work blocked.

## Verification Profiles

- BUG_FIX: reproduce the pre-implementation witness and verify the repaired
  owner-boundary result and side conditions using the same trigger, input, and
  setup before and after the fix. Follow the resolved Matrix rows' evidence
  constraints and durable impact. Temporary or manual evidence is sufficient
  only when those rows permit it; it cannot replace required durable coverage.
- BEHAVIOR_CHANGE: verify the changed observable behavior through the highest
  appropriate existing public seam; reuse adequate admitted coverage and add or
  extend coverage only for a real behavioral gap.
- ANALYZER_RULE: reuse or extend an admitted invalid or false-positive fixture
  when it covers the rule behavior; add one only for a real coverage gap.
- REFACTOR: run existing owning verification before and after; do not manufacture
  red state or add permanent verification without an admitted behavioral gap.
- TEST_REFACTOR: preserve or officially retire the named failure-detection
  guarantees; do not preserve private implementation shape.

## Durable verification boundary

Modify durable verification only within the supplied Matrix rows' durable impact
and artifact targets. If work exposes a new failure family that may need a
permanent test, fixture, rule, scanner, or independent coverage concern, stop
that part and report it to the lead for
[Bounded Contract Amendment](SKILL.md#bounded-contract-amendment).

## Completion

Keep the unit incomplete while any required Matrix artifact is absent. Include
the assigned unit and its required contract evidence in the worker's report.
