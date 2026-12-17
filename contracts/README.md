# Archway contracts

## Contract map

| Concern | Normative source | Verification |
| --- | --- | --- |
| CLI, policy and results | [Semantics](json/public-contract.md), [policy](json/policy.schema.json), [results](json/public-result.schema.json), [export](json/export-diagnostics.schema.json) | [Validator](json/validate_contract.dart) and [conformance tests](../test/contracts) |
| Corpus, contexts, re-exports, conditional URIs and parts | [Assignment](assignment/design.md) | [Reference](assignment/assignment_reference.dart), assignment tests and prepared Dart projects |
| Runtime, platforms and paths | [Compatibility](compatibility/decisions.md) | [Lexical reference](compatibility/lexical_reference.dart) and host filesystem tests |
| Installation | [Delivery](compatibility/delivery.md) | Git install, update, reinstall, uninstall and installed commands |
| Package origin and declarations | [Provenance](compatibility/package-provenance.md) | Prepared Dart and [Flutter](../tool/ci/README.md#optional-genuine-dart-and-flutter-fixtures) projects |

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
