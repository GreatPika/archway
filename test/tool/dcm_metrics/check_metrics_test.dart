import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

import '../../support/process_support.dart';

Map<String, Object?> _map(Object? value) => value as Map<String, Object?>;

const _clean = '✔ no metric violations found!';
const _limit =
    'Unable to show 99 found issues as the analyzed lines of code '
    'exceed your plan limit.';

void main() {
  _referenceDeadlineTests();
  _pathReferenceTest();
  _rawReferenceTests();
  _referenceTests();
  _splitTests();
  _violationTest();
  _failureTests();
  _launchFailureTest();
  _captureTimeoutTest();
  _inheritedPipeTest();
  _inventoryTests();
  _preflightRejectionTests();
  _emptyInventoryTest();
  test('reports a complete clean run without changing sources', () async {
    final fixture = await _Fixture.create();
    addTearDown(fixture.dispose);
    fixture.respond('.', _clean);

    final result = await fixture.run();

    expect(result.exitCode, 0);
    expect(fixture.summary()['complete'], isTrue);
    expect(fixture.summary()['status'], 'clean');
    expect(File('${fixture.root.path}/lib/a.dart').readAsStringSync(), '// a');
  });
}

// The measured deadline, command receipt, and native child observations form one temporal oracle.
// ignore: halstead-volume, source-lines-of-code
void _referenceDeadlineTests() {
  for (final seconds in [1, 4]) {
    test(
      'reference uses earlier deadline for configured $seconds seconds',
      () async {
        final fixture = await _Fixture.create();
        addTearDown(fixture.dispose);
        fixture.respond('.', _clean);
        fixture.respond('--version', 'Prepared native reference');
        final binary = await _compileDcm(fixture.executable);
        fixture.write('responses.json', jsonEncode(fixture.responses));
        // Establish the compiled fixture's ordinary native route before the
        // short fault budget. Complete exit and both streams precede reset.
        final preparation = await runProcess(
          [binary.path, '--version'],
          timeout: const Duration(seconds: 10),
          workingDirectory: fixture.root.path,
        );
        expect(preparation.exitCode, 0);
        expect(preparation.stderr, isEmpty);
        expect(const LineSplitter().convert(utf8.decode(preparation.stdout)), [
          'Prepared native reference',
        ]);
        File('${fixture.root.path}/events.jsonl').deleteSync();
        fixture.respond(
          '--version',
          seconds == 1 ? 'PIPE_HOLD' : 'SLEEP',
          code: 8,
        );
        final completion = fixture.run(
          extra: ['--timeout-seconds=$seconds', '--dcm=${binary.path}'],
        );
        await fixture.waitForReference();
        final clock = Stopwatch()..start();
        final result = await completion;
        final elapsed = clock.elapsedMilliseconds;
        // The command deadline is already running while its event is observed.
        // Only the upper bound is measured from this later test observation.
        expect(elapsed, lessThan(seconds == 1 ? 1750 : 2900));
        expect(result.exitCode, 0);
        final reference =
            fixture.summary()['versionReference'] as Map<String, Object?>;
        expect(_map(reference['command'])['started'], isTrue);
        expect(_map(reference['command'])['failurePhase'], 'capture');
        expect(_map(reference['command'])['timedOut'], isTrue);
        expect(
          _map(reference['command'])['observedExitCode'],
          seconds == 1 ? 8 : isNull,
        );
        if (seconds == 1 && !Platform.isWindows) {
          await _expectChildExited(fixture.events(), '--version');
          await _expectHolderAlive(
            File('${fixture.directory.path}/holder.pid'),
          );
        }
      },
    );
  }
}

