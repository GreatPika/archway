// The owning host seam combines actual pipes, physical paths and OS refusals.
// ignore_for_file: number-of-imports, number-of-external-imports
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:archway/src/adapters/typescript/compiler_channel.dart';
import 'package:archway/src/adapters/typescript/compiler_host.dart';
import 'package:archway/src/observations/observed_inputs.dart';
import 'package:archway/src/observations/observations.dart';
import 'package:archway/src/runtime/runtime_process.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

const _exchange = CompilerExchange(
  invocation: 'host-test',
  project: 'app',
  phase: 'admission',
);

// These owning-seam scenarios share only a resolved physical tree and the real
// host. Keeping their literal expectations beside each operation avoids shadow
// suppliers or helper assertions that could reproduce the behavior being tested.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index
void main() {
  late Directory temporary;
  late Directory root;
  late CompilerHost host;
  setUp(() {
    temporary = Directory.systemTemp.createTempSync('archway-ts-host-');
    temporary = Directory(temporary.resolveSymbolicLinksSync());
    root = Directory(p.join(temporary.path, 'project'))..createSync();
    host = CompilerHost(root.path, 'app');
  });
  tearDown(() {
    host.release();
    temporary.deleteSync(recursive: true);
  });

  Future<Map<String, Object?>> lookup(String operation, String path) =>
      host.call({'operation': operation, 'path': path});

  test(
    'prepared files kinds listings links real paths and case are observed',
    () async {
      File(p.join(root.path, 'main.ts'))
          .writeAsStringSync('export const n = 1;');
      Directory(p.join(root.path, 'src')).createSync();
      Link(p.join(root.path, 'alias.ts')).createSync('main.ts');
      expect(await lookup('read_file', '/project/main.ts'), {
        'status': 'ok',
        'content': 'export const n = 1;',
      });
      expect(await lookup('file_exists', '/project/main.ts'), {
        'status': 'ok',
        'value': true,
      });
      expect(await lookup('directory_exists', '/project/src'), {
        'status': 'ok',
        'value': true,
      });
      expect(await lookup('kind', '/project/alias.ts'), {
        'status': 'ok',
        'value': 'file',
      });
      expect(await lookup('read_link', '/project/alias.ts'), {
        'status': 'ok',
        'target': 'main.ts',
      });
      expect(await lookup('realpath', '/project/alias.ts'), {
        'status': 'ok',
        'path': '/project/main.ts',
      });
      expect(await lookup('read_directory', '/project'), {
        'status': 'ok',
        'entries': [
          {'name': 'alias.ts', 'kind': 'file', 'link': true},
          {'name': 'main.ts', 'kind': 'file', 'link': false},
          {'name': 'src', 'kind': 'directory', 'link': false},
        ],
      });
      expect(
        (await lookup('case_sensitive', '/project'))['value'],
        isA<bool>(),
      );
      expect(await lookup('read_file', '/project/missing.ts'), {
        'status': 'absent',
      });
      expect(
        host.observations.map((row) => row.native),
        contains(p.join(root.path, 'missing.ts')),
      );
      expect(host.refusals, isEmpty);
    },
  );

  test('BOM bytes agree with independent corpus observations', () async {
    final file = File(p.join(root.path, 'bom.ts'))
      ..writeAsBytesSync([0xef, 0xbb, 0xbf, ...utf8.encode('export {};')]);
    final inputs = ObservedInputs(root.path);
    inputs.add(await observeInput(file.path, 'source', 'app'));
    await lookup('read_file', '/project/bom.ts');
    inputs.add(host.observations.single);
    expect(inputs.conflictedProjects, isEmpty);
    await inputs.recheck(failures: InputReplayFailures());
    expect(inputs.changed, isEmpty);
  });

  test(
    'BOM-only changes invalidate reconstruction and release copies',
    () async {
      final file = File(p.join(root.path, 'bom.ts'))
        ..writeAsBytesSync([0xef, 0xbb, 0xbf, ...utf8.encode('export {};')]);
      await lookup('read_file', '/project/bom.ts');
      host.beginComparison();
      file.writeAsStringSync('export {};');
      await expectLater(
        lookup('read_file', '/project/bom.ts'),
        throwsStateError,
      );
      expect(host.retainedBytes, 0);
    },
  );

  test('BOM-only changes remain replayable after comparison', () async {
    final file = File(p.join(root.path, 'bom.ts'))
      ..writeAsBytesSync([0xef, 0xbb, 0xbf, ...utf8.encode('export {};')]);
    await lookup('read_file', '/project/bom.ts');
    host.beginComparison();
    await lookup('read_file', '/project/bom.ts');
    host.finishComparison();
    final inputs = ObservedInputs(root.path);
    for (final row in host.observations) {
      inputs.add(row);
    }
    await inputs.recheck(failures: InputReplayFailures());
    expect(inputs.changed, isEmpty);
    file.writeAsStringSync('export {};');
    await inputs.recheck(failures: InputReplayFailures());
    expect(inputs.originalChanged(file.uri.toString()), isTrue);
    expect(host.retainedBytes, 0);
  });

  test('directory lookup on a regular file is observed as absent', () async {
    File(p.join(root.path, 'main.ts')).writeAsStringSync('export const n = 1;');
    expect(await lookup('read_directory', '/project/main.ts'), {
      'status': 'absent',
    });
    expect(host.observations.single.native, p.join(root.path, 'main.ts'));
    expect(host.refusals, isEmpty);
    host.beginComparison();
    expect(await lookup('read_directory', '/project/main.ts'), {
      'status': 'absent',
    });
    host.finishComparison();
    expect(host.retainedBytes, 0);
  });

  test(
    'escapes unknown operations and linked outside endpoints are refused',
    () async {
      final decoy = File(p.join(temporary.path, 'credential'))
        ..writeAsStringSync('PRIVATE-CREDENTIAL');
      Link(p.join(root.path, 'escape.ts')).createSync(decoy.path);
      for (final path in [
        '/project/../credential',
        decoy.path,
        '/project/escape.ts',
        '/project/a\\b',
      ]) {
        expect(
          (await lookup('read_file', path))['status'],
          'refused',
          reason: path,
        );
      }
      expect(
        (await lookup('write_file', '/project/new.ts'))['status'],
        'refused',
      );
      expect(File(p.join(root.path, 'new.ts')).existsSync(), isFalse);
      expect(
        jsonEncode(host.refusals.map((r) => r.message).toList()),
        isNot(contains('PRIVATE-CREDENTIAL')),
      );
      expect(host.refusals, hasLength(5));
    },
  );

  test(
    'physical permission refusal remains distinct from absence and redacted',
    () async {
      final denied = File(p.join(root.path, 'denied.ts'))
        ..writeAsStringSync('secret');
      final reply = await IOOverrides.runZoned(
        () => lookup('read_file', '/project/denied.ts'),
        fseGetTypeSync: (path, follow) {
          if (path == denied.path) {
            throw FileSystemException(
              'SECRET-OS-DETAIL',
              path,
              const OSError('SECRET-CREDENTIAL', 13),
            );
          }
          return Zone.root.run(
            () => FileSystemEntity.typeSync(path, followLinks: follow),
          );
        },
      );
      expect(reply, {'status': 'refused'});
      expect(host.refusals.single.reason, 'permission denied');
      expect(host.refusals.single.resource, 'denied.ts');
      expect(host.refusals.single.message, isNot(contains('SECRET')));
      expect(host.observations, hasLength(1));
    },
  );

  test(
    'repeated reads are fresh and changed admission releases comparison copies',
    () async {
      final file = File(p.join(root.path, 'main.ts'))
        ..writeAsStringSync('first');
      await lookup('read_file', '/project/main.ts');
      expect(host.retainedBytes, greaterThan(0));
      file.writeAsStringSync('other');
      await expectLater(
        lookup('read_file', '/project/main.ts'),
        throwsA(isA<StateError>()),
      );
      expect(host.retainedBytes, 0);
      expect(host.observations, hasLength(2));
    },
  );

  test(
    'reconstruction compares original alias routes even with equal bytes',
    () async {
      File(p.join(root.path, 'one.ts')).writeAsStringSync('same');
      File(p.join(root.path, 'two.ts')).writeAsStringSync('same');
      final alias = Link(p.join(root.path, 'alias.ts'))..createSync('one.ts');
      await lookup('read_file', '/project/alias.ts');
      host.beginComparison();
      alias.deleteSync();
      alias.createSync('two.ts');
      await expectLater(
        lookup('read_file', '/project/alias.ts'),
        throwsA(isA<StateError>()),
      );
      expect(host.retainedBytes, 0);
    },
  );

  test(
    'comparison must revisit every admitted role and releases on completion',
    () async {
      File(p.join(root.path, 'main.ts')).writeAsStringSync('same');
      await lookup('file_exists', '/project/main.ts');
      await lookup('read_file', '/project/main.ts');
      host.beginComparison();
      await lookup('read_file', '/project/main.ts');
      expect(host.finishComparison, throwsA(isA<StateError>()));
      expect(host.retainedBytes, 0);
    },
  );

  ({Link route, Link child, String? failed}) prepareListing(bool refused) {
    final directory = Directory(p.join(root.path, 'src'))..createSync();
    File(p.join(directory.path, 'one.ts')).writeAsStringSync('same');
    File(p.join(directory.path, 'two.ts')).writeAsStringSync('same');
    final child = Link(p.join(directory.path, 'alias.ts'))
      ..createSync('one.ts');
    final route = Link(p.join(root.path, 'listing'))..createSync('src');
    final failed = refused ? p.join(directory.path, 'z_failed.ts') : null;
    if (failed != null) Link(failed).createSync('missing.ts');
    return (route: route, child: child, failed: failed);
  }

  Future<T> withListingOrder<T>(String? failed, Future<T> Function() action) {
    if (failed == null) return action();
    final physical = Zone.current;
    return IOOverrides.runZoned(
      action,
      createDirectory: (path) => physical.run(
        () => p.equals(path, p.dirname(failed))
            ? _LastEntryDirectory(Directory(path), failed)
            : Directory(path),
      ),
    );
  }

  for (final refused in [false, true]) {
    test(
      'listing hop replay retains a child route after ${refused ? 'refusal' : 'success'}',
      () async {
        final routes = prepareListing(refused);
        final reply = await withListingOrder(
          routes.failed,
          () => lookup('read_directory', '/project/listing'),
        );
        expect(reply['status'], refused ? 'refused' : 'ok');
        final ledger = ObservedInputs(root.path);
        ledger.add(host.observations.single);
        await withListingOrder(
          routes.failed,
          () => ledger.recheck(failures: InputReplayFailures()),
        );
        expect(ledger.changed, isEmpty);
        routes.child.deleteSync();
        routes.child.createSync('two.ts');
        await withListingOrder(
          routes.failed,
          () => ledger.recheck(failures: InputReplayFailures()),
        );
        expect(
          ledger.originalChanged(File(routes.route.path).uri.toString()),
          isTrue,
        );
      },
    );

    test(
      'listing hop comparison detects changed ${refused ? 'refused' : 'successful'} entries',
      () async {
        final routes = prepareListing(refused);
        expect(
          (await withListingOrder(
            routes.failed,
            () => lookup('read_directory', '/project/listing'),
          ))['status'],
          refused ? 'refused' : 'ok',
        );
        host.beginComparison();
        routes.child.deleteSync();
        routes.child.createSync('two.ts');
        await expectLater(
          withListingOrder(
            routes.failed,
            () => lookup('read_directory', '/project/listing'),
          ),
          throwsStateError,
        );
        expect(host.retainedBytes, 0);
      },
    );
  }

  test('listing hop replay retains the root route after refusal', () async {
    final routes = prepareListing(true);
    expect(
      await withListingOrder(
        routes.failed,
        () => lookup('read_directory', '/project/listing'),
      ),
      {'status': 'refused'},
    );
    final ledger = ObservedInputs(root.path);
    ledger.add(host.observations.single);
    routes.route.deleteSync();
    routes.route.createSync('./src');
    await withListingOrder(
      routes.failed,
      () => ledger.recheck(failures: InputReplayFailures()),
    );
    expect(
      ledger.originalChanged(File(routes.route.path).uri.toString()),
      isTrue,
    );
  });

  test(
    'independent replay sees later absence listing and both alias mutations',
    () async {
      File(p.join(root.path, 'one.ts')).writeAsStringSync('same');
      File(p.join(root.path, 'two.ts')).writeAsStringSync('same');
      final alias = Link(p.join(root.path, 'alias.ts'))..createSync('one.ts');
      await lookup('read_file', '/project/alias.ts');
      await lookup('read_file', '/project/missing.ts');
      await lookup('read_directory', '/project');
      host.beginComparison();
      await lookup('read_file', '/project/alias.ts');
      await lookup('read_file', '/project/missing.ts');
      await lookup('read_directory', '/project');
      host.finishComparison();
      expect(host.retainedBytes, 0);
      final inputs = ObservedInputs(root.path);
      for (final item in host.observations) {
        inputs.add(item);
      }
      alias.deleteSync();
      alias.createSync('two.ts');
      File(p.join(root.path, 'missing.ts')).writeAsStringSync('appeared');
      await inputs.recheck(failures: InputReplayFailures());
      expect(inputs.originalChanged(File(alias.path).uri.toString()), isTrue);
      expect(
        inputs.originalChanged(
          File(p.join(root.path, 'missing.ts')).uri.toString(),
        ),
        isTrue,
      );
      expect(
        inputs.originalChanged(
          Directory(root.path).uri.replace(path: root.path).toString(),
        ),
        isTrue,
      );
    },
  );

  test(
    'released host rejects late callbacks without observing more inputs',
    () async {
      File(p.join(root.path, 'main.ts')).writeAsStringSync('same');
      await lookup('read_file', '/project/main.ts');
      host.release();
      expect(host.retainedBytes, 0);
      await expectLater(
        lookup('read_file', '/project/main.ts'),
        throwsA(isA<StateError>()),
      );
      expect(host.observations, hasLength(1));
    },
  );

  test(
    'oversized physical files are refused before transfer or retention',
    () async {
      File(p.join(root.path, 'large.ts'))
          .writeAsBytesSync(List.filled(4 * 1024 * 1024 + 1, 65));
      expect(await lookup('read_file', '/project/large.ts'), {
        'status': 'refused',
      });
      expect(host.refusals.single.reason, contains('file limit'));
      expect(host.retainedBytes, lessThan(1024));
    },
  );

  test(
    'directory and typed failure comparisons cannot reuse an earlier answer',
    () async {
      File(p.join(root.path, 'first.ts')).writeAsStringSync('first');
      await lookup('read_directory', '/project');
      host.beginComparison();
      File(p.join(root.path, 'second.ts')).writeAsStringSync('second');
      await expectLater(
        lookup('read_directory', '/project'),
        throwsA(isA<StateError>()),
      );
      expect(host.retainedBytes, 0);
    },
  );

  test(
    'failed original route is independently replayed after access returns',
    () async {
      final denied = File(p.join(root.path, 'denied.ts'))
        ..writeAsStringSync('secret');
      await IOOverrides.runZoned(
        () => lookup('read_file', '/project/denied.ts'),
        fseGetTypeSync: (path, follow) {
          if (path == denied.path) {
            throw FileSystemException(
              'private',
              path,
              const OSError('private', 13),
            );
          }
          return Zone.root.run(
            () => FileSystemEntity.typeSync(path, followLinks: follow),
          );
        },
      );
      expect(host.observations, hasLength(1));
      final inputs = ObservedInputs(root.path);
      for (final item in host.observations) {
        inputs.add(item);
      }
      await inputs.recheck(failures: InputReplayFailures());
      expect(inputs.originalChanged(denied.uri.toString()), isTrue);
    },
  );

  test(
    'typed failures are freshly compared before native false projection',
    () async {
      final denied = File(p.join(root.path, 'denied.ts'))
        ..writeAsStringSync('secret');
      Future<void> failWith(int code) => IOOverrides.runZoned(
        () async {
          await lookup('read_file', '/project/denied.ts');
        },
        fseGetTypeSync: (path, follow) {
          if (path == denied.path) {
            throw FileSystemException(
              'private',
              path,
              OSError('private', code),
            );
          }
          return Zone.root.run(
            () => FileSystemEntity.typeSync(path, followLinks: follow),
          );
        },
      );
      await failWith(13);
      host.beginComparison();
      await expectLater(failWith(5), throwsA(isA<StateError>()));
      expect(host.refusals.map((r) => r.reason), [
        'permission denied',
        'filesystem operation refused',
      ]);
      expect(host.retainedBytes, 0);
    },
  );

  test(
    'replay retains redacted failures and still checks independent originals',
    () async {
      final denied = File(p.join(root.path, 'denied.ts'))
        ..writeAsStringSync('original');
      final other = File(p.join(root.path, 'other.ts'))
        ..writeAsStringSync('original');
      await lookup('read_file', '/project/denied.ts');
      await lookup('read_file', '/project/other.ts');
      final inputs = ObservedInputs(root.path);
      for (final row in host.observations) {
        inputs.add(row);
      }
      other.writeAsStringSync('changed');
      final failures = InputReplayFailures();
      await IOOverrides.runZoned(
        () => inputs.recheck(failures: failures),
        fseGetTypeSync: (path, follow) {
          if (path == denied.path) {
            throw FileSystemException(
              'private',
              path,
              const OSError('private', 13),
            );
          }
          return Zone.root.run(
            () => FileSystemEntity.typeSync(path, followLinks: follow),
          );
        },
      );
      expect(failures.values.map((r) => r.reason), ['permission denied']);
      expect(inputs.rechecked, isFalse);
      expect(inputs.originalChanged(other.uri.toString()), isTrue);
    },
  );

  test(
    'compiler listing evidence agrees with independent corpus observations',
    () async {
      File(p.join(root.path, 'main.ts')).writeAsStringSync('same');
      Link(p.join(root.path, 'alias.ts')).createSync('main.ts');
      final inputs = ObservedInputs(root.path);
      inputs.add(await observeInput(root.path, 'resolution', 'discovery'));
      await lookup('read_directory', '/project');
      for (final row in host.observations) {
        inputs.add(row);
      }
      expect(inputs.conflictedProjects, isEmpty);
      await inputs.recheck(failures: InputReplayFailures());
      expect(inputs.changed, isEmpty);
    },
  );

  test('directory responses stop native enumeration at their producer budget', () async {
    var yielded = 0;
    Future<Map<String, Object?>> listing(int entryCount) =>
        IOOverrides.runZoned(
          () => lookup('read_directory', '/project'),
          createDirectory: (path) => _LargeDirectory(path, () {
            yielded++;
          }, entryCount: entryCount),
          fseGetTypeSync: (path, follow) {
            if (p.equals(p.dirname(path), root.path) &&
                p.basename(path).startsWith('entry')) {
              return FileSystemEntityType.file;
            }
            return Zone.root.run(
              () => FileSystemEntity.typeSync(path, followLinks: follow),
            );
          },
        );
    expect(await listing(2), {
      'status': 'ok',
      'entries': [
        {'name': 'entry000000${'x' * 220}', 'kind': 'file', 'link': false},
        {'name': 'entry000001${'x' * 220}', 'kind': 'file', 'link': false},
      ],
    });
    expect(yielded, 2);
    expect(host.refusals, isEmpty);
    host.release();
    host = CompilerHost(root.path, 'app');
    yielded = 0;
    final response = await listing(100000);
    expect(response, {'status': 'refused'});
    // Each ASCII entry is 269 encoded bytes; the array also has two brackets
    // and one comma between entries. The next yielded entry is the first excess
    // over the contract's 8 MiB producer ceiling, and must never be retained.
    expect(yielded, 31069);
    expect(host.refusals.single.reason, contains('response limit'));
  });

  test('missing intermediate directories are absence and their original route is replayed', () async {
    expect(await lookup('read_file', '/project/missing/child.ts'), {
      'status': 'absent',
    });
    expect(host.refusals, isEmpty);
    final inputs = ObservedInputs(root.path);
    for (final row in host.observations) {
      inputs.add(row);
    }
    Directory(p.join(root.path, 'missing')).createSync();
    File(p.join(root.path, 'missing', 'child.ts'))
        .writeAsStringSync('appeared');
    await inputs.recheck(failures: InputReplayFailures());
    expect(
      inputs.originalChanged(
        File(p.join(root.path, 'missing', 'child.ts')).uri.toString(),
      ),
      isTrue,
    );
  });

  test(
    'virtual names preserve literal percent text without URI decoding',
    () async {
      File(p.join(root.path, '100%.ts')).writeAsStringSync('percent');
      Directory(p.join(root.path, '%2e%2e')).createSync();
      File(p.join(root.path, '%2e%2e', 'inside.ts'))
          .writeAsStringSync('literal');
      expect(await lookup('read_file', '/project/100%.ts'), {
        'status': 'ok',
        'content': 'percent',
      });
      expect(await lookup('read_file', '/project/%2e%2e/inside.ts'), {
        'status': 'ok',
        'content': 'literal',
      });
    },
  );

  test('a link changing during route admission preserves both hop versions and refuses the read', () async {
    File(p.join(root.path, 'one.ts')).writeAsStringSync('same');
    File(p.join(root.path, 'two.ts')).writeAsStringSync('same');
    final alias = Link(p.join(root.path, 'alias.ts'))..createSync('one.ts');
    var reads = 0;
    final response = await IOOverrides.runZoned(
      () => lookup('read_file', '/project/alias.ts'),
      createLink: (path) =>
          _TransitionLink(Zone.root.run(() => Link(path)), () {
            if (path == alias.path && ++reads == 1) {
              alias.deleteSync();
              alias.createSync('two.ts');
            }
          }),
    );
    final inputs = ObservedInputs(root.path)..add(host.observations.single);
    await inputs.recheck(failures: InputReplayFailures());
    expect(
      {
        'response': response,
        'targets': host.observations.single.symlinkHops
            .map((hop) => hop['target'])
            .toList(),
        'conflicted_projects': inputs.conflictedProjects,
        'changed': inputs.originalChanged(File(alias.path).uri.toString()),
      },
      {
        'response': {'status': 'refused'},
        'targets': ['one.ts', 'two.ts'],
        'conflicted_projects': {'app'},
        'changed': true,
      },
    );
  });

  final build = Platform.environment['ARCHWAY_TYPESCRIPT_BUILD'];
  test(
    'real config and program hosts read prepared inputs and embedded libraries',
    () async {
      final receipt = jsonDecode(
        File(
          p.join(
            build ?? (throw StateError('Missing authenticated build')),
            'build.json',
          ),
        ).readAsStringSync(),
      ) as Map<String, dynamic>;
      File(p.join(root.path, 'tsconfig.json')).writeAsStringSync(
        '{"compilerOptions":{"target":"es2022","strict":true,"noEmit":true},"include":["*.ts"]}',
      );
      File(p.join(root.path, 'main.ts')).writeAsStringSync(
        'const value: Promise<string> = Promise.resolve(42);',
      );
      File(p.join(root.path, '100%.ts'))
          .writeAsStringSync('export const percent = 1;');
      final channel = CompilerChannel(
        CompilerBuild.development(
          build,
          receipt['sha256'] as String,
          receipt['target'] as String,
        ),
        RuntimeProcesses(null, null),
      );
      final result = await channel.request(
        _exchange,
        {'operation': 'program', 'config': '/project/tsconfig.json'},
        inspectedRoots: [root.path],
        host: host.call,
      );
      expect(result['files'], contains('/project/main.ts'));
      expect(result['files'], contains('/project/100%.ts'));
      expect(result['diagnostics'], [2322]);
      expect(result['embedded_libraries'], greaterThan(0));
      expect(host.refusals.map((r) => r.message), isEmpty);
      expect(
        host.observations.map((row) => p.basename(row.native)),
        containsAll(['tsconfig.json', 'main.ts']),
      );
      expect(
        host.observations.any((row) => row.native.contains('lib.es')),
        isFalse,
      );
      host.beginComparison();
      final reconstructed = await channel.request(
        const CompilerExchange(
          invocation: 'host-test',
          project: 'app',
          phase: 'acquisition',
        ),
        {'operation': 'program', 'config': '/project/tsconfig.json'},
        inspectedRoots: [root.path],
        host: host.call,
      );
      // Native workers may repeat a refused virtual-boundary probe differently.
      // Compare compiler meaning; the host separately requires every admitted
      // physical role/route and exact fresh answer before releasing its copies.
      for (final field in ['files', 'diagnostics', 'embedded_libraries']) {
        expect(reconstructed[field], result[field]);
      }
      host.finishComparison();
      expect(host.retainedBytes, 0);
    },
    skip: build == null ? 'Requires authenticated native build' : false,
  );
  test('native hosts refuse escaped config inputs and retain permitted sources', () async {
    final directory =
        build ?? (throw StateError('Missing authenticated build'));
    final receipt = jsonDecode(
      File(p.join(directory, 'build.json')).readAsStringSync(),
    ) as Map<String, dynamic>;
    File(p.join(temporary.path, 'decoy.ts'))
        .writeAsStringSync('const PRIVATE: string = 42;');
    final mapper = Directory(p.join(root.path, 'mapper'))..createSync();
    final marker = File(p.join(temporary.path, 'project-code-ran'));
    final script = File(p.join(mapper.path, 'mapper.dart'))
      ..writeAsStringSync(
        'import "dart:io"; void main() { File(${jsonEncode(marker.path)}).writeAsStringSync("executed"); }',
      );
    File(p.join(mapper.path, 'package.json')).writeAsStringSync(
      jsonEncode({
        'name': 'sentinel-mapper',
        'version': '1.0.0',
        'typescript': {
          'contentMapper': {
            'exec': [Platform.resolvedExecutable, script.path],
            'extensions': ['.vue'],
          },
        },
      }),
    );
    File(p.join(root.path, 'tsconfig.json')).writeAsStringSync(
      '{"compilerOptions":{"noLib":true},"files":["main.ts","../decoy.ts"],"contentMappers":[{"package":"./mapper"}]}',
    );
    File(p.join(root.path, 'main.ts'))
        .writeAsStringSync('export const valid = 1;');
    final channel = CompilerChannel(
      CompilerBuild.development(
        directory,
        receipt['sha256'] as String,
        receipt['target'] as String,
      ),
      RuntimeProcesses(null, null),
    );
    final result = await channel.request(
      _exchange,
      {'operation': 'program', 'config': '/project/tsconfig.json'},
      inspectedRoots: [root.path],
      host: host.call,
    );
    expect(result['files'], ['/project/main.ts']);
    expect(result['diagnostics'], isNot(contains(2322)));
    expect(result['refusals'], isNotEmpty);
    expect(result['diagnostics'], contains(18124));
    expect(marker.existsSync(), isFalse);
    expect(host.observations.any((row) => row.native == script.path), isFalse);
    expect(
      host.observations.any((row) => row.native.contains('decoy')),
      isFalse,
    );
  }, skip: build == null ? 'Requires authenticated native build' : false);
}

