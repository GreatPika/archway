# Test Marginal Value Gate

Decide whether permanent test protection earns its place before deciding how
strong its assertions should be. A test may exercise real behavior, have an
independent oracle, and catch a regression without adding worthwhile protection.

## Scope And Authority

Assess the value of permanent tests and the support or test-only production
seams they require. In workflows that reference this gate, it governs value
decisions over generic Test Audit admission and retention rules.

Explicit source-owned durable-proof obligations and accepted contract evidence
constraints remain binding. Amend or transfer them through their governing
process before reducing required proof. Retiring a test does not retire its
product requirement or permit a weaker acceptance oracle.

## Value Assessment

For a proposed test or coherent existing scenario family, establish:

1. **Consequence.** Name the user or operational outcome and a credible failure,
   including a realistic mechanism through an owner change or relevant input.
   Cite its owning requirement or stable invariant when one exists; today's
   implementation is not a new requirement. Distinguish an accidental regression
   from a permissible design change. Consider severity and recoverability, not
   just observed frequency; a rare data-loss failure may warrant durable
   protection.
2. **Distinct protection.** Inspect relevant owner, integration, static, and
   build checks. Explain what this test detects beyond retained proof. For an
   existing test, separate current detection from worthwhile protection that
   repairing it would add. Treat retained proof as overlapping only when it
   detects the same failure through the relevant boundary and setup. A new
   name, input, fixture, or layer is not a distinct risk by itself. Investigate
   the affected owner and failure family, not the whole suite by default.
3. **Cost.** Explain why additional protection warrants execution, setup,
   maintenance, flakiness, and diagnosis costs. Use qualitative evidence, not
   invented probabilities, scores, coverage targets, or deletion quotas.
4. **Sufficient alternative.** Consider existing proof, a worthwhile case in an
   existing owner test, a cheaper faithful boundary, temporary/manual evidence,
   or no new permanent test. Distinguish verification of today's outcome from
   detection of a future recurrence. Name the remaining ongoing protection or
   the accepted recurrence risk when choosing less durable protection. Adequate
   direct verification of an accepted outcome is still required by its
   governing workflow.

A concrete unresolved material protection gap or risk requires investigation
or deferral, not automatic deletion, strengthening, or a no-new-test decision.
Speculative usefulness alone is not such a gap.

## Useful Protection And Incidental Values

Public visibility, a consumer, a bug label, a contract category, an authored
value, and a caught mutation are evidence of potential value, not automatic
admission or retention. An authored design token establishes the selected value;
it does not by itself justify permanent proof of that value.

Exact corner radius, padding, offset, and other ordinary styling assertions
need an independently meaningful consequence or an explicit durable-proof
obligation. A correct appearance change that merely forces test repair is not
an accidental product regression. Assess the observable harm, such as an
unreachable touch action, obscured content, or ambiguous destructive action,
rather than freezing a number solely because it can be asserted.

Preserve worthwhile semantic color, touch accessibility, input, persistence,
security, compatibility, and resource-bound protection when its distinct risk
warrants it. Use the cheapest trustworthy owning boundary. A source-level
resource guard can be sufficient; broader integration is justified when it
detects a distinct integration risk.

## Decision And Evidence

Choose explicitly: no new permanent test; retain; simplify; consolidate;
strengthen; or delete. Strengthen only after retained marginal value is
established. A weak assertion alone does not earn more coverage. Low marginal
value can justify retiring voluntary permanent verification while its behavior
remains required; source-mandated proof still follows the authority rule above.

Assess materially different guarantees within one test separately; a valuable
action check does not justify retaining an incidental styling assertion.

Record a proportional rationale in the consuming workflow's existing evidence:
a short note for a simple decision, one assessment for a coherent family, and
exceptions only when value differs. Proof validation and execution order remain
owned by that workflow.
