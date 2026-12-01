// Streaming evidence capture; cleanup owns only the direct child.
import 'dart:async';
import 'dart:io';

// The direct child, deadline, pipe completion, and cleanup form one lifetime; splitting them
// would distribute termination ownership.
// ignore: source-lines-of-code, number-of-parameters, halstead-volume, maintainability-index
Future<int> captureAcceptanceProcess(
  List<String> command,
  String repository,
  Map<String, String> environment,
  RandomAccessFile stdout,
  RandomAccessFile stderr,
  Duration timeout,
) {
  void write(RandomAccessFile file, List<int> bytes) {
    file.writeFromSync(bytes);
    file.flushSync();
  }

  return captureMaintainerProcess(
    () => Process.start(
      command.first,
      command.skip(1).toList(),
      workingDirectory: repository,
      environment: environment,
      includeParentEnvironment: false,
    ),
    (bytes) => write(stdout, bytes),
    (bytes) => write(stderr, bytes),
    timeout,
  );
}

// This maintainer-only seam substitutes the OS launch, not command policy.
Future<int> captureMaintainerProcess(
  Future<Process> Function() launch,
  void Function(List<int>) stdout,
  void Function(List<int>) stderr,
  Duration timeout,
) => _CommandCapture(stdout, stderr, timeout).run(launch);

// One owner revokes both sinks synchronously, before detached direct-child disposal.
class _CommandCapture {
  _CommandCapture(this._stdout, this._stderr, this.timeout);

  void Function(List<int>)? _stdout, _stderr;
  final Duration timeout;
  final _elapsed = Stopwatch();
  final _result = Completer<int>();
  Timer? _timer;
  _DirectChild? _child;
  int _pending = 4;
  late int _code;
  bool _settled = false, _attached = false;

  Future<int> run(Future<Process> Function() launch) {
    _elapsed.start();
    _timer = Timer(
      timeout,
      () => _fail(TimeoutException('Acceptance deadline', timeout)),
    );
    try {
      _observe(launch(), _attach);
    } on Object catch (error, stack) {
      _fail(error, stack);
    }
    return _result.future;
  }

  void _observe<T>(Future<T> completion, void Function(T) receive) {
    unawaited(completion.then<void>(receive, onError: _fail));
  }

  // Exit and stdin completions are observed before the next fallible attachment.
  // Partial setup retains the same direct child for cleanup.
  // ignore: halstead-volume
  void _attach(Process process) {
    final child = _DirectChild(process);
    if (_settled) {
      child.dispose();
      return;
    }
    _child = child;
    if (!_admit()) return;
    try {
      // Observe each completion before requesting another fallible operation.
      final exit = child.exit = Future<int>.sync(() => process.exitCode);
      _observe(exit, (code) {
        child.exited = true;
        _code = code;
        _complete();
      });
      final input = child.input = Future<void>.sync(
        () => process.stdin.close(),
      );
      _observe(input, (_) => _complete());
      child.output = _listen(process.stdout, (bytes) => _stdout?.call(bytes));
      child.errors = _listen(process.stderr, (bytes) => _stderr?.call(bytes));
      _attached = true;
      _succeed();
    } on Object catch (error, stack) {
      _fail(error, stack);
    }
  }

  StreamSubscription<List<int>> _listen(
    Stream<List<int>> stream,
    void Function(List<int>) write,
  ) => stream.listen(
    (bytes) {
      if (!_admit()) return;
      try {
        write(bytes);
      } on Object catch (error, stack) {
        _fail(error, stack);
      }
    },
    onDone: _complete,
    onError: _fail,
  );

  void _complete() {
    _pending--;
    _succeed();
  }

  void _succeed() {
    if (_settled || !_attached || _pending != 0) return;
    if (!_admit()) return;
    _settled = true;
    _revoke();
    _result.complete(_code);
  }

  bool _admit() {
    if (_settled) return false;
    if (_elapsed.elapsed >= timeout) {
      _fail(TimeoutException('Acceptance deadline', timeout));
      return false;
    }
    return true;
  }

  void _revoke() {
    _stdout = null;
    _stderr = null;
    _timer?.cancel();
  }

  void _fail(Object error, [StackTrace? stack]) {
    if (_settled) return;
    _settled = true;
    _revoke();
    _result.completeError(error, stack);
    final child = _child;
    if (child != null) scheduleMicrotask(child.dispose);
  }
}

// No caller sink is stored here. A stalled or throwing operation cannot gate another.
class _DirectChild {
  _DirectChild(this.process);
  final Process process;
  Future<int>? exit;
  Future<void>? input;
  // Partial setup and disposal route each subscription through its own cancel request.
  // ignore: cancel_subscriptions
  StreamSubscription<List<int>>? output, errors;
  bool exited = false;

  void dispose() {
    _dispose(() => exited ? null : process.kill(ProcessSignal.sigkill));
    _dispose(() => exit ??= process.exitCode);
    _dispose(() => input ??= process.stdin.close());
    _dispose(() => (output ?? _discard(process.stdout)).cancel());
    _dispose(() => (errors ?? _discard(process.stderr)).cancel());
  }
}

// Discard errors as well as bytes while immediate cancellation is still pending.
StreamSubscription<List<int>> _discard(Stream<List<int>> pipe) => pipe.listen(
  // Caller sinks are revoked, so bytes are intentionally discarded.
  // ignore: no-empty-block
  (_) {
    // Caller sinks are revoked; consume bytes until cancellation settles.
  },
  // Pipe errors are intentionally consumed after caller delivery has settled.
  // ignore: no-empty-block
  onError: (Object _, StackTrace _) {
    // Detached pipe errors cannot change the already settled capture.
  },
);

// timeout observes late errors as well; it does not stop a stuck native operation.
void _dispose(FutureOr<Object?> Function() request) {
  unawaited(
    Future<Object?>.sync(request)
        .timeout(const Duration(seconds: 5))
        .then<void>(
          // Disposal results are intentionally discarded after capture settles.
          // ignore: no-empty-block
          (_) {
            // Best-effort disposal has no result for the settled caller.
          },
          // Late disposal errors are intentionally consumed without caller delivery.
          // ignore: no-empty-block
          onError: (Object _, StackTrace _) {
            // Observe late disposal failures without reopening caller delivery.
          },
        ),
  );
}
