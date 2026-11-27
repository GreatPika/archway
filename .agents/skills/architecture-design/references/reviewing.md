# Terminal Review

## 1. Scope and gates

Audit one complete active design through the lint-first gates and, after successful
full lint, the full semantic audit below. Return only the validation report specified in §4.
No writes, brainstorming, subagents or
downstream contract work. Use supplied path exactly; absent path infer only if exactly
one relevant active design exists, otherwise request it. Never infer historical targets.

Before lint, require the target to be a direct child of `docs/planning/designs/`: directory
membership registers it as active. Invalid placement: return only
INVALID_DESIGN_ARTIFACT findings in the §4 report and stop before semantic audit.

Then run full `python3 .agents/skills/architecture-design/scripts/design_lint.py <artifact>`,
never --checkpoint, and `python3 .agents/scripts/verify_artifacts.py --root .`.
A form or placement failure: only INVALID_DESIGN_ARTIFACT findings, stop before semantics.
Never duplicate lint with prose parser. Success: read all of `design-rules.md`;
independently read entire artifact, every declared S, current durable owners/direct
consumers and surfaces verifying every E/R. Re-check locators, facts, decisions,
exclusions and mirrors. Never request/consume prior terminal verdicts,
re-review diffs or admissions. Claims, copied inventories and parity validators are not authority.

## 2. Ordered semantic audit

Enforce every applicable loaded rule and whole-graph consistency in this order.
Continue after blockers to report all independent blocking obligations.

1. **Disposition and basis:** check actual disposition; correctly typed B per unresolved
   fact/decision. Apply shared rules §3 to S/E/Coverage/R. Reject omissions, stale facts,
   hidden mirrors, duplicate norms, self-supporting mechanisms and placeholders.
   Missing/contradictory facts -> NEEDS_RESEARCH; incompatible choices ->
   NEEDS_USER_DECISION; duplicate durable truth -> UNSAFE_SOURCE_OF_TRUTH.
2. **Independent candidate reconstruction:** every review independently derives
   constraints from R/E, not F/M/P, reconstructs viable alternatives and every material
   axis without trusting recorded set or assuming global minimum, and tests forms
   against outcomes, mandatory constraints, authority, compatibility, boundaries and
   gates. Reconstruct strict dominance/P treatment using shared rules §4; artifact
   completeness/passing closure substitutes for none of this. Split independently
   repairable obligations; group only those removed by same viable alternative and
   repaired identically. Strict dominance/removable unsupported organization ->
   DISPROPORTIONATE_SOLUTION; incomparable material trade-offs/exact-incidental-shape
   conflicts -> NEEDS_USER_DECISION, never invented approval for complexity.
   Minimal Repair touching authorized decisions states how it preserves decision/open
   shape. Already weakened/removed decisions are separate blockers. If decision itself
   demands forbidden incidental shape, route NEEDS_USER_DECISION; never rewrite it.
3. **Decisions and gates:** reconstruct selected architecture/authority-to-contract
   trace from D, not views, checking owners, concerns, freedom, R/E/F/M basis, targets,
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
7. **Interface and handoff simulation:** verify every shared rules §7 interface rule,
   canonical vocabulary, exact sets/targets/ADR impacts and top-level-only I/H.
   Mentally author the next contract: classify work; assign owners/scope/boundaries;
   preserve compatibility/order; carry state/lifecycle/temporal/atomicity/recognition;
   define direct acceptance/evidence; derive a complete route per A; preserve every
   applicable work budget/cost-displacement constraint; sequence durable transitions;
   identify stops, all without inventing architecture. CONTRACT alone proves nothing;
   remaining material choice -> HANDOFF_NOT_CONSUMABLE.

## 3. Finding routes

BLOCKED: exactly one applicable route per finding; different findings may differ:
- INVALID_DESIGN_ARTIFACT: deterministic form/unsupported value;
- NEEDS_RESEARCH: missing/stale/contradictory/unverifiable fact;
- NEEDS_USER_DECISION: unresolved user-visible or architecture choice;
- CONTRADICTS_REPO: selected form conflicts with current owner;
- WRONG_OWNER: responsibility outside owner;
- UNSAFE_SOURCE_OF_TRUTH: conflicting durable truth remains/created;
- UNSAFE_ORDER: unsafe migration/publication/mutation/retirement;
- INSUFFICIENT_PROOF: oracle/evidence misses claimed outcome;
- DISPROPORTIONATE_SOLUTION: strictly simpler viable form preserves outcomes/constraints;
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
preserve belong in repair, never separate protective findings. Exact shape:

```markdown
# Architecture Design Validation

Verdict: `PASS | BLOCKED`

## Blocking Findings

- `<short issue title>`
  Route: `<one blocked route>`
  Location: `<frontmatter field, section, field, table row, diagram, or source>`
  Rule: `<violated rule>`
  Evidence: `<artifact text or repository evidence>`
  Minimal Repair: `<smallest evidence-backed repair>`

## Contract Readiness

`<one short paragraph>`
```

PASS omits Blocking Findings.
