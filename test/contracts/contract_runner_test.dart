import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:test/test.dart';

import '../../contracts/run_tests.dart';

// These isolated manifest faults and exit-propagation cases exercise the same contract-runner boundary.
// ignore: source-lines-of-code, halstead-volume, maintainability-index
void main() {
  test('runner preserves successful and failing test exits without changing fixtures', () async {
    final root = Directory.systemTemp.createTempSync(
      'archway-contract-status-',
    );
    addTearDown(() => root.deleteSync(recursive: true));
    Directory('${root.path}/fixtures').createSync(recursive: true);
    final seed = File('${root.path}/fixtures/seed.json')
      ..writeAsStringSync('{}');
    File('${root.path}/manifest.json').writeAsStringSync(
      jsonEncode({
        'files': {
          'fixtures/seed.json': sha256
              .convert(seed.readAsBytesSync())
              .toString(),
        },
      }),
    );
    for (final status in [0, 2]) {
      var executions = 0;
      expect(
        await runContractChecks(
          root,
          executeTests: () async {
            executions++;
            return status;
          },
        ),
        status == 0 ? 0 : 1,
      );
      expect(executions, 1);
      expect(seed.readAsStringSync(), '{}');
    }
  });
  test('runner rejects bad inventory before dispatching tests', () async {
    final root = Directory.systemTemp.createTempSync(
      'archway-contract-dispatch-',
    );
    addTearDown(() => root.deleteSync(recursive: true));
    Directory('${root.path}/fixtures').createSync(recursive: true);
    File('${root.path}/manifest.json').writeAsStringSync('{"files":{}}');
    File('${root.path}/unlisted.json').writeAsStringSync('{}');
    var dispatched = false;
    expect(
      await runContractChecks(
        root,
        executeTests: () async {
          dispatched = true;
          return 0;
        },
      ),
      1,
    );
    expect(dispatched, isFalse);
  });
  test('manifest-only verifies bytes without starting tests', () async {
    final root = _isolatedRunner();
    final receipt = File('${root.path}/manifest.json');
    receipt.writeAsStringSync('{"files":{"run_tests.dart":"stale"}}');
    final rejected = await _invokeRunner(root, ['--manifest-only']);
    expect(rejected.exitCode, 1);
    expect(rejected.stdout, isEmpty);
    expect(rejected.stderr, contains('hash mismatch: run_tests.dart'));

    final runner = File('${root.path}/run_tests.dart');
    receipt.writeAsStringSync(
      jsonEncode({
        'files': {
          'run_tests.dart': sha256.convert(runner.readAsBytesSync()).toString(),
        },
      }),
    );
    // The isolated root has no package or suite: real child dispatch cannot succeed.
    final accepted = await _invokeRunner(root, ['--manifest-only']);
    expect(accepted.exitCode, 0, reason: '${accepted.stderr}');
    expect(accepted.stdout, isEmpty);
    expect(accepted.stderr, isEmpty);
  });
  test(
    'unsupported arguments reject before receipt or test dispatch',
    () async {
      final root = _isolatedRunner();
      // A receipt read here would fail before the runner could reach a child.
      File('${root.path}/manifest.json').writeAsStringSync('not a receipt');
      for (final arguments in [
        ['--manifest-ony'],
        ['--manifest-only', 'extra'],
        ['--manifest-only', '--manifest-only'],
        ['test/contracts'],
      ]) {
        final rejected = await _invokeRunner(root, arguments);
        expect(rejected.exitCode, 1);
        expect(rejected.stdout, isEmpty);
        expect(const LineSplitter().convert(rejected.stderr as String), [
          'Usage: dart run contracts/run_tests.dart [--manifest-only]',
        ]);
      }
    },
  );
  test(
    'default SDK child runs real tests without a writable analytics home',
    () async {
      final root = _isolatedRunner();
      final project = root.parent;
      final fixture = _prepareAnalyticsProbe(root);
      final home = Directory('${project.path}/analytics-home')..createSync();
      final environment = _analyticsProbeEnvironment(project, home);
      for (final passes in [true, false]) {
        fixture.writeAsStringSync(_analyticsFixture(passes));
        final result = await _runWithReadOnlyHome(project, environment);
        if (result == null) return;
        _expectProbeVerdict(result, passes);
        expect(home.listSync(), isEmpty);
      }
    },
    skip: Platform.isLinux
        ? false
        : 'A private read-only mount fixture requires Linux.',
  );

  test('manifest rejects modified, missing and unlisted contract bytes', () {
    final root = Directory.systemTemp.createTempSync(
      'archway-contract-manifest-',
    );
    addTearDown(() => root.deleteSync(recursive: true));
    final source = File('${root.path}/contract.json')
      ..writeAsStringSync('{}\n');
    File('${root.path}/manifest.json').writeAsStringSync(
      jsonEncode({
        'files': {
          'contract.json': sha256.convert(source.readAsBytesSync()).toString(),
        },
      }),
    );
    expect(verifyManifest(root), isEmpty);
    source.writeAsStringSync('[]\n');
    expect(verifyManifest(root), ['hash mismatch: contract.json']);
    source.deleteSync();
    expect(verifyManifest(root), ['missing file: contract.json']);
    source.writeAsStringSync('{}\n');
    File('${root.path}/unlisted.json').writeAsStringSync('{}\n');
    expect(verifyManifest(root), ['unlisted file: unlisted.json']);
    File('${root.path}/unexpected.pyc').writeAsBytesSync([0]);
    expect(verifyManifest(root), [
      'unlisted file: unexpected.pyc',
      'unlisted file: unlisted.json',
    ]);
  });
}

