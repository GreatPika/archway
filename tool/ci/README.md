# Dart package checks

The [package workflow](../../.github/workflows/dart-package.yml) checks Ubuntu
24.04 x64, macOS 15 arm64 and Windows Server 2025 x64. Results identify the actual
runner host and executed cases, with failures and fixture skips reported
separately.

The workflow samples the package minimum Dart 3.13.3 and moving `stable` on every
matrix host, using the commit-pinned official
[`dart-lang/setup-dart`](https://github.com/dart-lang/setup-dart) action. The
minimum sample follows the SDK floor in [`pubspec.yaml`](../../pubspec.yaml);
these finite CI samples do not define which user SDKs the product permits.
Each job records its actual SDK version and physical root. The action selects
the SDK on PATH and exports `DART_HOME`; the workflow derives `DART_SDK` from
that root and replaces the action's default `PUB_CACHE` with a physically
canonical, isolated cache under `RUNNER_TEMP`. The owned fixture temporary root
is canonicalized separately. Jobs run lock-enforced dependencies, `dart analyze`,
contract manifest verification, the full source suite, installed-command checks
and the SDK installation lifecycle. The receipt-only check
(`dart --suppress-analytics run contracts/run_tests.dart --manifest-only`) must pass
before source tests start. The full source suite discovers contract tests along
with the rest of the source tests; there is no separate conformance dispatch.
The repository contains no C/FFI bridge, bundled library, build hook or compiler
fixture preparation. CI has read-only repository permissions. Main and version
tags run the matrix. Actual candidate results establish the executed platform
and installed-route evidence; workflow configuration alone does not establish
acceptance. No separate manual matrix of OS versions or filesystems is required.

## Optional genuine Dart and Flutter fixtures

Preparation is separate from inspection. `prepare_fixtures.dart` prepares pinned
Flutter 3.47.4 / Dart 3.13.3 plus genuine hosted/path/workspace/Git fixtures. It
requires Git, platform archive extraction tools, a clean tracked checkout and a
fresh output directory. Its pinned Flutter fixture remains on Dart 3.13.3;
that fixture pin is separate from the finite minimum/stable CI evidence samples:

```sh
dart run tool/ci/prepare_fixtures.dart --target macos-arm64 --output /absolute/fresh-fixtures
```

Use `linux-x64` or `windows-x64` on those hosts. Preparation records commands,
hashes and readiness evidence. Select `git-fixture` through
`ARCHWAY_PUB_GIT_FIXTURE` and `flutter-fixture` through
`ARCHWAY_FLUTTER_FIXTURE`; use the prepared embedded Dart SDK on PATH for Flutter
checks. Missing optional fixture coverage is a skip, not a pass or product
Flutter dependency. CI separately prepares its genuine pinned Git fixture with
`test/prepare_package_process_pub.dart`.

## Process and installation evidence

Fixture preparation captures raw stdout and stderr under a deadline, waits for
direct-child completion, and retains a merged diagnostic log on failure. Process
cleanup does not establish descendant ownership through Job Objects or process
groups. Ordinary filesystem tests cover links, inventories, regular
file output, conflicts and residuals; raw malformed-name/native syscall faults
are outside the supported working-copy model.

`dart run tool/installed_package_smoke.dart --install-git REPOSITORY --ref REF
--expected-commit SHA`
installs that committed revision and exercises its SDK-managed installation in
place, including writes, linked-policy reads and check. The SDK owns the bundle
layout. Windows validates the SDK launcher and exercises its referenced executable.
`dart run tool/installation_lifecycle.dart` reuses the same isolated home/cache,
root Git identity validation and maintenance harness. It installs a private
predecessor, updates and reinstalls the original candidate SHA, uninstalls and
installs again. During the required command probe the disposable original
checkout, install source and resolution cache are hidden; the SDK bundle remains
in place and the driver uses only external hosted dependencies. The live
maintainer checkout is not moved. Ordinary process suites keep their source
available and do not claim hidden-source evidence.

Non-tag jobs install the current SHA from the local disposable Git snapshot.
Tag jobs instead install the advertised HTTPS URL/tag, compare its remote peeled
SHA before and after, and validate the installed root lock's URL, ref and
resolved SHA plus package/CLI versions. Hosted dependency bytes may be copied
from the driver cache; Git source caches are never seeded. Local proof is not
fresh remote acquisition. No fixture commits are published, and these checks do
not authorize publication.
