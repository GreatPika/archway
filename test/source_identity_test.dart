import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../tool/ci/source_identity.dart';
import 'support/posix_executable_fixture.dart';

// Named source-identity cases keep distinct repository, deadline and environment oracles while sharing only real Git fixture preparation.
// ignore: source-lines-of-code, halstead-volume, maintainability-index
void main() {
  test('source identity requires a clean tracked commit', () async {
    final base = _identityDirectory();
    final repo = Directory(p.join(base.path, 'repository'))..createSync();
    await _commitRepository(repo, 'locked\n', 'fixture');
    final identity = await sourceIdentity(repo);
    expect(identity, {
      'commit': await _git(repo, ['rev-parse', 'HEAD']),
      'tree': await _git(repo, ['rev-parse', 'HEAD^{tree}']),
      'lockfile_sha256': {
        'pubspec.lock':
            '3a52732e0c98263090a2cd2509e7d2244d7194bd65f78b29e6ef6448e8143666',
      },
    });
    // A real second repository can otherwise supply plausible, wrong identity.
    final other = Directory(p.join(base.path, 'other repository'))
      ..createSync();
    await _commitRepository(other, 'other lock\n', 'other identity');
    expect(await sourceIdentity(other), isNot(identity));
    final redirected = {
      ...Platform.environment,
      'GIT_DIR': p.join(other.path, '.git'),
      'GIT_WORK_TREE': other.path,
      'GIT_INDEX_FILE': p.join(other.path, '.git', 'index'),
    };
    expect(await sourceIdentity(repo, environment: redirected), identity);
    final child = File('test/support/installation_identity_child.dart')
        .absolute;
    final result = await Process.run(
      Platform.resolvedExecutable,
      [child.path, repo.path],
      environment: redirected,
      includeParentEnvironment: false,
    );
    expect(result.exitCode, 0, reason: '${result.stderr}');
    expect(jsonDecode(result.stdout as String), identity);
    File(p.join(repo.path, 'untracked'))
        .writeAsStringSync('ignored by identity');
    expect(await sourceIdentity(repo), identity);
    File(p.join(repo.path, 'pubspec.lock')).writeAsStringSync('changed\n');
    await expectLater(sourceIdentity(repo), throwsStateError);
    await _git(repo, ['add', 'pubspec.lock']);
    await expectLater(sourceIdentity(repo), throwsStateError);
  });
  test(
    'source identity times out for its direct Git child',
    () async {
      final base = _identityDirectory();
      final pidFile = File(p.join(base.path, 'git.pid'));
      final executable = File(p.join(base.path, 'git'));
      await writePosixExecutableFixture(
        executable,
        '#!/bin/sh\nprintf "\$\$" > "${pidFile.path}"\nexec /bin/sleep 120\n',
      );
      setPosixMode(executable.path, '755');
      final watch = Stopwatch()..start();
      try {
        await expectLater(
          sourceIdentity(
            base,
            environment: {'PATH': base.path},
            gitTimeout: const Duration(milliseconds: 300),
          ),
          throwsA(isA<TimeoutException>()),
        ).timeout(const Duration(seconds: 7));
        expect(watch.elapsed, lessThan(const Duration(seconds: 7)));
      } finally {
        if (pidFile.existsSync()) {
          Process.killPid(
            int.parse(pidFile.readAsStringSync()),
            ProcessSignal.sigkill,
          );
        }
      }
    },
    timeout: const Timeout(Duration(seconds: 10)),
    skip: Platform.isWindows ? 'POSIX direct-child timeout fixture' : false,
  );

  test('source identity only accepts tighter positive Git budgets', () async {
    final base = _identityDirectory();
    for (final budget in [
      Duration.zero,
      const Duration(microseconds: -1),
      const Duration(seconds: 31),
    ]) {
      await expectLater(
        sourceIdentity(base, gitTimeout: budget),
        throwsArgumentError,
      );
    }
  });

  test(
    'source identity preserves selected PATH and replacement environment',
    () async {
      final base = _identityDirectory();
      final executable = File(p.join(base.path, 'git'));
      await writePosixExecutableFixture(
        executable,
        '#!/bin/sh\n'
        'test "\$IDENTITY_TEST_VALUE" = "selected" || exit 91\n'
        'test "\${HOME+x}" != x || exit 92\n'
        'printf "captured output\n"\n'
        'printf "selected Git failed\n" >&2\nexit 17\n',
      );
      setPosixMode(executable.path, '755');
      final environment = {
        'PATH': base.path,
        'IDENTITY_TEST_VALUE': 'selected',
      };
      await expectLater(
        sourceIdentity(base, environment: environment),
        throwsA(
          isA<ProcessException>()
              .having((e) => e.errorCode, 'exit', 17)
              .having((e) => e.message, 'stderr', 'selected Git failed\n')
              .having((e) => e.arguments, 'arguments', [
                '-C',
                base.path,
                'status',
                '--porcelain',
                '--untracked-files=no',
              ]),
        ),
      );
      expect(environment, {
        'PATH': base.path,
        'IDENTITY_TEST_VALUE': 'selected',
      });
    },
    skip: Platform.isWindows ? 'POSIX controlled Git fixture' : false,
  );
}

Future<String> _git(Directory repo, List<String> arguments) async {
  final result = await Process.run('git', ['-C', repo.path, ...arguments]);
  expect(result.exitCode, 0, reason: '${result.stderr}');
  return (result.stdout as String).trim();
}

Future<void> _commitRepository(
  Directory repo,
  String lock,
  String message,
) async {
  await _git(repo, ['init', '-q', '--template=']);
  File(p.join(repo.path, 'pubspec.lock')).writeAsStringSync(lock);
  await _git(repo, ['add', '.']);
  await _git(repo, [
    '-c',
    'user.name=Test',
    '-c',
    'user.email=test@example.invalid',
    '-c',
    'commit.gpgSign=false',
    '-c',
    'maintenance.auto=false',
    'commit',
    '-qm',
    message,
  ]);
}

Directory _identityDirectory() {
  final base = Directory.systemTemp.createTempSync('identity café-');
  addTearDown(() => base.deleteSync(recursive: true));
  return base;
}