Directory _isolatedRunner() {
  final sandbox = Directory.systemTemp.createTempSync(
    'archway-contract-entry-',
  );
  addTearDown(() => sandbox.deleteSync(recursive: true));
  final root = Directory('${sandbox.path}/contracts')..createSync();
  File('contracts/run_tests.dart').copySync('${root.path}/run_tests.dart');
  return root;
}

Future<ProcessResult> _invokeRunner(Directory root, List<String> arguments) {
  final packages = File('.dart_tool/package_config.json').absolute.path;
  return Process.run(Platform.resolvedExecutable, [
    '--suppress-analytics',
    'run',
    '--packages=$packages',
    '${root.path}/run_tests.dart',
    ...arguments,
  ], workingDirectory: root.parent.path);
}

// Use the enclosing project's already prepared dependencies, but put only tiny
// test work in the isolated package so the runner cannot reenter this suite.
File _prepareAnalyticsProbe(Directory root) {
  final project = root.parent;
  for (final name in [
    'pubspec.yaml',
    'pubspec.lock',
    '.dart_tool/package_config.json',
    '.dart_tool/package_graph.json',
  ]) {
    final target = File('${project.path}/$name');
    target.parent.createSync(recursive: true);
    File(name).copySync(target.path);
  }
  final runner = File('${root.path}/run_tests.dart');
  File('${root.path}/manifest.json').writeAsStringSync(
    jsonEncode({
      'files': {
        'run_tests.dart': sha256.convert(runner.readAsBytesSync()).toString(),
      },
    }),
  );
  final fixture = File(
    '${project.path}/test/contracts/analytics_probe_test.dart',
  );
  fixture.parent.createSync(recursive: true);
  return fixture;
}

Map<String, String> _analyticsProbeEnvironment(
  Directory project,
  Directory home,
) {
  final packageConfig = jsonDecode(
    File('${project.path}/.dart_tool/package_config.json').readAsStringSync(),
  ) as Map<String, Object?>;
  final temporary = Directory('${project.path}/tmp')..createSync();
  // An allowlist also clears inherited CI/bot flags that disable analytics.
  // Only analytics storage is read-only; the test runner still needs writable
  // temporary storage on hosts without a global /tmp directory.
  return {
    'PATH': Platform.environment['PATH'] ?? '/usr/bin:/bin',
    'HOME': home.path,
    'XDG_CONFIG_HOME': home.path,
    'XDG_STATE_HOME': home.path,
    'XDG_DATA_HOME': home.path,
    'XDG_CACHE_HOME': home.path,
    'TMPDIR': temporary.path,
    'PUB_CACHE': Directory.fromUri(
      Uri.parse(packageConfig['pubCache'] as String),
    ).path,
  };
}

Future<ProcessResult?> _runWithReadOnlyHome(
  Directory project,
  Map<String, String> environment,
) async {
  final ProcessResult result;
  try {
    result = await Process.run(
      'unshare',
      [
        '--user',
        '--map-root-user',
        '--mount',
        '--propagation',
        'private',
        'sh',
        '-c',
        _readOnlyHomeLaunch,
        'sh',
        Platform.resolvedExecutable,
      ],
      workingDirectory: project.path,
      environment: environment,
      includeParentEnvironment: false,
    );
  } on ProcessException catch (error) {
    if (error.errorCode != 2) rethrow;
    markTestSkipped('Linux unshare is unavailable: $error');
    return null;
  }
  final errors = result.stderr.toString();
  final errorLines = const LineSplitter().convert(errors);
  // This uid_map refusal is emitted by unshare before it can execute the child.
  final refusedIdentity =
      result.stdout.toString().isEmpty &&
      errorLines.length == 1 &&
      errorLines.single ==
          'unshare: write failed /proc/self/uid_map: Operation not permitted';
  if (result.exitCode == 77 ||
      (result.exitCode == 1 &&
          (errors.startsWith('unshare: unshare failed:') || refusedIdentity))) {
    markTestSkipped('Host did not permit a private read-only mount: $errors');
    return null;
  }
  return result;
}

// chmod alone may make Dart's analytics initializer skip HOME entirely.
// A private read-only mount keeps the directory's normal mode but denies writes
// under the same identity that then runs both SDK processes.
const _readOnlyHomeLaunch = r'''
set -eu
command -v mount >/dev/null 2>&1 || { echo 'mount is unavailable' >&2; exit 77; }
mount --bind "$HOME" "$HOME" && mount -o remount,ro,bind "$HOME" || exit 77
if mkdir "$HOME/write-probe" 2>/dev/null; then
  echo 'Analytics HOME is still writable inside the fixture' >&2
  exit 78
fi
# Bypass only the parent DartDev layer: its suppression would propagate.
exec "$1" --disable-dart-dev contracts/run_tests.dart
''';

void _expectProbeVerdict(ProcessResult result, bool passes) {
  final output = result.stdout.toString();
  final errorOutput = result.stderr.toString();
  final transcript = 'stdout:\n$output\nstderr:\n$errorOutput';
  expect(output, contains('analytics probe stdout'), reason: transcript);
  expect(errorOutput, contains('analytics probe stderr'), reason: transcript);
  expect(output, isNot(contains('analytics probe stderr')));
  expect(errorOutput, isNot(contains('analytics probe stdout')));
  expect(
    output,
    contains(
      passes ? 'All tests passed!' : 'deliberate analytics probe failure',
    ),
  );
  expect(result.exitCode, passes ? 0 : 1, reason: transcript);
}

String _analyticsFixture(bool passes) {
  return '''
import 'dart:io';
import 'package:test/test.dart';

void main() {
  test('isolated analytics work', () {
    stdout.writeln('analytics probe stdout');
    stderr.writeln('analytics probe stderr');
    expect($passes, isTrue, reason: 'deliberate analytics probe failure');
  });
}
''';
}
