# Archway contracts

[Schemas](json/) define data shape. [Conformance tests](../test/contracts/) and
[CLI tests](../test/cli_test.dart) specify expected behavior. Find the owning
module in [architecture.yaml](../architecture.yaml).

After `dart pub get --enforce-lockfile`, run from the repository root:

```sh
dart run tool/validation/generate_contracts.dart
dart run contracts/run_tests.dart
```

Use `--check` on the generator for read-only verification. Review inventory
changes and update `design_revision` for design changes. The manifest checks bytes only.
