import 'dart:async';
import 'dart:io';

import 'package:test/test.dart';

import 'support/process_support.dart';

// Readiness callbacks must retire after exit or timeout, spend the original operation budget and preserve each real child failure code, cause and stream bytes.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index
void main() {
  late Directory temp;
  late File script;
  setUp(() {
    temp = Directory.systemTemp.createTempSync('process-support-');
    script = File('${temp.path}/child.dart');
  });
  tearDown(() => temp.deleteSync(recursive: true));

  test(
    'premature exit preserves actual code and both streams promptly',
    () async {
      script.writeAsStringSync('''
import 'dart:io';
void main() { stdout.write('stdout-sentinel'); stderr.write('stderr-sentinel'); exitCode = 7; }
''');
      var actions = 0;
      final watch = Stopwatch()..start();
      final failure = await _failure(
        runProcess(
          [Platform.resolvedExecutable, script.path],
          timeout: const Duration(seconds: 1),
          startupTimeout: const Duration(seconds: 4),
          isReady: () async => false,
          onReady: (_) => actions++,
        ),
      );
      expect(failure.exitCode, 7);
      expect(String.fromCharCodes(failure.stdout), 'stdout-sentinel');
      expect(String.fromCharCodes(failure.stderr), 'stderr-sentinel');
      expect(failure.toString(), contains('7'));
      expect(failure.toString(), contains('stdout-sentinel'));
      expect(failure.toString(), contains('stderr-sentinel'));
      expect(watch.elapsed, lessThan(const Duration(seconds: 3)));
      expect(actions, 0);
    },
  );

  test('pending readiness reaches its deadline and reaps the child', () async {
    final marker = File('${temp.path}/pid');
    final command = _waitingChild(script, marker);
    final probe = Completer<bool>();
    var actions = 0;
    final operation = runProcess(
      command,
      timeout: const Duration(seconds: 1),
      startupTimeout: const Duration(seconds: 1),
      isReady: () async => await marker.exists() ? probe.future : false,
      onReady: (_) => actions++,
    );
    final watch = Stopwatch()..start();
    var finished = false;
    try {
      final failure = await _failure(
        operation.timeout(const Duration(seconds: 3)),
      );
      finished = true;
      expect(failure.cause, isA<TimeoutException>());
      expect(failure.exitCode, isNotNull);
      expect(String.fromCharCodes(failure.stdout), 'stdout-sentinel');
      expect(String.fromCharCodes(failure.stderr), 'stderr-sentinel');
      expect(watch.elapsed, lessThan(const Duration(seconds: 3)));
      expect(actions, 0);
    } finally {
      if (!finished && marker.existsSync()) {
        Process.killPid(
          int.parse(marker.readAsStringSync()),
          ProcessSignal.sigkill,
        );
      }
      probe.complete(false);
      try {
        await operation.timeout(const Duration(seconds: 5));
      } on Object {
        // The assertion above owns failure evidence; this waits for fallback cleanup.
      }
    }
  });

  test(
    'late readiness outcomes cannot act, poll again or leak errors',
    () async {
      for (final outcome in ['ready', 'not ready', 'error']) {
        final marker = File('${temp.path}/pid');
        final command = _waitingChild(script, marker);
        final probe = Completer<bool>();
        var actions = 0, probes = 0;
        final failure = await _failure(
          runProcess(
            command,
            timeout: const Duration(seconds: 1),
            startupTimeout: const Duration(seconds: 1),
            isReady: () async {
              probes++;
              return await marker.exists() ? probe.future : false;
            },
            onReady: (_) => actions++,
          ),
        );
        expect(failure.cause, isA<TimeoutException>());
        expect(failure.exitCode, isNotNull);
        final completedProbes = probes;
        if (outcome == 'error') {
          probe.completeError(StateError('late readiness failure'));
        } else {
          probe.complete(outcome == 'ready');
        }
        await Future<void>.delayed(const Duration(milliseconds: 40));
        expect(actions, 0, reason: outcome);
        expect(probes, completedProbes, reason: outcome);
        marker.deleteSync();
      }
    },
  );

  test(
    'ready action consumes the operation budget and preserves failures',
    () async {
      for (final outcome in [
        'deadline',
        'action failure',
        'predicate failure',
      ]) {
        final marker = File('${temp.path}/pid');
        final release = File('${temp.path}/release');
        final command = _waitingChild(script, marker, release: release);
        final original = StateError(outcome);
        var actions = 0;
        final operation = runProcess(
          command,
          timeout: const Duration(seconds: 1),
          startupTimeout: const Duration(seconds: 3),
          isReady: () async {
            if (!await marker.exists()) return false;
            if (outcome == 'predicate failure') throw original;
            return true;
          },
          onReady: (_) {
            actions++;
            if (outcome == 'action failure') throw original;
            release.writeAsStringSync('exit');
            sleep(const Duration(milliseconds: 1200));
          },
        );
        final failure = await _failure(operation);
        expect(
          failure.cause,
          outcome == 'deadline' ? isA<TimeoutException>() : same(original),
        );
        expect(failure.exitCode, outcome == 'deadline' ? 0 : isNotNull);
        expect(String.fromCharCodes(failure.stdout), 'stdout-sentinel');
        expect(String.fromCharCodes(failure.stderr), 'stderr-sentinel');
        expect(actions, outcome == 'predicate failure' ? 0 : 1);
        marker.deleteSync();
        if (release.existsSync()) release.deleteSync();
      }
    },
  );
}

List<String> _waitingChild(File script, File marker, {File? release}) {
  script.writeAsStringSync(r'''
import 'dart:io';
Future<void> main(List<String> args) async {
  stdout.write('stdout-sentinel'); stderr.write('stderr-sentinel');
  await stdout.flush(); await stderr.flush();
  File(args.first).writeAsStringSync('$pid');
  final watch = Stopwatch()..start();
  while ((args.length == 1 || !File(args[1]).existsSync()) &&
      watch.elapsed < const Duration(seconds: 30)) {
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
}
''');
  return [
    Platform.resolvedExecutable,
    script.path,
    marker.path,
    if (release != null) release.path,
  ];
}

Future<CapturedProcessFailure> _failure(
  Future<CapturedProcess> operation,
) async {
  try {
    await operation;
  } on CapturedProcessFailure catch (error) {
    return error;
  }
  throw StateError('Expected a captured-process failure');
}
