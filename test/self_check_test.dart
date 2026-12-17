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
      const nested = 'lib/src/adapters/dart/nested';
      await Directory('${root.path}/$nested').create(recursive: true);
      await File('${root.path}/$nested/helper.dart').writeAsString('library;');
      await File('${root.path}/lib/src/inspection/probe.dart')
          .writeAsString("import '../core/plan/policy_definition.dart';");
      await _check(root: root);
      await File('${root.path}/$nested/helper.dart')
          .writeAsString("import '../../../core/plan/plan.dart';");
      await File('${root.path}/lib/src/core/assessment/assessment.dart')
          .writeAsString("import '../../adapters/dart/nested/helper.dart';");
      await File('${root.path}/lib/src/inspection/probe.dart')
          .writeAsString("import '../adapters/dart/dart_adapter.dart';");
      final result = await _check(root: root, exit: 1);
      expect(
        jsonObjects(result['violations']).map((row) => row['rule_pointer']),
        unorderedEquals([
          endsWith('/allows'),
          endsWith('/allows'),
          '/forbidden_reachability/common-direction',
          '/forbidden_reachability/adapter-direction',
          '/forbidden_reachability/core-isolation',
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
      await File('${root.path}/lib/src/core/plan/probe.dart')
          .writeAsString("import 'dart:io' if (dart.library.io) 'dart:math';");
      final report = await _check(root: root, exit: 1);
      expect(
        jsonObjects(report['violations']).map((v) => v['rule_pointer']),
        unorderedEquals([
          '/forbidden_dependencies/use-io',
          '/forbidden_reachability/core-isolation',
          endsWith('/plan/allow'),
          endsWith('/plan/allow'),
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
      .writeAsString("import '../adapters/dart/dart_adapter.dart';");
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
