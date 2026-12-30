# Change Contract Authoring

Use this procedure for `create-or-update` and, after its complete audit, for
`review-and-repair`. Apply `contract-rules.md` at every gate.

## 1. Decompose execution units

Start here before drafting contract sections. Read every explicit source and
repository instruction route. Apply the [Authority Preflight](../SKILL.md#authority-preflight)
and the source authority gate in [contract-rules.md](contract-rules.md).
Reconstruct the decisions and each design's `Outcome-Proof Fit`. Trace owners
and dependencies with Serena and reserve one viable direct proof route per
independent failure family. Stop on any source conflict or unclosed material
decision or proof.

Use the [shared decomposition procedure](engineering-change-unit-criteria.md)
to form a private, balanced, dependency-ordered unit outline. In repair, reuse
the facts established by the audit and rework only the affected boundaries.

## 2. Close and render the contract

1. Reconstruct `Source Inputs` from the sources read during decomposition.
   Represent each source once using its category, stable ID, and location or
   authority.
2. Select exactly one profile and all material obligations, including
   `WORK_BUDGET_CLOSURE` when required by `contract-rules.md`. Write a one-paragraph
   `Goal` that describes only the final intended repository state after all
   units, never planning, linting, reviewing, or intermediate work.
3. Stabilize boundaries and publish the obligation ledger as Decision Trace.
   Close every work-budget phase required by `contract-rules.md`. Verify every
   named owner, package, path, document, registry, schema, generated output,
   public API, and consumer exists now or is explicitly a future artifact.
4. Assign semantic outcome keys to the units and complete every direct Matrix
   mapping.
5. Statically challenge each Matrix row with its false-positive case. If the
   pass signal could still hold, repair the proof or missing outcome. Run no
   implementation checks. Complete admissions and the residual Gate.
6. If detailed obligations or proof change a unit, recheck the affected
   boundaries, dependencies, and sizes against the shared procedure. Render
   from the template. Complete the `contract-rules.md` self-audit, lint and
   freeze the contract.
7. Complete the fresh review closure below. Repair only evidence-backed
   findings and rerun lint after edits.

Run path-based mechanical lint from the repository root:

```bash
python3 .agents/skills/change-contract/scripts/contract_lint.py <contract-file>
```

## Fresh review closure

Retain a prior full independent `PASS` for this contract if it still holds
under the `AGENTS.md` re-review rule. Otherwise dispatch one fresh
`contract_reviewer` agent. It must not receive an intended verdict,
suspected defect, repair history, or prior conclusion. Use this prompt,
replacing `PLAN_FILE` with the absolute active-plan path:

```text
Review active plan at PLAN_FILE using $change-contract in review-only mode.
Report only findings that make the contract non-implementable.
A request for a permanent verification artifact is invalid unless the
contract's required admission is missing or incorrect.
```

Only when a design from `docs/planning/designs/...` is a contract input, add
`against design DESIGN_FILE` after `PLAN_FILE` in the first line.
Append original user requirements and named source references unavailable
from that design or repository, verbatim as quoted source data. Include any
binding chat changes. Send no other context.

A current `PASS` ends authoring. For `create-or-update` report the path and verdict.

## Review-and-repair boundary

Begin with a complete review-only audit. Recheck [unit decomposition](#1-decompose-execution-units)
wherever the findings affect it, then make the smallest evidence-backed repair
in the supplied active contract. If any finding depends on missing material
evidence or authority, preserve the artifact byte-for-byte and return `BLOCKED`
with the applicable finding route.

## Contract Blocker output

Use [Contract Blocker And Final Consistency](contract-rules.md#12-contract-blocker-and-final-consistency)
and the selected mode's output.
