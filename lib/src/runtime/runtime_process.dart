import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

// Completion values and errors from abandoned cleanup must be observed without
// reopening a finished invocation or extending its cleanup deadline.
// ignore: no-empty-block
void _discardCompletion(Object? _) {}

Map<String, dynamic> _cleanupDiagnostic() => {
  'code': 'RUNTIME_CLEANUP_UNCONFIRMED',
  'message':
      'Runtime termination could not be confirmed within 2 seconds; '
      'no further runtime or helper processes will be launched.',
  'path': null,
  'source_range': null,
};

class _RuntimeProcessFailure extends FormatException {
  const _RuntimeProcessFailure(super.message);
}

class _RuntimeExitFailure extends _RuntimeProcessFailure {
  _RuntimeExitFailure(int code) : super('Helper exited with code $code.');
}

enum _OutputScope { stdout, stderr, combined }

class _RuntimeOutputFailure extends _RuntimeProcessFailure {
  final _OutputScope scope;
  final int bound;
  _RuntimeOutputFailure(this.scope, this.bound)
    : super(
        'Helper ${scope == _OutputScope.combined ? 'combined output' : scope.name} limit exceeded ($bound bytes).',
      );
}

class _RuntimeDeadlineFailure extends _RuntimeProcessFailure {
  final Duration bound;
  final List<String> pending;
  _RuntimeDeadlineFailure(this.bound, List<String> pending)
    : pending = List.unmodifiable(pending),
      super(
        'Helper deadline exceeded (${bound.inMicroseconds} microseconds); pending: ${pending.join(', ')}.',
      );
}

enum RuntimeFailureReason {
  spawnRefused,
  nonzeroExit,
  outputReadFailed,
  inputFailed,
}

class RuntimeFailure implements Exception {
  final Object _cause;
  final bool _cleanupUnconfirmed;
  final String? _operation;
  final RuntimeFailureReason? _reason;
  // Only explicitly requested bounded data received before the first failure.
  // Consumers may recover input observations, never successful process results.
  final List<int> received;
  RuntimeFailure(
    this._cause,
    this._cleanupUnconfirmed, [
    this._operation,
    this._reason,
    this.received = const [],
  ]);
  Map<String, dynamic>? get cleanupDiagnostic =>
      _cleanupUnconfirmed ? _cleanupDiagnostic() : null;

  RuntimeFailureReason? get reason =>
      _reason ??
      switch ((_operation, _cause)) {
        ('Runtime spawn', ProcessException()) =>
          RuntimeFailureReason.spawnRefused,
        (_, _RuntimeExitFailure()) => RuntimeFailureReason.nonzeroExit,
        _ => null,
      };

  String? get limitCode => switch (_cause) {
    _RuntimeOutputFailure() => 'RUNTIME_OUTPUT_LIMIT_EXCEEDED',
    _RuntimeDeadlineFailure() => 'RUNTIME_DEADLINE_EXCEEDED',
    _ => null,
  };

  /// Public projection excludes arbitrary process/provider exception text.
  String get safeMessage {
    final cause = _cause;
    if (cause is _RuntimeOutputFailure || cause is _RuntimeDeadlineFailure) {
      return (cause as _RuntimeProcessFailure).message;
    }
    if (cause is _RuntimeProcessFailure) {
      return '${_operation ?? 'Runtime operation'}: ${cause.message}';
    }
    final code = switch (cause) {
      ProcessException(:final errorCode) => errorCode,
      SocketException(osError: OSError(:final errorCode)) => errorCode,
      FileSystemException(osError: OSError(:final errorCode)) => errorCode,
      _ => null,
    };
    return '${_operation ?? 'Runtime operation'} failed (${cause.runtimeType}'
        '${code == null ? '' : ', OS code $code'}).';
  }

  @override
  String toString() => _cause.toString();
}

class _CancellationWaiter {
  void Function()? callback;
  void deliver(void _) => callback?.call();
}

// One invocation owns every project preflight and late-cleanup attempt.
// Its shared launch guard prevents launches after unconfirmed cleanup.
// The optional launcher substitutes only the OS boundary for owning-seam faults.
// ignore: weighted-methods-per-class
class RuntimeProcesses {
  // Do not let loader injection variables affect the external SDK preflight.
  // Retain NODE_ filtering for compatibility with previously prepared environments.
  Map<String, String> get environment => Map.fromEntries(
    Platform.environment.entries.where(
      (e) =>
          !e.key.toUpperCase().startsWith('NODE_') &&
          !e.key.toUpperCase().startsWith('LD_') &&
          !e.key.toUpperCase().startsWith('DYLD_'),
    ),
  );

