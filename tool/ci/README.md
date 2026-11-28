# Dart package checks

The [package workflow](../../.github/workflows/dart-package.yml) checks Ubuntu
24.04 x64, macOS 15 arm64 and Windows Server 2025 x64. Results identify the actual
runner host and executed cases, with failures and fixture skips reported
separately.

The workflow tests both Dart 3.13.3 and 3.14.0 on every matrix host, using
official archives with pinned SHA-256 hashes,
lock-enforced dependencies, `dart analyze`, the full source suite, aggregate
contracts, installed-command checks and the SDK installation lifecycle. The
repository contains no C/FFI bridge, bundled library, build hook or compiler
fixture preparation. CI has read-only repository permissions. Main and version
tags run the matrix. These automated checks provide platform acceptance without
a separate manual matrix of OS versions or filesystems.

## Optional genuine Dart and Flutter fixtures

Preparation is separate from inspection. `prepare_fixtures.dart` prepares pinned
Flutter 3.47.4 / Dart 3.13.3 plus genuine hosted/path/workspace/Git fixtures. It
requires Git, platform archive extraction tools, a clean tracked checkout and a
fresh output directory. Its pinned Flutter fixture remains on Dart 3.13.3;
that fixture pin is separate from the supported standalone SDK matrix:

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

Dart process capture retains raw streams, deadlines, direct-child completion and
failure receipts. It does not establish descendant ownership through Job Objects
or process groups. Ordinary filesystem tests cover links, inventories, regular
file output, conflicts and residuals; raw malformed-name/native syscall faults
are outside the supported working-copy model.

`dart run tool/installed_package_smoke.dart --install-git REPOSITORY --ref REF`
installs that committed revision and runs its real executable. A dedicated smoke
copies only the executable and exercises writes, linked-policy reads and check.
Windows validates the SDK launcher and exercises its referenced executable.
`dart run tool/installation_lifecycle.dart` uses an isolated home/cache and
private Git fixture to install a predecessor, update, reinstall, uninstall and
install again with source/cache checkouts hidden. Hosted package bytes may be
copied from the driver cache; this is SDK lifecycle evidence, not fresh network
acquisition. No fixture commits are published.
