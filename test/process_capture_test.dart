import 'dart:async';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../tool/ci/process_capture.dart';

void main() {
  _controlledCaptureTests();
  _nativeCaptureTests();
}

// Controlled child schedules jointly probe completion gating, synchronous sink revocation,
// deadline admission and detached disposal without creating filesystem resources.
// ignore: source-lines-of-code, halstead-volume, maintainability-index, cyclomatic-complexity
void _controlledCaptureTests() {
  test(
    'pending launch times out and its late child is disposed without EOF',
    () async {
      final spawn = Completer<Process>();
      final child = _Child();
      final writes = <int>[];
      final result = captureMaintainerProcess(
        () => spawn.future,
        writes.addAll,
        writes.addAll,
        const Duration(milliseconds: 30),
      );
      await expectLater(result, throwsA(isA<TimeoutException>()));
      expect(spawn.isCompleted, isFalse);
      spawn.complete(child);
      await _turn();
      try {
        expect(child.kills, 1);
        expect(child.exitRequests, 1);
        expect(child.input.closes, 1);
        expect(child.output.listens, 1);
        expect(child.output.cancels, 1);
        expect(child.errors.listens, 1);
        expect(child.errors.cancels, 1);
        child.output.emit([1]);
        child.errors.emit([2]);
        expect(writes, isEmpty);
        expect(child.exit.isCompleted, isFalse);
        expect(child.input.completion.isCompleted, isFalse);
        expect(child.output.cancellation.isCompleted, isFalse);
        expect(child.errors.cancellation.isCompleted, isFalse);
      } finally {
        child.finish();
      }
    },
  );

  test(
    'late discarded pipes consume errors while cancellation stays pending',
    () async {
      await _withoutUncaught(() async {
        final spawn = Completer<Process>();
        final child = _Child();
        final writes = <int>[];
        final result = captureMaintainerProcess(
          () => spawn.future,
          writes.addAll,
          writes.addAll,
          const Duration(milliseconds: 20),
        );
        await expectLater(result, throwsA(isA<TimeoutException>()));
        spawn.complete(child);
        await _turn();
        try {
          child.output.fail(StateError('late discarded stdout'));
          child.errors.fail(StateError('late discarded stderr'));
          child.output.emit([1]);
          child.errors.emit([2]);
          expect(writes, isEmpty);
          expect(child.output.cancels, 1);
          expect(child.errors.cancels, 1);
          expect(child.output.cancellation.isCompleted, isFalse);
          expect(child.errors.cancellation.isCompleted, isFalse);
        } finally {
          child.finish();
        }
      });
    },
  );

  test('late launch rejection is observed after the original timeout', () async {
    await _withoutUncaught(() async {
      final spawn = Completer<Process>();
      final result = captureMaintainerProcess(
        () => spawn.future,
        // The late launch rejection oracle deliberately discards stdout bytes.
        // ignore: no-empty-block
        (_) {},
        // The late launch rejection oracle deliberately discards stderr bytes.
        // ignore: no-empty-block
        (_) {},
        const Duration(milliseconds: 20),
      );
      await expectLater(result, throwsA(isA<TimeoutException>()));
      spawn.completeError(StateError('late launch rejection'));
      await _turn();
    });
  });

  test(
    'quiet child spends only the original remaining launch budget',
    () async {
      const budget = Duration(milliseconds: 320);
      const spawnDelay = Duration(milliseconds: 160);
      // Allow scheduling slack, but reject both a shortened remaining budget
      // (~240ms total if halved) and a reset deadline (at least 480ms total).
      const earliestMs = 310, latestMs = 450;
      final spawn = Completer<Process>();
      final child = _Child();
      final elapsed = Stopwatch()..start();
      final result = captureMaintainerProcess(
        () => spawn.future,
        // The quiet-child launch budget oracle deliberately discards stdout bytes.
        // ignore: no-empty-block
        (_) {},
        // The quiet-child launch budget oracle deliberately discards stderr bytes.
        // ignore: no-empty-block
        (_) {},
        budget,
      );
      Duration? timeoutAt;
      final observed = result.then<void>(
        (code) => fail('Capture returned $code without direct-child exit'),
        onError: (Object error, StackTrace _) {
          timeoutAt = elapsed.elapsed;
          expect(error, isA<TimeoutException>());
        },
      );
      try {
        await Future<void>.delayed(spawnDelay);
        expect(timeoutAt, isNull);
        spawn.complete(child);
        await _turn();
        expect(child.output.listens, 1);
        expect(child.kills, 0);
        expect(elapsed.elapsed, lessThan(budget));
        // Exit is the sole held gate; the child stays quiet until timeout.
        child.input.completion.complete();
        child.output.finish();
        child.errors.finish();
        await observed.timeout(const Duration(seconds: 1));
        expect(
          timeoutAt?.inMilliseconds,
          inInclusiveRange(earliestMs, latestMs),
        );
        expect(child.exit.isCompleted, isFalse);
      } finally {
        if (!spawn.isCompleted) spawn.complete(child);
        child.finish();
      }
    },
  );

  for (final held in ['exit', 'stdin', 'stdout', 'stderr']) {
    test('successful capture waits for sole $held gate', () async {
      final child = _Child();
      final output = <int>[], errors = <int>[];
      var settled = false;
      final result =
          captureMaintainerProcess(
            () async => child,
            output.addAll,
            errors.addAll,
            const Duration(seconds: 2),
          ).then((code) {
            settled = true;
            return code;
          });
      await _turn();
      child.output.emit([0, 255, 10]);
      child.errors.emit([102, 10]);
      if (held != 'exit') child.exit.complete(19);
      if (held != 'stdin') child.input.completion.complete();
      if (held != 'stdout') child.output.finish();
      if (held != 'stderr') child.errors.finish();
      await _turn();
      try {
        expect(settled, isFalse);
        child.finish(19);
        expect(await result, 19);
        expect(output, [0, 255, 10]);
        expect(errors, [102, 10]);
        expect(child.input.closes, 1);
      } finally {
        child.finish(19);
      }
    });
  }

  for (final primary in ['stdout', 'stderr']) {
    test('primary $primary pipe error freezes its writable sibling immediately', () async {
      final child = _Child();
      final fault = StateError('primary $primary pipe');
      final writes = <int>[];
      final result = captureMaintainerProcess(
        () async => child,
        writes.addAll,
        writes.addAll,
        const Duration(seconds: 1),
      );
      final observed = expectLater(result, throwsA(same(fault)));
      await _turn();
      final failing = primary == 'stdout' ? child.output : child.errors;
      final sibling = primary == 'stdout' ? child.errors : child.output;
      failing.fail(fault);
      // Deliberately deliver before aggregate settlement or detached disposal.
      sibling.emit([1]);
      failing.emit([2]);
      try {
        expect(writes, isEmpty);
        expect(child.kills, 0);
        await observed.timeout(const Duration(milliseconds: 200));
        await _turn();
        expect(child.kills, 1);
        expect(child.input.closes, 1);
        expect(child.output.cancels, 1);
        expect(child.errors.cancels, 1);
      } finally {
        child.finish();
      }
    });
  }

  test('partial setup preserves its fault and observes earlier completion rejection', () async {
    await _withoutUncaught(() async {
      final child = _Child();
      final fault = StateError('stderr setup');
      child.stderrFault = fault;
      child.onStderrRead = () {
        child.exit.completeError(StateError('earlier exit rejection'));
      };
      final writes = <int>[];
      final result = captureMaintainerProcess(
        () async => child,
        writes.addAll,
        writes.addAll,
        const Duration(seconds: 1),
      );
      await expectLater(result, throwsA(same(fault)));
      child.input.completion.completeError(
        StateError('earlier stdin rejection'),
      );
      child.output.cancellation.completeError(
        StateError('output cancel rejection'),
      );
      child.errors.cancellation.completeError(
        StateError('error cancel rejection'),
      );
      child.output.emit([1]);
      child.errors.emit([2]);
      await _turn();
      expect(writes, isEmpty);
      expect(child.kills, 1);
      expect(child.exitRequests, 1);
      expect(child.input.closes, 1);
      expect(child.output.listens, 1);
      expect(child.output.cancels, 1);
      expect(child.errors.listens, 1);
      expect(child.errors.cancels, 1);
    });
  });

  test('throwing direct-child kill cannot defer any other late disposer', () async {
    await _withoutUncaught(() async {
      final spawn = Completer<Process>();
      final child = _Child()..killFault = StateError('synchronous kill fault');
      final result = captureMaintainerProcess(
        () => spawn.future,
        // The throwing-kill disposal oracle deliberately discards stdout bytes.
        // ignore: no-empty-block
        (_) {},
        // The throwing-kill disposal oracle deliberately discards stderr bytes.
        // ignore: no-empty-block
        (_) {},
        const Duration(milliseconds: 20),
      );
      await expectLater(result, throwsA(isA<TimeoutException>()));
      spawn.complete(child);
      await _turn();
      try {
        expect(child.kills, 1);
        expect(child.exitRequests, 1);
        expect(child.input.closes, 1);
        expect(child.output.cancels, 1);
        expect(child.errors.cancels, 1);
        expect(child.exit.isCompleted, isFalse);
      } finally {
        child.finish();
      }
    });
  });

  test(
    'elapsed final completion cannot become success before delayed timer',
    () async {
      const budget = Duration(milliseconds: 25);
      await _withHeldDeadline(budget, (timer) async {
        final child = _Child();
        final writes = <int>[];
        final result = captureMaintainerProcess(
          () async => child,
          writes.addAll,
          writes.addAll,
          budget,
        );
        final observed = expectLater(result, throwsA(isA<TimeoutException>()));
        await _turn();
        child.output.emit([3]);
        child.errors.emit([4]);
        child.output.finish();
        child.errors.finish();
        child.input.completion.complete();
        await _turn();
        _expire(budget);
        expect(timer().fired, isFalse);
        child.exit.complete(17);
        try {
          await observed.timeout(const Duration(milliseconds: 200));
          expect(writes, [3, 4]);
        } finally {
          timer().fire();
          child.finish();
        }
      });
    },
  );

  test('elapsed stdout chunk cannot write before delayed timer', () async {
    const budget = Duration(milliseconds: 100);
    await _withHeldDeadline(budget, (timer) async {
      final child = _Child();
      final writes = <int>[];
      final result = captureMaintainerProcess(
        () async => child,
        writes.addAll,
        writes.addAll,
        budget,
      );
      final observed = expectLater(result, throwsA(isA<TimeoutException>()));
      await _turn();
      expect(child.output.listens, 1);
      expect(child.kills, 0);
      expect(child.output.cancels, 0);
      expect(child.errors.cancels, 0);
      child.output.emit([9]);
      child.errors.emit([8]);
      expect(writes, [
        9,
        8,
      ], reason: 'Both active sinks must be otherwise writable');
      writes.clear();
      _expire(budget);
      expect(timer().fired, isFalse);
      child.output.emit([1]);
      child.errors.emit([2]);
      try {
        expect(writes, isEmpty);
        await observed.timeout(const Duration(milliseconds: 200));
      } finally {
        timer().fire();
        child.finish();
      }
    });
  });

  test('elapsed stderr chunk cannot write before delayed timer', () async {
    const budget = Duration(milliseconds: 100);
    await _withHeldDeadline(budget, (timer) async {
      final child = _Child();
      final writes = <int>[];
      final result = captureMaintainerProcess(
        () async => child,
        writes.addAll,
        writes.addAll,
        budget,
      );
      final observed = expectLater(result, throwsA(isA<TimeoutException>()));
      await _turn();
      expect(child.errors.listens, 1);
      expect(child.kills, 0);
      expect(child.output.cancels, 0);
      expect(child.errors.cancels, 0);
      child.output.emit([9]);
      child.errors.emit([8]);
      expect(writes, [
        9,
        8,
      ], reason: 'Both active sinks must be otherwise writable');
      writes.clear();
      _expire(budget);
      expect(timer().fired, isFalse);
      child.errors.emit([1]);
      child.output.emit([2]);
      try {
        expect(writes, isEmpty);
        await observed.timeout(const Duration(milliseconds: 200));
      } finally {
        timer().fire();
        child.finish();
      }
    });
  });

  test('elapsed spawn is rejected before any sink attachment', () async {
    const budget = Duration(milliseconds: 25);
    await _withHeldDeadline(budget, (timer) async {
      final spawn = Completer<Process>();
      final child = _Child()..stderrFault = StateError('expired capture setup');
      final result = captureMaintainerProcess(
        () => spawn.future,
        // The expired-spawn admission oracle deliberately discards stdout bytes.
        // ignore: no-empty-block
        (_) {},
        // The expired-spawn admission oracle deliberately discards stderr bytes.
        // ignore: no-empty-block
        (_) {},
        budget,
      );
      final observed = expectLater(result, throwsA(isA<TimeoutException>()));
      _expire(budget);
      expect(timer().fired, isFalse);
      spawn.complete(child);
      await _turn();
      try {
        // Disposal alone may subscribe, but only after kill and for immediate cancel.
        expect(child.kills, 1);
        expect(child.output.listens, child.output.cancels);
        expect(child.errors.listens, 0);
        expect(child.errors.cancels, 0);
        await observed.timeout(const Duration(milliseconds: 200));
      } finally {
        timer().fire();
        child.finish();
      }
    });
  });

  test(
    'primary sink failure revokes both sinks before sibling delivery',
    () async {
      final child = _Child();
      final fault = StateError('primary sink fault');
      final writes = <int>[];
      final result = captureMaintainerProcess(
        () async => child,
        (_) => throw fault,
        writes.addAll,
        const Duration(seconds: 1),
      );
      final observed = expectLater(result, throwsA(same(fault)));
      await _turn();
      child.output.emit([1]);
      child.errors.emit([2]);
      try {
        expect(writes, isEmpty);
        await observed.timeout(const Duration(milliseconds: 200));
      } finally {
        child.finish();
      }
    },
  );
}