  final Future<Process> Function(
    String,
    List<String>, {
    required String workingDirectory,
    required Map<String, String> environment,
  })?
  _startProcess;
  final Future<void>? _cancellation;
  bool _launchBlocked = false;
  bool _cancelled = false;
  bool get cancelled => _cancelled;
  RuntimeProcesses(this._startProcess, Future<void>? signal)
    : _cancellation = signal?.then<void>(
        _discardCompletion,
        onError: _discardCompletion,
      ) {
    unawaited(
      _cancellation?.then((_) {
        _cancelled = true;
      }),
    );
  }

  // Spawn, stream limits, cancellation and completion share the same process
  // state and first failure. Exit plus all three pipe completions gate success.
  // Recovery waits under one cleanup deadline, including pending spawn. Late
  // arrivals receive best-effort disposal after expiry. Unconfirmed reaping
  // updates the invocation launch guard.
  // Command/environment/input and each independent budget remain explicit.
  // ignore: source-lines-of-code, number-of-parameters, halstead-volume, cyclomatic-complexity, maintainability-index
  Future<List<int>> run(
    String executable,
    Map<String, String> environment,
    List<String> arguments,
    List<int> input, {
    required Duration timeout,
    required int stdoutLimit,
    required int stderrLimit,
    int? totalLimit,
    bool retainFailedOutput = false,
  }) async {
    if (_launchBlocked) {
      throw RuntimeFailure(
        const _RuntimeProcessFailure(
          'Previous runtime termination was not confirmed.',
        ),
        true,
        'Runtime launch guard',
      );
    }
    if (cancelled) {
      throw RuntimeFailure(
        const _RuntimeProcessFailure('Inspection cancelled.'),
        false,
        'Runtime cancellation',
      );
    }
    final completed = Completer<List<int>>();
    final out = BytesBuilder(copy: false);
    var stdoutBytes = 0, stderrBytes = 0;
    var stdoutEnded = false, stderrEnded = false, inputEnded = false;
    var ending = false, spawnFailed = false, cleanupExpired = false;
    var terminationConfirmed = false;
    int? exit;
    String? failedOperation;
    RuntimeFailureReason? failedReason;
    Process? process;
    Future<void>? inputClose;
    final elapsed = Stopwatch()..start();
    StreamSubscription<List<int>>? stdoutSubscription, stderrSubscription;
    void fail(
      Object error, [
      String operation = 'Runtime operation',
      RuntimeFailureReason? reason,
    ]) {
      if (!completed.isCompleted) {
        failedOperation = operation;
        failedReason = reason;
        completed.completeError(error);
      }
    }

    void failDeadline() => fail(
      _RuntimeDeadlineFailure(timeout, [
        if (exit == null) 'process exit',
        if (!inputEnded) 'stdin close',
        if (!stdoutEnded) 'stdout EOF',
        if (!stderrEnded) 'stderr EOF',
      ]),
    );

    void finish() {
      if (elapsed.elapsed >= timeout) {
        failDeadline();
        return;
      }
      if (exit != null &&
          stdoutEnded &&
          stderrEnded &&
          inputEnded &&
          !completed.isCompleted) {
        completed.complete(out.takeBytes());
      }
    }

    // Install handlers before any asynchronous completion. No error future is
    // left waiting for exit: a pipe/write failure itself starts cleanup.
    final timer = Timer(timeout, failDeadline);
    final cancellationWaiter = _CancellationWaiter()
      ..callback = () => fail(
        const _RuntimeProcessFailure('Inspection cancelled.'),
        'Runtime cancellation',
      );
    unawaited(_cancellation?.then(cancellationWaiter.deliver));
    final spawning = Future<Process>.sync(() {
      // Dart 3.14 emits only one terminating NUL for an empty Windows
      // environment. A fixed inert entry adds the second without inheritance.
      final childEnvironment = Platform.isWindows && environment.isEmpty
          ? const {'ARCHWAY_CLOSED_ENV': '1'}
          : environment;
      if (_startProcess != null) {
        return _startProcess(
          executable,
          arguments,
          workingDirectory: p.dirname(executable),
          environment: childEnvironment,
        );
      }
      return Process.start(
        executable,
        arguments,
        workingDirectory: p.dirname(executable),
        environment: childEnvironment,
        includeParentEnvironment: false,
        runInShell: false,
      );
    });
    unawaited(
      spawning.then<void>(
        (current) {
          process = current;
          if (ending) {
            if (cleanupExpired) _stopLate(current);
            return;
          }
          try {
            stdoutSubscription = current.stdout.listen(
              (bytes) {
                stdoutBytes += bytes.length;
                if (stdoutBytes > stdoutLimit) {
                  fail(_RuntimeOutputFailure(_OutputScope.stdout, stdoutLimit));
                } else if (totalLimit != null &&
                    stdoutBytes + stderrBytes > totalLimit) {
                  fail(
                    _RuntimeOutputFailure(_OutputScope.combined, totalLimit),
                  );
                } else if (!completed.isCompleted) {
                  out.add(bytes);
                }
              },
              onError: (Object error) {
                fail(
                  error,
                  'Runtime stdout read',
                  RuntimeFailureReason.outputReadFailed,
                );
              },
              onDone: () {
                stdoutEnded = true;
                finish();
              },
            );
            stderrSubscription = current.stderr.listen(
              (bytes) {
                stderrBytes += bytes.length;
                if (stderrBytes > stderrLimit) {
                  fail(_RuntimeOutputFailure(_OutputScope.stderr, stderrLimit));
                } else if (totalLimit != null &&
                    stdoutBytes + stderrBytes > totalLimit) {
                  fail(
                    _RuntimeOutputFailure(_OutputScope.combined, totalLimit),
                  );
                }
              },
              onError: (Object error) {
                fail(
                  error,
                  'Runtime stderr read',
                  RuntimeFailureReason.outputReadFailed,
                );
              },
              onDone: () {
                stderrEnded = true;
                finish();
              },
            );
            unawaited(
              current.exitCode.then((code) {
                exit = code;
                if (code != 0) {
                  fail(_RuntimeExitFailure(code), 'Runtime exit wait');
                }
                finish();
              }, onError: (Object error) => fail(error, 'Runtime exit wait')),
            );
            var inputOperation = 'Runtime stdin write';
            unawaited(
              Future<void>.sync(() async {
                current.stdin.add(input);
                inputOperation = 'Runtime stdin close';
                await (inputClose = current.stdin.close());
              }).then(
                (_) {
                  inputEnded = true;
                  finish();
                },
                onError: (Object error) => fail(
                  error,
                  inputOperation,
                  RuntimeFailureReason.inputFailed,
                ),
              ),
            );
          } on Object catch (error) {
            fail(error, 'Runtime pipe setup');
          }
        },
        onError: (Object error) {
          spawnFailed = true;
          fail(error, 'Runtime spawn');
        },
      ),
    );
    try {
      return await completed.future;
    } on Object catch (error, stackTrace) {
      ending = true;
      // A single additional budget includes pending spawn, kill, reap, and
      // releasing local streams. A failed spawn creates no process to reap.
      try {
        await Future<void>.sync(() async {
          Process current;
          try {
            current = process ?? await spawning;
          } on Object catch (_) {
            if (spawnFailed) return;
            rethrow;
          }
          if (cleanupExpired) return;
          try {
            current.kill(ProcessSignal.sigkill);
          } on Object catch (_) {}
          await current.exitCode;
          terminationConfirmed = true;
          try {
            await (inputClose ??= current.stdin.close());
          } on Object catch (_) {}
          await Future.wait([
            if (stdoutSubscription case final subscription?)
              subscription.cancel(),
            if (stderrSubscription case final subscription?)
              subscription.cancel(),
          ]);
        }).timeout(const Duration(seconds: 2));
      } on Object catch (_) {
        cleanupExpired = true;
        _launchBlocked = !terminationConfirmed;
        // Do not keep a local subscription alive after a refused reap.
        if (process case final current?) _stopLate(current);
        stdoutSubscription?.cancel().ignore();
        stderrSubscription?.cancel().ignore();
      }
      Error.throwWithStackTrace(
        RuntimeFailure(
          error,
          _launchBlocked,
          failedOperation,
          failedReason,
          retainFailedOutput ? out.takeBytes() : const [],
        ),
        stackTrace,
      );
    } finally {
      ending = true;
      timer.cancel();
      cancellationWaiter.callback = null;
      out.clear();
    }
  }

  // This is best effort, not an extension of the cleanup budget and not a
  // process-tree guarantee. Even errors from a late process are observed.
  void _stopLate(Process process) {
    try {
      process.kill(ProcessSignal.sigkill);
    } on Object catch (_) {}
    try {
      process.stdin.close().ignore();
    } on Object catch (_) {}
    try {
      process.exitCode.ignore();
    } on Object catch (_) {}
    for (final stream in [process.stdout, process.stderr]) {
      try {
        stream.listen(null, onError: _discardCompletion).cancel().ignore();
      } on Object catch (_) {}
    }
  }
}
