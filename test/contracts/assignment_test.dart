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
  test('26 decision fixtures retain ordering and duplicate invariance', () {
    expect(fixtures, hasLength(26));
    for (final fixture in fixtures) {
      final actual = assign(fixture);
      expect(
        actual,
        fixture['expected_assignment'],
        reason: fixture['id'] as String,
      );
      final candidates = jsonObjects(fixture['candidates']);
      expect(
        assign({...fixture, 'candidates': candidates.reversed.toList()}),
        actual,
        reason: '${fixture['id']}: ordering',
      );
      expect(
        assign({
          ...fixture,
          'candidates': [...candidates, ...candidates],
        }),
        actual,
        reason: '${fixture['id']}: duplicates',
      );
      if (actual == 'assigned') {
        expect({
          for (final candidate in candidates)
            (candidate['project_id'], candidate['context_id']),
        }, hasLength(1));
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
              'supported_source': supported,
              'discovery_complete': discovered,
              'candidates': [
                for (var i = 0; i < count; i++)
                  {'project_id': '$i', 'context_id': 'typescript:$i'},
              ],
            };
            final expected = !supported
                ? 'unsupported'
                : !discovered
                ? 'failed'
                : ['missing', 'assigned', 'ambiguous'][count];
            expect(assign(file), expected);
          },
        );
      }
    }
  }
}
