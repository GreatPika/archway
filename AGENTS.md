# Working on Archway

## Repository purpose

Archway is a CLI for checking Dart dependencies against a declared architecture.
Policy queries work for planned files. Inspection checks prepared projects
without installing dependencies, running generators or executing project code.

## Global invariants

- Keep each rule in one authoritative source. Extend that source and link to
  it wherever readers need it. Keep project status and detailed procedures
  out of this file.
- When an authority or required workflow changes, update its links in the same
  change. Before adding a new authoritative document, define its scope, where
  readers find it, who uses it, when it changes and how it is verified.
- If contracts, architecture, code, tests or an active plan conflict, identify
  the exact conflict and resolve it before continuing dependent work.
- Breaking changes to CLI behavior, policy or output formats require an
  explicit compatibility and migration decision.
- Only accepted ADRs guide current work. Use history and superseded or retired
  decisions solely to understand past choices.

## Reading tool output

Read large files in focused ranges. If a tool truncates output, recover the
missing relevant ranges before drawing conclusions or editing.

## Sources

- [README](README.md) covers installation and first use.
- [Contracts](contracts/README.md) define observable behavior. Schemas own
  shape. The corresponding text owns precedence, ordering and uncertainty.
- [Root policy](architecture.yaml) defines module boundaries and links each
  module to its contracts. Run `dart run bin/archway.dart check --format text`
  and the [self-check](test/self_check_test.dart) with `dart test test/self_check_test.dart`.
  View declared permissions with
  `dart run bin/archway.dart export --format html --out .dart_tool/architecture.html --overwrite`.
  Keep types with their owner. Require a second implementation before adding
  an adapter registry, cross-language base class, generic service or embedding API.
  Consult the applicable [ADRs](docs/adr/README.md) before changing a boundary.
  Follow the catalog lifecycle and verification instructions when changing
  a decision or moving its owners.
- [Planning](docs/planning/README.md) tracks active designs, plans and deferred
  work. Resolve older source references at the recorded revision. Apply changes
  to the current owners above.
- [CI guide](tool/ci/README.md) covers fixture preparation and installed checks.

## Workflows by task

- After [Explorer](tool/explorer/) changes, run `npm ci --ignore-scripts`,
  `npm run build` and `npm test` there to refresh and verify the embedded UI.
- Follow [release notes](.agents/rules/releases.md) when drafting or reviewing a GitHub release.
- Follow [repository inspection](.agents/rules/repository-inspection.md) for
  code navigation and [naming](.agents/rules/naming.md) when writing or reviewing code.
- Apply [README rules](.agents/rules/readme.md) to README changes and reviews.
  Use [documentation review](.agents/skills/documentation-review/SKILL.md)
  for documentation reviews and audits.
- Use test-driven development for behavior changes. Apply [testing rules](.agents/rules/testing.md)
  when changing or reviewing tests and support. Use [test review](.agents/skills/test-review/SKILL.md)
  for test reviews and audits.
- Follow [static analysis rules](.agents/rules/static-analysis.md) when resolving
  diagnostics or changing suppressions.
- Use [architecture design](.agents/skills/architecture-design/SKILL.md) to
  create or edit a formal design, or for an explicitly requested review of
  a named design.
- Use [Change Contract](.agents/skills/change-contract/SKILL.md) when asked to
  create, edit or review a formal Change Contract, or when a repository rule
  requires one. Use [unit-by-unit execution](.agents/skills/lead-unit-by-unit/SKILL.md)
  when asked to implement an accepted Change Contract. Ordinary plans do not
  trigger either workflow.
- Before declaring work complete, apply [change verification](.agents/skills/change-verification/SKILL.md)
  and the [verification rules](.agents/rules/verification.md). Review against
  a fixed base and report only measured results. Close work after acceptance
  and integration.
