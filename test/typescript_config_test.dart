// This integration checks the real compiler's detached configuration evidence.
// ignore_for_file: number-of-external-imports
import 'dart:convert';
import 'dart:io';

import 'package:archway/src/adapters/typescript/compiler_channel.dart';
import 'package:archway/src/adapters/typescript/compiler_host.dart';
import 'package:archway/src/runtime/runtime_process.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

// Keep the physical fixture, hand-listed memberships and the real channel's
// admission-to-reconstruction lifetime in one scenario so helpers cannot hide
// its independent oracle or move checks outside the lifetime being verified.
// ignore: source-lines-of-code, halstead-volume, maintainability-index
void main() {
  final build = Platform.environment['ARCHWAY_TYPESCRIPT_BUILD'];
  test(
    'configuration admission preserves shared memberships without operands',
    () async {
      final temporary = Directory.systemTemp.createTempSync(
        'archway-ts-config-',
      );
      final root = Directory(temporary.resolveSymbolicLinksSync());
      final host = CompilerHost(root.path, 'app');
      addTearDown(() {
        host.release();
        root.deleteSync(recursive: true);
      });
      void write(String name, String content) {
        final file = File(p.join(root.path, name));
        file.parent.createSync(recursive: true);
        file.writeAsStringSync(content);
      }

      write(
        'tsconfig.json',
        '{"files":[],"references":[{"path":"b"},{"path":"a"}]}',
      );
      write(
        'base.json',
        '{"compilerOptions":{"strict":true},"include":["src/**/*.ts"],"exclude":["src/excluded.ts"]}',
      );
      write(
        'a/tsconfig.json',
        '{"extends":"../base.json","compilerOptions":{"module":"nodenext"},"files":["../shared.ts"]}',
      );
      write(
        'b/tsconfig.json',
        '{"extends":"../base.json","compilerOptions":{"module":"preserve"},"files":["../shared.ts"]}',
      );
      write('shared.ts', 'import "unresolved-package";');
      write('src/a.ts', 'export {};');
      write('src/excluded.ts', 'export {};');
      final buildPath =
          build ?? (throw StateError('Missing authenticated build'));
      final receipt = jsonDecode(
        File(p.join(buildPath, 'build.json')).readAsStringSync(),
      ) as Map<String, dynamic>;
      final channel = CompilerChannel(
        CompilerBuild.development(
          buildPath,
          receipt['sha256'] as String,
          receipt['target'] as String,
        ),
        RuntimeProcesses(null, null),
      );
      Future<Map<String, Object?>> expand(String phase) => channel.request(
        CompilerExchange(
          invocation: 'config-test',
          project: 'app',
          phase: phase,
        ),
        {'operation': 'config', 'config': '/project/tsconfig.json'},
        inspectedRoots: [root.path],
        host: host.call,
      );
      final result = await expand('admission');
      final contexts = (result['contexts']! as List<Object?>)
          .cast<Map<String, Object?>>();
      expect(contexts.map((c) => c['config']), [
        '/project/tsconfig.json',
        '/project/b/tsconfig.json',
        '/project/a/tsconfig.json',
      ]);
      expect(contexts.first['references'], [
        '/project/b/tsconfig.json',
        '/project/a/tsconfig.json',
      ]);
      expect(contexts.first['files'], isEmpty);
      for (final context in contexts.skip(1)) {
        expect(context['files'], ['/project/shared.ts', '/project/src/a.ts']);
        expect(context['compiler_version'], '7.1.2');
      }
      expect(
        contexts[1]['options_digest'],
        isNot(contexts[2]['options_digest']),
      );
      expect(result['diagnostics'], isEmpty);
      expect(result.containsKey('positions'), isFalse);
      expect(host.observations.any((o) => o.role == 'source'), isFalse);
      expect(host.refusals, isEmpty);
      host.beginComparison();
      expect(await expand('acquisition'), result);
      host.finishComparison();
      expect(host.retainedBytes, 0);
    },
    skip: build == null ? 'Requires authenticated native build' : false,
  );
}
