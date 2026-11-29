import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:test/test.dart';

import '../tool/validation/json_schema.dart';
import 'support/json_values.dart';
import 'support/process_support.dart';

// Cancellation timing cases share one policy-loading process driver and cleanup lifetime.
// ignore: source-lines-of-code, halstead-volume, maximum-nesting-level, cyclomatic-complexity, maintainability-index
void main() {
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
            ? 'version: 2\nsubsystems: [{id: group, responsibility: Group, layers: [{id: only, members: [app]}]}]\nprojects: []\nscope: [src/]\nexclude: []\nnodes:\n  - id: app\n    parent: group\n    responsibility: App\n    owns: [src/]\n    public: []\n    allows: []\n    contracts: [reference.md]\n'
            : 'version: 1\nprojects: []\nscope: []\nexclude: []\nnodes: []\n';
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
          [
            Platform.resolvedExecutable,
            'test/support/policy_loading_signal_driver.dart',
            scenario.mode,
            root.path,
            marker.path,
            ...args,
          ],
          workingDirectory: Directory.current.path,
          timeout: const Duration(seconds: 2),
          onStart: (child) async {
            for (var attempt = 0; attempt < 1000; attempt++) {
              if (await marker.exists()) {
                expect(child.kill(ProcessSignal.sigint), true);
                return;
              }
              await Future<void>.delayed(const Duration(milliseconds: 10));
            }
            throw TimeoutException('${scenario.mode} did not become active');
          },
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
