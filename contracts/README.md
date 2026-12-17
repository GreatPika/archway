# Archway contracts

Find each module’s contracts in the [root policy](../architecture.yaml)
or its [interactive graph](https://greatpika.github.io/archway/).
See the [command reference](json/public-contract.md) and [conformance tests](../test/contracts).

## Updating contracts

From the repository root after `dart pub get --enforce-lockfile`:

```sh
dart run tool/validation/generate_contracts.dart
dart run contracts/run_tests.dart
```

The [generator](../tool/validation/generate_contracts.dart) owns the CLI reference,
[result](json/public-result.schema.json) command and status fields, exit codes,
top-level `oneOf`, the full [export schema](json/export-diagnostics.schema.json)
and [manifest](manifest.json) hashes. Use `--check` for read-only verification.
Review inventory changes and set `design_revision` for design changes.

In the [fixture index](json/fixture-index.json), `base` names a passing fixture.
Tests reverse `rejection.changes` to build the failing input in memory.

## Verification limits

Schemas define shape. Text defines semantics. The manifest verifies bytes only.
Neutral fixtures with non-Dart names exercise portable rules only. Report actual analyzer, Flutter, filesystem,
CLI and installed-platform coverage under [verification](../.agents/rules/verification.md#inspection-checks).
