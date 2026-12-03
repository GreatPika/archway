---
name: maintainability-review
description: Review overengineering, workarounds and implementation fragility in changes or a scoped audit.
---

# Maintainability Review

Review read-only for unnecessary complexity and fragile implementation choices.
Project requirements, contracts and runtime constraints govern recommendations.

## Scope

- **Changes:** review problems introduced or worsened by the assigned diff, unit
  or commit range, including effects on callers and dependencies.
- **Audit:** review existing code throughout the requested scope.

Honor an explicit mode. Otherwise use Changes for a comparison and Audit for
files, directories or symbols; default to Changes. Without a target, Changes
compares HEAD with staged, unstaged and untracked source changes. Resolve other
comparison endpoints before reviewing; ask the caller about missing or
contradictory inputs. Audit requires a scope.

## Review

1. Inventory scoped files and declarations. Use Serena LSP to trace callers,
   dependencies, state ownership and lifecycle under the
   [repository inspection rules](../../rules/repository-inspection.md).
   Read scoped source files and files containing scoped declarations in full.
   Inspect relevant requirements,
   decisions, existing utilities and contracts, including dynamic registrations
   and supported external consumers. Record the source and supporting evidence
   state. Adjacent code supplies evidence without expanding the assigned scope.
2. Apply every relevant check below to each scoped unit. Trace the reason for a
   suspicious mechanism before judging it; consult history or runtime/library
   documentation to resolve specific uncertainties. Compare correction directions
   with existing supported capabilities and retaining the current approach.
3. Confirm that reviewed source and supporting evidence still match their
   recorded state before reporting.

## Checks

- **Overengineering:** trace mechanisms, branches, options and dependencies to
  current requirements, supported uses or necessary invariants. Inspect unused
  extensibility, speculative features and control flow whose nesting or cleverness
  adds avoidable reasoning or debugging work. General-purpose
  interfaces are useful when they simplify supported uses; one implementation
  alone does not make an interface unnecessary.
- **Symptom fixes and bypasses:** trace the violated invariant to its owner.
  Flag local patches leaving the shared defect intact, policy or validation forced
  into callers, or bypasses of established validation and utilities. Keep
  caller-specific policy with its caller; a shared owner should enforce only
  the contract it owns.
- **Duplicated knowledge and state:** identify one changing rule or value
  maintained in multiple places and trace required synchronization. Distinguish
  this from similar text serving independent concerns. For deliberate caches,
  replicas and migration copies, establish their justification, authoritative owner,
  consistency invariant, update/reconciliation rules, lifetime and evidence that
  these hold across relevant write and failure paths. Trace maintained registries
  and source-of-truth inventories to a real human or machine consumer.
- **Abstraction fit:** inspect shared code accumulating caller-specific flags,
  exceptions and conditional paths, plus wrappers or indirection adding no useful
  contract. Check whether each caller needs the abstraction's actual behavior.
  Preserve useful encapsulation, extension seams and compatibility boundaries;
  extraction is worthwhile only when it reduces the total change burden.
- **Fragile assumptions:** inspect hidden ordering, timing, environment and
  global-state dependencies, private implementation details, magic values and
  hardcoded exceptions. Trace the supported condition that breaks the assumption.
  Distinguish accidental coupling from required protocol order, domain constants
  and justified platform or compatibility constraints.
- **Failure masking and workarounds:** trace catches, ignored results, default
  values, retries and fallbacks to their contract and affected consumers. Identify
  failures hidden as success or paths bypassing the real problem. Check an
  intentional workaround's necessity, scope and continued applicability;
  recovery and observability follow the project's contract.

## Findings and completion

A finding identifies a location, the unnecessary or fragile mechanism, its
concrete consequence, and a correction direction with tradeoffs. Evidence may
be a reachable failure path or a specific change scenario showing avoidable
maintenance work; a current runtime failure is not required. For overengineering,
show what can be removed or reused while retaining the required outcome.
Assess fixes against compatibility, ownership, lifetimes, diagnostic obligations
and the complexity they introduce. Compare proposed simplifications with existing
observable behavior, including outputs, state, ordering and failure handling.
Supported migrations and external limitations
can justify temporary complexity.

Treat smells, size and textual duplication as investigation leads. Missing
decisive evidence remains unresolved rather than becoming a finding or clean
verdict. Keep conclusions within these checks; optional stylistic preferences
are outside this review.

Use descriptive finding titles without severity labels. Report mode, scope,
comparison for Changes, reviewed state, coverage, findings and unresolved checks
with the evidence needed to resolve them. Group units only when their reviewed
checks and conclusions match. Use `COMPLETE` when every scoped unit has been
checked, decisive questions are resolved and evidence is unchanged; otherwise
use `INCOMPLETE`, retaining established findings.
A complete review without findings says `No maintainability issues found in scope.`