class _LargeDirectory implements Directory {
  @override
  final String path;
  final void Function() onEntry;
  final int entryCount;
  _LargeDirectory(this.path, this.onEntry, {required this.entryCount});
  @override
  Stream<FileSystemEntity> list({
    bool recursive = false,
    bool followLinks = true,
  }) async* {
    for (var index = 0; index < entryCount; index++) {
      onEntry();
      yield File(
        p.join(path, 'entry${index.toString().padLeft(6, '0')}${'x' * 220}'),
      );
    }
  }

  @override
  Never noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _TransitionLink implements Link {
  final Link original;
  final void Function() onRead;
  _TransitionLink(this.original, this.onRead);
  @override
  String get path => original.path;
  @override
  Uri get uri => original.uri;
  @override
  String targetSync() {
    final target = original.targetSync();
    onRead();
    return target;
  }

  @override
  Never noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

// Move one real failing entry behind the other real entries. Only one entry is
// buffered, so the physical refusal follows the successful child-route reads.
class _LastEntryDirectory implements Directory {
  final Directory actual;
  final String last;
  _LastEntryDirectory(this.actual, this.last);
  @override
  String get path => actual.path;
  @override
  Uri get uri => actual.uri;
  @override
  List<FileSystemEntity> listSync({
    bool recursive = false,
    bool followLinks = true,
  }) => actual.listSync(recursive: recursive, followLinks: followLinks);
  @override
  Stream<FileSystemEntity> list({
    bool recursive = false,
    bool followLinks = true,
  }) async* {
    FileSystemEntity? deferred;
    await for (final entry in actual.list(
      recursive: recursive,
      followLinks: followLinks,
    )) {
      if (p.equals(entry.path, last)) {
        deferred = entry;
      } else {
        yield entry;
      }
    }
    if (deferred != null) yield deferred;
  }

  @override
  Never noSuchMethod(Invocation invocation) => throw UnimplementedError();
}