// One PATH-selector invocation must agree across native argv/cwd/launcher evidence and the full reported command identity.
// ignore: source-lines-of-code, halstead-volume
void _pathReferenceTest() {
  test('PATH launcher stays a selector rather than effective vendor identity', () async {
    final fixture = await _Fixture.create();
    addTearDown(fixture.dispose);
    fixture.respond('.', _clean);
    fixture.respond('--version', 'DCM 999.0 synthetic only');
    final binary = await _compileDcm(fixture.executable);
    final selector = binary.uri.pathSegments.last;
    final result = await fixture.run(
      extra: ['--dcm=$selector'],
      environment: {
        'PATH':
            '${fixture.directory.path}${Platform.isWindows ? ';' : ':'}${Platform.environment['PATH']}',
      },
    );
    expect(result.exitCode, 0);
    final events = fixture.events();
    expect(events.map((event) => event['arguments']), [
      [
        'calculate-metrics',
        '.',
        '--concise',
        '--fatal-level=high',
        '--no-analytics',
      ],
      ['--version'],
    ]);
    expect(
      events.map(
        (event) =>
            Directory(event['root']! as String).resolveSymbolicLinksSync(),
      ),
      everyElement(fixture.root.resolveSymbolicLinksSync()),
    );
    expect(
      events.map(
        (event) =>
            File(event['launcher']! as String).resolveSymbolicLinksSync(),
      ),
      everyElement(binary.resolveSymbolicLinksSync()),
    );
    final summary = fixture.summary();
    final commands = [
      _map(_map((summary['parts'] as List<Object?>).single)['command']),
      _map(_map(summary['versionReference'])['command']),
    ];
    for (var i = 0; i < commands.length; i++) {
      expect(commands[i]['executable'], selector);
      expect(commands[i]['requestedExecutable'], selector);
      expect(commands[i]['arguments'], events[i]['arguments']);
      expect(
        commands[i]['workingDirectory'],
        fixture.root.resolveSymbolicLinksSync(),
      );
      expect(commands[i]['observedExitCode'], 0);
    }
    expect(summary.containsKey('effectiveVersion'), isTrue);
    expect(summary['effectiveVersion'], isNull);
    expect(summary.containsKey('vendorFormat'), isTrue);
    expect(summary['vendorFormat'], isNull);
  });
}

// Keep the independent raw-byte oracle, truncation flags, overflow-drain witness, and non-summary redaction checks together for each stream.
// ignore: source-lines-of-code, halstead-volume
void _rawReferenceTests() {
  for (final overflow in ['stdout', 'stderr']) {
    test(
      'reference preserves exact raw bytes with $overflow overflow',
      () async {
        final fixture = await _Fixture.create();
        addTearDown(fixture.dispose);
        fixture.respond('.', _clean);
        fixture.respond('--version', 'RAW_$overflow');
        final result = await fixture.run();
        expect(result.exitCode, 0);
        final reference =
            fixture.summary()['versionReference'] as Map<String, Object?>;
        final expectedOut = [
          111,
          117,
          116,
          13,
          255,
          ...ascii.encode('FAKE_TOKEN=not-a-real-secret\n'),
          if (overflow == 'stdout') ...[...List<int>.filled(16349, 97), 226],
          if (overflow == 'stderr') ...ascii.encode('overflow drain done\r\n'),
        ];
        final expectedErr = [
          101,
          114,
          114,
          13,
          254,
          ...ascii.encode('FAKE_PASSWORD=not-real\r\n'),
          if (overflow == 'stderr') ...[...List<int>.filled(16354, 98), 226],
          if (overflow == 'stdout') ...ascii.encode('overflow drain done\r\n'),
        ];
        expect(base64Decode(reference['stdoutBase64'] as String), expectedOut);
        expect(base64Decode(reference['stderrBase64'] as String), expectedErr);
        expect(reference['stdoutTruncated'], overflow == 'stdout');
        expect(reference['stderrTruncated'], overflow == 'stderr');
        expect(_map(reference['command'])['observedExitCode'], 0);
        expect(_map(reference['command'])['timedOut'], isFalse);
        expect(_map(reference['command'])['failure'], isNull);
        for (final marker in ['FAKE_TOKEN=', 'FAKE_PASSWORD=']) {
          expect(result.stdout, isNot(contains(marker)));
          expect(result.stderr, isNot(contains(marker)));
          for (final file in Directory(
            fixture.output,
          ).listSync().whereType<File>()) {
            if (file.uri.pathSegments.last == 'summary.json') continue;
            expect(file.readAsStringSync(), isNot(contains(marker)));
          }
        }
      },
    );
  }
}

