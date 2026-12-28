# Archway CLI reference

[Policy](policy.schema.json) · [Results](public-result.schema.json) · [Export diagnostics](export-diagnostics.schema.json)

## CLI grammar

```text
archway [--root ROOT] COMMAND [OPTIONS] [OPERANDS]

init [--template TEMPLATE] [--dry-run] [--no-skill]
validate [--policy PATH]
owner [--policy PATH] PATH
node [--policy PATH] [--limit N] [--offset N]
node [--policy PATH] ID
node [--policy PATH] --path PATH
subsystem [ID] [--policy PATH]
allows [--policy PATH] FROM_ID TO_ID
allows [--policy PATH] --paths FROM TO
allows [--policy PATH] --dependency FROM_PATH KEY [--specifier URI] [--target-file PATH]
check [--policy PATH] [--detail full]
export [--policy PATH] --format mermaid|html [--explorer-dictionary PATH] [--out PATH [--overwrite]]
skill sync [--dir DIR] [--check]
```

Use each option once. Single values accept `--name=value`. The `--` delimiter ends option parsing.
`--root` can follow the command. The default is `architecture.yaml` without parent lookup.
Help and version print text and exit 0 without loading policy. Usage errors stay JSON.

Policies require at least one project with an ID, adapter and nonempty package roots.
Dart projects use `adapter: dart`; TypeScript projects additionally require a
repository-relative `tsconfig` file. Both adapters share one permission graph.
`init` defaults to Dart; `--template typescript` declares `tsconfig.json` and the
root package. Both starters create `app` at `./` with empty scope, exclusions,
subsystems and nodes. They create policy and skill files, not project inputs.
Prepare packages before `check`, even with empty scope; queries need no preparation.

## Exact status/exit mapping

```text
Policy version: 5
JSON schema version: 7

ok: 0
negative: 1
invalid_policy: 2
incomplete: 2
error: 2
usage_error: 64
```

By default read one JSON object from stdout. For export, read diagnostics
from stderr and the document from stdout or `--out`. Policy 5 and result 7 replace policy 4 and result 6 together. Migrate a Dart
policy by changing only `version: 4` to `version: 5`; update result consumers
together. Old policies fail before any project opens. Check defaults to compact findings; `--detail full`
adds coverage, facts and input identity. Equivalent failed assignments in compact
unknowns share ordered `paths`; full retains individual `path` rows.

`tool_versions` contains `archway` and `projects`. Checks with an accepted policy
include every declared project in ID order, including failed, cancelled and
unopened projects. Each row has `project_id`, the project's `adapter_version`
and `runtime_version` (`null` if unknown). Known runtimes survive admission failure.
Values are identical in compact and full results. Other commands and checks
without an accepted policy use `projects: []`. Clean exports emit no diagnostic JSON.

- [Queries](../../test/query_cli_test.dart) return `negative` for unmatched paths and denied or undetermined permissions.
- [Check](../../test/cli_test.dart) retains violations when analysis is incomplete. A complete check with violations returns `negative`. Warnings do not change status.
- [Policy loading](../../lib/src/policy_loading/policy_loader.dart) stops before inspection on invalid policy or read failure. [Cancellation](../../test/policy_loading_cancellation_test.dart) gives `error` before publication and [`incomplete` during inspection](../../test/runtime_failure_test.dart).

Named dependency queries use policy evidence only; source files and prepared projects are
not required. `priority_unknown` qualifies a proved denial when earlier target evidence
is missing. Grammar and repository paths are checked before policy loading;
policy failures precede format-specific selector and specifier errors. Only active
project namespaces admit named queries. For `--specifier` and `examples[].to.specifier`, a `dart:` or `package:`
URI must identify the selected key by scheme and first path segment after Dart URI
parsing. Use a rootless URI without authority. Correct mismatches in the command
(`usage_error`) or at the original example's specifier (`invalid_policy`). Other spellings,
including relative paths and `file:`, remain independent. Literal rules compare
the original string. No specifier proves package origin or the physical target.

## Prepared inspection and recovery

