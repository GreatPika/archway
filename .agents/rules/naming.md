# Code naming

## Scope

Apply C1–C8 when authoring or reviewing production code, tests, test support,
and repository tools. For an ordinary task, evaluate new or renamed
declarations, bindings, and named fields, plus existing names whose meaning or
responsibility changes because of the edit. Evaluate new or renamed filenames
and existing filenames whose primary responsibility changes. Use surrounding
references as evidence. An explicit naming audit accounts for every applicable
file and name in the full scope requested by the user.

This file owns shared code-naming decisions. The project's language conventions
and static-analysis configuration own syntax and enabled lint rules. Production
and test structure authorities own placement and proof boundaries. Data and
schema identifiers, asset names, and document formats remain with their own
governing sources.

Before choosing or reviewing names, read `.agents/rules/naming.local.md` from the
repository root if it exists and apply its relevant naming conventions.

## C1 — Form and established spelling

Follow the project's language conventions and configured lint rules. Preserve
established domain and contract spellings for existing and new names within
that domain or contract. Apply C7 compatibility decisions; this policy alone
initiates no spelling migration.

## C2 — Actual meaning

Derive a name from the declaration, implementation, consumers, and established
domain vocabulary. Use abbreviations that are clear to consumers. State what
the value represents or what the operation does; use that responsibility as its
subject. A type, directory, or existing name alone is insufficient evidence of
the role.

## C3 — Necessary context

At actual uses, test the contribution of each word or meaningful phrase.
Remove or replace a fragment when the same subject, operation, and relevant
distinctions remain clear. Retain it when removal loses a real subject, role,
or distinction. A name can be accurate and still contain redundant context.

Repeated class or directory vocabulary and character count prompt inspection;
neither decides the result. Choose a precise, readable name rather than
optimizing character count.

## C4 — Available context

Public and boundary-facing names must retain the subject needed by consumers
outside their containing module or directory. For private members and local
bindings, use the context available at their actual references. A repeated
container word is removable only if that context preserves its distinction.
Check the candidate at those references, not only at its declaration.

## C5 — Truthful roles

Use architectural and test-support role words for the responsibility actually
implemented. A controller, cache, fixture, or harness earns that role from
behavior and consumers. Mechanical substitutions among role words do not
establish a better name.

### Ownership terms

Use `owner` when the value or operation directly represents or manages a
distinct ownership or attribution relationship. Establish that relationship
at actual uses and identify the distinction lost by a concrete alternative.
Examples include a resource or lifecycle issuer, a parent distinguished from
dependent parts, or a directly represented model ownership relation. Name
ordinary references by their concrete value or operation. A module's
architectural owner does not establish that relationship for each class, field,
or file. File names follow C6; use ownership vocabulary there when ownership
is the file's actual distinguishing responsibility.

## C6 — Files and their declarations

Name a source file for its primary component, operation, or inseparable shared
responsibility. Incidental private helpers do not select its name. Evaluate
the filename and primary declarations together against their actual
responsibility; coordinate a justified filename change with related symbol
changes. Name runnable tests for the precise subject or proof responsibility,
following the project's test filename convention. Apply the production or test
structure workflow for placement or admission; naming alone does not authorize
a move or split.

## C7 — Resolution and compatibility

Check candidate names against real lexical, module, import/export, and package
namespaces as applicable. Establish relevant references and fixed generated,
toolchain, entrypoint, public, persisted, and schema constraints. Global
uniqueness is not required. Preserve external keys and contracts unless their
governing compatibility decision includes a change. Confirm symbol references
and file imports after a rename.

## C8 — Evidence and completion

For each name evaluated, base the decision on its actual role, consumers, and
the distinction a fragment contributes. A generic statement such as “fits its
responsibility” does not show that distinction.

- Ordinary authoring or review: account for affected names and file-to-
  declaration consistency within the task. C3 governs name selection. Ordinary
  code review retains its actionable-finding threshold; explain admitted naming
  recommendations in the normal review output.
- Explicit naming audit: derive the full file, declaration, and applicable
  named-field inventory from the requested scope; connect every applicable
  position to a KEEP or RENAME decision with concrete rationale. Related
  positions may share one demonstrated reason when they implement the same
  naming decision. Complete coverage includes retained names and valid optional
  shortening recommendations, with their basis and recommendation strength
  distinguished. Selection metadata such as character count can organize the
  audit but cannot silently narrow its requested coverage.
- Resolve missing source facts before closing a decision; identify unresolved
  cases explicitly. An inventory or successful linter run alone does not
  establish semantic review.

## Maintenance

Update this source when shared code-naming policy changes. Keep workflow-
specific structure and review procedures at their owners and link here for the
shared naming criteria. Compare future rule changes with the previous
canonical Git version and the requested policy change; verify affected
authoring and review entrypoints. The change author owns this verification;
independent review checks semantic preservation and consumer routing.
