# Archway contracts

## Contract map

| Concern | Normative source | Verification |
| --- | --- | --- |
| CLI, policy and results | [Semantics](json/public-contract.md), [policy](json/policy.schema.json), [results](json/public-result.schema.json), [export](json/export-diagnostics.schema.json) | [Validator](json/validate_contract.dart) and [conformance tests](../test/contracts) |
| Corpus, contexts, re-exports, conditional URIs and parts | [Assignment](assignment/design.md) | [Reference](assignment/assignment_reference.dart), assignment tests and prepared Dart projects |
| Runtime, platforms and paths | [Compatibility](compatibility/decisions.md) | [Lexical reference](compatibility/lexical_reference.dart) and host filesystem tests |
| Installation | [Delivery](compatibility/delivery.md) | Git install, update, reinstall, uninstall and installed commands |
| Package origin and declarations | [Provenance](compatibility/package-provenance.md) | Prepared Dart and [Flutter](../tool/ci/README.md#optional-genuine-dart-and-flutter-fixtures) projects |

## Verification

From the repository root, run `dart pub get --enforce-lockfile`, then
`dart run contracts/run_tests.dart`. This verifies the inventory and SHA-256
hashes before running `dart test test/contracts`. Append `--manifest-only`
to check bytes alone. CI runs that check before the full source suite.

## Updating contracts

Update the affected normative text, fixtures and schemas together. Keep policy
and response versions independent of artifact and design revisions. Refresh
the affected revisions and [manifest](manifest.json) hashes last.

The local `$defs.versions` in `json/public-result.schema.json` is the version-shape
authority. When it changes, manually synchronize the independently usable local
projection in `json/export-diagnostics.schema.json` in the same change.
The standalone export versions test in
[public_contract_test.dart](../test/contracts/public_contract_test.dart)
compares both bindings and complete definitions.

Regenerate Plan's Dart projection from the repository root with
`dart run tool/validation/generate_policy_path_pattern.dart` after changing
root `properties`, the `forbidden_dependencies` shape or its referenced
definitions, `$defs.useSelector.pattern`, `$defs.path.pattern` or
`$defs.namedExceptionUri.allOf`. The
[schema tests](../test/contracts/json_schema_test.dart) verify the exact bytes.
Runtime admission owns YAML typing, lexical path checks and bound native vocabularies.

## Verification limits

Schemas define shape. Text defines semantics. The runner checks scenario file
hashes without executing every scenario. Neutral fixtures with non-Dart names
exercise portable rules only. Report actual analyzer, Flutter, filesystem,
CLI and installed-platform coverage under [verification](../.agents/rules/verification.md#inspection-checks).
