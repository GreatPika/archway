---
name: change-contract
description: Create, edit, or explicitly review a Change Contract when requested, or create one for an identified mandatory repository gate. Ordinary planning does not trigger this skill.
---

# Change Contract

Select this workflow for the formal artifact, including an identified mandatory
repository gate. An ordinary request to
plan, research, clean up, or implement changes does not itself require a contract.

Select one mode from the user's intent. Explicit audit feedback, validation
findings, or reviewer feedback selects `review-only` or `review-and-repair`.

- `create-or-update`: start with [execution unit decomposition](references/authoring.md#1-decompose-execution-units).
  Apply [contract-rules.md](references/contract-rules.md). Use the
  [template](assets/change-contract-template.md) to render at most one
  direct-child active contract at `docs/planning/plans/YYYY-MM-DD-topic.md`.
- `review-only`: start with [reviewing.md](references/reviewing.md) and apply
  [contract-rules.md](references/contract-rules.md). Make no writes, do no
  brainstorming, create no subagents, and perform no implementation verification.
- `review-and-repair`: begin with the complete `review-only` audit, then follow
  [authoring.md](references/authoring.md#review-and-repair-boundary) to repair only
  the supplied active contract.

## Repository Inspection

Use Serena for repository discovery and code tracing in every mode. Use its LSP
to find declarations, implementations, callers, and references. Check dynamic
consumers and non-symbolic surfaces, such as registries or configuration, with
Serena's file tools and the owning sources. An empty LSP result closes only the
symbolic search. Read explicitly identified sources and exact linter inputs
directly when needed.

If Serena cannot establish a required code relationship, continue independent
checks and report the unresolved relation and evidence needed in the selected
mode's blocked output. Review still runs mechanical lint first.

## Authority Preflight

Before authoring, repairing, or returning `PASS`, identify every affected
source of truth and inspect its direct consumers for manual mirrors, including
copied inventories, constants, registries, allowlists, snapshots, and
exact-parity validators.

A plan, contract, or existing implementation is not evidence that a manual
mirror is valid. An accepted design may authorize intentional duplication only
when it defines its distinct owner, lifecycle, consumers, invariant, and direct
verification.

A pre-existing mirror is a contract conflict when the contract consumes,
preserves, modifies, or claims singular ownership of that concern; it cannot be
dismissed as baseline or out of scope.

Use the selected mode's blocked output until the owning source, consumer
behavior, and scope are reconciled. Only after this preflight passes may a
contract receive `PASS`.

All modes may inspect only the artifact, its declared sources, repository facts,
read-only source-query surfaces, git status, and the mechanical linter. Do not
run implementation tests, builds, formatters, generators, migrations,
dependency installation, or completion checks. The linter owns normal schema
consumption; inspect the schema directly only to diagnose lint or change form.
`references/contract-artifact-schema.json` owns the mechanical contract and
blocker form; contract-lint tests plus active/template lint verify it.

Only `create-or-update` and explicit `review-and-repair` may write, and then
only the active contract. Do not edit product requirements, architecture,
implementation, tests, source-of-truth documentation, roadmap state, or
historical artifacts while deciding implementability. If repair needs absent
product, architecture, API, error-taxonomy, verification, or other source
authority, leave the active contract byte-identical and return a `BLOCKED`
validation artifact; never invent that decision.

Terminal and output boundaries:

- `create-or-update` succeeds only after lint and one fresh `contract_reviewer`
  agent receives exactly the closed prompt owned by `authoring.md` and returns
  a complete `PASS` verdict against the artifact and its declared sources.
- In `create-or-update`, a source conflict, missing material decision, or
  missing direct proof returns one Contract Blocker. Preserve every draft,
  including drafts written during the run. Delete a draft only when the user
  explicitly requests it. Do not present the draft as implementable.
- `review-only` returns exactly one validation artifact and stops.
- `review-and-repair` returns exactly one repaired full contract only after its
  lint and one fresh review. Unresolved material proof or authority keeps the
  contract byte-stable and returns a `BLOCKED` validation artifact.
- Never expose working notes, private obligation ledgers, provisional units or
  matrices, review methodology, or lint reports as the user-visible artifact.
