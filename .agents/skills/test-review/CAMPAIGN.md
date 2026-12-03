# Test-pruning campaign

Use only for an explicitly assigned whole-subsystem cleanup. The caller owns
this procedure; [test reviewers](SKILL.md) remain read-only. Apply the shared
[testing rules](../../rules/testing.md) throughout. Follow the project's branch,
verification and artifact policies; a review request alone authorizes no edits.

## 1. Baseline and scope

Pin the reviewed revision and working-tree state. Inventory all test files,
support and QA/live-proof scenarios owned by the assigned subsystem, including
its guarantees tested at shared boundaries. Record baseline pass/fail results
and keep existing failures separate.

Done when every assigned file/scenario has an owner and baseline result.

## 2. Assess by owner

Use Serena LSP for code tracing throughout the campaign under the
[repository inspection rules](../../rules/repository-inspection.md).

Split work along production owner boundaries. Queue read-only reviewers within
actual available agent capacity; serialize when delegation is unavailable.
Each lane reads complete tests and parameter tables, governing sources,
production entrypoints/dependencies, overlapping proof and relevant CI/history.
Record each declaration, splitting rows when guarantees require different decisions:

- **Retain:** contract, credible failure and actual detection.
- **Repair:** retained value and the misleading or insufficient assertion.
- **Consolidate:** receiving owner and guarantees to transfer before deletion.
- **Delete:** remaining proof or justified retirement, plus removable support.

Done when every declaration/materially different row has a supported decision
or a named unresolved question. Unresolved protection blocks affected removals.

## 3. Plan preservation

Have a second read-only pass check the lane assessments and identify redundant
layers. Name the keeper proof for each retained guarantee, transferred assertions,
retired files/support and any required admission or source-authority amendment.
Prefer the cheapest faithful boundary, including real transport with controlled
external effects when that is the relevant guarantee.

Done when each planned reduction preserves, transfers or validly retires every
affected guarantee, and decisive unknowns are resolved.

## 4. Apply authorized batches

Apply one coherent owner batch at a time. Serialize shared harness/support edits.
Remove obsolete test-only exports, wrappers, globals and dead paths only after
their consumers and retained guarantees are accounted for. Update actual test/CI
routes for moved proofs. Run owner and sibling verification required by the
project, including executable contracts formerly represented by source greps.
Keep the checkout stable while runners use it.

Done when each applied batch's keepers pass and its routes/support match the plan.

## 5. Independently check preservation

Compare removed protection with keepers, by boundary group. Look for lost sole
proof, vacuous assertions and unreachable negative controls. Restore a worthwhile
guarantee or reject the claimed gap with source evidence.

For each restored guarantee, demonstrate a meaningful controlled failure of its
owner and a passing control after restoration. Isolate probes from concurrent
edits and restore changed source exactly; preserve pre-existing user changes.
A caught mutation checks sensitivity, not automatic permanent-test value.

Done when every reported gap has a supported disposition and every restored
guarantee has direct failure/control evidence.

## 6. Reconcile and hand off

Report baseline product defects separately. Fix them only within an explicit
assignment, using the same failing trigger and passing repaired result; discovery
does not authorize unrelated production changes.

If the base changes, re-evaluate affected decisions and migrate newly introduced
valuable guarantees into their keepers. Follow project integration policy rather
than automatically preserving a deletion. Rerun affected and required final proof.

Report scope/revision, lane decisions, keepers and retired support, preserved or
officially retired guarantees, baseline defects, failure/control evidence, actual
verification and unresolved work. Include test/support versus production counts
when relevant; counts are observations, not targets. Commit, push, PR and landing
follow the caller's authorization.

Done when all assigned protection is accounted for, required verification is
current and unresolved work is explicitly identified; incomplete work stays open.