// Each failed reference is checked against the same scan disposition, exact command receipt, raw bytes, and persisted diagnostic log.
// ignore: source-lines-of-code, halstead-volume
void _referenceTests() {
  for (final violation in [false, true]) {
    test(
      'failed reference preserves ${violation ? 'violation' : 'clean'} disposition',
      () async {
        final fixture = await _Fixture.create();
        addTearDown(fixture.dispose);
        fixture.respond(
          '.',
          violation
              ? '• lib/a.dart:1:1 Too complex.\nScanned files: 1'
              : _clean,
          code: violation ? 2 : 0,
        );
        fixture.respond('--version', 'DCM 999.0 synthetic only', code: 7);
        final result = await fixture.run();
        expect(result.exitCode, violation ? 1 : 0);
        expect(fixture.events().map((event) => event['arguments']), [
          [
            'calculate-metrics',
            '.',
            '--concise',
            '--fatal-level=high',
            '--no-analytics',
          ],
          ['--version'],
        ]);
        final summary = fixture.summary();
        expect(summary.containsKey('effectiveVersion'), isTrue);
        expect(summary['effectiveVersion'], isNull);
        expect(summary.containsKey('vendorFormat'), isTrue);
        expect(summary['vendorFormat'], isNull);
        expect(summary['classification'], 'historical-console-heuristic');
        final reference = summary['versionReference'] as Map<String, Object?>;
        expect(_map(reference['command'])['arguments'], [
          fixture.executable.path,
          '--version',
        ]);
        expect(
          _map(reference['command'])['executable'],
          Platform.resolvedExecutable,
        );
        expect(
          _map(reference['command'])['workingDirectory'],
          fixture.root.resolveSymbolicLinksSync(),
        );
        expect(_map(reference['command'])['observedExitCode'], 7);
        expect(
          utf8.decode(base64Decode(reference['stdoutBase64'] as String)),
          'DCM 999.0 synthetic only\n',
        );
        expect(
          summary['violations'],
          violation ? ['• lib/a.dart:1:1 Too complex.'] : isEmpty,
        );
        expect(
          File('${fixture.output}/1.log').readAsStringSync(),
          violation
              ? '• lib/a.dart:1:1 Too complex.\nScanned files: 1\n\n'
              : '$_clean\n\n',
        );
        expect(result.stdout, isNot(contains('DCM 999')));
        expect(result.stderr, isEmpty);
      },
    );
  }
}

