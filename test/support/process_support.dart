// Bounded capture of direct child processes using dart:io.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

typedef CapturedProcess = ({int exitCode, List<int> stdout, List<int> stderr});
typedef _CaptureOutcome = ({
  CapturedProcess? value,
  Object? error,
  StackTrace? stack,
});

/// A readiness-enabled capture failure retaining its cause and available child evidence.
final class CapturedProcessFailure implements Exception {
  CapturedProcessFailure(this.cause, this.exitCode, this.stdout, this.stderr);

  final Object cause;
  final int? exitCode;
  final List<int> stdout;
  final List<int> stderr;

  @override
  String toString() =>
      'Captured process failed: $cause; exit=$exitCode; '
      'stdout=${utf8.decode(stdout, allowMalformed: true)}; '
      'stderr=${utf8.decode(stderr, allowMalformed: true)}';
}

// Child capture keeps spawning, deadline handling, stream drainage, and direct-child cleanup atomic.
// ignore: source-lines-of-code, number-of-parameters, halstead-volume, cyclomatic-complexity, maintainability-index
Future<CapturedProcess> runProcess(
  List<String> command, {
  required Duration timeout,
  String? workingDirectory,
  Map<String, String>? environment,
  Future<bool> Function()? isReady,
  Duration startupTimeout = const Duration(seconds: 10),
  void Function(Process child)? onReady,
}) async {
  final child = await Process.start(
    command.first,
    command.skip(1).toList(),
    workingDirectory: workingDirectory,
    environment: environment,
    includeParentEnvironment: environment == null,
  );
  final output = <int>[], errors = <int>[];
  final outputDone = Completer<void>(), errorsDone = Completer<void>();
  StreamSubscription<List<int>> capture(
    Stream<List<int>> stream,
    List<int> bytes,
    Completer<void> done,
  ) => stream.listen(
    bytes.addAll,
    onDone: done.complete,
    onError: done.completeError,
  );
  final outputSubscription = capture(child.stdout, output, outputDone);
  final errorSubscription = capture(child.stderr, errors, errorsDone);
  int? exitCode;
  final completion = child.exitCode.then((code) {
    exitCode = code;
    return code;
  });
  final captured =
      Future.wait<Object?>([
        completion,
        child.stdin.close(),
        outputDone.future,
        errorsDone.future,
      ]).then<_CaptureOutcome>(
        (results) => (
          value: (
            exitCode: results.first as int,
            stdout: output,
            stderr: errors,
          ),
          error: null,
          stack: null,
        ),
        onError: (Object error, StackTrace stack) =>
            (value: null, error: error, stack: stack),
      );
  final operationClock = Stopwatch();
  late final Future<_CaptureOutcome> operation;
  _CaptureOutcome timedOut() => (
    value: null,
    error: TimeoutException('Child operation timed out', timeout),
    stack: StackTrace.current,
  );
  void beginOperation() {
    operationClock.start();
    operation = captured.timeout(timeout, onTimeout: timedOut);
  }

  try {
    if (isReady != null) {
      await _waitForReadiness(
        isReady,
        () {
          beginOperation();
          onReady?.call(child);
        },
        completion,
        () => exitCode,
        startupTimeout,
      );
    } else {
      beginOperation();
    }
    // Synchronous ready actions can delay timer delivery, but cannot extend the budget.
    if (operationClock.elapsed >= timeout) {
      throw TimeoutException('Child operation timed out', timeout);
    }
    final outcome = await operation;
    final error = outcome.error;
    if (error != null) {
      Error.throwWithStackTrace(error, outcome.stack ?? StackTrace.current);
    }
    final value = outcome.value;
    if (value == null) throw StateError('Child capture has no result');
    return value;
  } on Object catch (error, stack) {
    final cleanupClock = Stopwatch()..start();
    const cleanupTimeout = Duration(seconds: 5);
    try {
      if (exitCode == null) {
        child.kill(ProcessSignal.sigkill);
        await completion.timeout(cleanupTimeout);
      }
      await captured.timeout(cleanupTimeout - cleanupClock.elapsed);
    } on Object {
      // Cleanup must not replace the failure that caused it.
    }
    if (isReady == null) rethrow;
    Error.throwWithStackTrace(
      CapturedProcessFailure(
        error,
        exitCode,
        List<int>.unmodifiable(output),
        List<int>.unmodifiable(errors),
      ),
      stack,
    );
  } finally {
    try {
      await Future.wait<void>([
        outputSubscription.cancel(),
        errorSubscription.cancel(),
      ]).timeout(const Duration(seconds: 5));
    } on Object {
      // Releasing capture subscriptions must not mask the original outcome.
    }
  }
}

// Startup arbitration keeps timers and issued probe continuations under one terminal owner.
// ignore: source-lines-of-code, number-of-parameters, halstead-volume, cyclomatic-complexity, maintainability-index
Future<void> _waitForReadiness(
  Future<bool> Function()? isReady,
  void Function()? onReady,
  Future<int> completion,
  int? Function()? exitCode,
  Duration timeout,
) {
  final result = Completer<void>();
  final elapsed = Stopwatch()..start();
  var active = true;
  Timer? poll, deadline;
  void retire() {
    active = false;
    poll?.cancel();
    deadline?.cancel();
    poll = null;
    deadline = null;
    elapsed.stop();
    isReady = null;
    onReady = null;
    exitCode = null;
  }

  void fail(Object error, [StackTrace? stack]) {
    if (!active) return;
    retire();
    result.completeError(error, stack);
  }

  bool canAct() {
    final code = exitCode?.call();
    if (code != null) {
      fail(StateError('Child exited before readiness with code $code'));
    } else if (elapsed.elapsed >= timeout) {
      fail(TimeoutException('Child did not become ready', timeout));
    }
    return active;
  }

  void probe() {
    if (!active || !canAct()) return;
    final predicate = isReady;
    if (predicate == null) return;
    unawaited(
      Future<bool>.sync(predicate).then<void>((ready) {
        if (!active || !canAct()) return;
        if (!ready) {
          poll = Timer(const Duration(milliseconds: 10), probe);
          return;
        }
        final action = onReady;
        retire();
        try {
          action?.call();
          result.complete();
        } on Object catch (error, stack) {
          result.completeError(error, stack);
        }
      }, onError: (Object error, StackTrace stack) => fail(error, stack)),
    );
  }

  deadline = Timer(
    timeout,
    () => fail(TimeoutException('Child did not become ready', timeout)),
  );
  unawaited(
    completion.then<void>(
      (code) =>
          fail(StateError('Child exited before readiness with code $code')),
      onError: (Object error, StackTrace stack) => fail(error, stack),
    ),
  );
  probe();
  return result.future;
}
