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
5. Before lint or review, fill every Matrix row's false-positive case and kill
   signal, then apply its evidence. If it stays green, repair the evidence or
   omitted family before implementation. Add one complete admission per new
   permanent failure family and only cross-unit or repository closure to the
   Verification Gate.
6. If detailed obligations or proof change a unit, recheck the affected
   boundaries, dependencies, and sizes against the shared procedure. Render
   from the template, lint, and complete the semantic self-audit in
   `contract-rules.md`.
7. Complete the fresh-review closure below. Repair only evidence-backed
   findings; every edit returns to lint and invalidates the review verdict.

Run path-based mechanical lint from the repository root:

```bash
python3 .agents/skills/change-contract/scripts/contract_lint.py <contract-file>
```

## Fresh review closure

Dispatch one fresh `contract_reviewer` agent. It must not receive an intended
verdict, suspected defect, repair history, or prior conclusion. Use this prompt
only, replacing `PLAN_FILE` with the absolute active-plan path:

```text
Review active plan at PLAN_FILE using $change-contract in review-only mode.
Report only findings that make the contract non-implementable.
A request for a permanent verification artifact is invalid unless the
contract's required admission is missing or incorrect.
```

When a specific `docs/planning/designs/...` design is a contract input, add
`against design DESIGN_FILE` after `PLAN_FILE` in the first line. Do not add
this suffix unless that artifact is a source input. Do not add any other
context, explanations, links, source lists, comments, or instructions to this
prompt.

Terminate after the reviewer returns `PASS`. Any later contract edit invalidates
that verdict and requires lint plus one new fresh review.

## Review-and-repair boundary

Begin with a complete review-only audit. Recheck [unit decomposition](#1-decompose-execution-units)
wherever the findings affect it, then make the smallest evidence-backed repair
in the supplied active contract. If any finding depends on missing material
evidence or authority, preserve the artifact byte-for-byte and return `BLOCKED`
with the applicable finding route.

## Contract Blocker output

On a source conflict, an unclosed material decision, or missing direct proof in
`create-or-update`, return a Contract Blocker. Preserve every already-written
draft, whether it predates the run or was written during it. A blocker never
authorizes deleting the draft; delete it only when the user explicitly requests
that deletion. Do not present the preserved draft as a complete implementable
contract. Return exactly the five sections in `contract-rules.md`: `Goal`,
`Source Inputs`, `Blocking Decisions`, and `Repository Evidence` under
`# Contract Blocker`. `Blocking Decisions` is one table with the exact columns
`Decision ID`, `Blocking decision`, `Blocks because`, and `Needed evidence or
authority`. Each independent unresolved decision occupies one unique keyed row.
The blocker contains no provisional boundary, unit, outcome, Matrix row,
verification gate, preferred repair, or implementation choice; its final-state
Goal does not choose an answer.
