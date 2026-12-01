import 'dart:io';

import 'package:archway/src/inspection/input_observation.dart';
import 'package:archway/src/io/physical_paths.dart';
import 'package:archway/src/inspection/observations.dart';
import 'package:test/test.dart';

// Keep conflict-index supplier sequences together so compatible keys and the
// first output projection remain visible alongside conflicting observations.
// ignore: halstead-volume, source-lines-of-code, maintainability-index
void main() {
  test(
    'native absence requires a readable traced parent inventory',
    () async {
      final temporary = await Directory.systemTemp.createTemp(
        'archway-absence-',
      );
      final root = Directory(await temporary.resolveSymbolicLinks());
      addTearDown(() => root.delete(recursive: true));
      final actual = await Directory('${root.path}/actual/child')
          .create(recursive: true);
      await Link('${root.path}/alias').create('actual/child');
      final valid = '${root.path}/alias/../missing';
      expect(FileSystemEntity.typeSync(valid), FileSystemEntityType.notFound);
      final trace = PhysicalPaths.trace(valid);
      expect(
        trace,
        isA<TerminalAbsent>()
            .having(
              (route) => route.parentInventory.path,
              'actual missing parent',
              '${root.path}/actual',
            )
            .having(
              (route) => route.parentInventory.names,
              'readable parent names',
              ['child'],
            ),
      );
      expect(trace.path, '${root.path}/actual/missing');
      final observed = await observeInput(valid, 'config');
      expect(observed.kind, 'absent');
      expect(observed.symlinkHops, trace.hops);
      expect(observed.hash, isNull);
      final invalid = '${root.path}/missing/../missing';
      expect(FileSystemEntity.typeSync(invalid), FileSystemEntityType.notFound);
      await expectLater(
        observeInput(invalid, 'config'),
        throwsA(isA<InvalidIntermediate>()),
      );
      await Link('${root.path}/dangling').create('missing');
      await expectLater(
        observeInput('${root.path}/dangling', 'config'),
        throwsA(isA<FileSystemException>()),
      );
      final denied = Directory('${actual.path}/denied')..createSync();
      addTearDown(() => Process.runSync('/bin/chmod', ['700', denied.path]));
      for (final permissions in ['000', '400']) {
        final mode = await Process.run('/bin/chmod', [
          permissions,
          denied.path,
        ]);
        expect(mode.exitCode, 0);
        if (FileSystemEntity.typeSync('${denied.path}/.') ==
            FileSystemEntityType.directory) {
          markTestSkipped(
            'Host identity can search a mode-$permissions directory.',
          );
          return;
        }
        if (permissions == '400') expect(denied.listSync(), isEmpty);
        final native = '${denied.path}/missing';
        expect(
          FileSystemEntity.typeSync(native),
          FileSystemEntityType.notFound,
        );
        await expectLater(
          observeInput(native, 'config'),
          throwsA(
            isA<UnconfirmedAbsence>().having(
              (error) => error.path,
              'unconfirmed prefix',
              native,
            ),
          ),
          reason: 'Parent mode $permissions cannot traverse child names.',
        );
      }
    },
    skip: Platform.isWindows
        ? 'Requires POSIX directory access permissions.'
        : false,
  );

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