// Native capture must preserve raw file bytes and bound the real child after sink and deadline failures.
// Only these native cases acquire both output files and bind their captured bytes to actual nonzero exit, sink failure, deadline and eventual direct-child reaping.
// Keep setup, random-access file closure and bounded Windows lock retirement in one fixture lifetime.
// ignore: source-lines-of-code, halstead-volume, maintainability-index, maximum-nesting-level
void _nativeCaptureTests() {
  group('native capture', () {
    late Directory temp;
    late File outFile, errFile;
    late RandomAccessFile out, err;
    setUp(() {
      temp = Directory.systemTemp.createTempSync('process-capture-');
      outFile = File(p.join(temp.path, 'stdout'));
      errFile = File(p.join(temp.path, 'stderr'));
      out = outFile.openSync(mode: FileMode.write);
      err = errFile.openSync(mode: FileMode.write);
    });
    tearDown(() async {
      out.closeSync();
      err.closeSync();
      // Capture failure returns before detached disposal. Windows may retain a
      // native file lock until those requests retire; deletion is the evidence.
      final elapsed = Stopwatch()..start();
      while (true) {
        try {
          temp.deleteSync(recursive: true);
          return;
        } on PathAccessException catch (error) {
          if (!Platform.isWindows ||
              error.osError?.errorCode != 32 ||
              elapsed.elapsed >= const Duration(seconds: 5)) {
            rethrow;
          }
          await Future<void>.delayed(const Duration(milliseconds: 20));
        }
      }
    });

    test('raw streams and actual nonzero exit survive capture', () async {
      final script = File(p.join(temp.path, 'child.dart'))
        ..writeAsStringSync(
          "import 'dart:io'; void main() { stdout.add([0, 255, 10]); stderr.write('fault'); exitCode = 7; }",
        );
      expect(
        await captureAcceptanceProcess(
          [Platform.resolvedExecutable, script.path],
          temp.path,
          Platform.environment,
          out,
          err,
          const Duration(seconds: 30),
        ),
        7,
      );
      expect(outFile.readAsBytesSync(), [0, 255, 10]);
      expect(errFile.readAsStringSync(), 'fault');
    });

    test('capture write failure terminates a still-running child', () async {
      final marker = File(p.join(temp.path, 'pid'));
      final script = File(p.join(temp.path, 'child.dart'))
        ..writeAsStringSync(r'''
import 'dart:io';
Future<void> main(List<String> args) async {
 File(args.single).writeAsStringSync('$pid');
 stdout.write('trigger'); await stdout.flush();
 await Future<void>.delayed(const Duration(seconds: 30));
}
''');
      out.closeSync();
      out = outFile.openSync();
      final elapsed = Stopwatch()..start();
      await expectLater(
        captureAcceptanceProcess(
          [Platform.resolvedExecutable, script.path, marker.path],
          temp.path,
          Platform.environment,
          out,
          err,
          const Duration(seconds: 20),
        ),
        throwsA(isA<FileSystemException>()),
      );
      expect(elapsed.elapsed, lessThan(const Duration(seconds: 10)));
      expect(marker.existsSync(), isTrue);
      if (!Platform.isWindows) {
        await _expectChildReaped(marker);
      }
    });

    test(
      'deadline preserves partial streams and reaps the direct child',
      () async {
        final marker = File(p.join(temp.path, 'pid'));
        final script = File(p.join(temp.path, 'child.dart'))
          ..writeAsStringSync(r'''
import 'dart:io';
Future<void> main(List<String> args) async {
 stdout.write('partial'); stderr.write('fault');
 await stdout.flush(); await stderr.flush();
 File(args.single).writeAsStringSync('$pid');
 await Future<void>.delayed(const Duration(seconds: 30));
}
''');
        final elapsed = Stopwatch()..start();
        await expectLater(
          captureAcceptanceProcess(
            [Platform.resolvedExecutable, script.path, marker.path],
            temp.path,
            Platform.environment,
            out,
            err,
            const Duration(seconds: 3),
          ),
          throwsA(isA<TimeoutException>()),
        );
        expect(elapsed.elapsed, lessThan(const Duration(seconds: 10)));
        expect(marker.existsSync(), isTrue);
        expect(outFile.readAsStringSync(), 'partial');
        expect(errFile.readAsStringSync(), 'fault');
        if (!Platform.isWindows) {
          await _expectChildReaped(marker);
        }
      },
    );
  });
}

