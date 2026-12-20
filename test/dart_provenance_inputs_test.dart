import 'dart:io';

import 'package:archway/src/adapters/dart/provenance.dart';
import 'package:archway/src/io/physical_paths.dart';
import 'package:archway/src/adapters/dart/provenance_inputs.dart';
import 'package:archway/src/adapters/dart/resources.dart';
import 'package:archway/src/adapters/dart/runtime.dart';
import 'package:archway/src/runtime/runtime_process.dart';
import 'package:archway/src/observations/observed_inputs.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

// Each witness receives a fresh root and DartResources from setUp. Native reads
// retain literal failure attribution and stack origins, while fresh bytes and
// alias observations and absence rechecks verify observation behavior.
// Warm native-kind and absence routes share the real preparation/replay lifetime.
// ignore: source-lines-of-code, halstead-volume, maintainability-index, cyclomatic-complexity
void main() {
  late Directory root;
  late DartResources resources;
  setUp(() {
    final temporary = Directory.systemTemp.createTempSync(
      'archway-provenance-inputs-',
    );
    root = Directory(temporary.resolveSymbolicLinksSync());
    resources = DartResources(root.path);
    addTearDown(() => root.deleteSync(recursive: true));
  });

  test(
    'folder observations retain transient children and redirected parents',
    () async {
      final parent = Directory('${root.path}/pkg+1')..createSync();
      final lib = Directory('${parent.path}/lib')..createSync();
      final other = Directory('${root.path}/other/lib')
        ..createSync(recursive: true);
      await resources.withExtractionDerivations(() async {
        String? endpoint() => resources
            .observeFolder(lib.path)
            ?.canonicalPath(expectedKind: 'directory');
        expect(endpoint(), lib.path);
        final marker = File('${lib.path}/entry')..createSync();
        expect(endpoint(), lib.path);
        marker.deleteSync();
        expect(endpoint(), lib.path);
        parent.renameSync('${root.path}/original');
        Link(parent.path).createSync('other');
        expect(endpoint(), other.path);
      });
      final rows = resources.observations.where(
        (row) => row.native == lib.path,
      );
      expect(rows.map((row) => row.hash).toSet(), hasLength(2));
      expect(rows.last.symlinkHops.single['target'], 'other');
    },
    skip: Platform.isWindows ? 'POSIX symbolic links' : false,
  );

  test('warm runtime replays original success and classified failure without another launch or stale invocation', () async {
    final program = File('${root.path}/mismatch.dart')
      ..writeAsStringSync(
        "import 'dart:io'; void main() { stdout.write('Dart SDK version: 0.0.0 (controlled mismatch)'); }",
      );
    for (final initiallyFails in [true, false]) {
      var fails = initiallyFails;
      var launches = 0;
      RuntimeProcesses processes() => RuntimeProcesses((
        executable,
        arguments, {
        required workingDirectory,
        required environment,
      }) {
        launches++;
        return Process.start(
          executable,
          fails ? [program.path] : arguments,
          workingDirectory: workingDirectory,
          environment: environment,
          includeParentEnvironment: false,
        );
      }, null);
      final runtime = DartRuntime(processes());
      final first = DartResources('first');
      if (initiallyFails) {
        await expectLater(
          runtime.prepare(root.path, first),
          throwsA(
            isA<DartOperationalFailure>().having(
              (error) => error.code,
              'specific prerequisite',
              'DART_SDK_METADATA_INVALID',
            ),
          ),
        );
      } else {
        await runtime.prepare(root.path, first);
      }
      final originals = first.observations
          .map(
            (row) => [
              row.native,
              row.kind,
              row.observed,
              row.canonical,
              row.hash,
              row.role,
              row.symlinkHops,
            ],
          )
          .toList();
      expect(originals, isNotEmpty);
      expect(first.observations.every((row) => row.project == 'first'), true);
      fails = !initiallyFails;
      final warm = DartResources('warm');
      if (initiallyFails) {
        await expectLater(
          runtime.prepare(root.path, warm),
          throwsA(
            isA<DartOperationalFailure>().having(
              (error) => error.code,
              'cached prerequisite',
              'DART_SDK_METADATA_INVALID',
            ),
          ),
        );
      } else {
        await runtime.prepare(root.path, warm);
      }
      expect(launches, 1);
      expect(warm.observations.every((row) => row.project == 'warm'), true);
      expect(
        warm.observations
            .map(
              (row) => [
                row.native,
                row.kind,
                row.observed,
                row.canonical,
                row.hash,
                row.role,
                row.symlinkHops,
              ],
            )
            .toList(),
        originals,
      );
      final next = DartRuntime(processes());
      final later = DartResources('later');
      if (fails) {
        await expectLater(
          next.prepare(root.path, later),
          throwsA(
            isA<DartOperationalFailure>().having(
              (error) => error.code,
              'new prerequisite',
              'DART_SDK_METADATA_INVALID',
            ),
          ),
        );
        expect(next.sdkVersion, isNull);
      } else {
        await next.prepare(root.path, later);
        expect(next.sdkVersion, Platform.version.split(' ').first);
      }
      expect(launches, 2);
      expect(later.observations.every((row) => row.project == 'later'), true);
    }
  });

  test('warm SDK replay preserves acquired absent and refused native routes', () async {
    Directory('${root.path}/actual/child').createSync(recursive: true);
    Link('${root.path}/alias')
        .createSync(Platform.isWindows ? 'actual' : p.join('actual', 'child'));
    final route = Platform.isWindows ? 'alias/child/..' : 'alias/..';
    final raw = '${root.path}/$route/missing';
    final missing = File(p.join(root.path, 'actual', 'missing'));
    final special = File(p.join(root.path, 'actual', 'refused'));
    final guard = File(p.join(root.path, 'actual', 'guard'))
      ..writeAsStringSync('file');
    final invalid = Platform.isWindows
        ? '${root.path}/alias/guard/missing'
        : '${root.path}/alias/../guard/../missing';
    if (!Platform.isWindows) {
      final made = await Process.run('mkfifo', [special.path]);
      expect(made.exitCode, 0);
    }
    final first = DartResources('first');
    final runtime = DartRuntime(
      RuntimeProcesses((
        executable,
        arguments, {
        required workingDirectory,
        required environment,
      }) {
        // Acquisition during real SDK preparation belongs to the cached suffix.
        first.record(raw);
        expect(
          () => first.record(invalid),
          throwsA(isA<InvalidIntermediate>()),
        );
        if (!Platform.isWindows) {
          expect(
            () => first.readInput(special.path),
            throwsA(isA<NativeInputKindMismatch>()),
          );
        }
        return Process.start(
          executable,
          arguments,
          workingDirectory: workingDirectory,
          environment: environment,
          includeParentEnvironment: false,
        );
      }, null),
    );
    await runtime.prepare(root.path, first);
    final warm = DartResources('warm');
    await runtime.prepare(root.path, warm);
    expect(warm.observations.every((row) => row.project == 'warm'), true);
    final inputs = ObservedInputs(root.path);
    for (final row in warm.observations) {
      inputs.add(row);
    }
    await inputs.recheck();
    expect(inputs.rechecked, true);
    expect(inputs.toJson()['changed_inputs'], isEmpty);
    if (!Platform.isWindows) {
      special.deleteSync();
      special.writeAsStringSync('replacement');
    }
    guard.deleteSync();
    Directory(guard.path).createSync();
    missing.writeAsStringSync('appeared');
    expect(File(raw).resolveSymbolicLinksSync(), missing.path);
    expect(File('${root.path}/missing').existsSync(), false);
    await inputs.recheck();
    expect(inputs.rechecked, true);
    expect(
      inputs.toJson()['changed_inputs'],
      contains(equals({'kind': 'repository', 'path': 'actual/guard'})),
    );
    expect(
      inputs.toJson()['changed_inputs'],
      contains(equals({'kind': 'repository', 'path': 'actual/missing'})),
    );
    if (!Platform.isWindows) {
      expect(
        inputs.toJson()['changed_inputs'],
        contains(equals({'kind': 'repository', 'path': 'actual/refused'})),
      );
    }
    expect(
      inputs.toJson()['inputs'],
      contains(
        allOf(
          containsPair('location', {
            'kind': 'repository',
            'path': 'actual/missing',
          }),
          containsPair('presence', 'absent'),
          containsPair('hash', null),
        ),
      ),
    );
    expect(
      inputs.toJson()['aliases'],
      contains(
        equals({
          'observed_file_uri': '${root.uri}$route/missing',
          'canonical_file_uri': missing.uri.toString(),
        }),
      ),
    );
  });

  test('refused analyzer read admits only confirmed terminal absence', () {
    final ordinary = File(p.join(root.path, 'ordinary'))
      ..writeAsStringSync('file');
    final alias = Link(p.join(root.path, 'alias'))..createSync('ordinary');
    final nested = Link(p.join(root.path, 'nested'))..createSync('alias');
    for (final prefix in [ordinary.path, nested.path]) {
      final native = p.join(prefix, 'missing.yaml');
      expect(FileSystemEntity.typeSync(native), FileSystemEntityType.notFound);
      expect(
        () => File(native).readAsBytesSync(),
        throwsA(isA<FileSystemException>()),
      );
      expect(
        () => resources.getFile(native).readAsBytesSync(),
        throwsA(
          isA<InvalidIntermediate>()
              .having(
                (error) => error.path,
                'first invalid prefix',
                ordinary.path,
              )
              .having(
                (error) => error.kind,
                'prefix kind',
                FileSystemEntityType.file,
              )
              .having(
                (error) => error.hops,
                'completed hops',
                prefix == nested.path
                    ? [
                        {
                          'observed_uri': nested.uri.toString(),
                          'target': 'alias',
                        },
                        {
                          'observed_uri': alias.uri.toString(),
                          'target': 'ordinary',
                        },
                      ]
                    : isEmpty,
              ),
        ),
      );
      final inputs = ObservedInputs(root.path);
      for (final item in resources.observations) {
        inputs.add(item);
      }
      expect(
        inputs.toJson()['inputs'],
        contains(
          allOf(
            containsPair('location', {
              'kind': 'repository',
              'path': 'ordinary',
            }),
            containsPair('presence', 'present'),
          ),
        ),
      );
      expect(
        inputs.toJson()['inputs'],
        isNot(
          contains(
            containsPair('location', {
              'kind': 'repository',
              'path': 'ordinary/missing.yaml',
            }),
          ),
        ),
      );
    }
    final missing = p.join(root.path, 'missing.yaml');
    expect(
      () => resources.getFile(missing).readAsBytesSync(),
      throwsA(isA<FileSystemException>()),
    );
    final absent = resources.observations.singleWhere(
      (item) => item.observed == File(missing).uri.toString(),
    );
    expect(absent.kind, 'absent');
    expect(absent.hash, isNull);
  });

  test(
    'analyzer negative existence retains only actual prefix evidence',
    () async {
      final actual = Directory(p.join(root.path, 'actual'))..createSync();
      final ordinary = File(p.join(root.path, 'ordinary'))
        ..writeAsStringSync('file');
      final alias = Link(p.join(root.path, 'directory-alias'))
        ..createSync('actual');
      for (final (native, prefix, kind, expectedAlias) in [
        (
          p.join(root.path, 'missing', 'child.yaml'),
          p.join(root.path, 'missing'),
          'absent',
          false,
        ),
        (p.join(ordinary.path, 'child.yaml'), ordinary.path, 'file', false),
        (
          p.join(alias.path, 'missing', 'child.yaml'),
          p.join(actual.path, 'missing'),
          'absent',
          true,
        ),
      ]) {
        final provider = DartResources(root.path);
        expect(
          FileSystemEntity.typeSync(native),
          FileSystemEntityType.notFound,
        );
        expect(provider.getFile(native).exists, isFalse);
        final inputs = ObservedInputs(root.path);
        for (final item in provider.observations) {
          inputs.add(item);
        }
        final publicInputs = inputs.toJson()['inputs'] as List;
        expect(
          publicInputs,
          contains(
            allOf(
              containsPair('location', {
                'kind': 'repository',
                'path': p
                    .relative(prefix, from: root.path)
                    .split(p.separator)
                    .join('/'),
              }),
              containsPair('presence', kind == 'absent' ? 'absent' : 'present'),
            ),
          ),
        );
        expect(
          publicInputs,
          isNot(
            contains(
              containsPair('location', {
                'kind': 'repository',
                'path': p
                    .relative(native, from: root.path)
                    .split(p.separator)
                    .join('/'),
              }),
            ),
          ),
        );
        await inputs.recheck();
        expect(inputs.rechecked, true);
        expect(inputs.toJson()['changed_inputs'], isEmpty);
        if (expectedAlias) {
          Directory(prefix).createSync();
          await inputs.recheck();
          expect(inputs.changed, contains(File(prefix).uri.toString()));
          Directory(prefix).deleteSync();
        }
        expect(
          () => provider.record(native),
          throwsA(isA<InvalidIntermediate>()),
        );
      }
      final dangling = Link(p.join(root.path, 'dangling'))
        ..createSync('not-present');
      final provider = DartResources(root.path);
      expect(
        () => provider.getFile(p.join(dangling.path, 'child.yaml')).exists,
        throwsA(isA<InvalidIntermediate>()),
      );
      final inputs = ObservedInputs(root.path);
      for (final item in provider.observations) {
        inputs.add(item);
      }
      expect(
        inputs.toJson()['inputs'],
        contains(
          allOf(
            containsPair('location', {
              'kind': 'repository',
              'path': 'not-present',
            }),
            containsPair('presence', 'absent'),
          ),
        ),
      );
      // Retaining the real missing target does not admit a dangling optional query.
      expect(inputs.toJson()['aliases'], isEmpty);
    },
  );

  test('refused native read retains phase, path, owner and origin', () async {
    final path = p.join(root.path, 'missing.yaml');
    final captured = resources.captureReadAttempts(
      () => _failure(
        () => readProvenanceYaml(path, ProvenanceOwner.lock, resources),
      ),
    );
    expect(captured.paths, [path]);
    _expectCause(
      captured.value,
      ProvenanceOwner.lock,
      ProvenanceFailure.absentInput,
      path,
    );
    final origin = captured.value.stack.toString().split('\n').first;
    expect(origin, contains('adapters/dart/resources.dart'));
    expect(captured.value.stack.toString(), isNot(contains('package:yaml/')));

    final file = File(path);
    final uri = file.uri.toString();
    final requested = resources.observations.where(
      (item) => item.observed == uri,
    );
    expect(requested, hasLength(1));
    final item = requested.single;
    expect(item.kind, 'absent');
    expect(item.observed, uri);
    expect(item.project, root.path);
    expect(item.role, 'config');
    expect(item.canonical, uri);
    expect(item.hash, isNull);

    final inputs = ObservedInputs(root.path)..add(item);
    file.writeAsStringSync('name: appeared\n');
    await inputs.recheck();
    expect(inputs.rechecked, isTrue);
    expect(inputs.changed, {uri});
  });

  test('YAML parses freshly observed native bytes at each demand', () {
    final file = File(p.join(root.path, 'metadata.yaml'))
      ..writeAsStringSync('name: first\nversion: 7\n');
    final first = resources.captureReadAttempts(
      () => readProvenanceYaml(
        file.path,
        ProvenanceOwner.targetManifest,
        resources,
      ),
    );
    expect(first.paths, [file.path]);
    expect(first.value, {'name': 'first', 'version': 7});
    file.writeAsStringSync('name: second\nversion: 8\n');
    final second = resources.captureReadAttempts(
      () => readProvenanceYaml(
        file.path,
        ProvenanceOwner.targetManifest,
        resources,
      ),
    );
    expect(second.paths, [file.path]);
    expect(second.value, {'name': 'second', 'version': 8});
    final observations = resources.observations
        .where((item) => item.observed == file.uri.toString())
        .toList();
    expect(observations, hasLength(2));
    expect(observations.first.hash, isNot(observations.last.hash));
  });

  test('malformed native YAML retains parser origin after one read', () {
    final file = File(p.join(root.path, 'malformed.yaml'))
      ..writeAsStringSync('name: [unterminated\n');
    final captured = resources.captureReadAttempts(
      () => _failure(
        () => readProvenanceYaml(
          file.path,
          ProvenanceOwner.sourceOverrides,
          resources,
        ),
      ),
    );
    expect(captured.paths, [file.path]);
    _expectCause(
      captured.value,
      ProvenanceOwner.sourceOverrides,
      ProvenanceFailure.parseFailure,
      file.path,
    );
    expect(
      captured.value.stack.toString().split('\n').first,
      contains('package:yaml/'),
    );
    expect(resources.observations.single.observed, file.uri.toString());
  });

  test('canonical folders observe ordinary and original alias routes', () {
    final target = Directory(p.join(root.path, 'target'))..createSync();
    final alias = Link(p.join(root.path, 'alias'))..createSync(target.path);
    final canonical = target.resolveSymbolicLinksSync();
    expect(
      canonicalProvenanceFolder(target.path, ProvenanceOwner.target, resources),
      canonical,
    );
    final ordinary = resources.observations.singleWhere(
      (item) => item.observed == File(target.path).uri.toString(),
    );
    expect(ordinary.canonical, File(canonical).uri.toString());
    expect(
      canonicalProvenanceFolder(
        alias.path,
        ProvenanceOwner.packageConfig,
        resources,
      ),
      canonical,
    );
    final observed = resources.observations.singleWhere(
      (item) => item.observed == alias.uri.toString(),
    );
    expect(observed.canonical, File(canonical).uri.toString());
    expect(observed.symlinkHops, [
      {'observed_uri': alias.uri.toString(), 'target': target.path},
    ]);
  });

  test('canonical folders preserve native parent traversal after an alias', () {
    Directory('${root.path}/actual/child').createSync(recursive: true);
    final actual = Directory(p.join(root.path, 'actual', 'core'))..createSync();
    Directory('${root.path}/core').createSync();
    final target = Platform.isWindows ? 'actual' : p.join('actual', 'child');
    final alias = Link('${root.path}/alias')..createSync(target);
    final route = Platform.isWindows ? 'alias/child/../core' : 'alias/../core';
    final raw = '${root.path}/$route';
    expect(
      canonicalProvenanceFolder(raw, ProvenanceOwner.sourceManifest, resources),
      actual.path,
    );
    final observed = resources.observations.singleWhere(
      (item) => item.native == raw,
    );
    expect(observed.observed, '${root.uri}$route');
    expect(observed.canonical, File(actual.path).uri.toString());
    expect(observed.symlinkHops, [
      {'observed_uri': alias.uri.toString(), 'target': target},
    ]);
    expect(
      resources.observations.any(
        (item) => item.observed == alias.uri.toString(),
      ),
      true,
    );
  });

  test('missing native folder retains resolution origin and absence', () {
    final path = p.join(root.path, 'missing-folder');
    final failure = _failure(
      () => canonicalProvenanceFolder(
        path,
        ProvenanceOwner.gitMetadata,
        resources,
      ),
    );
    _expectCause(
      failure,
      ProvenanceOwner.gitMetadata,
      ProvenanceFailure.absentInput,
      path,
    );
    final observed = resources.observations.single;
    expect(observed.observed, File(path).uri.toString());
    expect(observed.kind, 'absent');
  });
}

({ProvenanceInputFailure error, StackTrace stack}) _failure(
  Object? Function() action,
) {
  try {
    action();
  } on ProvenanceInputFailure catch (error, stack) {
    return (error: error, stack: stack);
  }
  throw StateError('Expected an attributed native failure.');
}

// One assertion group keeps each independently supplied failure identity visible.
void _expectCause(
  ({ProvenanceInputFailure error, StackTrace stack}) actual,
  ProvenanceOwner owner,
  ProvenanceFailure kind,
  String path,
) {
  expect(actual.error.cause.owner, owner);
  expect(actual.error.cause.failure, kind);
  expect(actual.error.cause.inputPath, path);
}
