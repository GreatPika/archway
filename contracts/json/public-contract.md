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
export [--policy PATH] [--actual] --format mermaid|html [--explorer-dictionary PATH] [--out PATH [--overwrite]]
skill sync [--dir DIR] [--check]
setup typescript [--offline FILE]
```

Use each option once. Single values accept `--name=value`. The `--` delimiter ends option parsing.
`--root` can follow the command. The default is `architecture.yaml` without parent lookup.
Help and version print text and exit 0 without loading policy. Usage errors stay JSON.

Declare one or more Dart or TypeScript projects, each with a unique ID,
an adapter and nonempty package roots. Policies can mix both languages.
`init` creates `app` at `./` with empty scope, exclusions, subsystems and nodes.
The default template is Dart. `--template typescript` sets `tsconfig: tsconfig.json`.
Both templates preserve existing files and support `--dry-run` and `--no-skill`.
Prepare packages before `check`, even with empty scope. Queries need no preparation.

[TypeScript setup](../../README.md#check-typescript) verifies the release archive
from HTTPS or a local file relative to the working directory. It reuses a
verified installation. Setup returns `ok` with language and archive digest
or `error` with null payload. Both use empty project versions and no policy.
Earlier usage errors have null command identity for setup.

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
from stderr and the document from stdout or `--out`. Policy and response
versions evolve independently. Check defaults to compact findings; `--detail full`
adds coverage, facts and input identity. Equivalent failed assignments in compact
unknowns share ordered `paths`; full retains individual `path` rows.

`tool_versions` contains `archway` and `projects`. Checks and actual exports with an accepted policy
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

## Policy admission and permissions

Square brackets are literal in repository paths, including reachability globs.
Quote paths such as `'src/[id]/page.tsx'` in shell commands and YAML flow lists.

Only a unique integer root `version: 5` is valid. Missing, malformed or
duplicate versions, unknown fields and unavailable adapters fail before
inspection. Every JSON emission uses v7 even before policy admission.
See [upgrade and rollback](../../README.md#upgrade-or-roll-back).

Dart forbids `tsconfig`. TypeScript requires one repository-relative
`tsconfig` file and uses `npm:` package selectors and `node:` builtins.
A TypeScript context identifies a config path and effective options hash.
An assigned file can have several sorted candidates within one TypeScript
project. Only a single selection sets `context_id`. Failed discovery takes
precedence over ambiguity, including across projects.

A direct rule can constrain `type_only` to true or false. Omission covers both.
Path and named queries with differing possible verdicts return undetermined
with `use_kind_unknown`. Retain only common pointers. A denial with uncertain
reason or priority sets `priority_unknown`. Uncertain decisions and uncertain
pinned reasons make examples unevaluable.

Ordinary export maps policy permissions and reports warnings or failures on stderr.
`--actual` runs one full check of prepared projects. Both formats show proved
uses separately from observed manifest declarations and unresolved sites.
They publish a document on `ok`, `negative` and `incomplete` with the check exit.
Read v7 diagnostics on stderr for findings and failures. Usage, invalid policy
and failures before rendering produce no document. Output errors take precedence.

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
