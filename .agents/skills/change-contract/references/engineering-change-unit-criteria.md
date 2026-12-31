# Engineering Change Units

## Decompose and balance

1. **Trace the change.** Identify the affected declarations, implementations,
   callers, other consumers, and proof owners for the accepted outcome. Use
   Serena as required by the [skill](../SKILL.md#repository-inspection). Separate
   dependencies that must land together from producers that can land earlier.
2. **Group by result.** Give each unit one primary authority and one
   independently assessable result you can state in a sentence. Include the
   producers, implementations, consumers, adapters, test doubles, compatibility
   changes, proof, and authoritative documentation required to land that result
   safely. Every intermediate state must compile, remain usable and compatible,
   and pass its required checks. Split results that can land independently and
   keep atomic changes together when a partial change would violate those
   conditions. Keep the intent, invariant, proof, and rollback understandable
   in one focused review, usually centered on one algorithm or migration switch.
3. **Estimate and rebalance.** Estimate substantive added and deleted lines for
   each unit, including code, its proof, and authoritative documentation.
   Account for generated output, bulk mechanical rewrites or deletions, and
   mechanical test tables separately, with the proof of their transformation or
   removal. Separate mechanical work when it would obscure the substantive
   result and can land independently. Aim for comparable units of roughly
   1,000 changed lines when there is enough work. Compare estimates and review
   effort across units. Split an oversized unit at a boundary that leaves
   independently useful, valid states. Fold small supporting changes into the
   unit whose result they complete. Prefer the most even grouping that
   preserves these boundaries. Use established review capacity to break ties.
4. **Check the exceptions.** Keep a small standalone result when it is already
   complete. Keep a larger inseparable change when further splitting would
   break a real dependency or require unused preparation. Record each result,
   owner, prerequisites, rough size, and reason for any outlier in working
   notes. The estimate guides grouping. Size alone cannot justify padding a
   small change, combining independent results, or splitting an atomic change.

## Admission checks

- Keep direct proof with the behavior it covers and available before that
  behavior becomes authoritative. A separate proof unit needs an independent
  purpose, such as a cross-owner invariant, a pre-change characterization
  baseline, or reusable coverage for a distinct failure family. Preparation
  needs present value on the current path or a compatibility boundary already
  used or required by an independently deployable consumer.
- Keep one authority for each state and lifecycle phase. Leave one production
  path after each unit in a local replacement. Each phase of a versioned
  migration must be compatible and deployable. When implementations must
  coexist, define one selector, its applicable version or cohort, the
  invariant, observability, failure handling, rollback, a bounded lifetime,
  and a verifiable retirement condition and owner. Any authorized duplication
  of mutable state also needs an explicit direction of authority and a
  reconciliation rule. A read-only shadow may compare results while it stays
  side-effect-free and outside the authoritative path.
- Retire the old path at the first safe point, with replacement proof in place.
  Retire separately when a compatibility window or large mechanical removal
  requires it. Start that unit once the retirement condition is met, the
  replacement is authoritative, and the old path is unreachable or serves
  only the completed compatibility phase. Transfer retained proof,
  documentation, and registry ownership to the replacement, and keep a
  retirement-only unit free of new behavior.

## Contract unit count

Prefer at most 8 units. Units 9 through 20 require one coherent contract
outcome and a real dependency boundary that splitting the contract would
obscure or duplicate. One full contract may contain a single unit.

20 units is the hard maximum. If the dependency graph needs more, split the
work into ordered contracts. Apply this limit after deriving the units from
dependencies and valid intermediate states. Author only the first executable
slice. In `Out of Scope` list deferred source obligations and their next slice;
they remain required. Review coverage across delivered, current and deferred
work. After closure use the archived contract and original sources to author
the next slice. Keep the design active until all slices close.
