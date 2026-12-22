import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:test/test.dart';

import '../tool/validation/json_schema.dart';
import 'support/json_values.dart';
import 'support/process_support.dart';

// Six command and loading-phase cases deliver real SIGINT after readiness and verify hash acceptance, framed results and unchanged export outputs.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index
void main() {
  final sdk = Platform.resolvedExecutable;
  late final String driver;
  setUpAll(() async {
    final temporary = await Directory.systemTemp.createTemp(
      'archway-load-driver-',
    );
    addTearDown(() => temporary.delete(recursive: true));
    final directory = await temporary.resolveSymbolicLinks();
    final artifact = File('$directory/policy_loading_signal_driver.dill');
    final command = [
      sdk,
      '--suppress-analytics',
      'compile',
      'kernel',
      'test/support/policy_loading_signal_driver.dart',
      '--output',
      artifact.path,
    ];
    try {
      final compilation = await runProcess(
        command,
        workingDirectory: Directory.current.path,
        timeout: const Duration(seconds: 20),
      );
      final diagnostics =
          'Driver compilation exit=${compilation.exitCode}\n'
          'stdout=${utf8.decode(compilation.stdout, allowMalformed: true)}\n'
          'stderr=${utf8.decode(compilation.stderr, allowMalformed: true)}';
      expect(compilation.exitCode, 0, reason: diagnostics);
      expect(await artifact.exists(), true, reason: diagnostics);
      driver = artifact.path;
    } on Object {
      printOnFailure('Preparing cancellation driver: $command');
      rethrow;
    }
  });
  for (final scenario in [
    (mode: 'type', command: 'validate'),
    (mode: 'read', command: 'validate'),
    (mode: 'read', command: 'check'),
    (mode: 'read', command: 'export'),
    (mode: 'read', command: 'export-new'),
    (mode: 'reference', command: 'check'),
  ]) {
    test(
      'SIGINT during ${scenario.mode} loading exits with ${scenario.command} cancellation',
      () async {
        final root = await Directory.systemTemp.createTemp(
          'archway-load-signal-',
        );
        addTearDown(() => root.delete(recursive: true));
        final policy = scenario.mode == 'reference'
            ? 'version: 4\nsubsystems: [{id: group, responsibility: Group, layers: [{id: only, members: [app]}]}]\nprojects: [{id: app, adapter: dart, package_roots: [./]}]\nscope: [src/]\nexclude: []\nnodes:\n  - id: app\n    parent: group\n    responsibility: App\n    owns: [src/]\n    public: []\n    allows: []\n    contracts: [reference.md]\n'
                  'examples: [{from: src/future.dart, to: {path: src/other.dart}, expect: allowed}]\n'
            : 'version: 4\nsubsystems: []\nprojects: [{id: app, adapter: dart, package_roots: [./]}]\nscope: []\nexclude: []\nnodes: []\n';
        await File('${root.path}/architecture.yaml').writeAsString(policy);
        if (scenario.mode == 'read') {
          final created = await Process.run('mkfifo', [
            '${root.path}/pending-read',
          ]);
          expect(created.exitCode, 0, reason: '${created.stderr}');
        }
        final marker = File('${root.path}/active');
        final target = File('${root.path}/existing.mmd');
        if (scenario.command == 'export') await target.writeAsString('keep me');
        final export = scenario.command.startsWith('export');
        final args = export
            ? [
                'export',
                '--format',
                'mermaid',
                '--out',
                'existing.mmd',
                if (scenario.command == 'export') '--overwrite',
              ]
            : [scenario.command];
        final result = await runProcess(
          [sdk, driver, scenario.mode, root.path, marker.path, ...args],
          workingDirectory: Directory.current.path,
          timeout: const Duration(seconds: 2),
          startupTimeout: const Duration(seconds: 10),
          isReady: marker.exists,
          onReady: (child) => expect(child.kill(ProcessSignal.sigint), true),
        );
        expect(result.exitCode, 2);
        final content = export ? result.stderr : result.stdout;
        expect(export ? result.stdout : result.stderr, isEmpty);
        expect(content.last, 10);
        expect(content.where((byte) => byte == 10), hasLength(1));
        final value = jsonObject(jsonDecode(utf8.decode(content)));
        final schema = ContractSchema(
          jsonObject(
            jsonDecode(
              await File(
                export
                    ? 'contracts/json/export-diagnostics.schema.json'
                    : 'contracts/json/public-result.schema.json',
              ).readAsString(),
            ),
          ),
        );
        expect(schema.errors(value), isEmpty);
        expect(value['status'], 'error');
        expect(value['exit_code'], 2);
        expect(
          value['policy_hash'],
          scenario.mode == 'reference'
              ? 'sha256:${sha256.convert(utf8.encode(policy))}'
              : null,
        );
        expect(
          jsonObjects(value['diagnostics']).single['code'],
          'POLICY_LOAD_CANCELLED',
        );
        if (scenario.command == 'check') {
          final report = value['payload'] as Map<String, Object?>;
          expect(report['policy_valid'], false);
          expect(report['analysis_complete'], false);
        }
        if (scenario.command == 'export') {
          expect(await target.readAsString(), 'keep me');
        } else if (scenario.command == 'export-new') {
          expect(await target.exists(), false);
        }
      },
      timeout: const Timeout(Duration(seconds: 20)),
      skip: Platform.isWindows
          ? 'Requires POSIX SIGINT delivery; read cases also require a FIFO.'
          : false,
    );
  }
}
