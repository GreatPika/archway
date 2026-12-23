# Implementation compliance under a Change Contract

Use this adapter only when a PikaSkills Change Contract governs the reviewed
implementation. The [Change Contract rules](../../change-contract/references/contract-rules.md)
own field meanings; apply them to actual work and evidence without entering
contract authoring or terminal contract review.

## Contract constraints versus accepted decisions

Check the accepted design and source decisions behind binding contract
obligations, including prescribed methods. Private mechanism choices in the
contract require authority from an accepted source decision or existing owner;
they do not define semantic scope by themselves. A conflicting or unauthorized
obligation blocks dependent conclusions; identify the source or contract defect
and continue independent
requirements.

## Implementation trace

- **Decision and outcome coverage:** follow applicable `Decision Trace` decisions
  and exclusions through the unit boundary and acceptance outcome key to resolved
  `Verification Matrix` evidence.
  Check the actual result, side conditions, verification owner, acceptance oracle,
  evidence constraints and any architecture-required verification seam.
- **Guardrail scope:** use the stated invalid state, invariant and consumer as
  semantic scope.
- **Permanent verification admission:** compare permanent verification changes
  with each row's durable impact and artifact target. For new or expanded
  coverage, resolve the semantic admission
  key and check the admission's completeness and fit under the canonical rules.
  Report the exact missing or incorrect row/admission rather than inventing one.
- **Coverage amendment boundaries:** a coverage amendment changes only affected
  outcomes, corresponding Matrix rows and admissions; it does not authorize
  changes to accepted behavior, ownership,
  boundaries, source of truth, compatibility or implementation scope.
- **Verification profiles and gates:** check the governing `Profile`, unit
  `Verification Profile` obligations and cross-unit gate evidence, including
  migration and retirement order. Review outcome obligations even when no test
  or proof file changed. Planning and readiness records do not establish that
  implementation or execution evidence exists.

## Review stage

**Stage selection:** resolve the stage from the assignment and governing workflow.
If those leave it ambiguous, ask the caller and retain stage-dependent checks as
unresolved.

- **Unit review boundaries:** enforce the current unit's boundary and prerequisites.
  Flag premature completion of future work. Pre-commit unit review requires
  neither unit checkbox updates nor extra evidence blocks or bookkeeping commits.
- **Final-range completion:** verify required unit completion and plan closure
  against implemented, verified and reviewed work in that range. Under
  `lead-unit-by-unit`, Lead checks pending lifecycle closure at the Verification
  Gate. Do not require a closure commit during pre-closure review.

## Finding evidence

**Matrix references:** findings governed by the Matrix cite the relevant semantic
outcome and evidence keys.

**Verification-coverage findings:** identify the failure or invariant,
current gap, minimum execution evidence, verification owner and whether a
permanent artifact is required. Only when one is required, give its exact
admission basis or identify the specific missing or incorrect admission.
