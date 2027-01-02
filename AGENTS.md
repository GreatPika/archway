# Working on Archway

Archway checks Dart and TypeScript dependencies. Queries support planned files. Inspection uses prepared
projects without installing dependencies, running generators or executing project code.

Use [policy v5 and JSON v7](README.md#upgrade-or-roll-back). Follow the linked
backup and rollback procedure before upgrading installed commands or readers.
Default init uses Dart. The repository checks both Dart and TypeScript.
Before running the suite or checking this checkout, follow the
[mixed self-check](tool/ci/README.md#mixed-self-check). Dart-only projects
need no Node or TypeScript component.
For CLI help, use `dart run bin/archway.dart --help`.

## Working rules

- Read large files in ranges. Recover relevant truncated output before drawing conclusions or editing.
- Resolve conflicts among contracts, architecture, code, tests and active plans before dependent work.
- Decide compatibility and migration explicitly for breaking CLI, policy or output changes.
- Keep one source per rule. Document only what readers need and cannot readily find elsewhere.
  Report each changed document’s before/after line counts and justify any growth in handwritten text.
  Update links when owners or workflows change. Keep status and detailed procedures with their owners.
  Define each new authority’s scope, audience, entry point, update triggers and verification.
- Use the [root policy](architecture.yaml) for ownership, grants and contracts. Keep types with their owner.
  [ADR-0015](docs/adr/ADR-0015-qualify-mixed-checks.md) permits extracting demonstrated
  shared mechanisms before a second supplier ships. Speculative adapter registries, cross-language
  bases, generic services and embedding APIs still require a second implementation.
- Before changing a boundary, consult accepted decisions in the [ADR catalog](docs/adr/README.md).
  The catalog alone governs ADR format, lifecycle, owner updates and validation.
  Use the PikaSkills ADR rule (`.agents/rules/pikaskills/architecture-decisions.md`) only to decide when to record a decision.
- Before designing or changing a language adapter, read [ADR-0016](docs/adr/ADR-0016-language-adapter-responsibilities.md)
  and follow the [language integration guide](docs/language-integration.md).
- Read [plan](docs/planning/README.md) references at their recorded revision. Edit current owners.

## Workflows by task

- Follow repository inspection (`.agents/rules/pikaskills/repository-inspection.md`) for navigation
  and naming (`.agents/rules/pikaskills/naming.md`) when writing or reviewing code.
- Use [Archway](.agents/skills/archway/SKILL.md) for policy edits, file placement, imports,
  dependency changes, refactoring and architecture violations.
- For behavior changes, test decisions, ordering and incomplete evidence.
  Update schemas for shape changes, then [regenerate and verify contracts](contracts/README.md).
- Apply testing rules (`.agents/rules/pikaskills/testing.md`) to tests and support.
- For diagnostics and suppressions, follow static analysis (`.agents/rules/pikaskills/static-analysis.md`).
- Apply [README rules](.agents/rules/readme.md) to README edits and reviews.
- After [Explorer](tool/explorer/) edits, follow the [build and test procedure](tool/ci/README.md#explorer).
- See [CI](tool/ci/README.md) for fixtures and installed checks.
- Follow [GitHub release notes](.agents/rules/releases.md) for drafts, reviews and change links.
- Close implementation work only after acceptance and integration.
<!-- pikaskills:start -->
## Workflow defaults

Always pass `fork_turns="none"` to `spawn_agent`.

Main agent outside contracts. Explicit solo or delegation applies only to the requested task. In solo mode perform checks yourself.
- For repository questions without edits or review, first spawn `codebase_researcher`. Only it inspects the repository. For external research spawn `web_researcher`.
- Implement and verify locally by default. Run requested commands directly.
- When delegated, keep one `worker` as the sole editor through all fixes. You coordinate review after local checks, then handle CI.
- For a specific criterion spawn one `reviewer` with `Focused review: <target> — <verbatim criterion>`. Limit to the diff only when requested.
- For full review (explicit or no specific criterion), measure the diff with `git diff --numstat` (additions + deletions, include untracked in scope). Spawn `lead_code_reviewer` above 800 lines or when size is unknown. Otherwise request full review from one `reviewer`.

To fix review findings, stay read-only until you have read both the report and `.agents/skills/pikaskills/receiving-code-review/SKILL.md`. Skip this skill for clean reviews or review-only requests.

Before editing, read every applicable rule in `.agents/rules/pikaskills/`:
- `architecture-decisions.md` for architectural choices and ADRs. Standalone decision records use `docs/adr/` directly.
- `static-analysis.md` for analyzer, lint or metric diagnostics and suppressions.
- `naming.md` for new or changed names or responsibilities. Apply C1–C8 and recheck before handoff.
- `testing.md` for adding, changing or removing permanent tests or test support.

Before changing behavior, open `tdd`. Reuse adequate tests. Run the failing case before the fix and the same case afterwards.

Use `change-verification` for every change, including documentation. Follow local checks → requested or required review → required CI unless the project or contract explicitly sets another order.
- The author passes local checks before handoff, review, re-review or completion. Freeze review inputs until all reviewers finish.
- Outside contracts, the main agent reuses current local results and starts or awaits required CI only after any review and fixes.

**Re-review.** Within the same stage, keep the verdict unless coverage is incomplete, a confirmed finding was fixed, or edits or new evidence could affect conclusions or interactions. Recheck only gaps and affected scope under the applicable criteria unless the stage requires a full audit.
<!-- pikaskills:end -->