Future<void> _expectChildReaped(File marker) async {
  final elapsed = Stopwatch()..start();
  final childPid = marker.readAsStringSync();
  while (true) {
    final result = await Process.run('ps', ['-p', childPid, '-o', 'stat=']);
    if (result.exitCode == 1) {
      expect(result.stdout, isEmpty);
      return;
    }
    if (elapsed.elapsed >= const Duration(seconds: 5)) {
      fail(
        'The direct child still exists after bounded eventual reaping: ${result.stdout}',
      );
    }
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
}

Future<void> _turn() => Future<void>.delayed(Duration.zero);

// Only the external Process boundary is controlled; capture and sink effects stay real.
class _Child implements Process {
  final output = _Pipe(), errors = _Pipe();
  // This controlled sink has no OS resource; finish releases the requested close future.
  // ignore: close_sinks
  final input = _Input();
  final exit = Completer<int>();
  int kills = 0, exitRequests = 0;
  Error? stderrFault, killFault;
  void Function()? onStderrRead;

  void finish([int code = 7]) {
    if (!exit.isCompleted) exit.complete(code);
    if (!input.completion.isCompleted) input.completion.complete();
    output.finish();
    errors.finish();
    output.release();
    errors.release();
  }

  @override
  Stream<List<int>> get stdout => output;
  @override
  Stream<List<int>> get stderr {
    onStderrRead?.call();
    onStderrRead = null;
    final fault = stderrFault;
    stderrFault = null;
    if (fault != null) throw fault;
    return errors;
  }

  @override
  IOSink get stdin => input;
  @override
  Future<int> get exitCode {
    exitRequests++;
    return exit.future;
  }

  @override
  bool kill([ProcessSignal signal = ProcessSignal.sigterm]) {
    kills++;
    final fault = killFault;
    if (fault != null) throw fault;
    return true;
  }

  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Input implements IOSink {
  final completion = Completer<void>();
  int closes = 0;
  @override
  Future<void> close() {
    closes++;
    return completion.future;
  }

  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Pipe extends Stream<List<int>> {
  void Function(List<int>)? data;
  Function? error;
  Zone? listeningZone;
  void Function()? done;
  final cancellation = Completer<void>();
  int listens = 0, cancels = 0;
  bool ended = false;

  void emit(List<int> bytes) => data?.call(bytes);
  void fail(Object fault) {
    final handler = error;
    if (handler == null) {
      listeningZone?.handleUncaughtError(fault, StackTrace.current);
    } else {
      Function.apply(handler, [fault, StackTrace.current]);
    }
  }

  void finish() {
    if (ended) return;
    ended = true;
    done?.call();
  }

  void release() {
    if (!cancellation.isCompleted) cancellation.complete();
  }

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int>)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    listens++;
    listeningZone = Zone.current;
    data = onData;
    error = onError;
    done = onDone;
    return _Subscription(() {
      cancels++;
      return cancellation.future;
    });
  }
}

class _Subscription implements StreamSubscription<List<int>> {
  _Subscription(this.onCancel);
  final Future<void> Function() onCancel;
  @override
  Future<void> cancel() => onCancel();
  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// Only the command timer is deferred; the real monotonic clock keeps advancing.
Future<void> _withHeldDeadline(
  Duration budget,
  Future<void> Function(_HeldTimer Function()) body,
) async {
  late _HeldTimer timer;
  await runZoned(
    () => body(() => timer),
    zoneSpecification: ZoneSpecification(
      createTimer: (self, parent, zone, duration, callback) {
        if (duration == budget) return timer = _HeldTimer(callback);
        return parent.createTimer(zone, duration, callback);
      },
    ),
  );
}

void _expire(Duration budget) {
  final elapsed = Stopwatch()..start();
  // Keep this synchronous so elapsed expiry precedes deferred timer delivery.
  // ignore: no-empty-block
  while (elapsed.elapsed < budget + const Duration(milliseconds: 5)) {
    // A bounded synchronous interval makes elapsed expiry precede timer delivery.
  }
}

class _HeldTimer implements Timer {
  _HeldTimer(this.callback);
  final void Function() callback;
  bool fired = false;
  @override
  bool isActive = true;
  @override
  int get tick => fired ? 1 : 0;
  @override
  void cancel() {
    isActive = false;
  }

  void fire() {
    if (!isActive) return;
    fired = true;
    isActive = false;
    callback();
  }
}

Future<void> _withoutUncaught(Future<void> Function() body) async {
  final errors = <Object>[];
  final finished = Completer<void>();
  runZonedGuarded(
    () {
      unawaited(
        body().then(finished.complete, onError: finished.completeError),
      );
    },
    (error, _) {
      errors.add(error);
    },
  );
  await finished.future;
  await _turn();
  expect(
    errors,
    isEmpty,
    reason: 'Late and disposal failures must be observed',
  );
}
