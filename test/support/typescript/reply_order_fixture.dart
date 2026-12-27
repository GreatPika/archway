import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:archway/src/adapters/typescript/compiler_build.dart';
import 'package:archway/src/adapters/typescript/compiler_host.dart';
import 'package:archway/src/adapters/typescript/compiler_wire.dart';
import 'package:archway/src/runtime/runtime_process.dart';
import 'package:path/path.dart' as p;

/// A real Go peer reads a complete reply before its next serialized request.
/// The outer reply Future remains pending across that actual next arrival.
// The protocol loop, physical callback, post-flush barrier and cleanup are one
// ordering witness; splitting them would hide the event being distinguished.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index, maximum-nesting-level
Future<
  ({
    Map<String, Object?>? result,
    Object? error,
    Object? replyError,
    StackTrace? replyStack,
    List<String> trace,
    int launches,
  })
>
runNativeReplyOrder(
  Directory root, {
  required bool failAfterFlush,
  required Object callbackError,
  required StackTrace callbackStack,
}) async {
  final trace = <String>[];
  final gate = Completer<void>();
  var armed = false, launches = 0;
  await File(p.join(root.path, 'tsconfig.json'))
      .writeAsString('{"compilerOptions":{"noLib":true},"files":["main.ts"]}');
  await File(p.join(root.path, 'main.ts')).writeAsString('export {};');
  final directory =
      Platform.environment['ARCHWAY_TYPESCRIPT_BUILD'] ??
      (throw StateError('Missing authenticated native build'));
  final receipt = jsonDecode(
    await File(p.join(directory, 'build.json')).readAsString(),
  ) as Map<String, dynamic>;
  final build = CompilerBuild.development(
    directory,
    receipt['sha256'] as String,
    receipt['target'] as String,
  );
  final executable = await build.verify([root.path]);
  final host = CompilerHost(root.path, 'ordering');
  final runtime = RuntimeProcesses((
    name,
    arguments, {
    required workingDirectory,
    required environment,
  }) async {
    launches++;
    final child = await Process.start(
      name,
      arguments,
      workingDirectory: workingDirectory,
      environment: environment,
      includeParentEnvironment: false,
    );
    return _ReplyOrderProcess(child, () {
      if (!armed) return;
      armed = false;
      trace.add('raw_after_reply');
      // Forward the real bytes first. Its pending read observer runs before
      // releasing the already-flushed reply callback; no timer chooses order.
      scheduleMicrotask(gate.complete);
    });
  }, null);
  Map<String, Object?>? result;
  Object? failure;
  Object? replyError;
  StackTrace? replyStack;
  try {
    result = await runtime.exchange(
      executable,
      const {'LANG': 'C'},
      const [],
      (channel) async {
        final traffic = CompilerTraffic();
        var replies = 0;
        final wire = _ReplyOrderWire(
          channel,
          const CompilerExchange(
            invocation: 'ordering-proof',
            project: 'ordering',
            phase: 'admission',
          ).identity(build.target),
          traffic,
          () {
            final index = replies++;
            trace.add('reply_flushed:$index');
            if (index == 0) armed = true;
          },
        );
        await wire.write('hello', const {});
        await wire.read();
        await wire.write('request', const {
          'operation': 'config',
          'config': '/project/tsconfig.json',
        });
        Map<String, Object?>? value;
        var requests = 0;
        while (true) {
          final frame = await wire.read();
          final payload = frame['payload']! as Map<String, Object?>;
          if (frame['kind'] == 'host_request') {
            traffic.probe();
            final index = requests++;
            trace.add('callback_begin:$index');
            try {
              await wire.hostReply(() async {
                final reply = await host.call(payload);
                trace.add('callback_settled:$index');
                await wire.writeHostReply(reply);
                if (index == 0) {
                  await gate.future;
                  if (failAfterFlush) {
                    Error.throwWithStackTrace(callbackError, callbackStack);
                  }
                }
                trace.add('outer_reply_settled:$index');
              });
            } on Object catch (error, stack) {
              replyError = error;
              replyStack = stack;
              rethrow;
            }
          } else if (frame['kind'] == 'result') {
            value = payload;
          } else if (frame['kind'] == 'terminal') {
            if (payload['host_requests'] != requests ||
                payload['results'] != 1 ||
                payload['positions'] != 0) {
              throw StateError('Native terminal does not match issued work');
            }
            await wire.finish();
            return value ?? (throw StateError('Missing native result'));
          } else {
            throw StateError('Unexpected native frame');
          }
        }
      },
      timeout: const Duration(seconds: 60),
      stdinLimit: CompilerTraffic.stdinLimit,
      stdoutLimit: CompilerTraffic.stdoutLimit,
      stderrLimit: CompilerTraffic.stderrLimit,
    );
  } on Object catch (error) {
    failure = error;
  } finally {
    if (!gate.isCompleted) gate.complete();
    await host.drain();
    host.release();
  }
  return (
    result: result,
    error: failure,
    replyError: replyError,
    replyStack: replyStack,
    trace: trace,
    launches: launches,
  );
}

class _ReplyOrderWire extends CompilerWire {
  final void Function() afterReply;
  _ReplyOrderWire(
    super.channel,
    super.identity,
    super.traffic,
    this.afterReply,
  );

  @override
  Future<void> write(String kind, Map<String, Object?> payload) async {
    await super.write(kind, payload);
    if (kind == 'host_reply') afterReply();
  }
}

/// Transparent OS process forwarding with one observation after raw delivery.
class _ReplyOrderProcess implements Process {
  final Process child;
  final void Function() afterForward;
  _ReplyOrderProcess(this.child, this.afterForward);
  @override
  Future<int> get exitCode => child.exitCode;
  @override
  int get pid => child.pid;
  @override
  IOSink get stdin => child.stdin;
  @override
  Stream<List<int>> get stderr => child.stderr;
  @override
  bool kill([ProcessSignal signal = ProcessSignal.sigterm]) =>
      child.kill(signal);
  @override
  Stream<List<int>> get stdout => child.stdout.transform(
    StreamTransformer.fromHandlers(
      handleData: (data, sink) {
        sink.add(data);
        afterForward();
      },
    ),
  );
}
