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

enum _StreamScope { stdin, stdout, stderr, combined }

class _RuntimeStreamLimitFailure extends _RuntimeProcessFailure {
  final _StreamScope scope;
  final int bound;
  _RuntimeStreamLimitFailure(this.scope, this.bound)
    : super(
        'Helper ${scope == _StreamScope.combined ? 'combined output' : scope.name} limit exceeded ($bound bytes).',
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
  RuntimeFailure(
    this._cause,
    this._cleanupUnconfirmed, [
    this._operation,
    this._reason,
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
    _RuntimeStreamLimitFailure(scope: _StreamScope.stdin) =>
      'RUNTIME_INPUT_LIMIT_EXCEEDED',
    _RuntimeStreamLimitFailure() => 'RUNTIME_OUTPUT_LIMIT_EXCEEDED',
    _RuntimeDeadlineFailure() => 'RUNTIME_DEADLINE_EXCEEDED',
    _ => null,
  };

  /// Public projection excludes arbitrary process/provider exception text.
  String get safeMessage {
    final cause = _cause;
    if (cause is _RuntimeStreamLimitFailure ||
        cause is _RuntimeDeadlineFailure) {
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

// Runtime's policy admits only its existing IO foundations. Link pending chunks
// so both pipe directions stay linear without retaining consumed list slots.
class _OutputChunk {
  final List<int> bytes;
  _OutputChunk? next;
  _OutputChunk(this.bytes);
}

/// A supervised byte channel. The caller owns framing, Runtime owns the pipes.
/// Only one read and one flushed write may be outstanding in each direction.
class RuntimeChannel {
  RuntimeChannel._(this._send, this._close);

  Future<void> Function(List<int>)? _send;
  Future<void> Function()? _close;
  _OutputChunk? _first, _last;
  Completer<List<int>?>? _reader;
  bool _active = true, _outputEnded = false, _writing = false;

  void _checkActive() {
    if (!_active) throw StateError('Runtime channel is retired.');
  }

  /// Returns the next stdout chunk, or null after stdout EOF.
  Future<List<int>?> read() {
    _checkActive();
    if (_reader != null) throw StateError('Runtime read is already pending.');
    final chunk = _first;
    if (chunk != null) {
      _first = chunk.next;
      if (_first == null) _last = null;
      return Future.value(chunk.bytes);
    }
    if (_outputEnded) return Future.value();
    final reader = _reader = Completer<List<int>?>();
    return reader.future;
  }

  /// Sends bytes and waits for the operating system pipe to accept the flush.
  Future<void> write(List<int> bytes) async {
    _checkActive();
    if (_writing) throw StateError('Runtime write is already pending.');
    _writing = true;
    try {
      await _send?.call(bytes);
      _checkActive();
    } finally {
      _writing = false;
    }
  }

  /// Half-closes stdin. Exchange completion also closes it automatically.
  Future<void> closeInput() async {
    _checkActive();
    if (_writing) throw StateError('Runtime write is already pending.');
    await _close?.call();
    _checkActive();
  }

  void _accept(List<int> bytes) {
    if (!_active) return;
    final reader = _reader;
    if (reader != null) {
      _reader = null;
      reader.complete(bytes);
      return;
    }
    final chunk = _OutputChunk(bytes);
    final last = _last;
    if (last == null) {
      _first = chunk;
    } else {
      last.next = chunk;
    }
    _last = chunk;
  }

  void _endOutput() {
    _outputEnded = true;
    _reader?.complete();
    _reader = null;
  }

  void _retire() {
    _active = false;
    // A saved late callback must not retain the process or supervision state.
    _send = null;
    _close = null;
    _first = null;
    _last = null;
    _endOutput();
  }
}

// One invocation owns every project preflight and late-cleanup attempt.
// Its shared launch guard prevents launches after unconfirmed cleanup.
// The optional launcher substitutes only the OS boundary for owning-seam faults.
// A single lifetime owner keeps pipe, callback and cleanup transitions atomic.
// ignore: weighted-methods-per-class, response-for-class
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

  bool _exchangeActive = false;

  /// Runs one interactive exchange under the shared process lifetime guards.
  // The explicit stream bounds belong to the caller's wire contract.
  // ignore: number-of-parameters
  Future<T> exchange<T>(
    String executable,
    Map<String, String> environment,
    List<String> arguments,
    Future<T> Function(RuntimeChannel channel) communicate, {
    required Duration timeout,
    required int stdinLimit,
    required int stdoutLimit,
    required int stderrLimit,
  }) async {
    if (_exchangeActive) {
      throw RuntimeFailure(
        const _RuntimeProcessFailure('An exchange is already active.'),
        false,
        'Runtime exchange',
      );
    }
    _exchangeActive = true;
    try {
      late T value;
      await _supervise(
        executable,
        environment,
        arguments,
        const [],
        timeout: timeout,
        stdoutLimit: stdoutLimit,
        stderrLimit: stderrLimit,
        stdinLimit: stdinLimit,
        communicate: (channel) async {
          value = await communicate(channel);
        },
      );
      return value;
    } finally {
      _exchangeActive = false;
    }
  }

  // Preserve the SDK probe's one-write, immediate-close contract.
  // ignore: number-of-parameters
  Future<List<int>> run(
    String executable,
    Map<String, String> environment,
    List<String> arguments,
    List<int> input, {
    required Duration timeout,
    required int stdoutLimit,
    required int stderrLimit,
    int? totalLimit,
  }) => _supervise(
    executable,
    environment,
    arguments,
    input,
    timeout: timeout,
    stdoutLimit: stdoutLimit,
    stderrLimit: stderrLimit,
    totalLimit: totalLimit,
  );

  // Spawn, stream limits, cancellation and completion share the same process
  // state and first failure. Exit plus all three pipe completions gate success.
  // Recovery waits under one cleanup deadline, including pending spawn. Late
  // arrivals receive best-effort disposal after expiry. Unconfirmed reaping
  // updates the invocation launch guard.
  // Command/environment/input and each independent budget remain explicit.
  // ignore: source-lines-of-code, number-of-parameters, halstead-volume, cyclomatic-complexity, maintainability-index
  Future<List<int>> _supervise(
    String executable,
    Map<String, String> environment,
    List<String> arguments,
    List<int> input, {
    required Duration timeout,
    required int stdoutLimit,
    required int stderrLimit,
    int? totalLimit,
    int? stdinLimit,
    Future<void> Function(RuntimeChannel)? communicate,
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
    var stdoutBytes = 0, stderrBytes = 0, stdinBytes = 0;
    var exchangeEnded = communicate == null;
    RuntimeChannel? channel;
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
      StackTrace? stack,
    ]) {
      if (!completed.isCompleted) {
        failedOperation = operation;
        failedReason = reason;
        channel?._retire();
        completed.completeError(error, stack);
      }
    }

    void failDeadline() => fail(
      _RuntimeDeadlineFailure(timeout, [
        if (exit == null) 'process exit',
        if (!inputEnded) 'stdin close',
        if (!exchangeEnded) 'exchange callback',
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
          exchangeEnded &&
          !completed.isCompleted) {
        completed.complete(out.takeBytes());
      }
    }

    // The process owner closes this borrowed sink on success and cleanup.
    // ignore: close_sinks
    late IOSink exchangeInput;
    late Future<void> Function() closeInput;
    Future<void> settleExchange(void _) async {
      if (completed.isCompleted) return;
      exchangeEnded = true;
      try {
        await closeInput();
        finish();
      } on Object catch (error, stack) {
        fail(
          error,
          'Runtime stdin close',
          RuntimeFailureReason.inputFailed,
          stack,
        );
      }
    }

    Future<void> writeInput(List<int> bytes) async {
      if (elapsed.elapsed >= timeout) {
        failDeadline();
        throw StateError('Runtime deadline exceeded.');
      }
      if (inputClose != null) {
        throw StateError('Runtime stdin is closed.');
      }
      final limit = stdinLimit;
      if (limit != null && bytes.length > limit - stdinBytes) {
        final error = _RuntimeStreamLimitFailure(_StreamScope.stdin, limit);
        fail(error, 'Runtime stdin write', RuntimeFailureReason.inputFailed);
        throw error;
      }
      stdinBytes += bytes.length;
      try {
        exchangeInput.add(bytes);
        await exchangeInput.flush();
      } on Object catch (error, stack) {
        fail(
          error,
          'Runtime stdin write',
          RuntimeFailureReason.inputFailed,
          stack,
        );
        rethrow;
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
          if (ending || completed.isCompleted) {
            if (cleanupExpired) _stopLate(current);
            return;
          }
          try {
            stdoutSubscription = current.stdout.listen(
              (bytes) {
                stdoutBytes += bytes.length;
                if (stdoutBytes > stdoutLimit) {
                  fail(
                    _RuntimeStreamLimitFailure(
                      _StreamScope.stdout,
                      stdoutLimit,
                    ),
                  );
                } else if (totalLimit != null &&
                    stdoutBytes + stderrBytes > totalLimit) {
                  fail(
                    _RuntimeStreamLimitFailure(
                      _StreamScope.combined,
                      totalLimit,
                    ),
                  );
                } else if (!completed.isCompleted) {
                  (channel?._accept ?? out.add)(bytes);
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
                channel?._endOutput();
                finish();
              },
            );
            stderrSubscription = current.stderr.listen(
              (bytes) {
                stderrBytes += bytes.length;
                if (stderrBytes > stderrLimit) {
                  fail(
                    _RuntimeStreamLimitFailure(
                      _StreamScope.stderr,
                      stderrLimit,
                    ),
                  );
                } else if (totalLimit != null &&
                    stdoutBytes + stderrBytes > totalLimit) {
                  fail(
                    _RuntimeStreamLimitFailure(
                      _StreamScope.combined,
                      totalLimit,
                    ),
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
            closeInput = () => inputClose ??= Future<void>.sync(() async {
              await current.stdin.close();
              inputEnded = true;
              finish();
            });
            final exchange = communicate;
            if (exchange == null) {
              var inputOperation = 'Runtime stdin write';
              unawaited(
                Future<void>.sync(() async {
                  current.stdin.add(input);
                  inputOperation = 'Runtime stdin close';
                  await closeInput();
                }).then(
                  _discardCompletion,
                  onError: (Object error, StackTrace stack) => fail(
                    error,
                    inputOperation,
                    RuntimeFailureReason.inputFailed,
                    stack,
                  ),
                ),
              );
            } else {
              exchangeInput = current.stdin;
              final active = channel = RuntimeChannel._(writeInput, closeInput);
              unawaited(
                Future<void>.sync(() => exchange(active)).then<void>(
                  settleExchange,
                  onError: (Object error, StackTrace stack) =>
                      fail(error, 'Runtime exchange', null, stack),
                ),
              );
            }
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
        RuntimeFailure(error, _launchBlocked, failedOperation, failedReason),
        stackTrace,
      );
    } finally {
      ending = true;
      channel?._retire();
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
