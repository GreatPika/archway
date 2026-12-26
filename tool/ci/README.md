# Package and compiler checks

Use workflow path filters instead of skip directives. [Package checks](../../.github/workflows/dart-package.yml)
run on three hosts. [Explorer](../../.github/workflows/explorer.yml) and
[ADR checks](../../.github/workflows/decisions.yml) run independently on Linux.
Update each filter when its inputs change, including ADR owners outside `lib/`.
Release tags run these workflows regardless of paths.

The separate [private TypeScript compiler workflow](../../.github/workflows/typescript.yml)
checks native Go on Linux x64, macOS arm64 and Windows x64. It does not enable
public TypeScript selection. [Build pins](../typescript/pins.json) bind the
Microsoft source archive, unmodified compiler version, Go toolchain, module
inputs and every embedded default library. [Dependency checksums](../typescript/dependencies.sum)
retain all upstream entries and add the transitive tool graph's missing sums;
module versions remain unchanged.

For contributor builds, use Python 3.9+ and a fresh absolute directory outside
the checkout. Preparation downloads authenticated inputs; subsequent stages use
the pinned toolchain, never the ambient Go installation or workspace.

```sh
python3 tool/typescript/build.py prepare --work /absolute/compiler-build
python3 tool/typescript/build.py dependencies --work /absolute/compiler-build
python3 tool/typescript/test_build.py --work /absolute/compiler-build
python3 tool/typescript/build.py build --work /absolute/compiler-build
python3 tool/typescript/build.py static --work /absolute/compiler-build
python3 tool/typescript/build.py test --work /absolute/compiler-build
python3 tool/typescript/build.py verify --work /absolute/compiler-build
```

Repeat `prepare` after editing peer source. Compilation accepts `--target`
`linux-amd64`, `darwin-arm64` or `windows-amd64`; execution checks need that
native host. Outputs under `out/<target>/` include the helper, SHA-256 receipt
and Go build information; `dependencies.json` records the resolved graph.
Keep these outputs outside source and policy scope. The pipe check runs with
an empty toolchain PATH and decoy project libraries; native semantics load
embedded Promise declarations through the real compiler without disk fallback.

If the [published revision](https://greatpika.github.io/archway/revision.txt) trails `main`,
wait for the scheduled refresh or run [Architecture Pages](../../.github/workflows/architecture.yml) on `main`.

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

Keep the Git installation route Dart-only, without Node, Flutter, a C compiler, custom wrappers,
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