// After sharing literal argv flags, each event still needs its ordered command, launch, exit, and failure expectations in one transcript.
// ignore: source-lines-of-code, halstead-volume, maintainability-index
void _splitTests() {
  test(
    'splits repeatedly and includes new directories and root files',
    () async {
      final fixture = await _Fixture.create();
      addTearDown(fixture.dispose);
      fixture.write('new area/deep/b.dart', '// b');
      fixture.write('root.dart', '// root');
      fixture.respond('.', _limit, code: 1);
      fixture.respond('lib', _limit, code: 1);
      fixture.respond('lib/a.dart', _clean);
      fixture.respond('new area', _clean);
      fixture.respond('root.dart', _clean);

      final result = await fixture.run();

      // Frozen from the historical runner, not from fixture response keys.
      const expectedScopes = [
        '.',
        'lib',
        'lib/a.dart',
        'new area',
        'root.dart',
      ];
      final expectedArguments = [
        for (final scope in expectedScopes)
          [
            'calculate-metrics',
            scope,
            '--concise',
            '--fatal-level=high',
            '--no-analytics',
          ],
      ];
      final events = fixture.events();
      expect(events.map((event) => event['arguments']), [
        ...expectedArguments,
        ['--version'],
      ]);
      expect(
        events.map(
          (event) =>
              Directory(event['root']! as String).resolveSymbolicLinksSync(),
        ),
        everyElement(fixture.root.resolveSymbolicLinksSync()),
      );
      final parts = (fixture.summary()['parts'] as List<Object?>)
          .cast<Map<String, Object?>>();
      for (var i = 0; i < parts.length; i++) {
        expect(
          parts[i]['command'],
          isA<Map<String, Object?>>(),
          reason: 'each attempted command needs observed facts',
        );
        final command = parts[i]['command'] as Map<String, Object?>;
        expect(command['requestedExecutable'], fixture.executable.path);
        expect(command['executable'], Platform.resolvedExecutable);
        expect(command['arguments'], [
          fixture.executable.path,
          ...expectedArguments[i],
        ]);
        expect(
          command['workingDirectory'],
          fixture.root.resolveSymbolicLinksSync(),
        );
        expect(command['started'], isTrue);
        expect(command['observedExitCode'], i < 2 ? 1 : 0);
        expect(command['failurePhase'], isNull);
        expect(command['timedOut'], isFalse);
      }
      expect(result.exitCode, 0);
      expect(fixture.summary()['complete'], isTrue);
      expect(fixture.summary()['inventory'], [
        'lib/a.dart',
        'new area/deep/b.dart',
        'root.dart',
      ]);
      expect(result.stdout, contains('3 parts'));
    },
  );
}

void _violationTest() {
  test(
    'aggregates violations without counting rejected parent output',
    () async {
      final fixture = await _Fixture.create();
      addTearDown(fixture.dispose);
      fixture.respond('.', _limit, code: 1);
      fixture.respond(
        'lib',
        '• lib/a.dart:1:1 Too complex.\nScanned files: 1',
        code: 2,
      );

      final result = await fixture.run();

      expect(result.exitCode, 1);
      expect(fixture.summary()['complete'], isTrue);
      expect(fixture.summary()['violations'], [
        '• lib/a.dart:1:1 Too complex.',
      ]);
    },
  );
}

void _failureTests() {
  for (final response in [
    (text: _limit, code: 1),
    (text: 'License expired', code: 1),
    (text: 'Unexpected output', code: 0),
    (text: 'Config errors:\n$_clean', code: 0),
    (text: _clean, code: 9),
  ]) {
    test('never reports clean for ${response.text}', () async {
      final fixture = await _Fixture.create();
      addTearDown(fixture.dispose);
      fixture.respond('.', _limit, code: 1);
      fixture.respond('lib', _limit, code: 1);
      fixture.respond('lib/a.dart', response.text, code: response.code);

      final result = await fixture.run();

      expect(result.exitCode, 2);
      expect(fixture.summary()['complete'], isFalse);
      expect(fixture.summary()['status'], 'incomplete');
    });
  }
}

void _launchFailureTest() {
  test('missing executable produces an incomplete report', () async {
    final fixture = await _Fixture.create();
    addTearDown(fixture.dispose);

    final result = await fixture.run(
      extra: ['--dcm=${fixture.directory.path}/missing-command'],
    );

    expect(result.exitCode, 2);
    expect(fixture.summary()['complete'], isFalse);
    final command = _map(
      _map((fixture.summary()['parts'] as List<Object?>).single)['command'],
    );
    expect(command['started'], isFalse);
    expect(command['observedExitCode'], isNull);
    expect(command['failurePhase'], 'start');
    expect(command['timedOut'], isFalse);
    expect(fixture.eventsOrEmpty(), isEmpty);
  });
}

