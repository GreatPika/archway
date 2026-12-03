# Testing

Apply these rules before adding, changing or removing permanent test protection
or support, and when reviewing it.

Project-owned requirements and explicit durable-proof obligations remain binding.
Amend or transfer them through their governing process before reducing required
proof. Retiring a test does not retire its product requirement or weaken its
acceptance oracle.

Apply these rules within the consuming workflow's required seams, observation
requirements and execution process; they do not broaden its testing scope or
relax its proof requirements.

## Protection value

For a proposed test or coherent existing failure family, establish:

1. **Consequence:** the user or operational outcome, credible failure mechanism
   and owning requirement or stable invariant. Distinguish an accidental regression
   from an allowed design change. Consider severity and recoverability: rare data
   loss can warrant protection. Today's private implementation is not a requirement.
2. **Distinct protection:** what this test detects beyond retained owner,
   integration, static and build checks. Overlap requires the same failure at the
   relevant boundary and setup; another name, input or layer is not a distinct
   risk. Separate current detection from worthwhile protection a repair would add.
   Investigate the affected owner/family, not the whole suite by default.
3. **Cost:** why the additional protection warrants execution, setup, maintenance,
   flakiness and diagnosis costs. Use qualitative evidence, without invented
   probabilities, scores, coverage targets or deletion quotas.
4. **Sufficient alternative:** retained proof, an existing owner test extended
   with a worthwhile case, a cheaper faithful boundary, temporary/manual evidence,
   or no new permanent test. Distinguish verifying today's outcome from detecting
   future recurrence. Name remaining ongoing protection or accepted recurrence
   risk. The governing workflow still requires adequate direct verification.

Choose explicitly: no new permanent test, retain, simplify, consolidate,
strengthen or delete. Establish retained value before strengthening a weak
assertion. A concrete unresolved material gap requires investigation or deferral,
not automatic deletion, strengthening or expansion. Speculative usefulness alone
is not such a gap.

## Independent proof

Before admitting or expanding protection, establish a credible failing state
and how the test distinguishes it from success:

- **Independent expectation:** derive expected results from an accepted contract,
  worked example or known-good value, not the helper/renderer under test or a
  copied implementation. A test needs a meaningful failure signal; execution
  without such a signal is only a coverage probe.
- **Faithful path:** exercise the owning boundary and observe the result it
  promises. Mocks must not implement the asserted production behavior; fixtures
  must not supply owner-issued receipts, admissions or ordering. Observe persistence
  in the store the actual path writes. Check relevant dependency sources/types.
- **Reachable failure:** negative controls must reach the intended guard or
  invalid state, rather than pass through an unrelated denial or missing setup.
  Declared capability flags do not prove delivery or acknowledgement.
- **Regression evidence:** a bug-regression claim requires a meaningful failure
  on pre-fix code and a passing repaired result with the same trigger, input and
  setup. Missing evidence remains unresolved; an unrelated failure is not proof.
- **Owning seam:** prefer an existing meaningful boundary to production exports,
  flags, wrappers or injection hooks created only to expose private choices.
  Respect approved architecture and seams; report a missing boundary rather than
  inventing test-only architecture. Another layer needs its own distinct risk,
  such as transport or lifecycle behavior the primary owner cannot reach.

- **Evidence surface:** A faithful observation may use a public API, actual
  storage, schema, build result, source policy or exact bytes when that surface
  is the independent contract. Counts, call order and captured arguments suffice
  only when they directly observe the promised boundary result. Source
  inspection does not prove broader runtime behavior.

- **Refactor resilience:** Private refactor sensitivity is a coupling signal;
  changing a contract's required key, byte or path can legitimately break its
  test.

## Signals are not verdicts

- **Investigation signals:** Investigate self-comparisons, copied
  inventories/manifests, exact source greps, private predicate/call-shape
  checks, replays of shared helpers, test-only support and production code
  called only by tests. These patterns can hide tautology, duplicate protection
  or dead support; establish the actual contract and consumers before deciding.
  Public consumers may exist outside the repository.

- **Potential value:** Public visibility, a consumer, a bug label, a contract
  category, an authored value or a caught mutation indicates potential value,
  not automatic admission/retention. An authored design token does not by itself
  justify permanent proof. Ordinary radius, padding and offset assertions need
  an independently meaningful consequence or an explicit durable-proof
  obligation. A correct visual change forcing test repair is not an accidental
  regression; assess harm such as an unreachable touch action, obscured content
  or ambiguous destructive action.

## Retention and retirement

- **Worthwhile protection:** Preserve worthwhile semantic color, accessibility,
  input, persistence, security, compatibility and resource-bound protection when
  its distinct risk warrants it. Static or slow tests are not automatically
  disposable. Use the cheapest trustworthy boundary; broader integration is
  justified by a distinct integration risk. Assess materially different
  assertions separately: a valuable action check does not automatically retain
  an incidental styling assertion.

- **Reduction prerequisites:** Before reducing protection, identify the exact
  tests, actual detection, relevant consumers, remaining proof or accepted
  retirement risk, governing obligations, why the test/support exists and how
  preservation will be checked. Unknown answers block that reduction. Preserve
  or transfer useful guarantees before removing duplicate tests or unused
  support; a test failure on baseline can be a product bug.

## Evidence and ownership

Record proportional rationale in the consuming workflow's existing evidence:
a short note for a simple decision, one assessment for a coherent family, and
exceptions where value differs. No extra bookkeeping artifact is required.

The caller owns authorized repairs, validation and landing. Follow project
verification policy, keep source stable while tests use the checkout, and report
only proof actually run. Required direct evidence and contract admissions remain
owned by their governing workflow.
