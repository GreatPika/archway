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

Edit [CLI help](../lib/src/cli/invocation.dart) for command syntax, the policy
schema for Plan patterns and the result schema for shared export versions.
The [generator](../tool/validation/generate_contracts.dart) refreshes these
outputs and the [manifest](manifest.json). Review file additions and removals.
Set `design_revision` separately for design changes.

For read-only checks, pass `--check` to the generator or `--manifest-only`
to the test runner for inventory and hashes alone.

In the [fixture index](json/fixture-index.json), `base` names a passing fixture.
Tests reverse `rejection.changes` to build the failing input in memory.

## Verification limits

Schemas define shape. Text defines semantics. The manifest verifies bytes only.
Neutral fixtures with non-Dart names exercise portable rules only. Report actual analyzer, Flutter, filesystem,
CLI and installed-platform coverage under [verification](../.agents/rules/verification.md#inspection-checks).