void _captureTimeoutTest() {
  test('timed out live metrics child has no observed exit', () async {
    final fixture = await _Fixture.create();
    addTearDown(fixture.dispose);
    fixture.respond('.', 'SLEEP');
    final result = await fixture.run(extra: ['--timeout-seconds=1']);
    expect(result.exitCode, 2);
    final part =
        (fixture.summary()['parts'] as List<Object?>).single
            as Map<String, Object?>;
    expect(part['exitCode'], -1);
    expect(_map(part['command'])['started'], isTrue);
    expect(_map(part['command'])['timedOut'], isTrue);
    expect(_map(part['command'])['failurePhase'], 'capture');
    expect(_map(part['command'])['observedExitCode'], isNull);
  });
}

void _inventoryTests() {
  test(
    'includes tracked and untracked Dart files but not ignored output',
    () async {
      final fixture = await _Fixture.create();
      addTearDown(fixture.dispose);
      fixture.write('.gitignore', 'ignored/\n');
      fixture.write('ignored/generated.dart', '// generated');
      fixture.write('tool/new.dart', '// new');
      final tracked = await Process.run('git', [
        'add',
        'lib/a.dart',
      ], workingDirectory: fixture.root.path);
      expect(tracked.exitCode, 0);
      fixture.respond('.', _clean);

      final result = await fixture.run();

      expect(result.exitCode, 0);
      expect(fixture.summary()['inventory'], ['lib/a.dart', 'tool/new.dart']);
    },
  );
}

void _preflightRejectionTests() {
  for (final route in ['help', 'invalid option', 'invalid root']) {
    test('$route never invokes the reference', () async {
      final fixture = await _Fixture.create();
      addTearDown(fixture.dispose);
      final arguments = switch (route) {
        'help' => ['--help'],
        'invalid option' => ['--invalid'],
        _ => ['--root=${fixture.directory.path}'],
      };
      final result = await fixture.run(extra: arguments);
      expect(result.exitCode, route == 'help' ? 0 : 2);
      expect(result.stdout, isNot(contains('Report:')));
      expect(fixture.eventsOrEmpty(), isEmpty);
    });
  }
}

void _emptyInventoryTest() {
  test('empty inventory cannot produce a green report', () async {
    final fixture = await _Fixture.create();
    addTearDown(fixture.dispose);
    File('${fixture.root.path}/lib/a.dart').deleteSync();

    final result = await fixture.run();

    expect(result.exitCode, 2);
    expect(result.stderr, contains('No Dart files found'));
    expect(result.stdout, isNot(contains('Report:')));
    expect(fixture.eventsOrEmpty(), isEmpty);
  });
}

// The wrapper exit, inherited-pipe timeout, and live descendant observations jointly distinguish direct-child ownership from descendant lifetime.
// ignore: halstead-volume
void _inheritedPipeTest() {
  test('timeout also bounds pipes retained by a wrapper child', () async {
    final fixture = await _Fixture.create();
    addTearDown(fixture.dispose);
    fixture.respond('.', 'PIPE_HOLD', code: 6);

    final result = await fixture
        .run(extra: ['--timeout-seconds=1'])
        .timeout(const Duration(seconds: 4));

    expect(result.exitCode, 2);
    expect(fixture.summary()['complete'], isFalse);
    final part =
        (fixture.summary()['parts'] as List<Object?>).single
            as Map<String, Object?>;
    expect(part['exitCode'], -1);
    expect(_map(part['command'])['started'], isTrue);
    expect(_map(part['command'])['observedExitCode'], 6);
    expect(_map(part['command'])['failurePhase'], 'capture');
    expect(_map(part['command'])['timedOut'], isTrue);
    if (!Platform.isWindows) {
      await _expectChildExited(fixture.events(), 'calculate-metrics');
      await _expectHolderAlive(File('${fixture.directory.path}/holder.pid'));
    }
  });
}

