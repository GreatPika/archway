# Terminal Review

## 1. Scope and gates

Audit one complete active design through the lint-first gates and, after successful
full lint, the full semantic audit below. Return only the validation report specified in §4.
No manual artifact edits, brainstorming, subagents, or downstream contract work; do
not repair substantive findings. Use supplied path exactly; absent
path infer only if exactly one relevant active design exists, otherwise request it. Never
infer historical targets.

Before lint, require the target to be a direct child of `docs/planning/designs/`: directory
membership registers it as active. Invalid placement: return only
INVALID_DESIGN_ARTIFACT findings in the §4 report and stop before semantic audit.

Then run full `python3 .agents/skills/architecture-design-document/scripts/design_lint.py <artifact>`,
never --checkpoint. Exit 1: report remaining INVALID_DESIGN_ARTIFACT findings. Exit 2:
report BLOCKED/NEEDS_RESEARCH with the CLI error; artifact validity is unverified.
Either failure stops semantics. Never duplicate lint with prose parser. Success: read all of
`design-rules.md`; independently read the saved artifact, every declared S,
current durable owners/direct consumers and surfaces verifying every E/R. Re-check
locators, facts, decisions,
exclusions and mirrors. Never request/consume re-review diffs or admissions.
Consult prior reports only for stop-hook presentation comparison after independently
assessing current primary evidence. Claims, copied inventories and parity validators
are not authority.

## 2. Ordered semantic audit

Apply every relevant rule to the whole graph in order. For BLOCKED check reached
records and every B. Simulate the Contract Interface only for READY_FOR_CONTRACT.
Continue after blockers to report all independent blocking obligations.
Report each violated rule once, listing every artifact instance; separate only
independently repairable obligations.

1. **Disposition and basis:** check actual disposition; correctly typed B per unresolved
   fact/decision. Apply shared rules §3 to S/E/Coverage/R. Require missing sources
   only for specific unsupported claims or required attribution. Redundancy alone
   is not a blocker. Reject omissions, stale facts,
   hidden mirrors, duplicate norms, self-supporting mechanisms and placeholders.
   Missing/contradictory facts -> NEEDS_RESEARCH; incompatible choices ->
   NEEDS_USER_DECISION; duplicate durable truth -> UNSAFE_SOURCE_OF_TRUTH.
2. **Selected solution:** check that recorded commitments preserve the resolved
   solution and every accepted decision, with current R/E support for owners,
   boundaries, compatibility and scope. Report concrete conflicts or missing material
   decisions; do not reconstruct or rank alternatives. New material evidence requires
   resolution through authoring §3. Already weakened/removed decisions are separate
   blockers. Minimal Repair states how accepted decisions and open shape are preserved;
   exact-incidental-shape conflicts route NEEDS_USER_DECISION, never rewrite them.
3. **Decisions and gates:** reconstruct selected architecture/authority-to-contract
   trace from D, not views, checking owners, concerns, freedom, R/E basis, targets,
   rationale/dependency order under shared rules §5. Check Closure both ways with
   concrete R/E non-applicability. Audit every core gate, each conditional gate's
   applicability and full shared rules §6 semantics; closure view is no proof.
4. **Impacts:** before assurance apply all shared rules §7 Impact/ADR rules to top-level I.
   Check every transition's exact target/action/surface/requiring decisions/resulting
   authority/contract requirement; ADR agreement on all five transition properties,
   never action alone.
5. **Assurance:** apply all shared rules §6 A rules, including every outcome,
   assurance-required D/concern and observable I with exact coverage/correct gate.
   Reject proxy-only/infeasible evidence. Commands, passing tests, files, schemas,
   objects, events, counts, registries, private-shape checks, copied inventories and
   prose parsers prove only their observation unless it is the claimed outcome.
6. **Stops, diagrams and consistency:** after assurance apply shared rules §7 H/§9 DG rules and
   §8 BLOCKED/partial-matrix rules, then the complete §10 Final Consistency Check.
7. **Interface and handoff simulation:** verify every shared rules §7 interface rule.
   Mentally author the next contract: classify work; assign owners/scope/boundaries;
   preserve compatibility/order; carry state/lifecycle/temporal/atomicity/recognition;
   define direct acceptance/evidence; derive a complete route per A; preserve every
   applicable work budget/cost-displacement constraint; sequence durable transitions;
   identify stops, all without inventing architecture. Remaining material choice ->
   HANDOFF_NOT_CONSUMABLE.

## 3. Finding routes

BLOCKED: exactly one applicable route per finding; different findings may differ:
- INVALID_DESIGN_ARTIFACT: deterministic form/unsupported value;
- NEEDS_RESEARCH: missing/stale/contradictory/unverifiable fact;
- NEEDS_USER_DECISION: unresolved product/architecture choice;
- CONTRADICTS_REPO: selected architecture conflicts with current owner;
- WRONG_OWNER: responsibility outside owner;
- UNSAFE_SOURCE_OF_TRUTH: conflicting durable truth remains/created;
- UNSAFE_ORDER: unsafe migration/publication/mutation/retirement;
- INSUFFICIENT_PROOF: oracle/evidence misses claimed outcome;
- HANDOFF_NOT_CONSUMABLE: contract must invent architecture.

## 4. Output

Only PASS or BLOCKED, never REVISE. PASS requires confirmed READY_FOR_CONTRACT or
DESIGN_NOT_REQUIRED, no unresolved B, and contract consumption without a new choice.
A correctly recorded unresolved research/user_decision B still requires BLOCKED:
report NEEDS_RESEARCH/NEEDS_USER_DECISION respectively and the exact needed resolution,
not an artifact error for correctly recording the blocker.
Return only validation artifact, actual blocking violations and unresolved current blockers;
no passed-section lists,
optional improvements/preferences/non-blocking advice. Decisions Minimal Repair must
preserve belong in repair, never separate protective findings. First and full reports
use the exact shape below. After a stop-hook audit, follow its response rule.

```markdown
# Architecture Design Validation

Verdict: `PASS | BLOCKED`

## Blocking Findings

1. `<short issue title>`
   Route: `<one blocked route>`
   Location: `<frontmatter field, section, field, table row, diagram, or source>`
   Rule: `<violated rule>`
   Evidence: `<artifact text or repository evidence>`
   Minimal Repair: `<smallest evidence-backed repair>`

## Contract Readiness

`<one short paragraph>`
```

PASS omits Blocking Findings.
