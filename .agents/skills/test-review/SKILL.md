---
name: test-review
description: Review test changes or audit tests and their supporting proof within a specified scope.
---

# Test Review

Review the assigned test protection yourself, read-only. Return evidence-backed
findings and correction directions; the caller owns edits and execution needed
to resolve missing evidence.

## Scope

- **Changes:** review defects introduced or worsened by the assigned diff, unit
  or commit range, and verification obligations due for that work. Missing required
  proof is in scope even when its absence predates the diff. Unrelated existing
  problems belong to Audit, not findings against the change.
- **Audit:** assess every test and protection obligation in the requested scope,
  including unchanged tests and materially different parameter-row guarantees.

Honor an explicit mode. Otherwise use Changes for a comparison, unit or commit
range; Audit for files, directories or test owners without a comparison; Changes
when neither is supplied. Resolve the Git repository from the assigned target
and run comparison/state commands there; otherwise use the current repository.
Changes defaults to HEAD versus staged, unstaged and untracked changes, including
renames and deletions. Resolve other endpoints and unit boundaries first; include
the first named commit in an explicitly inclusive range. An unavailable comparison
is unresolved, not empty. Audit requires a scope. Bring missing or conflicting
inputs to the caller while continuing independent checks.

## Review

1. **Establish obligations.** Read root and scoped project instructions, accepted
   requirements and verification policy. Read `.agents/rules/testing.md`
   directly from the target repository root.
   For TDD, check [public seams](../tdd/SKILL.md#seams-where-tests-go),
   [observations](../tdd/tests.md) and [mocking](../tdd/mocking.md).
   A governing Change Contract owns its
   outcomes, Matrix evidence, durable impact and admissions; a review cannot
   silently expand or retire them.
2. **Establish coverage.** Inspect the full assigned diff in Changes, including
   production-only changes, and identify affected outcomes, tests and overlapping
   protection. In Audit, inventory the complete assigned surface. Read scoped
   tests, including parameter tables, then relevant
   production owners, entrypoints, callers, callees and sibling implementations.
   Inspect dependency sources/types for dependency-backed claims, relevant CI
   routing and history that explains disputed protection or support. Trace code
   with Serena LSP under the
   [repository inspection rules](../../rules/repository-inspection.md).
   Adjacent tests supply evidence without becoming a whole-suite audit. Record
   decisive source states.
3. **Assess protection.** Apply every relevant check below. Record each assigned
   test or coherent family, its protected failure, evidence and supported
   disposition, or the decisive unresolved question. Group only matching guarantees
   and conclusions. Inspect credible missing protection for the assigned outcome
   even when no test changed; locate the gap before proposing permanent coverage.
4. **Check freshness.** Confirm decisive source and evidence states before
   reporting; recheck conclusions affected by changes. Source inspection can
   settle a claim when it directly observes the contract. Return required runtime
   checks to the caller when available evidence cannot establish the result.

## Checks

- **Protection value:** apply the shared value assessment to each materially
  different guarantee. Distinguish useful protection, overlapping proof and
  incidental assertions. Establish retained value before recommending stronger
  assertions or permanent expansion.
- **Outcome-proof fit:** identify the claim, concrete false state and independent
  observable result. Trace what the assertions actually detect. Flag tests that
  stay green while the claimed result is false, expectations derived from the
  implementation under test, or names claiming more than the scenario exercises.
- **Boundary and fixture fidelity:** trace the real production path, dependency
  behavior and data being observed. Check that fixtures or mocks do not supply
  the result the owner should produce, negative cases reach the intended guard,
  and persistence is observed in the store the path uses. Check relevant state
  isolation, cleanup, time and ordering assumptions; interactions are valid proof
  when they are the promised boundary result.
- **Fixture quarantine:** keep fixture-only names, values, schemas, declarations
  and data in project-approved test or fixture locations. Flag their addition to
  production sources of truth unless accepted requirements make them durable
  product or API data. A test's need for a passing example does not authorize
  changing product truth.
- **Contract coverage:** check required outcomes, side conditions and credible
  failure paths within the assignment. Find missing or misleading proof, including
  required negative, lifecycle or integration guarantees. A neighboring green
  suite or source-presence check does not establish an unrelated result. A gap
  alone does not authorize a new permanent artifact.
- **Behavioral RED (BUG_FIX, BEHAVIOR_CHANGE):** Match each required public
  observation to the reported pre-implementation failure (expected vs actual).
  The tested intermediate state can differ from the base commit.
  If only a missing API error (`AttributeError`) preceded implementation,
  report RED as Unchecked even if a later stub replay fails the assertion.
  A behavioral failure on a stub preserving old behavior counts only when
  observed before implementation. Accept Matrix-approved manual or temporary
  proof without an assertion.
  Verify GREEN with identical trigger, inputs and setup. For a missed RED,
  independently verify the same check failed as intended on an isolated copy
  of the actual pre-change code. Accept this evidence for behavioral coverage
  and retain the TDD deviation. Without proof report
  `Unchecked: <evidence key> — missing behavioral RED` and partial coverage.
- **Coupling and support:** distinguish independent API, source, byte or data
  contracts from private implementation choices. Check duplicate protection and
  unnecessary test-only exports, wrappers, globals, fixtures or production paths.
  Absence of in-repository callers does not prove a public surface is unused.
  Recommend the cheapest faithful owner boundary and account for effects on
  retained guarantees, support and compatibility.

## Findings and completion

### Finding evidence

Report every supported in-scope test-protection defect. Group findings by the
same proof/value defect; use production failures as evidence for that defect.
Each finding gives the named check,
test/parameter location or missing owning surface, promised contract or failure
and affected consumer, decisive source/evidence, actual detection or value gap,
and correction direction with needed verification. Use descriptive titles without
severity labels. Keep proposed decisions distinct from changes already performed.

### Coverage findings

For coverage gaps, state the minimum direct evidence, whether permanent protection
is needed and its owner. Justify any permanent addition under the testing rules.
Under a governing contract, cite outcome/evidence keys and
the applicable admission, or the exact missing/incorrect row or admission; never
invent keys or silently amend scope. Unknown protection is not permission to
delete, strengthen or add tests. A baseline failure can indicate a product defect;
establish its cause instead of treating the failing test as disposable.

### Review report

Report mode, scope, comparison for Changes, governing sources, reviewed state,
coverage, findings and unresolved checks with the evidence or decision needed.
Changes summarizes assessed protection; Audit accounts for every assigned test
or justified family and its evidence-backed disposition. No separate ledger file
is required for ordinary review.

### Completion

Coverage is full when all assigned tests and obligations are assessed, decisive
questions are resolved and evidence is current. Otherwise list the remaining
checks, retaining established findings. Findings may await repair.
With full coverage and no findings, say so.

## Explicit subsystem cleanup

For an explicitly assigned whole-subsystem pruning task, the caller follows
[the campaign procedure](CAMPAIGN.md). Review workers return their assessments
and never enter its editing stages. A broad Audit alone does not request cleanup.