class _Fixture {
  _Fixture(this.directory, this.root, this.executable);

  final Directory directory;
  final Directory root;
  final File executable;
  final responses = <String, Map<String, Object>>{};
  String output = '';

  static Future<_Fixture> create() async {
    final directory = Directory.systemTemp.createTempSync('metrics-test-');
    final root = Directory('${directory.path}/repo with spaces')..createSync();
    final result = await Process.run('git', ['init', '-q', root.path]);
    if (result.exitCode != 0) throw StateError('${result.stderr}');
    final executable = File('${directory.path}/fake_dcm.dart')
      ..writeAsStringSync(_fakeDcm);
    final fixture = _Fixture(directory, root, executable);
    fixture.write('lib/a.dart', '// a');
    return fixture;
  }

  void write(String path, String contents) {
    final file = File('${root.path}/$path');
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(contents);
  }

  void respond(String scope, String text, {int code = 0}) {
    responses[scope] = {'text': text, 'code': code};
  }

  Future<ProcessResult> run({
    List<String> extra = const [],
    Map<String, String>? environment,
  }) async {
    write('responses.json', jsonEncode(responses));
    final script = File('tool/dcm_metrics/check_metrics.dart').absolute.path;
    final result = await Process.run(Platform.resolvedExecutable, [
      script,
      '--root=${root.path}',
      '--dcm=${executable.path}',
      ...extra,
    ], environment: environment);
    final match = RegExp(
      r'^Report: (.+)$',
      multiLine: true,
    ).firstMatch(result.stdout as String);
    output = match?.group(1) ?? '';
    return result;
  }