Dart inspection requires an external supported Dart SDK and prepared package
configuration. A Git installation supports Dart and every policy-only command.
TypeScript inspection requires the authenticated paired platform distribution
with its pinned TypeScript 7.1.2 compiler and embedded standard libraries.
No local Node, Go or TypeScript installation is required or selected. Missing,
changed, linked or wrong-target helpers produce localized incomplete evidence;
restore the complete matching distribution and rerun. Independent Dart facts and
proved violations remain visible. `tool_versions.projects[].runtime_version`
reports the compiler version when known and `null` otherwise.

TypeScript selects `.ts`, `.tsx`, `.mts` and `.cts`, including declarations.
Configs, extends and project references define effective contexts; full coverage
reports config, ordered references, option digest and compiler version for each.
Prepare `node_modules` with npm or pnpm before checking. Supported provenance is
npm package-lock schema 3 and pnpm lock schema 9, including workspaces, hoists,
aliases, peer snapshots, registry, immutable Git, path and workspace dependencies.
`package.json` declarations map `devDependencies`, `peerDependencies` and
`optionalDependencies` to snake case policy sections; overrides constrain versions
and never satisfy a missing direct declaration. Unsupported or ambiguous demanded
proof stays incomplete. Correct the prepared metadata, then rerun.

Dependencies include imports, exports, type queries, literal dynamic imports,
unshadowed CommonJS `require`, import equals and triple-slash references.
Type-only operands retain `type_only`; a mixed binding list remains a value use.
A single TypeScript choice has `branch: null`; conditional outcomes retain their
context. Dart branch numbering and part semantics are unchanged.
Computed or unresolved operands, damaged syntax, missing context membership and
unsupported compiler options or required plugins leave explicit gaps, while
independent facts survive. `strict_modules` reports implementation scripts and
noncanonical relative or proved builtin spellings; ambient declarations are valid.

`npm:` keys identify an exact bare package head, optionally `@scope/name`;
subpath imports retain that head. Components start with ASCII letters, digits or
hyphen and may then contain dots or underscores. Dart's alphabet is unchanged.
`node:` keys use the closed Node v26.15.0 Linux x64 default builtin catalog,
including full subpaths and prefix-only names. Aliases and compiler-selected
packages keep their local or package identity. `ts_lib:` keys use canonical
lowercase names from the pinned compiler catalog, only for explicit library
references. Neither namespace admits declarations or entry files. Matching a
specifier never proves physical identity. Literal paths, including square
brackets, compare literally; only stars have wildcard meaning in supported globs.

Inspection reads prepared inputs only. It never installs packages, runs project
code, loaders, generators or scripts, downloads a compiler, or invokes Node.
Yarn and Plug'n'Play provenance, alternate compilers, a Go adapter and implicit
framework runtime edges are unsupported. Prepare supported inputs or narrow the
requested proof; an incomplete result never certifies a missing dependency.
Policy validation, planned queries and graph exports read no project configs and
launch no compiler, including when the helper is absent.

## Layers

Optional policy `layers` partition all top-level modules and subsystems exactly once.
Each subsystem can independently partition its immediate children. Only the nearest
common container governs a grant. Earlier layers may depend on later layers.
Layers never grant access. A reverse grant invalidates the policy at its `allows` entry.

The `subsystem` catalogue returns `root_layers` in declaration order with sorted
members, or `null` when omitted.

## Writes

- [Init](../../test/bootstrap_test.dart) creates the policy then `.agents/skills/archway/SKILL.md`
  unless `--no-skill` omits the skill. Preflight conflicts prevent all writes.
  `--dry-run` previews the files. A `partial` result lists remaining files.
- [Skill sync](../../test/skill_test.dart) needs no policy. It creates or refreshes
  `archway/SKILL.md` under `.agents/skills` or root-relative `--dir`. Local edits
  return `negative` without replacement. Linked routes are errors. Read-only
  `--check` also returns `negative` for missing or outdated files.
- [Export](../../test/catalogue_export_test.dart) rejects linked output routes and protects the policy and dictionary. Overwrites are not atomic. Local links resolve from the HTML directory.
- HTML [dictionaries](../../lib/src/cli/explorer_dictionary.dart) use version 1, a locale and entries matching the [English keys and placeholders](../../tool/explorer/src/english_dictionary.js). Missing keys use English.
