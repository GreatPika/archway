# Package and compiler checks

Use workflow path filters instead of skip directives. [Package checks](../../.github/workflows/dart-package.yml)
run on three hosts. [Explorer](../../.github/workflows/explorer.yml) and
[ADR checks](../../.github/workflows/decisions.yml) run independently on Linux.
Update each filter when its inputs change, including ADR owners outside `lib/`.
Release tags run these workflows regardless of paths.

The [distribution workflow](../../.github/workflows/distribution.yml) calls the
[native compiler workflow](../../.github/workflows/typescript.yml) once on
Linux x64, macOS arm64 and Windows x64, then checks each paired archive.
Git installation remains a separate package job. Candidates do not enable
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

## Paired archive candidates

After the native gates above, use an absolute external Dart executable and a
fresh output outside the checkout:

```sh
python3 tool/distribution/build.py --compiler-work /absolute/compiler-build --dart /absolute/dart-sdk/bin/dart --output /absolute/candidate
```

The ZIP contains `archway` (`archway.exe` on Windows), its fixed `private/`
compiler, license files, derived dependency `NOTICES` and `distribution.json`.
`candidate.json` outside the
ZIP binds the entire archive, both executable digests, target, compiler pins
and source inputs. Obtain its expected SHA-256 through an authenticated workflow
or release channel; an untrusted adjacent checksum is not authentication.
The installer requires that digest explicitly, verifies all members and modes
before staging, replaces the complete directory and retains the prior copy if
restoration itself fails. Its error identifies the recovery path.
[Archive admission](../distribution/archive.py) owns the private layout. Changes
to pins, members or permissions require the installed lifecycle checks below.

```sh
python3 tool/distribution/install.py install --archive ARCHIVE --sha256 TRUSTED_SHA256 --destination /canonical/parent/archway
python3 tool/distribution/install.py remove --destination /canonical/parent/archway
python3 tool/distribution/lifecycle.py --archive ARCHIVE --sha256 TRUSTED_SHA256 --private-probe PRIVATE_PROBE --foreign-probe FOREIGN_PROBE --dart /absolute/dart-sdk/bin/dart --compiler-work /absolute/compiler-build --evidence /absolute/lifecycle.json
```

The two private acceptance executables remain outside the ZIP. They exercise
compiled helper pins and actual mixed inspection beside the installed pair;
the packaged default currently exercises its existing Dart and policy routes.
Its unused TypeScript defines can be removed by tree shaking; the
[contract's coordinated public switch](../../docs/planning/plans/2026-12-26-typescript-adapter-and-distribution.md#execution-units)
owns default composition and final public artifact acceptance. Runtime commands
never import the installer, unpack archives or choose helper pins from environment.
The lifecycle builds a synthetic prior AOT package identity, verifies full-directory
update, trust refusals with retained Dart evidence, reinstall and removal with an
SDK-only tool PATH plus executable decoys, and drains a real issued native child
on cancellation before the next trusted launch. Python is build/verification tooling,
not an installed-command dependency. Candidate workflow dispatch can select hosts;
final release evidence requires all three, with macOS normally checked locally
before independent review and remaining remote checks only after review closes.

[Operation evidence](observe_operations.py) calibrates successful, missing and
denied reads, a real descendant and loopback network before archive builds.
macOS applies inherited kernel source/network denials; Linux requires `strace`.
Windows uses a private sequential ETW logger and `tracerpt`. Each capture saves
current OS `ProviderMetadata` beside its trace; manifest file/network/image payloads
must match that schema. Classic process/thread rundown supplies lifetime identity.
`Cleanup`/`Close` are validated release metadata; each `Close` retires FileObject
state. Acquisitions and I/O retain attribution to the observed actor tree.
Only the console host at `GetSystemDirectoryW`'s exact path joins the
trusted executables; project/PATH/environment names cannot select it.
Raw traces, manifest digests and operation completions remain in the CI artifact.
The logger collects file/process/network evidence, not CPU samples or benchmarks.
Loss, unsupported event attribution, a size cap, missing terminal events or an
unpopulated STOP statistic leaves evidence incomplete. Windows schema and API
capability must pass actual runner calibration; portable decoder tests alone
cannot certify it. The lifecycle temporarily moves its owned compiler work out
of reach and restores it in `finally`; keep that directory idle during the run.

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