  Future<void> waitForReference() async {
    final deadline = Stopwatch()..start();
    while (deadline.elapsed < const Duration(seconds: 5)) {
      if (eventsOrEmpty().any(
        (event) => (event['arguments'] as List<Object?>).first == '--version',
      )) {
        return;
      }
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    throw StateError('No started reference event');
  }

  List<Map<String, Object?>> eventsOrEmpty() =>
      File('${root.path}/events.jsonl').existsSync() ? events() : [];

  List<Map<String, Object?>> events() =>
      File('${root.path}/events.jsonl')
          .readAsLinesSync()
          .map((line) => jsonDecode(line) as Map<String, Object?>)
          .toList();

  Map<String, Object?> summary() =>
      jsonDecode(File('$output/summary.json').readAsStringSync())
          as Map<String, Object?>;

  Future<void> dispose() async {
    if (responses.values.any((response) => response['text'] == 'PIPE_HOLD')) {
      await _finishHolder(directory);
    }
    directory.deleteSync(recursive: true);
    if (output.isNotEmpty) Directory(output).deleteSync(recursive: true);
  }
}

Future<File> _compileDcm(File source) async {
  final name = Platform.isWindows ? 'owned-dcm.exe' : 'owned-dcm';
  final binary = File('${source.parent.path}/$name');
  final result = await Process.run(Platform.resolvedExecutable, [
    'compile',
    'exe',
    source.path,
    '-o',
    binary.path,
  ]);
  expect(result.exitCode, 0, reason: '${result.stderr}');
  return binary;
}

Future<void> _expectChildExited(
  List<Map<String, Object?>> events,
  String command,
) async {
  final event = events.singleWhere(
    (event) => (event['arguments'] as List<Object?>).first == command,
  );
  final childPid = event['pid']! as int;
  final observed = await Process.run('/bin/ps', [
    '-p',
    '$childPid',
    '-o',
    'pid=',
  ]);
  expect(observed.exitCode, 1);
  expect(observed.stdout, isEmpty);
  expect(observed.stderr, isEmpty);
}

Future<void> _expectHolderAlive(File receipt) async {
  final holderPid = int.parse(receipt.readAsStringSync());
  final holder = await Process.run('/bin/ps', [
    '-p',
    '$holderPid',
    '-o',
    'pid=',
  ]);
  expect(holder.exitCode, 0);
  expect((holder.stdout as String).trim(), '$holderPid');
}

// This fixture owns the holder; the metrics runner only owns its direct child.
Future<void> _finishHolder(Directory directory) async {
  final clock = Stopwatch()..start();
  Duration remaining() => const Duration(seconds: 3) - clock.elapsed;
  try {
    // Also safe if the holder has not entered yet. Release is not exit evidence.
    File('${directory.path}/holder.release').writeAsStringSync('release');
    final receipt = File('${directory.path}/holder.pid');
    while (!receipt.existsSync()) {
      if (remaining() <= Duration.zero) {
        throw StateError('Holder PID receipt did not arrive');
      }
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    final holderPid = int.tryParse(receipt.readAsStringSync());
    if (holderPid == null || holderPid <= 0) {
      throw StateError('Invalid holder PID receipt');
    }
    await _waitForHolderExit(holderPid, remaining);
  } on Object catch (error, stack) {
    Error.throwWithStackTrace(
      StateError(
        'Holder cleanup unconfirmed; retained ${directory.path}: $error',
      ),
      stack,
    );
  }
}

Future<void> _waitForHolderExit(
  int holderPid,
  Duration Function() remaining,
) async {
  while (remaining() > Duration.zero) {
    final result = await _observeHolder(holderPid, remaining);
    final output = (result.stdout as String).trim();
    final errors = (result.stderr as String).trim();
    final absentCode = Platform.isWindows ? 0 : 1;
    if (result.exitCode == absentCode && output.isEmpty && errors.isEmpty) {
      return;
    }
    if (Platform.isWindows ||
        result.exitCode != 0 ||
        output != '$holderPid' ||
        errors.isNotEmpty) {
      throw StateError(
        'Holder query failed (${result.exitCode}): $output $errors',
      );
    }
    // Poll process existence, never deletion or the holder's safety lifetime.
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  throw StateError('Holder did not exit before the cleanup deadline');
}

Future<ProcessResult> _observeHolder(
  int holderPid,
  Duration Function() remaining,
) async {
  final command = Platform.isWindows ? 'powershell.exe' : '/bin/ps';
  final arguments = Platform.isWindows
      ? [
          '-NoProfile',
          '-NonInteractive',
          '-Command',
          _windowsHolderWait(holderPid, remaining()),
        ]
      : ['-p', '$holderPid', '-o', 'pid='];
  final observer = await Process.start(command, arguments);
  final completion = Future.wait<Object>([
    observer.exitCode,
    observer.stdout.transform(utf8.decoder).join(),
    observer.stderr.transform(utf8.decoder).join(),
  ]);
  try {
    // Windows has a separate bounded allowance for PowerShell startup and its
    // output streams. The native WaitForExit argument still uses the holder's
    // remaining budget; this is not a release-to-exit three-second guarantee.
    final observationBudget = Platform.isWindows
        ? const Duration(seconds: 10)
        : remaining();
    final result = await completion.timeout(observationBudget);
    return ProcessResult(observer.pid, result[0] as int, result[1], result[2]);
  } on TimeoutException {
    // Native observers do not spawn descendants. Finish their exit and both
    // streams after killing; no waiter may survive fixture cleanup's result.
    observer.kill(ProcessSignal.sigkill);
    await completion;
    rethrow;
  }
}

String _windowsHolderWait(int holderPid, Duration timeout) =>
    '''
\$ErrorActionPreference = 'Stop'
try {
  \$holder = Get-Process -Id $holderPid -ErrorAction Stop
} catch {
  if (\$_.FullyQualifiedErrorId -eq 'NoProcessFoundForGivenId,Microsoft.PowerShell.Commands.GetProcessCommand') {
    exit 0
  }
  [Console]::Error.WriteLine(\$_.Exception.Message)
  exit 2
}
try {
  if (\$holder.WaitForExit(${timeout.inMilliseconds})) { exit 0 }
  [Console]::Error.WriteLine('Holder wait timed out')
  exit 2
} catch {
  [Console]::Error.WriteLine(\$_.Exception.Message)
  exit 2
} finally {
  \$holder.Dispose()
}
''';

const _fakeDcm = r'''
import 'dart:convert';
import 'dart:io';
Future<void> main(List<String> args) async {
  if (args.first == '--hold') {
    final directory = File(Platform.script.toFilePath()).parent;
    File('${directory.path}/holder.pid.pending')
        .writeAsStringSync('$pid', flush: true);
    File('${directory.path}/holder.pid.pending')
        .renameSync('${directory.path}/holder.pid');
    final release = File('${directory.path}/holder.release');
    final lifetime = Stopwatch()..start();
    while (!release.existsSync() &&
        lifetime.elapsed < const Duration(seconds: 5)) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    return;
  }
  File('events.jsonl').writeAsStringSync(jsonEncode({'arguments': args, 'root': Directory.current.path, 'launcher': Platform.resolvedExecutable, 'pid': pid}) + '\n', mode: FileMode.append);
  final responses = jsonDecode(File('responses.json').readAsStringSync()) as Map<String, Object?>;
  final response = responses[args.first == '--version' ? '--version' : args[1]] as Map?;
  if (args.first == '--version') {
    if ((response?['text'] as String? ?? '').startsWith('RAW_')) {
      final out = [111, 117, 116, 13, 255, ...utf8.encode('FAKE_TOKEN=not-a-real-secret\n')];
      final err = [101, 114, 114, 13, 254, ...utf8.encode('FAKE_PASSWORD=not-real\r\n')];
      final large = response!['text'] == 'RAW_stdout' ? out : err;
      large.addAll(List<int>.filled(16383 - large.length, large == out ? 97 : 98));
      large.addAll([0xe2, 0x82, 0xac, 10]);
      final overflow = large == out ? stdout : stderr;
      final witness = large == out ? stderr : stdout;
      overflow.add(large);
      await overflow.flush();
      // More than a pipe can buffer after the cutoff. Only acknowledge on the
      // other stream after the overflow stream accepts all the extra bytes.
      final chunk = List<int>.filled(32 * 1024, 120);
      for (var i = 0; i < 32; i++) {
        overflow.add(chunk);
        await overflow.flush();
      }
      witness.add(large == out ? err : out);
      witness.add(ascii.encode('overflow drain done\r\n'));
      await witness.flush();
      return;
    }
    if (response?['text'] == 'SLEEP') {
      await Future<void>.delayed(const Duration(seconds: 5));
    }
    if (response?['text'] == 'PIPE_HOLD') {
      await Process.start(Platform.resolvedExecutable,
          [if (Platform.script.toFilePath().endsWith('.dart')) Platform.script.toFilePath(), '--hold'],
          mode: ProcessStartMode.inheritStdio);
      exit(response!['code'] as int);
    }
    stdout.writeln(response?['text'] ?? 'Synthetic reference');
    exitCode = response?['code'] as int? ?? 0;
    return;
  }
  if (!args.contains('--fatal-level=high') || response == null) {
    stderr.writeln('Unexpected DCM invocation: $args');
    exitCode = 9;
    return;
  }
  if (response['text'] == 'SLEEP') {
    await Future<void>.delayed(const Duration(seconds: 5));
  }
  if (response['text'] == 'PIPE_HOLD') {
    await Process.start(Platform.resolvedExecutable,
        [if (Platform.script.toFilePath().endsWith('.dart')) Platform.script.toFilePath(), '--hold'],
        mode: ProcessStartMode.inheritStdio);
    stdout.writeln(response['text']);
    await stdout.flush();
    exit(response['code'] as int);
  }
  stdout.writeln(response['text']);
  exitCode = response['code'] as int;
}
''';
