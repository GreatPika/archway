import 'package:archway/src/inspection/inspection_adapter_binding.dart';
import 'package:archway/src/adapters/dart/dart_adapter.dart';

import 'dart:convert';
import 'dart:io';

import 'package:archway/src/inspection/inspection.dart';
import 'package:archway/src/core/plan/policy_definition.dart';
import 'package:test/test.dart';

import 'support/json_values.dart';

// Keep the declared case inventory and its executable Dart examples together so setup and expected policy stay paired.
// ignore: halstead-volume, source-lines-of-code, maintainability-index
void main() {
  final document = jsonObject(
    jsonDecode(
      File('contracts/entrypoints/language-acceptance.json').readAsStringSync(),
    ),
  );
  test('language acceptance inventory declares only Dart source examples', () {
    final cases = jsonObjects(document['cases']);
    expect(document['count'], cases.length);
    expect(cases.map((c) => c['id']).toSet(), hasLength(cases.length));
    for (final example in cases) {
      expect(example['language'], 'dart', reason: example['id'] as String);
      expect(
        jsonObject(example['sources']).keys
            .every((path) => (path).endsWith('.dart')),
        true,
        reason: example['id'] as String,
      );
    }
  });
  for (final id in ['dart-public-without-allows', 'dart-private-sameowner']) {
    test(id, () async {
      final example = jsonObject(
        jsonObjects(document['cases']).singleWhere((c) => c['id'] == id),
      );
      expect(example['language'], 'dart');
      final setup = jsonObject(example['setup']);
      final public = jsonObject(setup['public']);
      if (id == 'dart-public-without-allows') {
        expect(public['C'], contains('c/api.dart'));
        expect(jsonObject(setup['allows'])['A'], isNot(contains('C')));
      } else {
        expect(public['B'], isNot(contains('b/private.dart')));
      }
      final root = await Directory(
        await Directory.systemTemp.resolveSymbolicLinks(),
      ).createTemp('archway-dart-example-');
      addTearDown(() => root.delete(recursive: true));
      for (final entry in jsonObject(example['sources']).entries) {
        final file = File('${root.path}/lib/${entry.key}');
        await file.parent.create(recursive: true);
        await file.writeAsString(entry.value as String);
      }
      await File('${root.path}/pubspec.yaml').writeAsString(
        'name: acceptance_fixture\nenvironment:\n  sdk: ">=3.13.3 <4.0.0"\n',
      );
      final prep = await Process.run(Platform.resolvedExecutable, [
        'pub',
        'get',
        '--offline',
      ], workingDirectory: root.path);
      expect(prep.exitCode, 0, reason: '${prep.stdout}\n${prep.stderr}');
      final owners = jsonObject(setup['owners']);
      final policy = {
        'version': 4,
        'subsystems': <Object?>[],
        'projects': [
          {
            'id': 'app',
            'adapter': 'dart',
            'package_roots': ['./'],
          },
        ],
        'scope': ['lib/'],
        'exclude': <Object?>[],
        'nodes': [
          for (final entry in owners.entries)
            {
              'id': entry.value,
              'responsibility': 'Example ${entry.value}',
              'owns': ['lib/${entry.key}'],
              'allows': jsonObject(setup['allows'])[entry.value],
              'public': [
                for (final path in (public[entry.value] as List<Object?>))
                  'lib/$path',
              ],
            },
        ],
      };
      await File('${root.path}/architecture.yaml')
          .writeAsString(jsonEncode(policy));
      final result = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(
        result.payload['analysis_complete'],
        true,
        reason: jsonEncode(result.payload),
      );
      expect(result.payload['unknowns'], isEmpty);
      expect(result.payload['tool_errors'], isEmpty);
      final violations = jsonObjects(result.payload['violations']);
      if (id == 'dart-public-without-allows') {
        expect(result.status, 'negative');
        expect(violations.map((v) => v['code']), ['DEPENDENCY_NOT_ALLOWED']);
      } else {
        expect(result.status, 'ok');
        expect(violations, isEmpty);
      }
      final edges = jsonObjects(jsonObject(result.payload['facts'])['edges']);
      expect(edges, hasLength(1));
      expect(jsonObject(edges.single['resolution'])['kind'], 'local');
      expect(
        jsonObject(edges.single['resolution'])['path'],
        id == 'dart-public-without-allows'
            ? 'lib/c/api.dart'
            : 'lib/b/private.dart',
      );
    });
  }
}
