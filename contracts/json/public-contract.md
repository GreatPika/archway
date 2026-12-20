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

## Exact status/exit mapping

```text
Policy version: 3
JSON schema version: 5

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

- [Queries](../../test/query_cli_test.dart) return `negative` for unmatched paths and denied or undetermined permissions.
- [Check](../../test/cli_test.dart) retains violations when analysis is incomplete. A complete check with violations returns `negative`. Warnings do not change status.
- [Policy loading](../../lib/src/policy_loading/policy_loader.dart) stops before inspection on invalid policy or read failure. [Cancellation](../../test/policy_loading_cancellation_test.dart) gives `error` before publication and [`incomplete` during inspection](../../test/runtime_failure_test.dart).

Named dependency queries use policy evidence only; source files and prepared projects are
not required. `priority_unknown` qualifies a proved denial when earlier target evidence
is missing. For `--specifier` and `examples[].to.specifier`, a `dart:` or `package:`
URI must identify the selected key by scheme and first path segment after Dart URI
parsing. Use a rootless URI without authority. Correct mismatches in the command
(`usage_error`) or at the example's specifier (`invalid_policy`). Other spellings,
including relative paths and `file:`, remain independent. Literal rules compare
the original string. No specifier proves package origin or the physical target.

## Layers

Optional policy `layers` partition all top-level modules and subsystems exactly once.
Each subsystem can independently partition its immediate children. Only the nearest
common container governs a grant. Earlier layers may depend on later layers.
Layers never grant access. A reverse grant invalidates the policy at its `allows` entry.

The `subsystem` catalogue returns `root_layers` in declaration order with sorted
members, or `null` when omitted.

## Writes

Version 0.6 uses response schema 5 for all commands. Update validators for the
new command and two-file init results. Policy version 3 is unchanged.

- Init plans the policy then `.agents/skills/archway/SKILL.md`. Use `--no-skill`
  for the previous single-file behavior. A conflict prevents both writes.
- `skill sync` works without policy. It creates or refreshes `archway/SKILL.md`
  under `.agents/skills` or root-relative `--dir`. It checks the embedded digest
  before replacing an older copy. Move edited files aside to reinstall.
  `--check` never writes. Missing or outdated files in check mode and modified
  files in either mode return `negative`. Linked routes are errors.

- [Init](../../test/bootstrap_test.dart) creates files exclusively. Use `--dry-run` to preview conflicts. Inspect `partial` results before retrying.
- [Export](../../test/catalogue_export_test.dart) rejects linked output routes and protects the policy and dictionary. Overwrites are not atomic. Local links resolve from the HTML directory.
- HTML [dictionaries](../../lib/src/cli/explorer_dictionary.dart) use version 1, a locale and entries matching the [English keys and placeholders](../../tool/explorer/src/english_dictionary.js). Missing keys use English.
