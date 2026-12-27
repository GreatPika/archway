// Real peer transfer must preserve UTF-16 positions and terminal accounting.
// ignore_for_file: number-of-external-imports
import 'dart:convert';
import 'dart:io';

import 'package:archway/src/adapters/typescript/compiler_channel.dart';
import 'package:archway/src/adapters/typescript/compiler_host.dart';
import 'package:archway/src/runtime/runtime_process.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

// Keep the physical source, authenticated child and full transfer oracle in
// one scenario so support code cannot supply the native result or hide setup.
// ignore: source-lines-of-code, halstead-volume, maintainability-index
void main() {
  final build = Platform.environment['ARCHWAY_TYPESCRIPT_BUILD'];
  test(
    'native resolution retains known targets and excludes shadowed calls',
    () async {
      final temporary = Directory.systemTemp.createTempSync(
        'archway-ts-sites-',
      );
      final root = Directory(temporary.resolveSymbolicLinksSync());
      final host = CompilerHost(root.path, 'app');
      addTearDown(() {
        host.release();
        root.deleteSync(recursive: true);
      });
      File(p.join(root.path, 'tsconfig.json')).writeAsStringSync(
        '{"compilerOptions":{"noLib":true,"module":"nodenext"},"files":["main.ts"]}',
      );
      File(p.join(root.path, 'main.ts')).writeAsStringSync(
        '/* 😀 */ import "./db";\ntype T = import("./db").T;\nconst x = require("./db");\nfunction f(require: any) { require("./db"); }',
      );
      File(p.join(root.path, 'db.ts'))
          .writeAsStringSync('export interface T {}');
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
      final result = await channel.request(
        const CompilerExchange(
          invocation: 'resolution-test',
          project: 'app',
          phase: 'acquisition',
          context: 'main',
          source: '/project/main.ts',
        ),
        const {
          'operation': 'resolution',
          'config': '/project/tsconfig.json',
          'name': '/project/main.ts',
        },
        inspectedRoots: [root.path],
        host: host.call,
      );
      expect(result['source'], '/project/main.ts');
      expect(result['gaps'], isEmpty);
      final positions = (result['positions']! as List<Object?>)
          .cast<Map<String, Object?>>();
      expect(positions.map((site) => site['target']), [
        '/project/db.ts',
        '/project/db.ts',
        '/project/db.ts',
        null,
      ]);
      expect(positions.map((site) => site['mode']), [
        'require',
        'require',
        'require',
        null,
      ]);
      expect(positions.map((site) => site['binding']), [
        null,
        null,
        'global',
        'local',
      ]);
      expect(positions.map((site) => site['start']), [16, 40, 69, 113]);
      expect(positions.map((site) => site['gap']), everyElement(isNull));
      expect(host.refusals, isEmpty);
    },
    skip: build == null ? 'Requires authenticated native build' : false,
  );
}
