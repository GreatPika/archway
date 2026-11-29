import 'dart:io';

import 'package:archway/src/inspection/input_observation.dart';
import 'package:archway/src/inspection/observations.dart';
import 'package:test/test.dart';

// Keep conflict-index supplier sequences together so compatible keys and the
// first output projection remain visible alongside conflicting observations.
// ignore: halstead-volume, source-lines-of-code, maintainability-index
void main() {
  group('observation conflicts', () {
    final root = Directory.systemTemp;
    final a = root.uri.resolve('a.dart').toString();
    final b = root.uri.resolve('b.dart').toString();
    final c = root.uri.resolve('c.dart').toString();
    final d = root.uri.resolve('d.dart').toString();
    final e = root.uri.resolve('e.dart').toString();
    final target = root.uri.resolve('target.dart').toString();
    final hop = root.uri.resolve('link').toString();

    test(
      'canonical conflicts retain all suppliers across roles and routes',
      () {
        final inputs = ObservedInputs(root.path);
        inputs.add(
          InputObservation('file', a, target, 'first', 'source', 'a', [
            {'observed_uri': a, 'target': 'target.dart'},
          ]),
        );
        inputs.add(
          InputObservation('file', b, target, 'first', 'config', 'b', [
            {'observed_uri': b, 'target': './target.dart'},
          ]),
        );
        inputs.add(InputObservation('file', c, target, 'first', 'source', 'c'));
        expect(inputs.changed, isEmpty);
        expect(inputs.conflictedProjects, isEmpty);

        inputs.add(
          InputObservation('file', d, target, 'second', 'source', 'd'),
        );
        inputs.add(InputObservation('file', e, target, 'first', 'source', 'e'));
        expect(inputs.changed, {a, b, c, d, e});
        expect(inputs.conflictedProjects, {'a', 'b', 'c', 'd', 'e'});
        expect(inputs.toJson()['inputs'], [
          {
            'kind': 'config',
            'location': {'kind': 'repository', 'path': 'target.dart'},
            'presence': 'present',
            'hash': 'sha256:first',
          },
          {
            'kind': 'source',
            'location': {'kind': 'repository', 'path': 'target.dart'},
            'presence': 'present',
            'hash': 'sha256:first',
          },
        ]);
      },
    );

    test('observed conflicts retain earlier aliases and later suppliers', () {
      final inputs = ObservedInputs(root.path);
      inputs.add(InputObservation('file', a, target, 'same', 'source', 'a'));
      inputs.add(InputObservation('file', a, target, 'same', 'config', 'b'));
      inputs.add(InputObservation('file', a, b, 'same', 'source', 'c'));
      inputs.add(InputObservation('file', a, target, 'same', 'source', 'd'));
      expect(inputs.changed, {a});
      expect(inputs.conflictedProjects, {'a', 'b', 'c', 'd'});
      expect(inputs.toJson()['aliases'], [
        {'observed_file_uri': a, 'canonical_file_uri': target},
      ]);
    });

    test(
      'shared hops conflict without poisoning independent compatible keys',
      () {
        final inputs = ObservedInputs(root.path);
        inputs.add(
          InputObservation('file', a, a, 'same', 'source', 'a', [
            {'observed_uri': hop, 'target': 'first'},
            {'observed_uri': target, 'target': 'stable'},
          ]),
        );
        inputs.add(
          InputObservation('file', b, b, 'same', 'config', 'b', [
            {'observed_uri': hop, 'target': 'second'},
          ]),
        );
        inputs.add(
          InputObservation('file', c, c, 'same', 'source', 'c', [
            {'observed_uri': target, 'target': 'stable'},
          ]),
        );
        inputs.add(InputObservation('file', d, a, 'same', 'source', 'd'));
        expect(inputs.changed, {a, b});
        expect(inputs.conflictedProjects, {'a', 'b'});
      },
    );

    for (final (name, hops, conflicts) in [
      (
        'equal targets',
        [
          {'observed_uri': hop, 'target': 'first'},
          {'observed_uri': hop, 'target': 'first'},
        ],
        false,
      ),
      (
        'different targets',
        [
          {'observed_uri': hop, 'target': 'first'},
          {'observed_uri': hop, 'target': 'second'},
        ],
        true,
      ),
      (
        'missing hop URI',
        [
          {'target': 'first'},
          {'target': 'second'},
        ],
        true,
      ),
      (
        'missing hop target',
        [
          {'observed_uri': hop},
          {'observed_uri': hop, 'target': 'second'},
        ],
        true,
      ),
    ]) {
      test('repeated hops within one observation: $name', () {
        final inputs = ObservedInputs(root.path);
        inputs.add(InputObservation('file', a, a, 'same', 'source', 'a', hops));
        expect(inputs.changed, conflicts ? {a} : <String>{});
        expect(inputs.conflictedProjects, conflicts ? {'a'} : <String>{});
      });
    }
  });
}
