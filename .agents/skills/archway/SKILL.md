---
name: archway
description: Use for architecture.yaml, file placement, imports, dependency changes, refactoring and architecture violations in Archway projects.
---

Run from the project root with root-relative paths. Planned files work too.
Only Dart is enabled. Init creates a v5 app at ./ with empty scope.
Save policy, release and readers before upgrading. Adapt readers to JSON v7,
including path priority_unknown, then set the Dart root version to 5 manually.
Run archway validate before check. Restore all saved inputs together to roll back.
Prepare packages before checking. Prepared Dart checks work offline without Node.

- Before creating or moving files, use `owner` or `node --path` for responsibility, public API and grants. Explore layers with `subsystem`.
- Before importing, use `allows --paths` from consumer to target. Module grants alone do not guarantee file access. Use `--dependency` for named dependencies.
- Queries evaluate policy only. Run `check` after changes on a prepared project for actual and transitive dependencies. Request full evidence only as needed.
- Validate policy edits. Do not relax boundaries to bypass violations.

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

Use `archway COMMAND --help` for details and `archway --version` for identity.
Read JSON status, diagnostics and payload even on nonzero exit. Export sends diagnostics to stderr.

ok=0, negative=1, invalid_policy=2, incomplete=2, error=2, usage_error=64

Inspect policy_decision, reason and rule_pointer for permissions. Only allowed confirms permission.
Review violations and unknowns even when analysis is incomplete.
<!-- archway:sha256:75b4ad7584292043ce9616d32cc5af2aa14659b50fe21a0ee870637f36f479cf -->
