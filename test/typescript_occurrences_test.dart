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
    'native occurrence transfer retains repeated operands after emoji',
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
        '/* 😀 */ import "same";\ntype T = import("same").T;\nconst x = require("same");',
      );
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
          invocation: 'occurrence-test',
          project: 'app',
          phase: 'acquisition',
          context: 'main',
          source: '/project/main.ts',
        ),
        const {
          'operation': 'occurrences',
          'config': '/project/tsconfig.json',
          'name': '/project/main.ts',
        },
        inspectedRoots: [root.path],
        host: host.call,
      );
      expect(result['source'], '/project/main.ts');
      expect(result['module'], isTrue);
      expect(result['declaration'], isFalse);
      expect(result['gaps'], isEmpty);
      final positions = (result['positions']! as List<Object?>)
          .cast<Map<String, Object?>>();
      expect(positions.map((site) => site['kind']), [
        'import',
        'import_type',
        'require',
      ]);
      expect(positions.map((site) => site['type_only']), [false, true, false]);
      expect(positions.map((site) => site['start']), [16, 40, 69]);
      expect(positions.map((site) => site['end']), [22, 46, 75]);
      expect(positions.map((site) => site['character']), [16, 16, 18]);
      expect(positions.map((site) => site['line']), [0, 1, 2]);
      expect(positions.map((site) => site['specifier']), [
        'same',
        'same',
        'same',
      ]);
      expect(positions.map((site) => site['spelling']), [
        '"same"',
        '"same"',
        '"same"',
      ]);
      expect(positions.map((site) => site['branch']), [null, null, null]);
      expect(positions.map((site) => site['candidate']), [false, false, true]);
      expect(host.refusals, isEmpty);
    },
    skip: build == null ? 'Requires authenticated native build' : false,
  );
}
