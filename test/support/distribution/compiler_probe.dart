// Private archive acceptance entrypoint. Never included in a release archive.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:archway/src/adapters/dart/dart_adapter.dart';
import 'package:archway/src/adapters/typescript/compiler_channel.dart';
import 'package:archway/src/adapters/typescript/typescript_adapter.dart';
import 'package:archway/src/cli/cli.dart';
import 'package:archway/src/inspection/inspection_adapter_binding.dart';
import 'package:archway/src/runtime/runtime_process.dart';

Future<void> main(List<String> args) async {
  if (args.singleOrNull == '--cancel-helper') {
    await _cancelHelper();
    return;
  }
  if (args.singleOrNull == '--verify-helper') {
    exit(await _verifyHelper());
  }
  final code = await CLI(
    bindings: InspectionBindings([
      dartAdapterBinding,
      typescriptAdapterBinding(CompilerBuild.distribution()),
    ]),
  ).run(args, CliStreams(stdout, stderr));
  await stdout.flush();
  await stderr.flush();
  exit(code);
}

Future<int> _verifyHelper() async {
  final launches = <String>[];
  final channel = CompilerChannel(
    CompilerBuild.distribution(),
    _observedProcesses(launches),
  );
  const exchange = CompilerExchange(
    invocation: 'archive-verification',
    project: 'ts',
    phase: 'probe',
  );
  try {
    final identity = await channel.request(
      exchange,
      const {'operation': 'identity'},
      inspectedRoots: [Directory.current.path],
    );
    final library = await channel.request(
      exchange,
      const {'operation': 'library', 'name': 'lib.es2015.promise.d.ts'},
      inspectedRoots: [Directory.current.path],
    );
    stdout.writeln(
      jsonEncode({
        'launches': launches,
        'identity': identity,
        'library': library,
      }),
    );
    return 0;
  } on FormatException catch (error) {
    stdout.writeln(
      jsonEncode({'launches': launches, 'refusal': error.message}),
    );
    return 2;
  }
}

RuntimeProcesses _observedProcesses(
  List<String> launches, {
  List<Process>? children,
  Future<void>? cancelled,
}) => RuntimeProcesses((
  executable,
  arguments, {
  required workingDirectory,
  required environment,
}) async {
  launches.add(executable);
  final process = await Process.start(
    executable,
    arguments,
    workingDirectory: workingDirectory,
    environment: environment,
    includeParentEnvironment: false,
  );
  children?.add(process);
  return process;
}, cancelled);

// Keep issuance, Runtime cancellation and actual OS exit receipts together:
// splitting this witness would hide the installed ordering it establishes.
// ignore: halstead-volume
Future<void> _cancelHelper() async {
  final cancelled = Completer<void>();
  // Keep native Process handles to observe OS exits independently of Runtime's
  // own cancellation/cleanup receipt at the installed boundary.
  final children = <Process>[];
  final launches = <String>[];
  final processes = _observedProcesses(
    launches,
    children: children,
    cancelled: cancelled.future,
  );
  final channel = CompilerChannel(CompilerBuild.distribution(), processes);
  try {
    await channel.request(
      const CompilerExchange(
        invocation: 'archive-cancellation',
        project: 'ts',
        phase: 'admission',
      ),
      const {'operation': 'config', 'config': '/project/ts/tsconfig.json'},
      inspectedRoots: [Directory.current.path],
      host: (_) async {
        cancelled.complete();
        await Future<void>.value();
        return const <String, Object?>{};
      },
    );
  } on RuntimeFailure catch (error) {
    stdout.writeln(
      jsonEncode({
        'cancelled':
            processes.cancelled && error.safeMessage.contains('cancelled'),
        'children': children.map((child) => child.pid).toList(),
        'exits': [for (final child in children) await child.exitCode],
        'cleanup': error.cleanupDiagnostic,
      }),
    );
    return;
  }
  throw StateError('Issued native work ignored cancellation.');
}
