// Bounded capture of direct child processes using dart:io.
import 'dart:async';
import 'dart:io';

typedef CapturedProcess = ({int exitCode, List<int> stdout, List<int> stderr});

// Child capture keeps spawning, deadline handling, stream drainage, and direct-child cleanup atomic.
// ignore: source-lines-of-code, number-of-parameters, halstead-volume
Future<CapturedProcess> runProcess(
  List<String> command, {
  required Duration timeout,
  String? workingDirectory,
  Map<String, String>? environment,
  Future<void> Function(Process child)? onStart,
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
  var exited = false;
  final completion = child.exitCode.then((code) {
    exited = true;
    return code;
  });
  try {
    if (onStart != null) await onStart(child);
    final results = await Future.wait<Object?>([
      completion,
      child.stdin.close(),
      outputDone.future,
      errorsDone.future,
    ]).timeout(timeout);
    return (exitCode: results.first as int, stdout: output, stderr: errors);
  } finally {
    try {
      if (!exited) {
        child.kill(ProcessSignal.sigkill);
        await completion.timeout(const Duration(seconds: 5));
      }
    } finally {
      try {
        await outputSubscription.cancel();
      } finally {
        await errorSubscription.cancel();
      }
    }
  }
}
