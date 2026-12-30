import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:test/test.dart';

import '../support/json_values.dart';

import '../../contracts/assignment/assignment_reference.dart';

// Descriptor identity and order/duplicate controls share the finite assignment
// contract with the complete support, discovery and candidate-count matrix.
// Literal expected states independently check that support precedes discovery
// and discovery precedes the zero, one or two candidate decision.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index
void main() {
  final fixtures = jsonObjects(
    jsonDecode(File('contracts/assignment/fixtures.json').readAsStringSync()),
  );
  test('Dart context descriptor canonical UTF-8 and SHA-256 fixture', () {
    final context = jsonObject(
      jsonDecode(
        File('contracts/assignment/context-id-fixture.json').readAsStringSync(),
      ),
    );
    final descriptor = context['descriptor'] as Map<String, Object?>;
    final keys = descriptor.keys.toList()..sort();
    final encoded = utf8.encode(
      jsonEncode({for (final key in keys) key: descriptor[key]}),
    );
    expect(utf8.decode(encoded), context['canonical_descriptor_utf8']);
    expect(sha256.convert(encoded).toString(), context['descriptor_sha256']);
    expect(
      context['context_id'],
      'dart:${context['project_id']}:${context['descriptor_sha256']}',
    );
    expect(descriptor.keys.toSet(), {
      'root',
      'included_paths',
      'excluded_paths',
      'package_config_path',
      'options_paths',
      'sdk_version',
    });
    for (final field in ['included_paths', 'excluded_paths', 'options_paths']) {
      final values = (descriptor[field] as List<Object?>).cast<String>();
      expect(values, values.toSet().toList()..sort(), reason: field);
    }
  });
  test('27 decision fixtures retain ordering and duplicate invariance', () {
    expect(fixtures, hasLength(27));
    for (final fixture in fixtures) {
      final actual = assign(fixture);
      expect(actual, {
        'assignment': fixture['expected_assignment'],
        'candidates': fixture['expected_candidates'],
        'unresolved_project_ids': fixture['expected_unresolved_project_ids'],
      }, reason: fixture['id'] as String);
      final observations = jsonObjects(fixture['observations']);
      expect(
        assign({
          ...fixture,
          'projects': jsonObjects(fixture['projects']).reversed.toList(),
          'observations': [
            for (final observation in observations.reversed)
              {
                ...observation,
                'cells': jsonObjects(observation['cells']).reversed.toList(),
              },
          ],
        }),
        actual,
        reason: '${fixture['id']}: ordering',
      );
      expect(
        assign({
          ...fixture,
          'observations': [
            for (final observation in observations)
              {
                ...observation,
                'cells': [
                  ...jsonObjects(observation['cells']),
                  ...jsonObjects(observation['cells']),
                ],
              },
          ],
        }),
        actual,
        reason: '${fixture['id']}: duplicates',
      );
      if (actual['assignment'] == 'assigned') {
        final pairs = jsonObjects(actual['candidates']);
        final selected = pairs.map((pair) => pair['project_id']).toSet().single;
        final project = jsonObjects(fixture['projects'])
            .singleWhere((p) => p['id'] == selected);
        if (project['allows_multiple_contexts'] != true) {
          expect(pairs, hasLength(1));
        }
      }
    }
  });
  for (final supported in [false, true]) {
    for (final discovered in [false, true]) {
      for (final count in [0, 1, 2]) {
        test(
          'assignment supported=$supported discovered=$discovered candidates=$count',
          () {
            final file = {
              'path': supported ? 'src/a.ts' : 'src/a.js',
              'projects': [
                for (var i = 0; i < 2; i++)
                  {
                    'id': '$i',
                    'source_extensions': ['.ts'],
                  },
              ],
              'observations': [
                for (var i = 0; i < 2; i++)
                  {
                    'project_id': '$i',
                    'discovery_complete': discovered,
                    'cells': [
                      if (i < count)
                        {
                          'source': supported ? 'src/a.ts' : 'src/a.js',
                          'context_id': 'typescript:$i',
                        },
                    ],
                  },
              ],
            };
            final expected = !supported
                ? 'unsupported'
                : !discovered
                ? 'failed'
                : ['missing', 'assigned', 'ambiguous'][count];
            expect(assign(file), {
              'assignment': expected,
              'candidates': [
                if (supported)
                  for (var i = 0; i < count; i++)
                    {'project_id': '$i', 'context_id': 'typescript:$i'},
              ],
              'unresolved_project_ids': [
                if (supported && !discovered) ...['0', '1'],
              ],
            });
          },
        );
      }
    }
  }
}
