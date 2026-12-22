import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:archway/src/io/physical_paths.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import 'support/json_values.dart';
import 'support/physical_check.dart';

Future<Directory> physicalFixture(
  String scope,
  String exclude, {
  Directory? base,
}) async {
  final temporary = await (base ?? Directory.systemTemp).createTemp(
    'archway-physical-',
  );
  final root = Directory(await temporary.resolveSymbolicLinks());
  addTearDown(() => root.delete(recursive: true));
  await File('${root.path}/architecture.yaml').writeAsString('''version: 4
subsystems: []
projects: [{id: app, adapter: dart, package_roots: [./]}]
scope: $scope
exclude: $exclude
nodes: []
''');
  return root;
}

// Native route and kind witnesses distinguish accepted root aliases from
// refused corpus aliases and changed input routes. Exact exclusion, spelling
// and inventory controls retain genuine platform access checks and skips.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index
void main() {
  test(
    'literal plus prefixes retain spelling but follow each new link',
    () async {
      final root = await physicalFixture('[]', '[]');
      final link = Link('${root.path}/dep+1');
      final path = '${link.path}/leaf';
      final prefixes = PhysicalPathPrefixes();
      expect(prefixes.forPath('/dep+1/lib')?.prefixes, [
        '/dep+1',
        '/dep+1/lib',
      ]);
      expect(prefixes.forPath('/dep+1/../lib'), isNull);
      for (final name in ['first', 'second']) {
        final target = Directory('${root.path}/$name')..createSync();
        final file = File('${target.path}/leaf')..createSync();
        link.createSync(name);
        final trace = PhysicalPaths.trace(
          path,
          prefixes: prefixes,
          forFileRead: true,
        );
        expect(trace.path, file.path);
        expect((trace as PhysicalFileTrace).readPath, file.path);
        expect(trace.hops.single['target'], name);
        link.deleteSync();
      }
    },
    skip: Platform.isWindows ? 'POSIX paths only' : false,
  );

  test('lexical prefixes fall back beyond classification limits', () {
    final prefixes = PhysicalPathPrefixes();
    expect(prefixes.forPath('/a/../b'), isNull);
    expect(prefixes.forPath('/a//b'), isNull);
    if (Platform.isWindows) {
      expect(prefixes.forPath('/a'), isNull);
      return;
    }
    expect(prefixes.forPath('/'.padRight(1024, 'a')), isNull);
    expect(prefixes.forPath('/a' * 33), isNull);
    expect(prefixes.forPath('/'.padRight(1023, 'a')), isNotNull);
    expect(prefixes.forPath('/a' * 32), isNotNull);
    for (var i = 2; i < 128; i++) {
      expect(prefixes.forPath('/p$i'), isNotNull);
    }
    expect(prefixes.forPath('/extra'), isNull);
    expect(prefixes.forPath('/p2'), isNotNull);
    prefixes.clear();
    expect(prefixes.forPath('/extra'), isNotNull);
  });

  test('native trace follows platform dot ordering and rejects surviving invalid prefixes', () async {
    final root = await physicalFixture('[]', '[]');
    await File('${root.path}/ordinary').writeAsString('file');
    await File('${root.path}/exists').writeAsString('exists');
    await Link('${root.path}/file-alias').create('ordinary');
    await Link('${root.path}/nested').create('file-alias');
    await Link('${root.path}/missing-alias').create('missing');
    for (final (suffix, prefix) in [
      ('missing/../missing', 'missing'),
      ('ordinary/../exists', 'ordinary'),
      ('ordinary/.', 'ordinary'),
      ('ordinary/child', 'ordinary'),
      ('nested/../exists', 'ordinary'),
      ('nested/.', 'ordinary'),
      ('missing-alias/../missing', 'missing'),
      ('missing-alias/child', 'missing'),
    ]) {
      final native = '${root.path}/$suffix';
      // Windows removes dot components before opening links or prefixes.
      // Child continuations below remain genuine invalid native walks.
      if (Platform.isWindows && !suffix.endsWith('/child')) {
        final absent = suffix.endsWith('/missing');
        expect(
          FileSystemEntity.typeSync(native),
          absent ? FileSystemEntityType.notFound : FileSystemEntityType.file,
        );
        final trace = PhysicalPaths.trace(native);
        expect(
          trace.type,
          absent ? FileSystemEntityType.notFound : FileSystemEntityType.file,
        );
        expect(
          trace.path,
          p.join(
            root.path,
            absent
                ? 'missing'
                : suffix.endsWith('/exists')
                ? 'exists'
                : 'ordinary',
          ),
        );
        if (absent) {
          expect(trace, isA<TerminalAbsent>());
        } else {
          expect(
            File(native).readAsStringSync(),
            suffix.endsWith('/exists') ? 'exists' : 'file',
          );
        }
        expect(
          trace.hops,
          suffix == 'nested/.'
              ? [
                  {
                    'observed_uri': File('${root.path}/nested').uri.toString(),
                    'target': 'file-alias',
                  },
                  {
                    'observed_uri': File('${root.path}/file-alias').uri
                        .toString(),
                    'target': 'ordinary',
                  },
                ]
              : isEmpty,
        );
        continue;
      }
      expect(FileSystemEntity.typeSync(native), FileSystemEntityType.notFound);
      expect(
        () => File(native).readAsBytesSync(),
        throwsA(isA<FileSystemException>()),
      );
      expect(
        () => PhysicalPaths.trace(native),
        throwsA(
          isA<InvalidIntermediate>()
              .having(
                (error) => error.path,
                'first invalid prefix',
                p.join(root.path, prefix),
              )
              .having(
                (error) => error.kind,
                'first prefix kind',
                prefix == 'missing'
                    ? FileSystemEntityType.notFound
                    : FileSystemEntityType.file,
              )
              .having((error) => error.hops, 'completed hops', [
                if (suffix.startsWith('nested/')) ...[
                  {
                    'observed_uri': File('${root.path}/nested').uri.toString(),
                    'target': 'file-alias',
                  },
                  {
                    'observed_uri': File('${root.path}/file-alias').uri
                        .toString(),
                    'target': 'ordinary',
                  },
                ],
                if (suffix.startsWith('missing-alias/'))
                  {
                    'observed_uri': File('${root.path}/missing-alias').uri
                        .toString(),
                    'target': 'missing',
                  },
              ])
              .having(
                (error) => error.parentInventory?.path,
                'confirmed missing parent',
                prefix == 'missing' ? root.path : null,
              ),
        ),
        reason: suffix,
      );
    }
  });

  test(
    'root canonicalization follows a relative Unicode link target',
    () async {
      final runnerTemp = Platform.environment['RUNNER_TEMP'];
      final temporary = await physicalFixture(
        '[]',
        '[]',
        base: Platform.isWindows && runnerTemp != null
            ? Directory(runnerTemp)
            : null,
      );
      final base = Directory(await temporary.resolveSymbolicLinks());
      print('UNICODE_ALIAS_TEST_ROOT=${base.path}');
      final selected = await Directory('${base.path}/выбранный').create();
      await File('${base.path}/architecture.yaml')
          .copy('${selected.path}/architecture.yaml');
      final alias = Link('${base.path}/selected-link');
      // A permission/capability failure here is not a product semantic red.
      await alias.create('выбранный');
      expect(
        await FileSystemEntity.type(alias.path, followLinks: false),
        FileSystemEntityType.link,
      );
      final expectedRoot = await selected.resolveSymbolicLinks();
      expect(await Directory(alias.path).resolveSymbolicLinks(), expectedRoot);
      print('UNICODE_ALIAS_FIXTURE_READY relative_target=Unicode');
      final report = await checkPhysical(
        Directory(alias.path),
        0,
        bindings: inertDartBindings,
      );
      expect(report['resolved_root'], expectedRoot);
    },
  );

  test(
    'Windows root canonicalization follows an absolute directory symbolic link',
    () async {
      final runnerTemp = Platform.environment['RUNNER_TEMP'];
      final temporary = await physicalFixture(
        '[]',
        '[]',
        base: runnerTemp == null ? null : Directory(runnerTemp),
      );
      final base = Directory(await temporary.resolveSymbolicLinks());
      print('ABSOLUTE_ALIAS_TEST_ROOT=${base.path}');
      final selected = await Directory('${base.path}/selected').create();
      await File('${base.path}/architecture.yaml')
          .copy('${selected.path}/architecture.yaml');
      final expectedRoot = await selected.resolveSymbolicLinks();
      final alias = Link('${base.path}/selected-link');
      // Pinned Dart calls CreateSymbolicLinkW, not junction creation. Verify
      // the actual OS tag independently before attributing failure to the CLI.
      await alias.create(expectedRoot);
      final systemRoot = Platform.environment['SystemRoot'];
      expect(
        systemRoot,
        isNotNull,
        reason: 'System tool location is required.',
      );
      final reparse = await Process.run('$systemRoot/System32/fsutil.exe', [
        'reparsepoint',
        'query',
        alias.path,
      ]);
      expect(
        reparse.exitCode,
        0,
        reason: '${reparse.stdout} ${reparse.stderr}',
      );
      print('ABSOLUTE_ALIAS_REPARSE_DATA=${reparse.stdout}');
      expect(
        reparse.stdout.toString(),
        matches(RegExp(r'0xa000000c\b', caseSensitive: false)),
        reason: 'Require IO_REPARSE_TAG_SYMLINK, not a junction.',
      );
      expect(await Directory(alias.path).resolveSymbolicLinks(), expectedRoot);
      print('ABSOLUTE_ALIAS_FIXTURE_READY tag=0xa000000c');
      final report = await checkPhysical(
        Directory(alias.path),
        0,
        bindings: inertDartBindings,
      );
      expect(report['resolved_root'], expectedRoot);
    },
    skip: !Platform.isWindows
        ? 'Requires Windows symbolic-link evidence.'
        : false,
  );

  test(
    'Windows root canonicalization follows a local directory junction',
    () async {
      final runnerTemp = Platform.environment['RUNNER_TEMP'];
      final temporary = await physicalFixture(
        '[]',
        '[]',
        base: runnerTemp == null ? null : Directory(runnerTemp),
      );
      final base = Directory(await temporary.resolveSymbolicLinks());
      print('JUNCTION_TEST_ROOT=${base.path}');
      final selected = await Directory('${base.path}/selected target').create();
      await File('${base.path}/architecture.yaml')
          .copy('${selected.path}/architecture.yaml');
      final expectedRoot = await selected.resolveSymbolicLinks();
      // Keep native separators and spaces in the real junction fixture.
      final alias = Link(
        '${base.path}${Platform.pathSeparator}selected junction',
      );
      final systemRoot = Platform.environment['SystemRoot'];
      expect(
        systemRoot,
        isNotNull,
        reason: 'System tool location is required.',
      );
      // Retain the controlled local-path guard for fixture creation.
      for (final path in [alias.path, expectedRoot]) {
        expect(RegExp(r'[&|<>^%!"\r\n]').hasMatch(path), false);
        expect(RegExp(r'^[A-Za-z]:\\').hasMatch(path), true);
      }
      // Use the documented Junction provider operation. EncodedCommand avoids
      // cmd/CRT quoting layers and carries Unicode as UTF-16LE. Single-quoted
      // PowerShell literals escape apostrophes by doubling them.
      final linkLiteral = alias.path.replaceAll("'", "''");
      final targetLiteral = expectedRoot.replaceAll("'", "''");
      final script =
          '''
\$ErrorActionPreference = 'Stop'
try {
  New-Item -ItemType Junction -Path '$linkLiteral' -Target '$targetLiteral' -ErrorAction Stop | Out-Null
  exit 0
} catch {
  [Console]::Error.WriteLine(\$_.Exception.Message)
  exit 1
}
''';
      final encoded = base64Encode([
        for (final unit in script.codeUnits) ...[unit & 0xff, unit >> 8],
      ]);
      print('JUNCTION_CREATE_PATHS=${jsonEncode([alias.path, expectedRoot])}');
      final created = await Process.run(
        '$systemRoot/System32/WindowsPowerShell/v1.0/powershell.exe',
        ['-NoProfile', '-NonInteractive', '-EncodedCommand', encoded],
      );
      expect(
        created.exitCode,
        0,
        reason: '${created.stdout} ${created.stderr}',
      );
      final reparse = await Process.run('$systemRoot/System32/fsutil.exe', [
        'reparsepoint',
        'query',
        alias.path,
      ]);
      expect(
        reparse.exitCode,
        0,
        reason: '${reparse.stdout} ${reparse.stderr}',
      );
      print('JUNCTION_REPARSE_DATA=${reparse.stdout}');
      expect(
        reparse.stdout.toString(),
        matches(RegExp(r'0xa0000003\b', caseSensitive: false)),
        reason: 'Require IO_REPARSE_TAG_MOUNT_POINT for this local junction.',
      );
      expect(await Directory(alias.path).resolveSymbolicLinks(), expectedRoot);
      print('JUNCTION_FIXTURE_READY tag=0xa0000003');
      final report = await checkPhysical(
        Directory(alias.path),
        0,
        bindings: inertDartBindings,
      );
      expect(report['resolved_root'], expectedRoot);
    },
    skip: !Platform.isWindows ? 'Requires Windows junction evidence.' : false,
  );

  for (final ancestor in [false, true]) {
    test(
      'a persistent ${ancestor ? "ancestor" : "file"} link inserted after raw tracing is rejected',
      () async {
        final temporary = await physicalFixture('[src/]', '[]');
        // Match the canonical root used by observation, including macOS /var.
        final root = Directory(await temporary.resolveSymbolicLinks());
        final directory = await Directory('${root.path}/src').create();
        final source = await File('${directory.path}/victim.dart')
            .writeAsString('class Fixture {}');
        var replaced = false;
        final report = await runZoned(
          () => checkPhysical(root, 2, bindings: inertDartBindings),
          zoneValues: {
            #archwayBeforeObservationCanonical: (String path) {
              if (replaced || File(path).uri != source.uri) {
                return;
              }
              replaced = true;
              final original = ancestor ? directory.path : source.path;
              final moved = '${root.path}/moved';
              if (ancestor) {
                directory.renameSync(moved);
              } else {
                source.renameSync(moved);
              }
              Link(original).createSync(moved);
            },
          },
        );
        expect(replaced, isTrue);
        expect(
          jsonObject(report['payload']).toString(),
          contains('Physical route changed during canonicalization'),
        );
        expect(jsonObject(report['payload'])['analysis_complete'], isFalse);
        expect(
          jsonObjects(jsonObject(report['payload'])['unknowns'])
              .map((d) => d['code']),
          contains('CORPUS_ENUMERATION_FAILED'),
        );
      },
    );
  }

  test(
    'case-insensitive source lookup does not relax exact scope spelling',
    () async {
      final root = await physicalFixture('[case.dart]', '[]');
      await File('${root.path}/Case.dart').writeAsString('class Fixture {}');
      if (!await File('${root.path}/case.dart').exists()) {
        markTestSkipped('Requires a case-insensitive filesystem.');
        return;
      }
      final report = await checkPhysical(root, 2, bindings: inertDartBindings);
      expect(jsonObject(report['payload'])['analysis_complete'], isFalse);
      expect(
        jsonObjects(jsonObject(report['payload'])['unknowns'])
            .map((d) => d['code']),
        contains('PHYSICAL_PATH_AMBIGUOUS'),
      );
    },
  );

  test('a listed file replaced by an empty directory cannot certify an empty corpus', () async {
    final root = await physicalFixture('[./]', '[]');
    final source = File('${root.path}/victim.dart');
    await source.writeAsString('class Fixture {}');
    var replaced = false;
    final report = await runZoned(
      () => checkPhysical(root, 2, bindings: inertDartBindings),
      zoneValues: {
        #archwayBeforeInventoryEntryStat: (String path) {
          if (!replaced && File(path).uri == source.uri) {
            replaced = true;
            source.deleteSync();
            Directory(path).createSync();
          }
        },
      },
    );
    expect(report['status'], 'incomplete');
    expect(jsonObject(report['payload'])['analysis_complete'], false);
    expect(
      jsonObjects(jsonObject(report['payload'])['unknowns'])
          .map((d) => d['code']),
      contains('CORPUS_ENUMERATION_FAILED'),
    );
  });

  test(
    'a directory entry disappearing before stat is an enumeration gap',
    () async {
      final root = await physicalFixture('[./]', '[]');
      final source = File('${root.path}/gone.dart');
      await source.writeAsString('class Fixture {}');
      final report = await runZoned(
        () => checkPhysical(root, 2, bindings: inertDartBindings),
        zoneValues: {
          #archwayBeforeInventoryEntryStat: (String path) {
            if (File(path).uri == source.uri && source.existsSync()) {
              source.deleteSync();
            }
          },
        },
      );
      expect(
        jsonObjects(jsonObject(report['payload'])['unknowns'])
            .map((d) => d['code']),
        contains('CORPUS_ENUMERATION_FAILED'),
      );
    },
  );

  test('a stable policy alias retains its physical input identity', () async {
    final root = await physicalFixture('[]', '[]');
    await File('${root.path}/architecture.yaml')
        .rename('${root.path}/policy.actual.yaml');
    await Link('${root.path}/architecture.yaml').create('policy.actual.yaml');
    final report = await checkPhysical(root, 0, bindings: inertDartBindings);
    expect(
      jsonObject(jsonObject(report['payload'])['input_identity'])['aliases'],
      contains(
        equals({
          'observed_file_uri': File('${root.path}/architecture.yaml').uri
              .toString(),
          'canonical_file_uri': File('${root.path}/policy.actual.yaml').uri
              .toString(),
        }),
      ),
    );
  });

  test(
    'an exact NFC scope cannot hide a differently normalized physical entry',
    () async {
      final root = await physicalFixture('[é.dart]', '[]');
      await File('${root.path}/e\u0301.dart').writeAsString('class Fixture {}');
      final report = await checkPhysical(root, 2, bindings: inertDartBindings);
      expect(report['status'], 'incomplete');
      expect(
        jsonObjects(jsonObject(report['payload'])['unknowns']).single['code'],
        'PHYSICAL_PATH_AMBIGUOUS',
      );
    },
    skip: !Platform.isLinux,
  );

  test(
    'included file and directory links never certify an empty corpus',
    () async {
      for (final scope in [
        '[link.dart]',
        '[linked/]',
        '[linked/nested.dart]',
      ]) {
        final root = await physicalFixture(scope, '[]');
        await Link('${root.path}/link.dart').create('absent.dart');
        await Link('${root.path}/linked').create('absent-directory');
        final report = await checkPhysical(
          root,
          2,
          bindings: inertDartBindings,
        );
        expect(report['status'], 'incomplete');
        expect(
          jsonObject(jsonObject(report['payload'])['observed'])['files'],
          0,
        );
        expect(
          jsonObjects(jsonObject(report['payload'])['unknowns']).single['code'],
          'SOURCE_SYMLINK',
        );
      }
      for (final (scope, exclude, path, directory) in [
        ('[lib/main.dart]', '[lib/main.dart/]', 'lib/main.dart', false),
        ('[./]', '[lib]', 'lib', true),
      ]) {
        final root = await physicalFixture(scope, exclude);
        final outside = await physicalFixture('[]', '[]');
        final target = File('${outside.path}/main.dart');
        await target.writeAsString('class Outside {}');
        if (!directory) await Directory('${root.path}/lib').create();
        await Link('${root.path}/$path')
            .create(directory ? outside.path : target.path);
        final report = await checkPhysical(
          root,
          2,
          bindings: inertDartBindings,
        );
        expect(report['status'], 'incomplete');
        final payload = jsonObject(report['payload']);
        expect(payload['analysis_complete'], false);
        expect(payload['observed'], {
          'files': 0,
          'analyzed_files': 0,
          'edges': 0,
        });
        final unknown = jsonObjects(payload['unknowns']).single;
        expect(unknown['code'], 'SOURCE_SYMLINK');
        expect(unknown['path'], path);
      }
    },
  );

  test(
    'FIFO corpus admission respects exact exclusion before rejecting its kind',
    () async {
      for (final (scope, exclude, selected) in [
        ('[lib/]', '[lib/pipe.dart]', false),
        ('[lib/pipe.dart]', '[lib/pipe.dart]', false),
        ('[lib/]', '[]', true),
        ('[lib/pipe.dart]', '[]', true),
      ]) {
        final root = await physicalFixture(scope, exclude);
        await Directory('${root.path}/lib').create();
        final pipe = '${root.path}/lib/pipe.dart';
        final created = await Process.run('mkfifo', [pipe]);
        expect(created.exitCode, 0, reason: '${created.stderr}');
        expect(
          await FileSystemEntity.type(pipe, followLinks: false),
          FileSystemEntityType.pipe,
        );
        final report = await checkPhysical(
          root,
          selected ? 2 : 0,
          bindings: inertDartBindings,
        ).timeout(const Duration(seconds: 5));
        expect(report['status'], selected ? 'incomplete' : 'ok');
        final payload = jsonObject(report['payload']);
        expect(payload['analysis_complete'], !selected);
        expect(payload['observed'], {
          'files': 0,
          'analyzed_files': 0,
          'edges': 0,
        });
        expect(
          jsonObjects(payload['unknowns']).map((d) => d['code']),
          selected ? ['CORPUS_ENUMERATION_FAILED'] : <String>[],
        );
        if (selected) {
          expect(
            jsonObjects(payload['unknowns']).single['path'],
            'lib/pipe.dart',
          );
        }
      }
    },
    skip: Platform.isWindows
        ? 'Requires POSIX mkfifo filesystem evidence.'
        : false,
  );

  test(
    'an excluded cyclic alias under a selected directory stays untraversed',
    () async {
      final root = await physicalFixture('[./]', '[ignored/]');
      await Link('${root.path}/ignored').create('ignored');
      final report = await checkPhysical(root, 0, bindings: inertDartBindings);
      expect(jsonObject(report['payload'])['unknowns'], isEmpty);
      expect(
        jsonObject(jsonObject(report['payload'])['input_identity'])['aliases'],
        isEmpty,
      );
    },
  );

  test('unrepresentable and non-NFC entries are incomplete without a global failure', () async {
    for (final name in [
      'bad*.dart',
      'bad[1].dart',
      'CON.dart',
      'bad .dart.',
      'e\u0301.dart',
    ]) {
      final root = await physicalFixture('[./]', '[]');
      await File('${root.path}/$name').writeAsString('');
      final report = await checkPhysical(root, 2, bindings: inertDartBindings);
      expect(report['status'], 'incomplete', reason: name);
      expect(jsonObject(report['payload'])['unknowns'], isNotEmpty);
    }
  }, skip: Platform.isWindows);

  test('a literal POSIX backslash filename cannot become a clean absent portable path', () async {
    final root = await physicalFixture('[./]', '[]');
    await File('${root.path}/bad\\name.dart').writeAsString('class Fixture {}');
    final report = await checkPhysical(root, 2, bindings: inertDartBindings);
    expect(report['status'], 'incomplete');
    expect(jsonObject(report['payload'])['analysis_complete'], false);
    expect(jsonObject(report['payload'])['unknowns'], isNotEmpty);
    expect(
      jsonObjects(jsonObject(report['payload'])['unknowns'])[0]['path'],
      isNull,
    );
    expect(
      jsonObjects(jsonObject(report['payload'])['unknowns'])[0]['message'],
      contains('bad\\name.dart'),
    );
  }, skip: Platform.isWindows);

  test('an explicitly excluded scope alias is skipped without resolving its target', () async {
    final root = await physicalFixture('[ignored/]', '[ignored/]');
    await Link('${root.path}/ignored').create('missing');
    final report = await checkPhysical(root, 0, bindings: inertDartBindings);
    expect(report['status'], 'ok');
    expect(jsonObject(report['payload'])['analysis_complete'], true);
    expect(jsonObject(report['payload'])['observed'], {
      'files': 0,
      'analyzed_files': 0,
      'edges': 0,
    });
    expect(jsonObject(report['payload'])['unknowns'], isEmpty);
    expect(
      jsonObject(jsonObject(report['payload'])['input_identity'])['aliases'],
      isEmpty,
    );
  });
}
