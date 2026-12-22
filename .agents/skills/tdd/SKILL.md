---
name: tdd
description: Test-driven development. Use when the user wants to build features or fix bugs test-first, mentions "red-green-refactor", or wants integration tests.
---

# Test-Driven Development

TDD is the red → green loop. This skill is the reference that makes that loop produce tests worth keeping: what a good test is, where tests go, the anti-patterns, and the rules of the loop. Every section applies on every cycle: consult them before and during the loop, not after.

When exploring the codebase, locate and trace interfaces with Serena LSP under
the [repository inspection rules](../../rules/repository-inspection.md).
Derive test names and interface vocabulary from the current code and applicable
repository sources of truth. Respect ADRs in the area you are touching.

Before authoring permanent test protection, apply the shared
[testing rules](../../rules/testing.md).

## What a good test is

Tests verify behavior through public interfaces, not implementation details. Code can change entirely; tests shouldn't. A good test reads like a specification: "user can checkout with valid cart" tells you exactly what capability exists, and it survives refactors because it doesn't care about internal structure.

See [tests.md](tests.md) for examples and [mocking.md](mocking.md) for mocking guidelines.

## Seams: where tests go

A **seam** is the public boundary you test at: the interface where you observe behavior without reaching inside. Tests live at seams, never against internals.

**Test only at pre-agreed seams.** Explicit approval in the accepted Change Contract counts as confirmation. Otherwise, document the public seams and confirm them with the user or Lead before writing tests. For contract work, the contract owner must record approved seams in the contract.

When the shape of that interface is itself in question (how deep the module is, where the seam belongs, or what the interface should expose), stop and agree it with the user or lead before writing a test. Do not create a new abstraction solely to make testing possible.

## Anti-patterns

- **Implementation-coupled**: mocks internal collaborators, tests private methods, or verifies through a side channel (querying the database instead of using the interface). The tell: the test breaks when you refactor but behavior hasn't changed.
- **Tautological**: the assertion recomputes the expected value the way the code does (`expect(add(a, b), a + b)`, a snapshot derived by hand the same way, a constant asserted equal to itself), so it passes by construction and can never disagree with the code. Expected values must come from an independent source of truth: a known-good literal, a worked example, the spec.
- **Horizontal slicing**: writing a batch of speculative tests commits you to a design before you have exercised the first behavior.

## Rules of the loop

- **Red before green.** Observe each test fail for the intended reason before changing production code for that behavior. Implement only what the failing tests require.
- **Test order.** For accepted Change Contract units and repairs, including integration fixes by Lead, use the [contract test order](../lead-unit-by-unit/WORKER.md#contract-test-order). Otherwise, complete one vertical slice per cycle. Use one seam, one test and one minimal implementation. Rerun the focused test to confirm green before writing the next test.
- **Refactoring is not part of the loop.** It belongs to the review stage (see the `sequential-code-review` skill), not the red → green implementation cycle.
