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

class RuntimeFailure implements Exception {
  final Object _cause;
  final bool _cleanupUnconfirmed;
  final String? _operation;
  RuntimeFailure(this._cause, this._cleanupUnconfirmed, [this._operation]);
  Map<String, dynamic>? get cleanupDiagnostic =>
      _cleanupUnconfirmed ? _cleanupDiagnostic() : null;

  /// Public projection excludes arbitrary process/provider exception text.
  String get safeMessage {
    final cause = _cause;
    if (cause is _RuntimeProcessFailure) return cause.toString();
    final code = cause is ProcessException ? cause.errorCode : null;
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
  }) async {
    if (_launchBlocked) {
      throw const _RuntimeProcessFailure(
        'Previous runtime termination was not confirmed.',
      );
    }
    if (cancelled) throw const _RuntimeProcessFailure('Inspection cancelled.');
    final completed = Completer<List<int>>();
    final out = BytesBuilder(copy: false);
    var stdoutBytes = 0, stderrBytes = 0;
    var stdoutEnded = false, stderrEnded = false, inputEnded = false;
    var ending = false, spawnFailed = false, cleanupExpired = false;
    var terminationConfirmed = false;
    int? exit;
    String? failedOperation;
    Process? process;
    Future<void>? inputClose;
    final elapsed = Stopwatch()..start();
    StreamSubscription<List<int>>? stdoutSubscription, stderrSubscription;
    void fail(Object error, [String operation = 'Runtime operation']) {
      if (!completed.isCompleted) {
        failedOperation = operation;
        completed.completeError(error);
      }
    }

    void finish() {
      if (elapsed.elapsed >= timeout) {
        fail(const _RuntimeProcessFailure('Helper deadline exceeded.'));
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
    final timer = Timer(
      timeout,
      () => fail(const _RuntimeProcessFailure('Helper deadline exceeded.')),
    );
    final cancellationWaiter = _CancellationWaiter()
      ..callback = () =>
          fail(const _RuntimeProcessFailure('Inspection cancelled.'));
    unawaited(_cancellation?.then(cancellationWaiter.deliver));
    final spawning = Future<Process>.sync(() {
      if (_startProcess != null) {
        return _startProcess(
          executable,
          arguments,
          workingDirectory: p.dirname(executable),
          environment: environment,
        );
      }
      return Process.start(
        executable,
        arguments,
        workingDirectory: p.dirname(executable),
        environment: environment,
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
                if (stdoutBytes > stdoutLimit ||
                    totalLimit != null &&
                        stdoutBytes + stderrBytes > totalLimit) {
                  fail(
                    const _RuntimeProcessFailure(
                      'Helper stdout limit exceeded.',
                    ),
                  );
                } else if (!completed.isCompleted) {
                  out.add(bytes);
                }
              },
              onError: (Object error) {
                fail(error, 'Runtime stdout read');
              },
              onDone: () {
                stdoutEnded = true;
                finish();
              },
            );
            stderrSubscription = current.stderr.listen(
              (bytes) {
                stderrBytes += bytes.length;
                if (stderrBytes > stderrLimit ||
                    totalLimit != null &&
                        stdoutBytes + stderrBytes > totalLimit) {
                  fail(
                    const _RuntimeProcessFailure(
                      'Helper stderr limit exceeded.',
                    ),
                  );
                }
              },
              onError: (Object error) {
                fail(error, 'Runtime stderr read');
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
                  fail(
                    _RuntimeProcessFailure('Helper exited with code $code.'),
                  );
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
              }).then((_) {
                inputEnded = true;
                finish();
              }, onError: (Object error) => fail(error, inputOperation)),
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
        RuntimeFailure(error, _launchBlocked, failedOperation),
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
