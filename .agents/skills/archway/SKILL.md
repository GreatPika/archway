---
name: archway
description: Use for architecture.yaml, file placement, imports, dependency changes, refactoring and architecture violations in Archway projects.
---

Run from the project root with root-relative paths. Planned files work too.

- Before creating or moving files, use `owner` or `node --path` for responsibility, public API and grants. Explore layers with `subsystem`.
- Before importing, use `allows --paths` from consumer to target. Module grants alone do not guarantee file access. Use `--dependency` for named dependencies.
- Queries evaluate policy only. Run `check` after changes on a prepared project for actual and transitive dependencies. Request full evidence only as needed.
- Validate policy edits. Do not relax boundaries to bypass violations.
- Projects support Dart and TypeScript. Prepare Dart packages or npm/pnpm installations before checks. TypeScript inspection needs the authenticated paired distribution; queries need no compiler. Never run project code or install dependencies during inspection.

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
<!-- archway:sha256:f0149755a2a71073f7bc10dacbdcab6aca95e310ef3f592f89bdfa487d76b2fa -->
