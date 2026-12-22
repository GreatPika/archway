import 'package:archway/src/inspection/inspection_adapter_binding.dart';
// Native I/O controls, real inspection/Plan and detached identity assertions
// verify the same replay lifetime through its two existing public consumers.
// ignore_for_file: number-of-imports

import 'dart:async';
import 'dart:io';

import 'package:archway/src/core/assessment/input_observation.dart';
import 'package:archway/src/adapters/dart/dart_adapter.dart';
import 'package:archway/src/inspection/inspection.dart';
import 'package:archway/src/core/plan/policy_definition.dart';

import 'support/dart_fixture.dart';
import 'support/json_values.dart';

import 'package:archway/src/adapters/dart/resources.dart';
import 'package:archway/src/io/physical_paths.dart';
import 'package:archway/src/observations/observations.dart';
import 'package:archway/src/observations/observed_inputs.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

// Keep conflict-index supplier sequences together so compatible keys and the
// first output projection remain visible alongside conflicting observations.
// Native replay cases keep both transport/location combinations beside their
// real mutation and baseline oracle instead of hiding branches in helpers.
// ignore: halstead-volume, source-lines-of-code, maintainability-index, cyclomatic-complexity, maximum-nesting-level
void main() {
  test(
    'native read roles recognize Dart suffixes including a bare extension',
    () async {
      final temporary = await Directory.systemTemp.createTemp('archway-role-');
      final root = Directory(await temporary.resolveSymbolicLinks());
      addTearDown(() => root.delete(recursive: true));
      final resources = DartResources('app');
      for (final name in [
        '.dart',
        'ordinary.dart',
        'backup.dart.bak',
        'upper.DART',
      ]) {
        final file = File(p.join(root.path, name))
          ..writeAsStringSync('fixture');
        resources.record(file.path);
      }
      expect(
        resources.observations.map((row) => (p.basename(row.native), row.role)),
        unorderedEquals([
          ('.dart', 'source'),
          ('ordinary.dart', 'source'),
          ('backup.dart.bak', 'config'),
          ('upper.DART', 'config'),
        ]),
      );
    },
  );

  test('required target reports the confirming prefix refusal instead of its provisional kind', () async {
    final temporary = await Directory.systemTemp.createTemp(
      'archway-required-prefix-',
    );
    final root = Directory(await temporary.resolveSymbolicLinks());
    addTearDown(() => root.delete(recursive: true));
    final pkg = Directory(p.join(root.path, 'pkg'))..createSync();
    final block = File(p.join(pkg.path, 'BLOCK'))
      ..writeAsStringSync('ordinary file');
    final target = p.join(block.path, 'TARGET');
    final refusal = FileSystemException(
      'private prefix refusal',
      pkg.path,
      const OSError('private OS detail', 13),
    );
    final inputs = ObservedInputs(root.path);
    final details = <(String, InputRefusal)>[];
    final attempts = <String>[];
    var prefixSamples = 0;
    final proofs = await IOOverrides.runZoned(
      () => observeRequiredTargets(
        inputs,
        ['pkg/BLOCK/TARGET'],
        isCancelled: () => false,
        onRefusal: (path, detail) => details.add((path, detail)),
      ),
      fseGetTypeSync: (path, follow) {
        final type = Zone.root.run(
          () => FileSystemEntity.typeSync(path, followLinks: follow),
        );
        if (!follow && [pkg.path, block.path, target].contains(path)) {
          attempts.add(path);
        }
        if (path == pkg.path && !follow) {
          expect(type, FileSystemEntityType.directory);
          if (++prefixSamples == 2) throw refusal;
        }
        return type;
      },
    );

    expect(proofs, isEmpty, reason: 'A refused prefix cannot prove a target.');
    expect(inputs.toJson()['inputs'], isEmpty);
    expect(inputs.toJson()['aliases'], isEmpty);
    expect(attempts, [pkg.path, block.path, pkg.path]);
    final (path, detail) = details.single;
    expect(path, 'pkg/BLOCK/TARGET');
    expect(detail.resource, 'pkg');
    expect(detail.operation, 'inspect kind');
    expect(detail.reason, 'permission denied');
    expect(detail.message, 'Cannot inspect kind pkg: permission denied.');
    expect(
      detail.recoveryHint,
      'Restore access and a stable physical route, then run check again.',
    );
    expect(block.readAsStringSync(), 'ordinary file');
  });

  test('required target retains a refusal during final negative-route confirmation', () async {
    final temporary = await Directory.systemTemp.createTemp(
      'archway-required-negative-',
    );
    final root = Directory(await temporary.resolveSymbolicLinks());
    addTearDown(() => root.delete(recursive: true));
    final pkg = Directory(p.join(root.path, 'pkg'))..createSync();
    final block = File(p.join(pkg.path, 'BLOCK'))
      ..writeAsStringSync('ordinary file');
    final refusal = FileSystemException(
      'private confirmation refusal',
      pkg.path,
      const OSError('private OS detail', 13),
    );
    final inputs = ObservedInputs(root.path);
    final details = <(String, InputRefusal)>[];
    var prefixSamples = 0;
    final proofs = await IOOverrides.runZoned(
      () => observeRequiredTargets(
        inputs,
        ['pkg/BLOCK/TARGET'],
        isCancelled: () => false,
        onRefusal: (path, detail) => details.add((path, detail)),
      ),
      fseGetTypeSync: (path, follow) {
        final type = Zone.root.run(
          () => FileSystemEntity.typeSync(path, followLinks: follow),
        );
        if (path == pkg.path && !follow) {
          expect(type, FileSystemEntityType.directory);
          // Initial target, prefix admission and brackets, then two route checks.
          if (++prefixSamples == 6) throw refusal;
        }
        return type;
      },
    );

    expect(prefixSamples, 6);
    expect(proofs, isEmpty);
    expect(inputs.toJson()['inputs'], isEmpty);
    final (path, detail) = details.single;
    expect(path, 'pkg/BLOCK/TARGET');
    expect(detail.resource, 'pkg');
    expect(detail.operation, 'inspect kind');
    expect(detail.reason, 'permission denied');
    expect(detail.message, 'Cannot inspect kind pkg: permission denied.');
    final retained = await observeRequiredTargets(inputs, [
      'pkg/BLOCK',
    ], isCancelled: () => true);
    expect(retained['pkg/BLOCK']?.kind, 'file');
    final confirmedRefusals = <InputRefusal>[];
    final confirmed = await observeRequiredTargets(
      inputs,
      ['pkg/BLOCK/TARGET'],
      isCancelled: () => false,
      onRefusal: (_, detail) => confirmedRefusals.add(detail),
    );
    expect(confirmed['pkg/BLOCK/TARGET']?.kind, 'invalid_route');
    expect(confirmed['pkg/BLOCK/TARGET']?.canonical, isNull);
    expect(confirmed['pkg/BLOCK/TARGET']?.hash, isNull);
    expect(confirmedRefusals, isEmpty);
    expect(block.readAsStringSync(), 'ordinary file');
  });

  test(
    'cancelled exact probes reuse only corpus-admitted original routes',
    () async {
      final temporary = await Directory.systemTemp.createTemp('archway-exact-');
      final root = Directory(await temporary.resolveSymbolicLinks());
      addTearDown(() => root.delete(recursive: true));
      final ordinary = File(p.join(root.path, 'ordinary.dart'))
        ..writeAsStringSync('ordinary');
      final corpus = File(p.join(root.path, 'corpus.dart'))
        ..writeAsStringSync('corpus');
      final acquired = await observeCorpusInput(
        corpus.path,
        'source',
        root.path,
        FileSystemEntityType.file,
      );
      final attributed = acquired.observation.forProject('app');
      final inputs = ObservedInputs(root.path)
        ..add(await observeInput(ordinary.path, 'source'))
        ..add(attributed);

      final proofs = await observeRequiredTargets(inputs, [
        'ordinary.dart',
        'corpus.dart',
      ], isCancelled: () => true);

      expect(proofs, {'corpus.dart': same(attributed)});
      await inputs.recheck();
      expect(inputs.changed, isEmpty);
    },
  );

  test(
    'failed replay still checks later structural routes and original content',
    () async {
      final temporary = await Directory.systemTemp.createTemp(
        'archway-kind-replay-',
      );
      final root = Directory(await temporary.resolveSymbolicLinks());
      addTearDown(() => root.delete(recursive: true));
      final first = File('${root.path}/first')..writeAsStringSync('first');
      await Directory('${root.path}/middle').create();
      final middle = File('${root.path}/middle/pubspec.yaml')
        ..writeAsStringSync('name: middle');
      final last = File('${root.path}/last')..writeAsStringSync('last');
      final inputs = ObservedInputs(root.path)
        ..add(await observeInput(first.path, 'config'))
        ..add(
          (await observeCorpusInput(
            middle.path,
            'structure-kind',
            root.path,
            FileSystemEntityType.file,
          )).observation,
        )
        ..add(await observeInput(last.path, 'config'));
      await first.delete();
      await Link(first.path).create('absent-target');
      await Directory('${root.path}/middle').rename('${root.path}/saved');
      await Link('${root.path}/middle').create('saved');
      await last.writeAsString('changed');
      await expectLater(inputs.recheck(), throwsA(isA<FileSystemException>()));
      expect(
        inputs.changed,
        containsAll([middle.uri.toString(), last.uri.toString()]),
      );
      expect(inputs.rechecked, false);
    },
  );
  test('failed replay resets prior success and rethrows the original after all routes', () async {
    final temporary = await Directory.systemTemp.createTemp('archway-replay-');
    final base = Directory(await temporary.resolveSymbolicLinks());
    addTearDown(() => base.delete(recursive: true));
    final root = Directory(p.join(base.path, 'repo'))..createSync();
    final first = File(p.join(root.path, 'first'))..writeAsStringSync('first');
    final second = File(p.join(root.path, 'second'))
      ..writeAsStringSync('second');
    File(p.join(root.path, 'before')).writeAsStringSync('same');
    File(p.join(root.path, 'after')).writeAsStringSync('same');
    final alias = Link(p.join(root.path, 'alias'))..createSync('before');
    final external = File(p.join(base.path, 'external'))
      ..writeAsStringSync('old');
    final originals = [first.path, second.path, alias.path, external.path];
    final inputs = ObservedInputs(root.path);
    for (final native in originals) {
      inputs.add(await observeInput(native, 'config'));
    }
    await inputs.recheck();
    expect(inputs.rechecked, true);
    expect(inputs.changed, isEmpty);
    first.deleteSync();
    Link(first.path).createSync('first');
    second.deleteSync();
    Link(second.path).createSync('second');
    alias.deleteSync();
    alias.createSync('after');
    external.writeAsStringSync('new');
    final attempts = <String>{};
    Object? original;
    StackTrace? originalStack;
    Object? thrown;
    StackTrace? thrownStack;
    try {
      await IOOverrides.runZoned(
        () => inputs.recheck(),
        fseGetTypeSync: (path, follow) {
          if (originals.contains(path)) attempts.add(path);
          try {
            return Zone.root.run(
              () => FileSystemEntity.typeSync(path, followLinks: follow),
            );
          } on Object catch (error, stack) {
            original ??= error;
            originalStack ??= stack;
            rethrow;
          }
        },
      );
    } on Object catch (error, stack) {
      thrown = error;
      thrownStack = stack;
    }
    expect(attempts.toList(), originals);
    expect(thrown, isA<FileSystemException>());
    // The failing self-link is raised by tracing, after the native kind query.
    // Captured native failures, when supplied by the host, keep exact identity.
    if (original != null) {
      expect(thrown, same(original));
      expect(thrownStack?.toString(), originalStack?.toString());
    }
    expect((thrown as FileSystemException).path, first.path);
    expect(inputs.toJson()['changed_inputs'], [
      {'kind': 'external', 'canonical_file_uri': external.uri.toString()},
      {'kind': 'repository', 'path': 'alias'},
    ]);
    expect(inputs.rechecked, false);
  });
  test('inspection reports every failed replay resource and retains later changes', () async {
    final root = await dartFixture();
    final main = File(p.join(root.path, 'lib', 'app', 'main.dart'));
    final core = File(p.join(root.path, 'lib', 'core', 'private.dart'));
    final later = File(p.join(root.path, 'pubspec.yaml'));
    var replay = false;
    final attempts = <String>{};
    final report = await IOOverrides.runZoned(
      () => runZoned(
        () =>
            Inspection(bindings: InspectionBindings([dartAdapterBinding]))
                .check(RepositorySelection(root.path)),
        zoneValues: {
          #archwayBeforeInputRecheck: () {
            main.deleteSync();
            Link(main.path).createSync('main.dart');
            core.deleteSync();
            Link(core.path).createSync('hop-0');
            for (var index = 0; index < 40; index++) {
              Link(p.join(core.parent.path, 'hop-$index'))
                  .createSync(index == 39 ? 'endpoint' : 'hop-${index + 1}');
            }
            File(p.join(core.parent.path, 'endpoint')).writeAsStringSync('end');
            later.writeAsStringSync('name: changed\n');
            replay = true;
          },
        },
      ),
      fseGetTypeSync: (path, follow) {
        if (replay && [main.path, core.path, later.path].contains(path)) {
          attempts.add(path);
        }
        return Zone.root.run(
          () => FileSystemEntity.typeSync(path, followLinks: follow),
        );
      },
    );
    expect(report.status, 'incomplete');
    expect(report.payload['analysis_complete'], false);
    expect(jsonObject(report.payload['input_identity'])['rechecked'], false);
    expect(attempts.toList(), [main.path, core.path, later.path]);
    final errors = jsonObjects(report.payload['tool_errors']);
    expect(errors.map((row) => row['code']), [
      'INPUT_RECHECK_FAILED',
      'INPUT_RECHECK_FAILED',
    ]);
    expect(errors.map((row) => row['message']), [
      'Cannot resolve physical route ${main.uri}: the symbolic link route contains a cycle.',
      'Cannot resolve physical route ${File(p.join(core.parent.path, 'hop-39')).uri}: the symbolic link route exceeds the 40-link limit.',
    ]);
    expect(errors.map((row) => row['recovery_hints']), [
      ['Remove the symbolic link cycle and run check again.'],
      [
        'Shorten the symbolic link route to at most 40 links and run check again.',
      ],
    ]);
    expect(
      jsonObjects(report.payload['violations']).single['code'],
      'DEPENDENCY_NOT_ALLOWED',
    );
    expect(
      jsonObjects(jsonObject(report.payload['facts'])['edges'])
          .single['source'],
      'lib/app/main.dart',
    );
    expect(jsonObject(report.payload['input_identity'])['changed_inputs'], [
      {'kind': 'repository', 'path': 'lib/app'},
      {'kind': 'repository', 'path': 'lib/app/main.dart'},
      {'kind': 'repository', 'path': 'lib/core'},
      {'kind': 'repository', 'path': 'lib/core/private.dart'},
      {'kind': 'repository', 'path': 'pubspec.yaml'},
    ]);
  });
  test('late replay kind refusal names the issuing operation and preserves later work', () async {
    final root = await dartFixture();
    final main = File(p.join(root.path, 'lib', 'app', 'main.dart'));
    final later = File(p.join(root.path, 'lib', 'core', 'private.dart'));
    final clean = await Inspection(
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
    expect(clean.status, 'negative');
    expect(clean.payload['observed'], {
      'files': 2,
      'analyzed_files': 2,
      'edges': 1,
    });
    final refusal = FileSystemException(
      'private refusal detail',
      main.path,
      const OSError('private OS detail', 13),
    );
    var replay = false;
    var noFollow = 0;
    final attempts = <bool>[];
    final successful = <bool>[];
    final report = await IOOverrides.runZoned(
      () => runZoned(
        () =>
            Inspection(bindings: InspectionBindings([dartAdapterBinding]))
                .check(RepositorySelection(root.path)),
        zoneValues: {
          #archwayBeforeInputRecheck: () {
            later.writeAsStringSync('class Changed {}\n');
            replay = true;
          },
        },
      ),
      fseGetType: (path, follow) async {
        if (replay && path == main.path) {
          attempts.add(follow);
          if (!follow && ++noFollow == 2) throw refusal;
          final type = await Zone.root.run(
            () => FileSystemEntity.type(path, followLinks: follow),
          );
          expect(type, FileSystemEntityType.file);
          successful.add(follow);
          return type;
        }
        return Zone.root.run(
          () => FileSystemEntity.type(path, followLinks: follow),
        );
      },
    );
    // Inventory and corpus replay precede the independent analyzer original.
    expect(attempts, [false, true, false, false, true]);
    expect(successful, [false, true, false, true]);
    expect(report.status, 'incomplete');
    expect(report.payload['analysis_complete'], false);
    expect(report.payload['observed'], clean.payload['observed']);
    expect(report.payload['coverage'], clean.payload['coverage']);
    expect(report.payload['facts'], clean.payload['facts']);
    expect(report.payload['violations'], clean.payload['violations']);
    expect(jsonObject(report.payload['input_identity'])['rechecked'], false);
    expect(jsonObject(report.payload['input_identity'])['changed_inputs'], [
      {'kind': 'repository', 'path': 'lib/core/private.dart'},
    ]);
    final error = jsonObjects(report.payload['tool_errors']).single;
    expect(error['code'], 'INPUT_RECHECK_FAILED');
    expect(
      error['message'],
      'Cannot inspect kind lib/app/main.dart: permission denied.',
    );
    expect(error['recovery_hints'], [
      'Restore access and a stable physical route, then run check again.',
    ]);
    expect(
      report.payload.toString(),
      isNot(contains('private refusal detail')),
    );
    expect(report.payload.toString(), isNot(contains('private OS detail')));

    final inputs = ObservedInputs(root.path)
      ..add(
        (await observeCorpusInput(
          main.path,
          'source',
          root.path,
          FileSystemEntityType.file,
        )).observation,
      )
      ..add(await observeInput(later.path, 'source'));
    await inputs.recheck();
    expect(inputs.rechecked, true);
    later.writeAsStringSync('class ChangedAgain {}\n');
    final originalRoutes = <(String, bool)>[];
    Object? thrown;
    StackTrace? originalStack;
    StackTrace? thrownStack;
    try {
      await IOOverrides.runZoned(
        () => inputs.recheck(),
        fseGetType: (path, follow) {
          if (path == main.path || path == later.path) {
            originalRoutes.add((path, follow));
          }
          if (path == main.path && !follow) {
            originalStack = StackTrace.current;
            Error.throwWithStackTrace(
              refusal,
              originalStack ?? StackTrace.empty,
            );
          }
          return Zone.root.run(
            () => FileSystemEntity.type(path, followLinks: follow),
          );
        },
      );
    } on Object catch (error, stack) {
      thrown = error;
      thrownStack = stack;
    }
    expect(originalRoutes, [
      (main.path, true),
      (main.path, false),
      (later.path, true),
    ]);
    expect(thrown, same(refusal));
    expect(originalStack, isNotNull);
    expect(thrownStack?.toString(), originalStack?.toString());
    expect(inputs.rechecked, false);
    expect(inputs.changed, {later.uri.toString()});
  });
  test(
    'input refusal preserves the raw alias route instead of naming a lexical decoy',
    () async {
      final temporary = await Directory.systemTemp.createTemp(
        'archway-refusal-route-',
      );
      final root = Directory(await temporary.resolveSymbolicLinks());
      addTearDown(() => root.delete(recursive: true));
      await Directory('${root.path}/actual/nested').create(recursive: true);
      await Link('${root.path}/alias').create('actual/nested');
      final actual = File('${root.path}/actual/target #% café')
        ..writeAsStringSync('actual');
      final decoy = File('${root.path}/target #% café')
        ..writeAsStringSync('decoy');
      final raw = '${root.path}/alias/../target #% café';
      final uri = '${root.uri}alias/../target%20%23%25%20caf%C3%A9';
      expect(File(raw).resolveSymbolicLinksSync(), actual.path);
      expect(
        (await observeInput(raw, 'source')).canonical,
        actual.uri.toString(),
      );
      final refusal = FileSystemException(
        'private refusal detail',
        raw,
        const OSError('private OS detail', 13),
      );
      final details = <InputRefusal>[];
      var attempts = 0;
      await expectLater(
        IOOverrides.runZoned(
          () => captureInputOperation(
            'inspect kind',
            raw,
            root.path,
            () => FileSystemEntity.type(raw),
            onRefusal: details.add,
          ),
          fseGetType: (path, follow) async {
            expect(path, raw);
            expect(follow, true);
            expect(
              await Zone.root.run(
                () => FileSystemEntity.type(path, followLinks: follow),
              ),
              FileSystemEntityType.file,
            );
            attempts++;
            throw refusal;
          },
        ),
        throwsA(same(refusal)),
      );
      expect(attempts, 1);
      final detail = details.single;
      expect(detail.resource, uri);
      expect(detail.operation, 'inspect kind');
      expect(detail.reason, 'permission denied');
      expect(detail.message, 'Cannot inspect kind $uri: permission denied.');
      expect(
        detail.recoveryHint,
        'Restore access and a stable physical route, then run check again.',
      );
      expect(actual.readAsStringSync(), 'actual');
      expect(decoy.readAsStringSync(), 'decoy');
    },
    skip: Platform.isWindows
        ? 'Requires POSIX symlink and dot-segment resolution order.'
        : false,
  );

  test(
    'structural kind witnesses refine content and replay every original',
    () async {
      final temporary = await Directory.systemTemp.createTemp('archway-kind-');
      final root = Directory(await temporary.resolveSymbolicLinks());
      addTearDown(() => root.delete(recursive: true));
      final main = File('${root.path}/pubspec.yaml')
        ..writeAsStringSync('name: a');
      final first = await observeCorpusInput(
        main.path,
        'structure-kind',
        root.path,
        FileSystemEntityType.file,
      );
      expect(
        first.observation.hash,
        isNull,
        reason: 'Kind proof must not acquire MAIN content.',
      );
      final inputs = ObservedInputs(root.path)..add(first.observation);
      inputs.add(await observeInput(main.path, 'config', 'a'));
      expect(inputs.changed, isEmpty);
      await main.writeAsString('name: b');
      inputs.add(await observeInput(main.path, 'config', 'b'));
      expect(inputs.conflictedProjects, {'a', 'b'});
      expect(inputs.changed, {main.uri.toString()});
      final link = Link('${root.path}/hidden')..createSync('never-read');
      final refused = await observeCorpusInput(
        link.path,
        'structure-kind',
        root.path,
        FileSystemEntityType.link,
      );
      expect(refused.observation.canonical, isNull);
      expect(refused.observation.symlinkHops, isEmpty);
      final stable = ObservedInputs(root.path)..add(refused.observation);
      await stable.recheck();
      expect(stable.changed, isEmpty);
      await link.delete();
      await Directory(link.path).create();
      await stable.recheck();
      expect(stable.changed, {link.uri.toString()});
    },
  );
  test(
    'native absence follows the original route to its readable parent',
    () async {
      final temporary = await Directory.systemTemp.createTemp(
        'archway-absence-',
      );
      final root = Directory(await temporary.resolveSymbolicLinks());
      addTearDown(() => root.delete(recursive: true));
      await Directory('${root.path}/actual/child').create(recursive: true);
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
    },
    skip: Platform.isWindows
        ? 'Requires POSIX symlink and dot-segment resolution order.'
        : false,
  );

  test(
    'native absence is unconfirmed when the parent cannot be searched',
    () async {
      final temporary = await Directory.systemTemp.createTemp(
        'archway-absence-permissions-',
      );
      final root = Directory(await temporary.resolveSymbolicLinks());
      addTearDown(() => root.delete(recursive: true));
      final denied = Directory('${root.path}/denied')..createSync();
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

  test(
    'raw native replay keeps the baseline after a new endpoint hop',
    () async {
      final temporary = await Directory.systemTemp.createTemp(
        'archway-replay-',
      );
      final root = Directory(await temporary.resolveSymbolicLinks());
      addTearDown(() => root.delete(recursive: true));
      await Directory('${root.path}/actual/child').create(recursive: true);
      await Link('${root.path}/alias')
          .create(Platform.isWindows ? 'actual' : p.join('actual', 'child'));
      final actual = File(p.join(root.path, 'actual', 'core #% café'))
        ..writeAsStringSync('same');
      File('${root.path}/core #% café').writeAsStringSync('same');
      final route = Platform.isWindows ? 'alias/child/..' : 'alias/..';
      final raw = '${root.path}/$route/core #% café';
      final observedUri = '${root.uri}$route/core%20%23%25%20caf%C3%A9';
      expect(File(raw).resolveSymbolicLinksSync(), actual.path);
      final inputs = ObservedInputs(root.path)
        ..add(await observeInput(raw, 'source'));
      await inputs.recheck();
      expect(
        inputs.changed,
        isEmpty,
        reason: 'Replay must use the native route.',
      );
      final original = p.join(root.path, 'actual', 'original');
      await actual.rename(original);
      await Link(actual.path).create('original');
      expect(File(raw).resolveSymbolicLinksSync(), original);
      await inputs.recheck();
      expect(inputs.changed, {observedUri});
      expect(inputs.toJson()['changed_inputs'], [
        {'kind': 'repository', 'path': 'actual/core #% café'},
      ]);
      expect(inputs.toJson()['aliases'], [
        {
          'observed_file_uri': observedUri,
          'canonical_file_uri': actual.uri.toString(),
        },
      ]);
      expect(inputs.toJson()['inputs'], [
        allOf(
          containsPair('location', {
            'kind': 'repository',
            'path': 'actual/core #% café',
          }),
          containsPair('presence', 'present'),
        ),
      ]);
    },
  );

  test(
    'safe absent raw baselines survive both transports and appearance',
    () async {
      final temporary = await Directory.systemTemp.createTemp(
        'archway-absent-replay-',
      );
      final root = Directory(await temporary.resolveSymbolicLinks());
      addTearDown(() => root.delete(recursive: true));
      final repo = await Directory(p.join(root.path, 'repo')).create();
      for (final outside in [false, true]) {
        for (final synchronous in [false, true]) {
          final name = '${outside ? 'outside' : 'inside'}-$synchronous';
          final actual = p.join(outside ? root.path : repo.path, name);
          await Directory('$actual/child').create(recursive: true);
          final alias = '${repo.path}/alias-$name';
          await Link(alias)
              .create(Platform.isWindows ? actual : p.join(actual, 'child'));
          final route = Platform.isWindows
              ? 'alias-$name/child/../missing'
              : 'alias-$name/../missing';
          final raw = '${repo.path}/$route';
          final observed = '${repo.uri}$route';
          final missing = File(p.join(actual, 'missing'));
          expect(FileSystemEntity.typeSync(raw), FileSystemEntityType.notFound);
          final location = outside
              ? {
                  'kind': 'external',
                  'canonical_file_uri': missing.uri.toString(),
                }
              : {'kind': 'repository', 'path': '$name/missing'};
          final inputs = ObservedInputs(repo.path);
          if (synchronous) {
            final resources = DartResources('app')..record(raw);
            for (final row in resources.observations) {
              inputs.add(row);
            }
          } else {
            inputs.add(await observeInput(raw, 'config'));
          }
          expect(
            inputs.toJson()['inputs'],
            contains(
              allOf(
                containsPair('location', location),
                containsPair('presence', 'absent'),
                containsPair('hash', null),
              ),
            ),
          );
          await inputs.recheck();
          expect(inputs.changed, isEmpty);
          await missing.writeAsString('appeared');
          expect(File(raw).resolveSymbolicLinksSync(), missing.path);
          await inputs.recheck();
          expect(inputs.rechecked, true);
          expect(inputs.changed, contains(observed));
          expect(inputs.toJson()['changed_inputs'], contains(equals(location)));
          expect(
            inputs.toJson()['aliases'],
            contains(
              equals({
                'observed_file_uri': observed,
                'canonical_file_uri': missing.uri.toString(),
              }),
            ),
          );
        }
      }
    },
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
          InputObservation(
            '${root.path}/a.dart',
            'file',
            a,
            target,
            'first',
            'source',
            'a',
            [
              {'observed_uri': a, 'target': 'target.dart'},
            ],
          ),
        );
        inputs.add(
          InputObservation(
            '${root.path}/b.dart',
            'file',
            b,
            target,
            'first',
            'config',
            'b',
            [
              {'observed_uri': b, 'target': './target.dart'},
            ],
          ),
        );
        inputs.add(
          InputObservation(
            '${root.path}/c.dart',
            'file',
            c,
            target,
            'first',
            'source',
            'c',
          ),
        );
        expect(inputs.changed, isEmpty);
        expect(inputs.conflictedProjects, isEmpty);

        inputs.add(
          InputObservation(
            '${root.path}/d.dart',
            'file',
            d,
            target,
            'second',
            'source',
            'd',
          ),
        );
        inputs.add(
          InputObservation(
            '${root.path}/e.dart',
            'file',
            e,
            target,
            'first',
            'source',
            'e',
          ),
        );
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
      inputs.add(
        InputObservation(
          '${root.path}/a.dart',
          'file',
          a,
          target,
          'same',
          'source',
          'a',
        ),
      );
      inputs.add(
        InputObservation(
          '${root.path}/a.dart',
          'file',
          a,
          target,
          'same',
          'config',
          'b',
        ),
      );
      inputs.add(
        InputObservation(
          '${root.path}/a.dart',
          'file',
          a,
          b,
          'same',
          'source',
          'c',
        ),
      );
      inputs.add(
        InputObservation(
          '${root.path}/a.dart',
          'file',
          a,
          target,
          'same',
          'source',
          'd',
        ),
      );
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
          InputObservation(
            '${root.path}/a.dart',
            'file',
            a,
            a,
            'same',
            'source',
            'a',
            [
              {'observed_uri': hop, 'target': 'first'},
              {'observed_uri': target, 'target': 'stable'},
            ],
          ),
        );
        inputs.add(
          InputObservation(
            '${root.path}/b.dart',
            'file',
            b,
            b,
            'same',
            'config',
            'b',
            [
              {'observed_uri': hop, 'target': 'second'},
            ],
          ),
        );
        inputs.add(
          InputObservation(
            '${root.path}/c.dart',
            'file',
            c,
            c,
            'same',
            'source',
            'c',
            [
              {'observed_uri': target, 'target': 'stable'},
            ],
          ),
        );
        inputs.add(
          InputObservation(
            '${root.path}/d.dart',
            'file',
            d,
            a,
            'same',
            'source',
            'd',
          ),
        );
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
        inputs.add(
          InputObservation(
            '${root.path}/a.dart',
            'file',
            a,
            a,
            'same',
            'source',
            'a',
            hops,
          ),
        );
        expect(inputs.changed, conflicts ? {a} : <String>{});
        expect(inputs.conflictedProjects, conflicts ? {'a'} : <String>{});
      });
    }
  });
}
