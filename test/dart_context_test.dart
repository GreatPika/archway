// The context tests exercise the real adapter, CLI and identity trace at their own seams.
// ignore_for_file: number-of-imports

import 'package:archway/src/inspection/dart_adapter.dart';

import 'dart:convert';
import 'dart:io';

import 'package:archway/src/cli/cli.dart';
import 'package:archway/src/inspection/inspection.dart';
import 'package:archway/src/plan/policy_definition.dart';
import 'package:crypto/crypto.dart';
import 'package:test/test.dart';

import 'support/dart_context_trace.dart';
import 'support/dart_fixture.dart' show dartFixture;
import 'support/json_values.dart';

// Keep option interpretation together: included descriptors, exclusions, and
// unsupported plugins retain their distinct Inspection and CLI evidence.
// ignore: halstead-volume, source-lines-of-code, maintainability-index
void main() {
  test('actual nested and package-included option sources define one context descriptor', () async {
    final root = await dartFixture();
    await Directory('${root.path}/rules/lib').create(recursive: true);
    await File('${root.path}/shared.yaml')
        .writeAsString('analyzer:\n  language:\n    strict-inference: true\n');
    await File('${root.path}/rules/lib/base.yaml')
        .writeAsString('include: ../../shared.yaml\n');
    await File('${root.path}/analysis_options.yaml')
        .writeAsString('include: package:rules/base.yaml\n');
    await File('${root.path}/lib/app/analysis_options.yaml')
        .writeAsString('analyzer:\n  language:\n    strict-casts: true\n');
    final configFile = File('${root.path}/.dart_tool/package_config.json');
    final config = jsonObject(jsonDecode(await configFile.readAsString()));
    jsonObjects(config['packages']).add({
      'name': 'rules',
      'rootUri': '../rules/',
      'packageUri': 'lib/',
      'languageVersion': '3.13',
    });
    await configFile.writeAsString(jsonEncode(config));
    final trace = DartContextTrace(root.path);
    final report = await trace.observe(
      () =>
          Inspection(adapter: dartAdapterBinding)
              .check(RepositorySelection(root.path)),
    );
    trace.expectContexts({
      ('app', '.'): ['lib/app/main.dart', 'lib/core/private.dart'],
    });
    expect(
      report.status,
      'negative',
      reason: jsonEncode(report.payload['tool_errors']),
    );
    final contexts = jsonObjects(
      jsonObjects(jsonObject(report.payload['coverage'])['projects'])
          .single['contexts'],
    );
    final descriptor = {
      'excluded_paths': <Object?>[],
      'included_paths': ['./'],
      'options_paths': [
        'analysis_options.yaml',
        'lib/app/analysis_options.yaml',
        'rules/lib/base.yaml',
        'shared.yaml',
      ],
      'package_config_path': '.dart_tool/package_config.json',
      'root': './',
      'sdk_version': Platform.version.split(' ').first,
    };
    expect(contexts.single['descriptor'], descriptor);
    expect(
      contexts.single['context_id'],
      'dart:app:${sha256.convert(utf8.encode(jsonEncode(descriptor)))}',
    );
  });
  test(
    'analyzer exclusions retain the independent corpus and known incoming edge',
    () async {
      final root = await dartFixture();
      await File('${root.path}/analysis_options.yaml')
          .writeAsString('analyzer:\n  exclude: [lib/core/private.dart]\n');
      final report = await Inspection(adapter: dartAdapterBinding)
          .check(RepositorySelection(root.path));
      expect(report.status, 'incomplete');
      final rows = jsonObjects(jsonObject(report.payload['coverage'])['files']);
      expect(rows.map((r) => r['path']), [
        'lib/app/main.dart',
        'lib/core/private.dart',
      ]);
      expect(rows.last['assignment'], 'missing');
      expect(rows.last['discovery_complete'], true);
      expect(
        jsonObjects(report.payload['violations']).single['code'],
        'DEPENDENCY_NOT_ALLOWED',
      );
    },
  );

  test('plugin-dependent analysis options remain incomplete', () async {
    final root = await dartFixture();
    await File('${root.path}/analysis_options.yaml').writeAsString(
      'plugins:\n  custom_analyzer:\n    path: tools/custom_analyzer\n',
    );
    final out = StringBuffer(), err = StringBuffer();
    final exit = await CLI().run([
      '--root',
      root.path,
      'check',
    ], CliStreams(out, err));
    final report = jsonObject(jsonDecode(out.toString()));
    expect(exit, 2);
    expect(report['status'], 'incomplete');
    expect(jsonObject(report['payload'])['analysis_complete'], false);
    expect(
      jsonObject(jsonObject(report['payload'])['input_identity'])['rechecked'],
      true,
    );
    expect(err.toString(), '');
    expect(out.toString().split('\n'), hasLength(2));
  });
}
