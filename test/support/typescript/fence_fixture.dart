import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archway/src/adapters/typescript/compiler_build.dart';
import 'package:archway/src/adapters/typescript/compiler_host.dart';
import 'package:archway/src/adapters/typescript/compiler_wire.dart';
import 'package:archway/src/runtime/runtime_process.dart';
import 'package:path/path.dart' as p;

// This independent sender exercises the real Go filesystem boundary, including
// readiness frames that the production sender will never deliberately emit.
// Keep the native request/reply lifecycle and its independent frame writer in
// one witness so a malformed fence cannot be hidden by fixture preprocessing.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index, maximum-nesting-level
Future<
  ({Map<String, Object?>? result, Object? error, int callbacks, int launches})
>
runNativeFenceExchange(Directory root, String mutation) async {
  await File(p.join(root.path, 'tsconfig.json'))
      .writeAsString('{"compilerOptions":{"noLib":true},"files":["main.ts"]}');
  await File(p.join(root.path, 'main.ts')).writeAsString('export {};');
  final directory = Platform.environment['ARCHWAY_TYPESCRIPT_BUILD']!;
  final receipt = jsonDecode(
    await File(p.join(directory, 'build.json')).readAsString(),
  ) as Map<String, dynamic>;
  final build = CompilerBuild.development(
    directory,
    receipt['sha256'] as String,
    receipt['target'] as String,
  );
  final executable = await build.verify([root.path]);
  final host = CompilerHost(root.path, 'fence');
  var callbacks = 0, launches = 0;
  Object? failure;
  Map<String, Object?>? result;
  final runtime = RuntimeProcesses((
    name,
    args, {
    required workingDirectory,
    required environment,
  }) async {
    launches++;
    return Process.start(
      name,
      args,
      workingDirectory: workingDirectory,
      environment: environment,
      includeParentEnvironment: false,
    );
  }, null);
  try {
    result = await runtime.exchange(
      executable,
      const {'LANG': 'C'},
      const [],
      (channel) async {
        final identity = const CompilerExchange(
          invocation: 'fence-proof',
          project: 'fence',
          phase: 'admission',
        ).identity(build.target);
        final wire = CompilerWire(channel, identity, CompilerTraffic());
        var sequence = 0;
        Future<void> send(
          String kind,
          Object? payload, {
          bool invalid = false,
        }) async {
          final frame = <String, Object?>{
            ...identity,
            'kind': kind,
            'sequence': sequence++,
            'payload': payload,
          };
          if (invalid && mutation == 'identity') {
            frame['project'] = 'foreign';
          }
          if (invalid && mutation == 'sequence') {
            frame['sequence'] = sequence + 1;
          }
          final data = utf8.encode(jsonEncode(frame));
          final header = ByteData(4)..setUint32(0, data.length);
          await channel.write(header.buffer.asUint8List());
          await channel.write(data);
        }

        await send('hello', const {});
        await wire.read();
        await send('request', const {
          'operation': 'config',
          'config': '/project/tsconfig.json',
        });
        Map<String, Object?>? value;
        while (true) {
          final frame = await wire.read();
          final payload = frame['payload']! as Map<String, Object?>;
          if (frame['kind'] == 'host_request') {
            final first = callbacks++ == 0;
            await send('host_reply', await host.call(payload));
            if (first && mutation == 'missing') {
              await channel.closeInput();
            } else {
              await send(
                first && mutation == 'kind' ? 'not_ready' : 'host_ready',
                first && mutation == 'null'
                    ? null
                    : first && mutation == 'extra'
                    ? const {'unexpected': true}
                    : const {},
                invalid: first,
              );
            }
          } else if (frame['kind'] == 'result') {
            value = payload;
          } else if (frame['kind'] == 'terminal') {
            if (payload['host_requests'] != callbacks ||
                payload['results'] != 1 ||
                payload['positions'] != 0) {
              throw StateError('Terminal mismatch');
            }
            await wire.finish();
            return value ?? (throw StateError('Missing native result'));
          } else {
            throw StateError('Unexpected frame');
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
    await host.drain();
    host.release();
  }
  return (
    result: result,
    error: failure,
    callbacks: callbacks,
    launches: launches,
  );
}
