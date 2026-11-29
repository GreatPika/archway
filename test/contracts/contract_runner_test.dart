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
