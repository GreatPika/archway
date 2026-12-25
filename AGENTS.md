# Working on Archway

Archway checks Dart dependencies. Queries support planned files. Inspection uses prepared
projects without installing dependencies, running generators or executing project code.

For a local self-check, run `dart pub get --enforce-lockfile` from the repository root, then
`dart run bin/archway.dart check` and the [self-check](test/self_check_test.dart) via `dart test test/self_check_test.dart`.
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
  [ADR-0012](docs/adr/ADR-0012-isolate-bounded-execution.md) permits extracting demonstrated
  shared mechanisms before a second supplier ships. Speculative adapter registries, cross-language
  bases, generic services and embedding APIs still require a second implementation.
- Before boundary changes, consult accepted [ADRs](docs/adr/README.md).
  Follow catalog procedures when changing decisions or moving owners.
- Read [plan](docs/planning/README.md) references at their recorded revision. Edit current owners.

## Workflows by task

- Follow [repository inspection](.agents/rules/repository-inspection.md) for navigation
  and [naming](.agents/rules/naming.md) when writing or reviewing code.
- Use [Archway](.agents/skills/archway/SKILL.md) for policy edits, file placement, imports,
  dependency changes, refactoring and architecture violations.
- Use [TDD](.agents/skills/tdd/SKILL.md) when implementing behavior changes.
  Test decisions, ordering and incomplete evidence.
  Update schemas for shape changes, then [regenerate and verify contracts](contracts/README.md).
- Apply [testing rules](.agents/rules/testing.md) to tests and support.
  Use [test review](.agents/skills/test-review/SKILL.md) for test reviews and audits.
- For diagnostics and suppressions, follow [static analysis](.agents/rules/static-analysis.md).
- Before reviewing or auditing documentation, including README files, read
  [documentation review](.agents/skills/documentation-review/SKILL.md).
- Apply [README rules](.agents/rules/readme.md) to README edits and reviews.
- After [Explorer](tool/explorer/) edits, run `npm ci --ignore-scripts`, `npm run build` and `npm test` there.
- See [CI](tool/ci/README.md) for fixtures and installed checks.
- Follow [GitHub release notes](.agents/rules/releases.md) for drafts, reviews and change links.
- Before declaring repository changes complete, apply
  [change verification](.agents/skills/change-verification/SKILL.md).
  Close implementation work only after acceptance and integration.
<!-- pikaskills:start -->
## Workflow defaults

Main agent: explicit solo or delegation requests apply only to that task. Otherwise:
- For repository questions, from simple lookups to root causes, first spawn `codebase_researcher`. Only it inspects the repository. For external research spawn `web_researcher`.
- For a focused assessment of code or documentation, first spawn `reviewer`. The reviewer selects the matching skill. Wait for its report before requested fixes.
- Change code or documentation → investigate, edit and verify yourself. Run requested tests and builds directly.
- For full code review outside contracts first measure the requested diff with `git diff --numstat` (additions + deletions, include untracked when in scope). Spawn `lead_code_reviewer` above 800 lines or when size is unknown. Otherwise spawn one `reviewer` for full review.

Before changing behavior, open `tdd`. Reuse adequate tests. Run the failing case before the fix and the same case afterwards. Open `change-verification` before completing changes.
<!-- pikaskills:end -->
