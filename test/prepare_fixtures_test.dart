// This preparation suite crosses SDK ABI/I/O, HTTP, checksum, and real Pub/Git
// boundaries; keep their owning APIs and independent test assertions explicit.
// ignore_for_file: number-of-imports, number-of-external-imports
import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../tool/ci/fixture_pins.dart';
import '../tool/ci/prepare_fixtures.dart';
import '../tool/ci/prepare_package_process_pub.dart' hide main;
import 'support/json_values.dart';
import 'support/posix_executable_fixture.dart';

const _gitLockFields = {
  'source': 'git',
  'url': 'https://github.com/dart-lang/core.git',
  'ref': '4d80610a878cdb3f9f10e6a16a2af6631251a3c6',
  'resolved-ref': '4d80610a878cdb3f9f10e6a16a2af6631251a3c6',
  'path': 'pkgs/path',
};

String _lockEntry(Map<String, String> fields) =>
    '    source: ${fields['source']}\n'
    '    description:\n'
    '      url: "${fields['url']}"\n'
    "      ref: '${fields['ref']}'\n"
    '      resolved-ref: ${fields['resolved-ref']}\n'
    '      path: "${fields['path']}"\n';

File _temporaryLock() {
  final root = Directory.systemTemp.createTempSync('git-lock-admission-');
  addTearDown(() => root.deleteSync(recursive: true));
  return File(p.join(root.path, 'pubspec.lock'));
}

void _testGitLockFields() {
  test('Git lock admits exact selected row beside unrelated data', () {
    final lock = _temporaryLock()
      ..writeAsStringSync(
        'packages:\n  unrelated: [valid, YAML]\n'
        '  path:\n${_lockEntry(_gitLockFields)}',
      );
    expect(() => requirePinnedGitLock(lock), returnsNormally);
  });
  for (final field in _gitLockFields.keys) {
    test('Git lock rejects wrong selected $field despite exact decoy', () {
      final changed = {..._gitLockFields, field: 'unexpected'};
      final lock = _temporaryLock()
        ..writeAsStringSync(
          'packages:\n  path:\n${_lockEntry(changed)}'
          '  decoy:\n${_lockEntry(_gitLockFields)}',
        );
      expect(() => requirePinnedGitLock(lock), throwsFormatException);
    });
  }
}

void _testMissingGitLock() {
  test('Git lock failure preserves native missing-file error', () {
    final lock = _temporaryLock();
    expect(
      () => requirePinnedGitLock(lock),
      throwsA(isA<FileSystemException>()),
    );
  });
}

void _testMalformedGitLock() {
  const badInputs = {
    'invalid YAML': 'packages: [',
    'missing root': '',
    'non-map root': '[packages]',
    'missing packages': '{}',
    'non-map packages': 'packages: []',
    'missing selected row': 'packages: {unrelated: {}}',
    'non-map selected row': 'packages: {path: []}',
    'missing description': 'packages: {path: {source: git}}',
    'non-map description': 'packages: {path: {source: git, description: []}}',
  };
  for (final input in badInputs.entries) {
    test('Git lock failure normalizes ${input.key}', () {
      final lock = _temporaryLock()..writeAsStringSync(input.value);
      expect(
        () => requirePinnedGitLock(lock),
        throwsA(
          isA<FormatException>().having(
            (error) => error.runtimeType,
            'normalized error type',
            FormatException,
          ),
        ),
      );
    });
  }
}

void _testGitLockFieldTypes() {
  for (final field in _gitLockFields.keys) {
    test('Git lock failure rejects non-string selected $field', () {
      final fields = {..._gitLockFields, field: true};
      final row = {'source': fields.remove('source'), 'description': fields};
      final lock = _temporaryLock()
        ..writeAsStringSync(
          jsonEncode({
            'packages': {'path': row},
          }),
        );
      expect(() => requirePinnedGitLock(lock), throwsFormatException);
    });
  }
}

