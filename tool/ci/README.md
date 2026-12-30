# Dart package checks

Use workflow path filters instead of skip directives. [Package checks](../../.github/workflows/dart-package.yml)
run on three hosts. [Explorer](../../.github/workflows/explorer.yml) and
[ADR checks](../../.github/workflows/decisions.yml) run independently on Linux.
Update each filter when its inputs change, including ADR owners outside `lib/`.
Release tags run all three workflows regardless of paths.

If the [published revision](https://greatpika.github.io/archway/revision.txt) trails `main`,
wait for the scheduled refresh or run [Architecture Pages](../../.github/workflows/architecture.yml) on `main`.

## Explorer

Use the [TypeScript preview build](../../README.md#check-typescript) to prepare
`tool/typescript/typescript.bin` with the pinned Node version. Then in
`tool/explorer` run `npm ci --ignore-scripts`, `npm run build` and `npm test`.
The Linux job checks both generated files for drift and exercises the fresh
permission and actual HTML exports plus mixed Mermaid output. The mixed test
installs the archive in a temporary home.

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

Keep installation Dart-only, without Node, Flutter, a C compiler, custom wrappers,
updaters, archive caches, build hooks, native assets, FFI or asset overrides.
Use the [CI matrix](../../.github/workflows/dart-package.yml) for [Git identity and installed checks](../installed_package_smoke.dart)
and [SDK lifecycle](../installation_lifecycle.dart). Report runs and skips [per host](../../.agents/rules/verification.md).
Only tag runs verify remote release identity. Inspect the active bundle’s `pubspec.lock`.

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
