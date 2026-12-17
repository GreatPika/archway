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

## Architecture Pages

The [Pages workflow](../../.github/workflows/architecture.yml) checks the root
policy and exports a fresh graph on pushes to `main`. It publishes the graph
and referenced local Markdown and JSON contracts together. Compare the
[published revision](https://greatpika.github.io/archway/revision.txt) with
`main` to check freshness. A scheduled run retries missed updates every six
hours. Run the workflow manually on `main` to rebuild immediately.

## Optional genuine Dart and Flutter fixtures

Preparation is separate from inspection. `prepare_fixtures.dart` prepares genuine
Flutter and hosted/path/workspace/Git fixtures, using the reviewed versions and
target archive tuples in [`fixture_pins.dart`](fixture_pins.dart). Their embedded
Dart pin is separate from the finite minimum/stable CI evidence samples.
Preparation requires Git, native archive extraction tools, a clean tracked
checkout and a fresh output directory:

```sh
dart run tool/ci/prepare_fixtures.dart --target macos-arm64 --output /absolute/fresh-fixtures
```

Choose a target in [`fixture_pins.dart`](fixture_pins.dart) whose exact ABI
matches the Dart process running the command. Preparation rejects an unknown
target or a mismatching execution ABI before source or archive work and output
creation. It does not detect the physical CPU or whether Dart is emulated;
admission does not establish platform or emulation acceptance. Preparation
records commands, hashes and readiness evidence. Select `git-fixture` through
`ARCHWAY_PUB_GIT_FIXTURE` and `flutter-fixture` through
`ARCHWAY_FLUTTER_FIXTURE`; use the prepared embedded Dart SDK on PATH for Flutter
checks. Missing optional fixture coverage is a skip, not a pass or product
Flutter dependency. CI separately prepares its genuine pinned Git fixture with
[`prepare_package_process_pub.dart`](prepare_package_process_pub.dart):

```sh
dart run tool/ci/prepare_package_process_pub.dart --git BASE DART
dart run tool/ci/prepare_package_process_pub.dart BASE DART
```

Use an absolute path to the Dart executable for `DART`. The `--git` form
requires a fresh `BASE` and verifies the selected package's lock provenance
after Pub succeeds. The plain form prepares hosted, path and workspace fixtures
offline from the existing Pub cache. Neither form runs compiler or CLI checks;
the standalone Git check does not replace the aggregate command's independent
checkout and origin proof or completed fixture receipt.

## Process and installation evidence

Maintainer Git and fixture preparation capture raw stdout and stderr under one
asynchronous command budget starting before launch. Success requires direct-child
exit, stdin close and both output completions within that budget. On failure,
both sinks are revoked before independent, bounded best-effort direct-child
disposal; capture returns its original failure without waiting for cleanup.
Preparation retains a merged diagnostic log on failure. Cleanup establishes
neither descendant ownership through Job Objects or process groups nor hard
preemption of synchronous native work.
Ordinary filesystem tests cover links, inventories, regular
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

For development probes use the installed executable and matching external
Dart SDK. The second command requires the prepared Flutter fixture. On Linux
`ARCHWAY_SYSCALL_TRACE=1` requests syscall checks. Only a completed trace counts.

```sh
dart run test/dart_check_process_smoke.dart "$EXE" "$DART_SDK"
dart run test/dart_flutter_process_smoke.dart "$EXE" "$FLUTTER_SDK" "$ARCHWAY_FLUTTER_FIXTURE"
```

To identify a Git installation, locate the active launcher with `command -v
archway` or `Get-Command archway`. Follow it to the installed bundle. Check
the root `archway` entry in that installation's `pubspec.lock` for the Git
URL, requested ref and full resolved-ref. Version output alone cannot
distinguish revisions.

### Preparing package release identity

Edit only the top-level `version` string in `pubspec.yaml` for a package version
change. From the repository root, explicitly refresh its checked-in compiled
scalar, then run the same read-only freshness check used before lifecycle setup:

```sh
dart run tool/installation_lifecycle.dart --refresh-package-version
dart run tool/installation_lifecycle.dart --check-package-version
```

Do not hand-edit `lib/src/cli/package_version.g.dart`. Refresh preserves the
manifest string's Pub-admitted spelling, does not refresh schemas or receipts,
and exits before any lifecycle checkout, sandbox or capture. The check refuses
missing or stale compiled output without writing. Normal compilation consumes
only the checked-in scalar; Archway never reads the manifest to discover its
version.
The private lifecycle predecessor edits only a directly owned version literal
and regenerates that same scalar before staging those exact two files; aliases
or merged values are not editable predecessor sources. Source-unavailable
command probes still use the existing staged harness and standard SDK bundle,
with no generation, manifest lookup or extra preparation in the probe path.

Non-tag jobs install the current SHA from the local disposable Git snapshot.
Tag jobs instead install the advertised HTTPS URL/tag, compare its remote peeled
SHA before and after, and validate the installed root lock's URL, ref and
resolved SHA plus package/CLI versions. Hosted dependency bytes may be copied
from the driver cache; Git source caches are never seeded. Local proof is not
fresh remote acquisition. No fixture commits are published, and these checks do
not authorize publication.

Follow the [release notes rules](../../.agents/rules/releases.md) when drafting
the GitHub release for the verified tag.

## Selected local release evidence

Select this procedure explicitly for a release candidate. It is not a CI job,
dispatch, publish action or substitute for the ordinary installed/synthetic
lifecycle checks. Run the Flutter segment and then the published-preview
transition from the same exact candidate and the same prepared fixture roots.
Neither a green partial segment nor a recorded skip in a required case closes
the route.

### Genuine Flutter segment

Use a new disposable parent with enough disk for the archive, extracted SDK
and one SDK copy. Set up private HOME/USERPROFILE, XDG directories and a fresh
driver PUB_CACHE there. Keep the stable driver Dart's absolute path. Use the
commands below from that environment (on Windows use equivalent PowerShell
environment settings, absolute Dart executable and argument arrays; check
`$LASTEXITCODE` after each command).

```sh
git clone --no-hardlinks --no-checkout "$CANDIDATE_REPOSITORY" "$RUN/snapshot"
git -C "$RUN/snapshot" checkout --detach "$CANDIDATE_SHA"
git -C "$RUN/snapshot" rev-parse HEAD HEAD^{tree}
git -C "$RUN/snapshot" status --porcelain --untracked-files=all
cd "$RUN/snapshot"
"$DRIVER_DART" --suppress-analytics pub get --enforce-lockfile
"$DRIVER_DART" --suppress-analytics run tool/ci/prepare_fixtures.dart \
  --target "$HOST_TARGET" --output "$RUN/fixtures"
```

The clone must be fresh, its status empty before driver setup, and HEAD the
selected full SHA. Record the observed SHA and tree separately from the prep
receipt. Choose `HOST_TARGET` from [`fixture_pins.dart`](fixture_pins.dart) by
the exact ABI of the driver Dart process, not physical host hardware or the
desired release matrix. This gate does not detect emulation or certify platform
or emulation acceptance. The destination must not exist before the one
preparation call.
Optionally add `--flutter-archive "$OFFICIAL_ARCHIVE"` for the selected official
archive; preparation compares its bytes with the reviewed target hash before
extraction. Never supply an old extract, old receipt, fixtures or pre-resolved
Pub/Git caches. Record the actual command, fresh output path, and exit status.
Retain diagnostics on failure, not a passed segment.

After preparation exits zero, temporarily save the following as
`.dart_tool/local_flutter_evidence.dart` **in the disposable snapshot only**.
Run it with the same absolute driver Dart and three arguments:
`"$DRIVER_DART" --suppress-analytics run .dart_tool/local_flutter_evidence.dart "$RUN/fixtures" "$CANDIDATE_SHA" "$HOST_TARGET"`.
Capture stdout, stderr and the process exit in the run record. The recorder
uses the owning suites' emitted identities and successful completion records
rather than another list or count of cases. Source results must be nonempty
and unskipped except for the explicit Windows dispatch control below. The AOT
suite's terminal summary must agree with its total and unique PASS records.
It uses the receipt's fixture selectors and embedded SDK, but revalidates the
candidate's locked driver dependencies under that SDK in the same private
driver cache, offline, against the bytes prepared by the first lock-enforced
command. A missing cached package blocks the run rather than triggering another
download. Keep the prepared fixture cache separate for provenance.

```dart
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

import '../test/support/json_values.dart';
import '../test/support/process_support.dart';
import '../tool/ci/fixture_pins.dart';
import '../tool/ci/prepare_fixtures.dart';
import '../tool/ci/source_identity.dart';
import '../tool/installed_package_smoke.dart';
import '../tool/validation/json_values.dart' show sameJson;

void require(bool ok, String message) {
  if (!ok) throw StateError(message);
}

Future<void> main(List<String> args) async {
  final root = Directory(Directory(args[0]).resolveSymbolicLinksSync());
  final candidate = args[1], target = args[2];
  final repo = Directory(Directory.current.resolveSymbolicLinksSync());
  final receipt = File(p.join(root.path, 'acceptance-fixtures.json'));
  final m = jsonObject(jsonDecode(receipt.readAsStringSync()));
  final source = await sourceIdentity(repo);
  require(m['schema_version'] == 1 && source['commit'] == candidate &&
      sameJson(source, m['source']) && m['target'] == target,
      'Candidate, receipt source, or target mismatch');
  final index = File(p.join(root.path, 'flutter-index.json'));
  final release = flutterRecord(jsonObject(jsonDecode(index.readAsStringSync())), target);
  final pins = jsonObject(m['pins']);
  final git = jsonObject(pins['git']);
  final flutterPin = jsonObject(pins['flutter']);
  require(release.entries.every((e) => flutterPin[e.key] == e.value) &&
      pins['dart'] == fixtureDartVersion &&
      pins['collection'] == fixtureCollectionVersion &&
      git['url'] == fixtureGitUrl && git['cache_origin'] == fixtureGitUrl &&
      git['ref'] == fixtureGitRef && git['path'] == fixtureGitPackageSubpath,
      'Receipt pins mismatch');
  final ready = await fixtureReadiness(root);
  require(sameJson(ready, m['readiness']), 'Fixture readiness mismatch');
  final config = File(p.join(root.path, 'git-fixture', '.dart_tool',
      'package_config.json'));
  final entries = jsonObjects(jsonObject(jsonDecode(config.readAsStringSync()))['packages']);
  final gitPackage = Directory.fromUri(config.uri.resolve(
      entries.singleWhere((e) => e['name'] == fixtureGitPackageName)['rootUri'] as String))
      .resolveSymbolicLinksSync();
  require(p.isWithin(p.join(root.path, 'pub-cache', 'git'), gitPackage) &&
      await fixtureSha(File(p.join(gitPackage, 'pubspec.yaml'))) ==
          git['package_pubspec_sha256'], 'Selected Git package or digest mismatch');

  final env = jsonObject(m['environment']).cast<String, String>();
  final windows = Platform.isWindows;
  final flutter = p.join(root.path, 'flutter');
  final fixture = p.join(root.path, 'flutter-fixture');
  final sdk = p.join(flutter, 'bin', 'cache', 'dart-sdk');
  require(m['dart_sdk'] == sdk && m['flutter_sdk'] == flutter &&
      m['flutter_fixture'] == fixture &&
      m['git_fixture'] == p.join(root.path, 'git-fixture') &&
      m['pub_fixture'] == p.join(root.path, 'pub') &&
      env['ARCHWAY_FLUTTER_FIXTURE'] == fixture &&
      env['ARCHWAY_PUB_GIT_FIXTURE'] == p.join(root.path, 'git-fixture') &&
      env['PUB_CACHE'] == p.join(root.path, 'pub-cache'),
      'Receipt paths differ from this preparation');
  final dart = p.join(sdk, 'bin', windows ? 'dart.exe' : 'dart');
  final runtime = await runProcess([dart, '--version'],
      timeout: const Duration(seconds: 30), environment: env);
  final runtimeVersion = utf8.decode([...runtime.stdout, ...runtime.stderr]);
  final runtimeTarget = target.replaceAll('-', '_');
  require(runtime.exitCode == 0 &&
      runtimeVersion.startsWith('Dart SDK version: $fixtureDartVersion ') &&
      runtimeVersion.contains('on "$runtimeTarget"'), 'Embedded Dart or ABI mismatch');
  final sdkManifest = jsonObject(jsonDecode(File(
      p.join(flutter, 'bin', 'cache', 'flutter.version.json')).readAsStringSync()));
  require(sdkManifest['frameworkVersion'] == fixtureFlutterVersion &&
      sdkManifest['frameworkRevision'] == release['hash'] &&
      sdkManifest['dartSdkVersion'] == fixtureDartVersion,
      'Extracted Flutter release mismatch');
  stdout.writeln(jsonEncode({
    'candidate': candidate, 'prepared_source': m['source'],
    'host': Platform.operatingSystem, 'target': target,
    'driver_dart': Platform.version, 'embedded_dart': runtimeVersion.trim(),
    'flutter_release': release, 'receipt_sha256': await fixtureSha(receipt),
    'readiness': ready,
  }));

  Future<CapturedProcess> run(List<String> command, String working,
      Map<String, String> environment) async {
    stdout.writeln(jsonEncode({'command': command, 'cwd': working}));
    final result = await runProcess(command, workingDirectory: working,
        environment: environment, timeout: const Duration(minutes: 8));
    stdout.add(result.stdout);
    stderr.add(result.stderr);
    require(result.exitCode == 0, 'Failed command: ${result.exitCode}');
    return result;
  }

  final driverCache = Platform.environment['PUB_CACHE'];
  require(driverCache != null && p.isAbsolute(driverCache) &&
      !p.equals(driverCache, env['PUB_CACHE']!) &&
      Directory(driverCache).existsSync(), 'Expected a separate private driver cache');
  final driverEnv = {...env, 'PUB_CACHE': driverCache!};
  final driverConfig = File(p.join(repo.path, '.dart_tool', 'package_config.json'));
  final driverLock = File(p.join(repo.path, 'pubspec.lock'));
  final lockSha = await fixtureSha(driverLock);
  await run([dart, '--suppress-analytics', 'pub', 'get', '--offline', '--enforce-lockfile'],
      repo.path, driverEnv);
  final configSha = await fixtureSha(driverConfig);
  require(await fixtureSha(driverLock) == lockSha, 'Candidate lock changed');
  stdout.writeln('Embedded Dart driver package config: ${driverConfig.path} ($configSha)');

  final sourceRun = await run([dart, '--suppress-analytics', 'test',
    '--reporter', 'json', 'test/dart_flutter_test.dart'], repo.path, driverEnv);
  final names = <int, String>{}, results = <String, bool>{};
  final frames = const LineSplitter().convert(utf8.decode(sourceRun.stdout))
      .map((line) => jsonObject(jsonDecode(line))).toList();
  for (final frame in frames) {
    if (frame['type'] == 'testStart') {
      final test = jsonObject(frame['test']);
      names[test['id'] as int] = test['name'] as String;
    }
    if (frame['type'] == 'testDone' && frame['hidden'] == false) {
      final name = names[frame['testID']]!;
      require(frame['result'] == 'success' && !results.containsKey(name) &&
          frame['skipped'] is bool, 'Bad or duplicate result: $name');
      results[name] = frame['skipped'] as bool;
    }
  }
  const dispatch = 'rejected synthetic Flutter candidate permits complete Git pub proof';
  require(frames.isNotEmpty && frames.last['type'] == 'done' &&
      frames.last['success'] == true &&
      frames.where((frame) => frame['type'] == 'done').length == 1 &&
      results.remove(dispatch) == windows && results.isNotEmpty &&
      results.values.every((skipped) => !skipped), 'Required source cases missing');
  stdout.writeln(jsonEncode({'source_passed': results.keys.toList(),
    'synthetic_dispatch': windows ? 'intentional Windows skip' : 'passed'}));

  final install = InstallationSandbox('archway-flutter-release-');
  stdout.writeln('Private Flutter installation: ${install.base.path}');
  try {
    final version = (loadYaml(File(p.join(repo.path, 'pubspec.yaml'))
        .readAsStringSync()) as Map)['version'] as String;
    final exe = await install.install(url: repo.path, ref: candidate,
        commit: candidate, version: version);
    verifyVersionOutput(await run([exe, '--version'], install.base.path,
        install.environment), version);
    final aot = await run([dart, '--suppress-analytics', 'run',
      p.join(repo.path, 'test', 'dart_flutter_process_smoke.dart'),
      exe, flutter, fixture], repo.path, driverEnv);
    final lines = const LineSplitter().convert(utf8.decode(aot.stdout));
    final passes = lines.where((line) => line.startsWith('PASS flutter ')).toList();
    final summary = RegExp(r'^([0-9]+) real Flutter AOT checks passed; no launcher execution or project writes; syscall tracing=(true|false)$');
    final completions = lines.where(summary.hasMatch).toList();
    require(completions.length == 1 && completions.single == lines.last,
        'Missing or duplicate installed Flutter completion');
    final completed = int.parse(summary.firstMatch(completions.single)!.group(1)!);
    require(completed > 0 && passes.length == completed &&
        passes.toSet().length == completed,
        'Required installed Flutter cases missing or duplicated');
    String onePath(String prefix) =>
        lines.singleWhere((line) => line.startsWith(prefix)).substring(prefix.length);
    final sdkCopy = onePath('SDK copy: ');
    final copyRoot = onePath('SDK copy removed: ');
    require(p.dirname(sdkCopy) == copyRoot && p.dirname(copyRoot) == root.path &&
        p.basename(copyRoot).startsWith('archway-flutter-process-') &&
        FileSystemEntity.typeSync(copyRoot, followLinks: false) ==
            FileSystemEntityType.notFound,
        'SDK copy was not in the owning scratch root or was not removed');
  } finally {
    await install.dispose();
  }
  require(!install.base.existsSync(), 'Flutter installation was not disposed');
  require(await fixtureSha(driverLock) == lockSha &&
      await fixtureSha(driverConfig) == configSha, 'Locked driver inputs changed');
  stdout.writeln('Flutter segment passed on $target at $candidate.');
}
```

The Flutter candidate install is local to this segment and is not a public Git
acquisition claim. The Windows SDK launcher is a validated batch file; the
process invocation uses its verified executable target, with the embedded
`dart.exe` selected by the owning smoke. The ordinary Flutter-bin control in
the source suite checks the distinct platform rule. Do not infer an
unexecuted host from another host's result.

Keep the fresh fixture roots for the transition; do not prepare again. Record
the single scratch SDK copy made by the owning AOT suite and verify that its
temporary root and the Flutter installation are gone. After the transition,
dispose of the snapshot, private HOME, caches, extracts and outputs on both
success and failure. Keep only diagnostic records and optionally the verified
official archive bytes.

### Published preview to exact candidate

Only run after the selected full candidate SHA is the publicly visible tip of
`refs/heads/archway-audit-remediation` at `https://github.com/GreatPika/archway.git`.
A local checkout, local tag, acquisition from `main`, or Git URL rewrite does
not qualify. Read the candidate branch before and after the transition; install
by exact SHA, not by the moving branch name. Use the same disposable snapshot
and fresh prep from the Flutter segment. Pass the exact receipt SHA-256 recorded
there; this is a handoff of an already admitted run, not a second preparation.

Save this block as `.dart_tool/local_preview_transition.dart` **in the
disposable snapshot only**. From the snapshot run
`"$DRIVER_DART" --suppress-analytics run .dart_tool/local_preview_transition.dart "$RUN/fixtures" "$CANDIDATE_SHA" "$RECEIPT_SHA256"`.
Record stdout, stderr and the process exit. Record each actual remote branch
and tag readback separately from the SDK install descriptor. A preview-only
or local-path rehearsal is a separate observation, not a passed transition. The SDK sandbox stages only the existing driver's hosted
dependencies; it must acquire the canonical Git sources itself. The version
and query run from a foreign working directory using the absolute SDK bundle
executable verified at each stage, never a PATH lookup. The old and new JSON
contracts permit the same module grant expressed in their respective policy
formats. Check each policy hash and envelope version independently.

```dart
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

import '../test/support/json_values.dart';
import '../test/support/process_support.dart';
import '../tool/ci/source_identity.dart';
import '../tool/installed_package_smoke.dart';
import '../tool/validation/json_values.dart' show sameJson;

// Keep each finite observation adjacent to its failure diagnosis.
// ignore: avoid_positional_boolean_parameters
void require(bool result, String message) {
  if (!result) throw StateError(message);
}

String digest(File file) => sha256.convert(file.readAsBytesSync()).toString();

Future<void> main(List<String> args) async {
  final repo = Directory(Directory.current.resolveSymbolicLinksSync());
  final fixtures = Directory(args[0]).resolveSymbolicLinksSync();
  final candidate = args[1];
  final receipt = File(p.join(fixtures, 'acceptance-fixtures.json'));
  final m = jsonObject(jsonDecode(receipt.readAsStringSync()));
  final source = await sourceIdentity(repo);
  require(digest(receipt) == args[2] && source['commit'] == candidate &&
      sameJson(source, m['source']), 'Different candidate or preparation');
  final fixtureEnv = jsonObject(m['environment']).cast<String, String>();
  final pub = p.join(fixtures, 'pub'), git = p.join(fixtures, 'git-fixture');
  require(m['pub_fixture'] == pub && m['git_fixture'] == git &&
      fixtureEnv['PUB_CACHE'] == p.join(fixtures, 'pub-cache') &&
      fixtureEnv['ARCHWAY_PUB_GIT_FIXTURE'] == git, 'Unexpected fixture paths');
  final driver = Platform.resolvedExecutable;
  final driverCache = Platform.environment['PUB_CACHE'];
  require(driverCache != null && !p.equals(driverCache, fixtureEnv['PUB_CACHE']!),
      'Expected the separate locked driver cache');

  const url = 'https://github.com/GreatPika/archway.git';
  const publishedCandidate = 'refs/heads/archway-audit-remediation';
  const preview = 'v0.2.0';
  const previewCommit = '01fe9a15fd199ca670558bca021e7e742029a0a5';
  final version = (loadYaml(File(p.join(repo.path, 'pubspec.yaml'))
      .readAsStringSync()) as YamlMap)['version'] as String;
  final install = InstallationSandbox('archway-preview-transition-');
  stdout.writeln(jsonEncode({'transition_home': install.home.path,
    'transition_cache': install.cache.path, 'driver': driver,
    'candidate': candidate, 'receipt_sha256': args[2]}));
  try {
    await install.prepare(repo.path, candidate);
    require(!Directory(p.join(install.cache.path, 'git')).existsSync(),
        'Git cache was seeded before public acquisition');
    final sample = RegExp(r'^\x60{3}yaml\r?\n(version: 3\r?\n[\s\S]*?)^\x60{3}\r?$',
      multiLine: true).allMatches(File(p.join(repo.path, 'README.md'))
          .readAsStringSync()).single.group(1)!;
    final previewPolicy = sample.replaceFirst('version: 3', 'version: 1')
        .replaceFirst(RegExp(r'^subsystems: \[\]\r?\n', multiLine: true), '');
    final project = Directory(p.join(install.base.path, 'policy'))..createSync();
    final foreign = Directory(p.join(install.base.path, 'foreign'))..createSync();
    final input = File(p.join(project.path, 'architecture.yaml'));

    Future<CapturedProcess> run(List<String> command, Map<String, String> env) async {
      stdout.writeln(jsonEncode({'command': command, 'cwd': foreign.path}));
      final result = await runProcess(command, workingDirectory: foreign.path,
        environment: env, timeout: const Duration(minutes: 8));
      stdout.add(result.stdout);
      stderr.add(result.stderr);
      stdout.writeln(jsonEncode({'process_exit': result.exitCode}));
      require(result.exitCode == 0, 'Transition process failed');
      return result;
    }

    Future<void> checkCandidateBranch(String when) async {
      final remote = await install.git(['ls-remote', '--exit-code', url,
        publishedCandidate], cwd: foreign.path);
      final fields = remote.split(RegExp(r'\s+'));
      require(fields.length == 2 && fields[0] == candidate &&
          fields[1] == publishedCandidate,
          'Canonical public candidate branch does not point to the selected SHA');
      stdout.writeln(jsonEncode({'remote_candidate_branch_check': when,
        'url': url, 'branch': fields[1], 'resolved_ref': fields[0]}));
    }

    Future<void> checkTag(String when) async {
      await install.verifyRemoteTag(url, preview, previewCommit);
      stdout.writeln(jsonEncode({'remote_tag_check': when, 'url': url,
        'ref': preview, 'resolved_ref': previewCommit}));
    }

    Future<String> observe(String ref, String commit, String expected, int schema,
        String policy) async {
      final policyBytes = utf8.encode(policy);
      final policyHash = sha256.convert(policyBytes).toString();
      input.writeAsBytesSync(policyBytes, flush: true);
      bool samePolicy() => p.equals(input.resolveSymbolicLinksSync(), input.path) &&
          digest(input) == policyHash;
      stdout.writeln(jsonEncode({'sdk_install': driver, 'url': url,
        'ref': ref, 'commit': commit, 'home': install.home.path}));
      final exe = await install.install(url: url, ref: ref,
        commit: commit, version: expected);
      verifyVersionOutput(await run([exe, '--version'], install.environment), expected);
      require(samePolicy(), 'Policy path or bytes changed before query');
      final result = await run([exe, '--root', project.path, 'allows', 'app', 'core'],
        install.environment);
      require(result.stderr.isEmpty, 'Unexpected installed query stderr');
      final raw = utf8.decode(result.stdout);
      require(raw.endsWith('\n') && !raw.startsWith('\ufeff') &&
          raw.trimRight() == raw.substring(0, raw.length - 1),
        'Expected a single UTF-8 JSON result followed by LF');
      final frame = jsonObject(jsonDecode(raw));
      final payload = jsonObject(frame['payload']);
      final versions = jsonObject(frame['tool_versions']);
      require(frame['schema_version'] is int && frame['schema_version'] == schema &&
          frame['command'] == 'allows' && frame['status'] == 'ok' &&
          frame['exit_code'] is int && frame['exit_code'] == result.exitCode &&
          versions['archway'] == expected &&
          frame['resolved_root'] == project.resolveSymbolicLinksSync() &&
          frame['policy_path'] == 'architecture.yaml' &&
          frame['policy_hash'] == 'sha256:$policyHash' && samePolicy() &&
          payload['policy_only'] == true && payload['mode'] == 'ids' &&
          payload['decision_scope'] == 'module' && payload['from_id'] == 'app' &&
          payload['to_id'] == 'core' && payload['policy_decision'] == 'allowed' &&
          payload['reason'] == 'declared_allow', 'Wrong installed decision or identity');
      stdout.writeln(jsonEncode({'observed_schema': schema,
        'package_and_frame_version': expected, 'executable': exe,
        'policy': input.path, 'policy_sha256': policyHash}));
      return exe;
    }

    await checkCandidateBranch('before transition');
    await checkTag('before preview install');
    final previous = await observe(preview, previewCommit, preview.substring(1), 1, previewPolicy);
    await checkTag('after preview acquisition');
    final exe = await observe(candidate, candidate, version, 3, sample);
    require(!p.equals(previous, exe), 'The preview bundle was not replaced');
    final output = p.join(install.base.path, 'provenance-output');
    require(!Directory(output).existsSync(), 'Provenance output is not fresh');
    final result = await run([driver,
      '--packages=${p.join(repo.path, '.dart_tool', 'package_config.json')}',
      p.join(repo.path, 'test', 'package_provenance_process_smoke.dart'),
      exe, repo.path, pub, git, output], {
      ...install.environment,
      'PUB_CACHE': fixtureEnv['PUB_CACHE']!,
      'PUB_HOSTED_URL': fixtureEnv['PUB_HOSTED_URL']!,
      'PATH': fixtureEnv['PATH']!,
    });
    final lines = const LineSplitter().convert(utf8.decode(result.stdout))
        .map((line) => line.trim()).where((line) => line.isNotEmpty).toList();
    final summary = RegExp(
        r'^([0-9]+) package provenance AOT process checks passed; host-only evidence\.$');
    final completions = lines.where(summary.hasMatch).toList();
    require(completions.length == 1 && completions.single == lines.last,
        'Expected one terminal installed provenance summary');
    final completed =
        int.tryParse(summary.firstMatch(completions.single)!.group(1)!);
    final passes = lines
        .where((line) => line.startsWith('PASS '))
        .map((line) => line.substring(5, line.indexOf(':'))).toList();
    require(completed != null && completed > 0 && passes.length == completed &&
        passes.toSet().length == completed,
        'Installed provenance cases missing, unexpected, or duplicated');
    await checkCandidateBranch('after candidate and provenance');
  } finally {
    await install.dispose();
  }
  require(FileSystemEntity.typeSync(install.base.path, followLinks: false) ==
    FileSystemEntityType.notFound, 'Transition Home was not disposed');
  stdout.writeln('Transition installation removed: ${install.base.path}');
  stdout.writeln('Published preview transition passed at $candidate.');
}
```

Inspect the two `installed_git` records from the SDK identity owner alongside
the actual version and query outputs. They bind the launcher to the persisted
Archway root lock and installed package manifest by canonical URL, requested
ref, resolved commit and package version. On Windows retain the additional
batch-launcher evidence. Record all named `PASS` lines and the terminal summary
from the provenance smoke. Record cleanup for the complete route and exercise a
failed attempt or cleanup control; a runner exception, leaked temporary root,
or missing required record is not release evidence. Neither segment publishes
anything.