// Named callbacks register Flutter metadata, environment, downloads, readiness, Pub,
// manifests, ABI, extraction and Git admission with their existing local fixtures.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index
void main() {
  _testGitLockFields();
  _testMissingGitLock();
  _testMalformedGitLock();
  _testGitLockFieldTypes();
  test(
    'successful Git child cannot admit contradictory selected lock',
    () async {
      final root = Directory.systemTemp.createTempSync('prepare-git-lock-');
      addTearDown(() => root.deleteSync(recursive: true));
      final child = File(p.join(root.path, 'successful-child'));
      await writePosixExecutableFixture(child, r'''#!/bin/sh
cat > pubspec.lock <<'LOCK'
packages:
  path:
    source: git
    description:
      url: https://github.com/dart-lang/core.git
      ref: 4d80610a878cdb3f9f10e6a16a2af6631251a3c6
      resolved-ref: wrong-checkout
      path: pkgs/path
LOCK
printf 'controlled preparation child completed\n'
exit 0
''');
      setPosixMode(child.path, '700');
      final control = Directory(p.join(root.path, 'child-control'))
        ..createSync();
      final result = await Process.run(child.path, [
        '--suppress-analytics',
        'pub',
        'get',
      ], workingDirectory: control.path);
      expect(result.exitCode, 0);
      expect(result.stdout, 'controlled preparation child completed\n');
      final base = Directory(p.join(root.path, 'git-fixture'));
      await expectLater(
        prepareGitFixture(base, child.path, Platform.environment),
        throwsFormatException,
      );
      expect(
        File(p.join(base.path, '.preparation/pub-get.log')).readAsStringSync(),
        'controlled preparation child completed\n',
      );
      expect(
        File(p.join(base.path, 'pubspec.lock')).readAsStringSync(),
        File(p.join(control.path, 'pubspec.lock')).readAsStringSync(),
      );
    },
    skip: Platform.isWindows ? 'POSIX controlled preparation child' : false,
  );
  test(
    'official Flutter metadata requires a unique exact reviewed release',
    () {
      for (final target in fixtureFlutterPins.keys) {
        final pin = fixtureFlutterPins[target]!;
        final record = <String, Object>{
          'version': fixtureFlutterVersion,
          'channel': 'stable',
          'dart_sdk_version': fixtureDartVersion,
          'dart_sdk_arch': target.split('-')[1],
          'archive': pin.archive,
          'sha256': pin.sha256,
        };
        expect(
          flutterRecord({
            'releases': [record],
          }, target),
          record,
        );
        expect(
          () => flutterRecord({
            'releases': [record, record],
          }, target),
          throwsFormatException,
        );
        for (final key in record.keys) {
          expect(
            () => flutterRecord({
              'releases': [
                {...record, key: 'unexpected'},
              ],
            }, target),
            throwsFormatException,
          );
        }
      }
    },
  );
  test(
    'environment creates fresh private home, cache, Git config and hooks',
    () {
      final root = Directory.systemTemp.createTempSync('prepare-env-');
      addTearDown(() => root.deleteSync(recursive: true));
      final dart = p.join(
        root.path,
        'flutter',
        'bin',
        'cache',
        'dart-sdk',
        'bin',
        'dart',
      );
      final env = preparationEnvironment(
        root,
        dart,
        p.join(root.path, 'flutter'),
        git: p.join(root.path, 'git', 'bin', 'git'),
        inherited: {
          'PATH': p.join(root.path, 'unrelated'),
          'HOME': '/personal',
          'PUB_CACHE': '/personal',
          'GIT_CONFIG_COUNT': '99',
          'NODE_OPTIONS': '--require=personal',
          'HTTPS_PROXY': 'http://proxy',
          'SystemRoot': r'C:\Windows',
        },
      );
      expect(env['HOME'], p.join(root.path, 'home'));
      expect(env['PUB_CACHE'], p.join(root.path, 'pub-cache'));
      expect(env['GIT_CONFIG_COUNT'], '1');
      expect(env['GIT_CONFIG_KEY_0'], 'core.hooksPath');
      expect(env, isNot(contains('NODE_OPTIONS')));
      expect(env['HTTPS_PROXY'], 'http://proxy');
      expect(env['PATH']!.split(Platform.isWindows ? ';' : ':'), [
        p.dirname(dart),
        p.join(root.path, 'git', 'bin'),
        if (Platform.isWindows) ...[
          r'C:\Windows\System32',
        ] else ...[
          '/usr/bin',
          '/bin',
        ],
      ]);
      expect(File(env['GIT_CONFIG_GLOBAL']!).readAsStringSync(), '');
      expect(Directory(env['GIT_CONFIG_VALUE_0']!).listSync(), isEmpty);
      expect(
        () => preparationEnvironment(root, dart, '', git: 'git'),
        throwsA(isA<FileSystemException>()),
      );
    },
  );
  test(
    'downloads retry only transient HTTP failures and never bad bytes',
    () async {
      final root = Directory.systemTemp.createTempSync('prepare-download-');
      addTearDown(() => root.deleteSync(recursive: true));
      for (final status in [
        502,
        503,
        504,
        400,
        401,
        403,
        404,
        408,
        429,
        500,
        501,
      ]) {
        var requests = 0;
        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        final subscription = server.listen((request) {
          requests++;
          request.response.statusCode = requests == 1 ? status : 200;
          request.response.write('wrong');
          unawaited(request.response.close());
        });
        final delays = <Duration>[];
        final file = File(p.join(root.path, '$status'));
        final transient = [502, 503, 504].contains(status);
        await expectLater(
          downloadFixture(
            Uri.parse('http://127.0.0.1:${server.port}/archive'),
            file,
            expected: '0' * 64,
            delay: (duration) async {
              expect(file.existsSync(), isFalse);
              delays.add(duration);
            },
          ),
          throwsA(
            transient
                ? isA<FormatException>().having(
                    (error) => error.message,
                    'checksum rejection',
                    contains('checksum mismatch'),
                  )
                : isA<HttpException>().having(
                    (error) => error.message,
                    'HTTP status rejection',
                    'HTTP $status',
                  ),
          ),
        );
        expect(requests, transient ? 2 : 1);
        expect(delays, transient ? [const Duration(seconds: 1)] : isEmpty);
        await server.close(force: true);
        await subscription.cancel();
      }
    },
  );
  test(
    'readiness binds real specs, locks and pinned generator configs',
    () async {
      final root = Directory.systemTemp.createTempSync('prepare-ready-');
      addTearDown(() => root.deleteSync(recursive: true));
      await expectLater(
        fixtureReadiness(root),
        throwsA(isA<FileSystemException>()),
      );
      for (final name in [
        'pub/hosted',
        'pub/path',
        'pub/workspace',
        'git-fixture',
        'flutter-fixture',
      ]) {
        for (final file in [
          'pubspec.yaml',
          'pubspec.lock',
          '.dart_tool/package_config.json',
        ]) {
          final output = File(p.join(root.path, name, file));
          output.parent.createSync(recursive: true);
          output.writeAsStringSync(
            file.endsWith('.json')
                ? jsonEncode({
                    'configVersion': 2,
                    'generatorVersion': fixtureDartVersion,
                  })
                : 'prepared',
          );
        }
      }
      final evidence = await fixtureReadiness(root);
      const preparedSha =
          'b0f4b2e7996a5f4f315bdbc6233973376144870ecd6524e417c05c36dde88745';
      expect(evidence, {
        for (final name in [
          'pub/hosted',
          'pub/path',
          'pub/workspace',
          'git-fixture',
          'flutter-fixture',
        ])
          name: {
            'pubspec.yaml': preparedSha,
            'pubspec.lock': preparedSha,
            '.dart_tool/package_config.json': sha256
                .convert(
                  File(
                    p.join(root.path, name, '.dart_tool/package_config.json'),
                  ).readAsBytesSync(),
                )
                .toString(),
          },
      });
      final config = File(
        p.join(root.path, 'flutter-fixture/.dart_tool/package_config.json'),
      );
      config.writeAsStringSync(
        '{"configVersion":2,"generatorVersion":"wrong"}',
      );
      await expectLater(fixtureReadiness(root), throwsFormatException);
      config.deleteSync();
      await expectLater(
        fixtureReadiness(root),
        throwsA(isA<FileSystemException>()),
      );
    },
  );
  test('prepares genuine offline hosted, path and workspace projects', () async {
    final cache = Platform.environment['PUB_CACHE'];
    if (cache == null || cache.isEmpty) {
      fail(
        'Preparation prerequisite: PUB_CACHE must identify a prepared cache.',
      );
    }
    final collection = Directory(
      p.join(
        cache,
        'hosted',
        'pub.dev',
        'collection-$fixtureCollectionVersion',
      ),
    );
    if (!collection.existsSync()) {
      fail(
        'Preparation prerequisite: collection $fixtureCollectionVersion is missing from PUB_CACHE.',
      );
    }
    final sourceHash = File(
      p.join(
        cache,
        'hosted-hashes',
        'pub.dev',
        'collection-$fixtureCollectionVersion.sha256',
      ),
    );
    if (!sourceHash.existsSync()) {
      fail(
        'Preparation prerequisite: collection $fixtureCollectionVersion cache checksum is missing.',
      );
    }
    final root = Directory.systemTemp.createTempSync('prepare-real-pub-');
    addTearDown(() => root.deleteSync(recursive: true));
    final env = preparationEnvironment(
      root,
      Platform.resolvedExecutable,
      '',
      git: preparationGit(),
    );
    for (final entity in collection.listSync(recursive: true)) {
      final destination = p.join(
        env['PUB_CACHE']!,
        'hosted',
        'pub.dev',
        'collection-$fixtureCollectionVersion',
        p.relative(entity.path, from: collection.path),
      );
      if (entity is Directory) {
        Directory(destination).createSync(recursive: true);
      }
      if (entity is File) {
        File(destination).parent.createSync(recursive: true);
        entity.copySync(destination);
      }
    }
    final hashes = File(
      p.join(
        env['PUB_CACHE']!,
        'hosted-hashes',
        'pub.dev',
        'collection-$fixtureCollectionVersion.sha256',
      ),
    );
    hashes.parent.createSync(recursive: true);
    sourceHash.copySync(hashes.path);
    final base = Directory(p.join(root.path, 'pub'));
    await preparePubFixtures(base, Platform.resolvedExecutable, env);
    for (final name in ['hosted', 'path', 'workspace']) {
      final path = p.join(base.path, name);
      expect(File(p.join(path, 'pubspec.lock')).existsSync(), isTrue);
      final config = jsonObject(
        jsonDecode(
          File(p.join(path, '.dart_tool/package_config.json'))
              .readAsStringSync(),
        ),
      );
      expect(config['generatorVersion'], Platform.version.split(' ').first);
      final names = jsonObjects(config['packages']).map((e) => e['name']);
      expect(
        names,
        containsAll(switch (name) {
          'hosted' => ['fixture', 'collection'],
          'path' => ['fixture', 'outside_pkg'],
          _ => ['workspace_root', 'app', 'core'],
        }),
      );
    }
  });
  test(
    'manifest preserves pinned provenance, readiness and excludes proxies',
    () async {
      final root = Directory.systemTemp.createTempSync('prepare-manifest-');
      addTearDown(() => root.deleteSync(recursive: true));
      final source = {'commit': 'a' * 40, 'tree': 'b' * 40};
      final manifest = fixtureManifest(
        root: root,
        target: 'linux-x64',
        source: source,
        environment: {
          'HOME': root.path,
          'HTTPS_PROXY': 'secret',
          'http_proxy': 'secret',
          'no_proxy': 'secret',
        },
        flutter: {'archive': fixtureFlutterPins['linux-x64']!.archive},
        gitPubspecSha: 'c' * 64,
        readiness: {
          'fixture': {'pubspec.lock': 'd' * 64},
        },
      );
      expect(manifest['source'], source);
      expect(manifest['schema_version'], 1);
      expect(manifest['environment'], {'HOME': root.path});
      final pins = manifest['pins'] as Map<String, Object?>;
      expect((pins['git'] as Map<String, Object?>)['ref'], fixtureGitRef);
      expect(
        (pins['git'] as Map<String, Object?>)['package_pubspec_sha256'],
        'c' * 64,
      );
      expect(manifest['readiness'], {
        'fixture': {'pubspec.lock': 'd' * 64},
      });
      expect(
        manifest['dart_sdk'],
        p.join(root.path, 'flutter', 'bin', 'cache', 'dart-sdk'),
      );
    },
  );

  test(
    'manifest uses native Windows components for every serialized fixture path',
    () {
      final windows = p.Context(style: p.Style.windows);
      final manifest = fixtureManifest(
        root: Directory(windows.join(r'C:\fixture root', 'prepared')),
        target: 'windows-x64',
        source: {},
        environment: {},
        flutter: {},
        gitPubspecSha: 'a' * 64,
        readiness: {},
        paths: windows,
      );
      expect(
        {
          for (final key in [
            'dart_sdk',
            'pub_fixture',
            'git_fixture',
            'flutter_sdk',
            'flutter_fixture',
          ])
            key: manifest[key],
        },
        {
          'dart_sdk': r'C:\fixture root\prepared\flutter\bin\cache\dart-sdk',
          'pub_fixture': r'C:\fixture root\prepared\pub',
          'git_fixture': r'C:\fixture root\prepared\git-fixture',
          'flutter_sdk': r'C:\fixture root\prepared\flutter',
          'flutter_fixture': r'C:\fixture root\prepared\flutter-fixture',
        },
      );
    },
  );
  test(
    'preparation admits only exact reviewed ABIs before source or output work',
    () async {
      final root = Directory.systemTemp.createTempSync('prepare-abi-');
      addTearDown(() => root.deleteSync(recursive: true));
      final git = preparationGit();
      final repository = Directory(p.join(root.path, 'missing-repository'));
      const expected = {
        'linux-x64': Abi.linuxX64,
        'macos-arm64': Abi.macosArm64,
        'windows-x64': Abi.windowsX64,
      };
      for (final target in [...expected.keys, 'unsupported']) {
        for (final executionAbi in Abi.values) {
          final parent = Directory(p.join(root.path, '$target-$executionAbi'));
          final output = Directory(p.join(parent.path, 'output'));
          final sourceFailure = isA<ProcessException>()
              .having((error) => error.executable, 'executable', git)
              .having((error) => error.arguments, 'arguments', [
                '-C',
                repository.path,
                'status',
                '--porcelain',
                '--untracked-files=no',
              ])
              .having((error) => error.errorCode, 'exit status', isNot(0));
          await expectLater(
            prepareFixtures(
              target: target,
              executionAbi: executionAbi,
              output: output,
              repository: repository,
              flutterArchive: File(p.join(root.path, 'missing-archive')),
            ),
            throwsA(
              expected[target] == executionAbi
                  ? sourceFailure
                  : isA<ArgumentError>().having(
                      (error) => error.message,
                      'admission failure',
                      contains('execution ABI'),
                    ),
            ),
            reason: '$target with $executionAbi',
          );
          expect(parent.existsSync(), isFalse, reason: '$target/$executionAbi');
        }
      }
    },
  );
  test('archive extraction chooses only native tools for reviewed formats', () {
    expect(
      officialExtractionCommand(
        '/tmp/flutter.zip',
        '/tmp/root',
        'macos-arm64',
        {},
      ),
      ['/usr/bin/unzip', '-q', '/tmp/flutter.zip', '-d', '/tmp/root'],
    );
    expect(
      officialExtractionCommand(
        '/tmp/flutter.tar.xz',
        '/tmp/root',
        'linux-x64',
        {},
      ),
      ['/usr/bin/tar', '-xf', '/tmp/flutter.tar.xz', '-C', '/tmp/root'],
    );
    expect(
      officialExtractionCommand('flutter.zip', 'root', 'windows-x64', {
        'SystemRoot': r'C:\Windows',
      }).first,
      r'C:\Windows\System32\tar.exe',
    );
    expect(
      () => officialExtractionCommand('unknown.rar', 'root', 'linux-x64', {}),
      throwsArgumentError,
    );
  });
  test(
    'Git discovery skips a nonexecutable earlier PATH entry',
    () async {
      final root = Directory.systemTemp.createTempSync('prepare-git-path-');
      addTearDown(() => root.deleteSync(recursive: true));
      final blocked = File(p.join(root.path, 'blocked', 'git'));
      final executable = File(p.join(root.path, 'executable', 'git'));
      for (final file in [blocked, executable]) {
        file.parent.createSync();
        await writePosixExecutableFixture(
          file,
          '#!/bin/sh\nprintf "selected-fixture\\n"\n',
        );
      }
      setPosixMode(blocked.path, '0600'); // 0600: readable, not executable.
      setPosixMode(executable.path, '0700'); // 0700: owner executable.
      await expectLater(
        Process.run(blocked.path, []),
        throwsA(isA<ProcessException>()),
      );
      expect(
        (await Process.run(executable.path, [])).stdout,
        'selected-fixture\n',
      );
      final child = await Process.run(
        Platform.resolvedExecutable,
        [
          '--packages=${p.absolute('.dart_tool/package_config.json')}',
          p.absolute('test/support/preparation_git_child.dart'),
        ],
        environment: {
          ...Platform.environment,
          'PATH': [blocked.parent.path, executable.parent.path].join(':'),
        },
        includeParentEnvironment: false,
      );
      expect(child.exitCode, 0, reason: '${child.stderr}');
      expect(
        (child.stdout as String).trim(),
        executable.resolveSymbolicLinksSync(),
      );
    },
    skip: Platform.isWindows ? 'POSIX executable permission regression' : false,
  );
}
