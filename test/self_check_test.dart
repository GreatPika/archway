import 'dart:convert';
import 'dart:io';

import 'package:archway/src/cli/cli.dart';
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

import 'support/dart_fixture.dart';
import 'support/json_values.dart';

void _boundaryTests() {
  test(
    'root policy preserves nested Dart and common library boundaries',
    () async {
      final root = await _productionFixture();
      const nested = 'lib/src/dart_adapter/nested';
      await Directory('${root.path}/$nested').create(recursive: true);
      await File('${root.path}/$nested/helper.dart').writeAsString('library;');
      await File('${root.path}/lib/src/inspection/probe.dart')
          .writeAsString("import '../plan/policy_schema.dart';");
      await _check(root: root);
      await File('${root.path}/$nested/helper.dart')
          .writeAsString("import '../../plan/plan.dart';");
      await File('${root.path}/lib/src/inspection/assessment.dart')
          .writeAsString("import '../dart_adapter/nested/helper.dart';");
      final result = await _check(root: root, exit: 1);
      expect(
        jsonObjects(result['violations']).map((row) => row['rule_pointer']),
        unorderedEquals([
          endsWith('/allows'),
          '/forbidden_reachability/dart-direction',
          '/forbidden_reachability/assessment',
          '/forbidden_reachability/common-direction',
        ]),
      );
    },
  );
}

void main() {
  _boundaryTests();
  test('Archway checks its own production sources', () async {
    final report = await _check();
    expect(jsonObjects(report['violations']), isEmpty);
    expect(
      jsonObjects(report['warnings'])
          .where((warning) => warning['code'] == 'CONTRACT_NOT_FOUND'),
      isEmpty,
    );
  }, timeout: const Timeout(Duration(minutes: 2)));
  test(
    'external privileges apply to exact sources and conditional arms',
    () async {
      final root = await _productionFixture();
      await File('${root.path}/lib/src/plan/probe.dart')
          .writeAsString("import 'dart:io' if (dart.library.io) 'dart:math';");
      final report = await _check(root: root, exit: 1);
      expect(
        jsonObjects(report['violations']).map((v) => v['code']),
        unorderedEquals([
          'DEPENDENCY_FORBIDDEN',
          'EXTERNAL_DEPENDENCY_NOT_ALLOWED',
        ]),
      );
    },
  );
}

Future<Directory> _productionFixture() async {
  final source = await File('architecture.yaml').readAsString();
  final root = await dartFixture(policy: source);
  await Directory('${root.path}/lib').rename('${root.path}/unused');
  final policy = loadYaml(source) as YamlMap;
  final structure = policy['structure'] as YamlMap;
  for (final row in (structure['required_files'] as YamlList).cast<YamlMap>()) {
    final file = File('${root.path}/${row['path']}');
    await file.create(recursive: true);
    await file.writeAsString('library;');
  }
  await File('${root.path}/lib/src/cli/cli.dart')
      .writeAsString("import '../dart_adapter/dart_adapter.dart';");
  return root;
}

Future<Map<String, Object?>> _check({Directory? root, int exit = 0}) async {
  final out = StringBuffer(), err = StringBuffer();
  final status = await CLI().run([
    if (root != null) ...['--root', root.path],
    'check',
  ], CliStreams(out, err));
  final result = jsonObject(jsonDecode(out.toString()));
  final payload = jsonObject(result['payload']);
  expect(
    status,
    exit,
    reason:
        '${result['diagnostics']} ${payload['violations']} '
        '${payload['unknowns']} ${payload['tool_errors']} $err',
  );
  expect(payload['analysis_complete'], isTrue);
  return payload;
}
