# Dart package checks

The [package workflow](../../.github/workflows/dart-package.yml) defines the
SDK and OS matrix, checks and installation commands. Report actual runs and
skips per host. See [verification](../../.agents/rules/verification.md) for local checks.

## Architecture Pages

Compare the [published revision](https://greatpika.github.io/archway/revision.txt)
with `main`. To rebuild immediately, run [Architecture Pages](../../.github/workflows/architecture.yml)
on `main`.

## Optional genuine Dart and Flutter fixtures

From a clean checkout with Git and native archive tools, choose the
[pinned target](fixture_pins.dart) matching the driver Dart process ABI.
Use a fresh output path. Preparation can download dependencies.

```sh
dart run tool/ci/prepare_fixtures.dart --target macos-arm64 --output /absolute/fresh-fixtures
```

Set `ARCHWAY_PUB_GIT_FIXTURE` and `ARCHWAY_FLUTTER_FIXTURE` to the output's
`git-fixture` and `flutter-fixture` directories. For
[Flutter tests](../../test/dart_flutter_test.dart), put the prepared Flutter
SDK's embedded Dart on PATH.

For Git alone, use a fresh `BASE` and an absolute Dart executable. Omit
`--git` to prepare hosted, path and workspace fixtures from the offline cache.

```sh
dart run tool/ci/prepare_package_process_pub.dart --git BASE DART
```

## Process and installation evidence

Use the [package workflow](../../.github/workflows/dart-package.yml) commands
for [installed checks](../installed_package_smoke.dart) and the
[SDK lifecycle](../installation_lifecycle.dart). Only a published tag can
establish the [remote release identity](../../contracts/compatibility/delivery.md#required-evidence).
For an existing installation, follow the active launcher to the bundle and
check its root Git entry in `pubspec.lock`. Version output alone cannot identify a commit.

Run individual probes with the installed executable and matching SDKs.
On Linux set `ARCHWAY_SYSCALL_TRACE=1` to request tracing. Count only completed traces.

```sh
dart run test/dart_check_process_smoke.dart "$EXE" "$DART_SDK"
dart run test/dart_flutter_process_smoke.dart "$EXE" "$FLUTTER_SDK" "$ARCHWAY_FLUTTER_FIXTURE"
```

### Preparing package release identity

Edit the top-level `version` in [pubspec.yaml](../../pubspec.yaml). Regenerate
the compiled version before following the [release notes rules](../../.agents/rules/releases.md).

```sh
dart run tool/installation_lifecycle.dart --refresh-package-version
dart run tool/installation_lifecycle.dart --check-package-version
```
