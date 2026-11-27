// The installed executable must work without a source tree or companion library.
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import 'support/process_support.dart';

Future<void> main(List<String> args) async {
  if (args.length != 2) {
    throw ArgumentError('Pass the installed executable and prepared Dart SDK.');
  }
  final temporary = await Directory.systemTemp.createTemp('archway-dart-only-');
  final base = Directory(await temporary.resolveSymbolicLinks());
  try {
    final binary = await File(
      args[0],
    ).copy(p.join(base.path, Platform.isWindows ? 'archway.exe' : 'archway'));
    if (!Platform.isWindows) {
      final mode = await Process.run('chmod', ['+x', binary.path]);
      if (mode.exitCode != 0)
        throw StateError('Cannot make fixture executable');
    }
    final root = await Directory(p.join(base.path, 'project café')).create();
    final environment = {
      ...Platform.environment,
      'PATH': p.join(Directory(args[1]).absolute.path, 'bin'),
    };
    Future<CapturedProcess> invoke(List<String> command) async {
      final result = await runProcess(
        [binary.path, '--root', root.path, ...command],
        timeout: const Duration(seconds: 30),
        workingDirectory: base.path,
        environment: environment,
      );
      if (result.exitCode != 0 ||
          (result.stderr.isNotEmpty && command.first != 'export')) {
        throw StateError(
          '$command: exit ${result.exitCode}; ${utf8.decode(result.stdout)} ${utf8.decode(result.stderr)}',
        );
      }
      return result;
    }

    final initialized = jsonDecode(
      utf8.decode((await invoke(['init'])).stdout),
    );
    if (initialized['payload']['outcome'] != 'created') {
      throw StateError('Standalone init did not create its files');
    }
    final policy = File(p.join(root.path, 'architecture.yaml'));
    final actual = await policy.rename(p.join(root.path, 'policy.actual.yaml'));
    await Link(policy.path).create(p.basename(actual.path));
    await invoke(['validate']);
    await invoke(['check']);
    final diagram = await invoke(['export', '--format', 'mermaid']);
    await invoke(['export', '--format', 'mermaid', '--out', 'graph.mmd']);
    if (await File(p.join(root.path, 'graph.mmd')).readAsString() !=
        utf8.decode(diagram.stdout)) {
      throw StateError('Standalone file export differs from stdout');
    }
    stdout.writeln(
      'Standalone Dart executable: init, linked policy, check and export passed.',
    );
  } finally {
    await base.delete(recursive: true);
  }
}
