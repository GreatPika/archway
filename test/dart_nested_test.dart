import 'package:archway/src/inspection/inspection_adapter_binding.dart';
import 'package:archway/src/adapters/dart/dart_adapter.dart';

import 'dart:convert';
import 'dart:io';

import 'package:archway/src/inspection/inspection.dart';
import 'package:archway/src/core/plan/policy_definition.dart';
import 'package:crypto/crypto.dart';
import 'package:test/test.dart';

import 'support/dart_fixture.dart' show dartFixture, dartPolicy;
import 'support/json_values.dart';

// Each nested-package scenario keeps its resolver preparation beside literal
// outer/inner descriptors, independent identity hashes and membership evidence.
// The two cases distinguish repeated contexts from overlapping real packages.
// ignore: halstead-volume, source-lines-of-code, maintainability-index
void main() {
  test('repeated real nested contexts assign one logical candidate', () async {
    final temporary = await Directory.systemTemp.createTemp(
      'archway-nested-repeat-',
    );
    final root = Directory(await temporary.resolveSymbolicLinks());
    addTearDown(() => root.delete(recursive: true));
    await File('${root.path}/architecture.yaml').writeAsString('''version: 3
subsystems: []
projects:
  - id: app
    adapter: dart
    package_roots: [outer/, outer/group/]
scope: [outer/]
exclude: []
nodes:
  - id: app
    responsibility: Ordinary prepared Dart fixture
    owns: [outer/]
    allows: []
    public: []
''');
    for (final (path, name) in [
      ('outer', 'a07_outer'),
      ('outer/group/nested', 'a07_nested'),
    ]) {
      await Directory('${root.path}/$path/lib').create(recursive: true);
      await File('${root.path}/$path/pubspec.yaml')
          .writeAsString('name: $name\nenvironment:\n  sdk: ^3.13.0\n');
      final prepared = await Process.run(Platform.resolvedExecutable, [
        '--suppress-analytics',
        'pub',
        'get',
        '--offline',
      ], workingDirectory: '${root.path}/$path');
      expect(
        prepared.exitCode,
        0,
        reason: '${prepared.stdout}\n${prepared.stderr}',
      );
    }
    await File('${root.path}/outer/lib/outer.dart')
        .writeAsString('class Outer {}\n');
    await File('${root.path}/outer/group/nested/lib/nested.dart')
        .writeAsString("import 'dart:io';\n");
    final report = await Inspection(
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
    expect(report.status, 'ok', reason: jsonEncode(report.payload));
    expect(report.payload['analysis_complete'], true);
    expect(report.payload['observed'], {
      'files': 2,
      'analyzed_files': 2,
      'edges': 1,
    });
    expect(report.payload['unknowns'], isEmpty);
    expect(report.payload['tool_errors'], isEmpty);
    final project = jsonObjects(
      jsonObject(report.payload['coverage'])['projects'],
    ).single;
    expect(project['status'], 'complete');
    final contexts = jsonObjects(project['contexts']);
    expect(contexts, hasLength(2));
    for (final path in ['outer', 'outer/group/nested']) {
      final descriptor = {
        'excluded_paths': path == 'outer' ? ['outer/group/nested'] : <String>[],
        'included_paths': [path],
        'options_paths': <String>[],
        'package_config_path': '$path/.dart_tool/package_config.json',
        'root': path,
        'sdk_version': Platform.version.split(' ').first,
      };
      final id =
          'dart:app:${sha256.convert(utf8.encode(jsonEncode(descriptor)))}';
      expect(
        contexts.singleWhere((c) => c['context_id'] == id)['descriptor'],
        descriptor,
      );
      final row = jsonObjects(jsonObject(report.payload['coverage'])['files'])
          .singleWhere(
            (r) =>
                r['path'] ==
                '$path/lib/${path == 'outer' ? 'outer' : 'nested'}.dart',
          );
      expect(row, {
        'path': '$path/lib/${path == 'outer' ? 'outer' : 'nested'}.dart',
        'project_id': 'app',
        'context_id': id,
        'candidates': [
          {'project_id': 'app', 'context_id': id},
        ],
        'assignment': 'assigned',
        'analysis': 'complete',
        'discovery_complete': true,
        'unresolved_project_ids': <String>[],
      });
    }
    final nestedId = contexts.singleWhere(
      (c) => jsonObject(c['descriptor'])['root'] == 'outer/group/nested',
    )['context_id'];
    expect(jsonObject(report.payload['facts'])['edges'], [
      {
        'project_id': 'app',
        'context_id': nestedId,
        'source': 'outer/group/nested/lib/nested.dart',
        'source_range': {
          'path': 'outer/group/nested/lib/nested.dart',
          'start': {'line': 1, 'column': 1},
          'end': {'line': 1, 'column': 18},
        },
        'kind': 'import',
        'specifier': 'dart:io',
        'type_only': false,
        'resolution': {'kind': 'builtin', 'identity': 'dart:io'},
      },
    ]);
  });

  test('real nested packages split overlapping declared roots using actual option mappings', () async {
    final root = await dartFixture(
      main: 'class App {}',
      policy: dartPolicy.replaceFirst(
        'package_roots: [./]',
        'package_roots: [./, lib/core/nested]',
      ),
    );
    final nested = Directory('${root.path}/lib/core/nested');
    await nested.create(recursive: true);
    await File('${nested.path}/pubspec.yaml')
        .writeAsString('name: nested\nenvironment:\n  sdk: ^3.13.0\n');
    await File('${nested.path}/value.g.dart')
        .writeAsString('class Generated {}');
    await File('${root.path}/shared.yaml')
        .writeAsString('analyzer:\n  language:\n    strict-casts: true\n');
    await File('${root.path}/analysis_options.yaml')
        .writeAsString('include: shared.yaml\n');
    await File('${nested.path}/analysis_options.yaml')
        .writeAsString('include: ../../../shared.yaml\n');
    final prepared = await Process.run(Platform.resolvedExecutable, [
      '--suppress-analytics',
      'pub',
      'get',
      '--offline',
    ], workingDirectory: nested.path);
    expect(
      prepared.exitCode,
      0,
      reason: '${prepared.stdout}\n${prepared.stderr}',
    );
    final report = await Inspection(
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
    expect(
      report.status,
      'ok',
      reason: jsonEncode(report.payload['tool_errors']),
    );
    expect(report.payload['analysis_complete'], true);
    expect(report.payload['observed'], {
      'files': 3,
      'analyzed_files': 3,
      'edges': 0,
    });
    final contexts = jsonObjects(
      jsonObjects(jsonObject(report.payload['coverage'])['projects'])
          .single['contexts'],
    );
    expect(contexts, hasLength(2));
    final outer = contexts.singleWhere(
      (c) => jsonObject(c['descriptor'])['root'] == './',
    );
    final inner = contexts.singleWhere(
      (c) => jsonObject(c['descriptor'])['root'] == 'lib/core/nested',
    );
    final outerDescriptor = {
      'excluded_paths': ['lib/core/nested'],
      'included_paths': ['./'],
      'options_paths': ['analysis_options.yaml', 'shared.yaml'],
      'package_config_path': '.dart_tool/package_config.json',
      'root': './',
      'sdk_version': Platform.version.split(' ').first,
    };
    final innerDescriptor = {
      'excluded_paths': <Object?>[],
      'included_paths': ['lib/core/nested'],
      'options_paths': ['lib/core/nested/analysis_options.yaml', 'shared.yaml'],
      'package_config_path': 'lib/core/nested/.dart_tool/package_config.json',
      'root': 'lib/core/nested',
      'sdk_version': Platform.version.split(' ').first,
    };
    expect(outer['descriptor'], outerDescriptor);
    expect(inner['descriptor'], innerDescriptor);
    expect(
      outer['context_id'],
      'dart:app:${sha256.convert(utf8.encode(jsonEncode(outerDescriptor)))}',
    );
    expect(
      inner['context_id'],
      'dart:app:${sha256.convert(utf8.encode(jsonEncode(innerDescriptor)))}',
    );
  });
}
