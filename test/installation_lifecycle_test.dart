import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../tool/installation_lifecycle.dart';

// SDK installation lifecycle failures remain registered with their owned temporary fixture setup.
// ignore: source-lines-of-code, halstead-volume, maintainability-index
void main() {
  test('missing Git fails and cleans the owned lifecycle fixture', () async {
    final temporary = Directory.systemTemp.createTempSync('archway-no-git-');
    addTearDown(() => temporary.deleteSync(recursive: true));
    final root = temporary.resolveSymbolicLinksSync();
    final result = await Process.run(
      Platform.resolvedExecutable,
      [
        '--packages=${File('.dart_tool/package_config.json').absolute.path}',
        File('tool/installation_lifecycle.dart').absolute.path,
      ],
      environment: {
        for (final entry in Platform.environment.entries)
          if (!{
            'PATH',
            'TMP',
            'TEMP',
            'TMPDIR',
          }.contains(entry.key.toUpperCase()))
            entry.key: entry.value,
        'PATH': root,
        'TMP': root,
        'TEMP': root,
        'TMPDIR': root,
      },
      includeParentEnvironment: false,
    );
    expect(result.exitCode, isNot(0));
    expect(result.stderr, contains('Git executable is not available'));
    expect(temporary.listSync(), isEmpty);
  });

  test(
    'Git PATH lookup returns an absolute native executable without a shell',
    () {
      final root = Directory.systemTemp.createTempSync('archway-git-lookup-');
      addTearDown(() => root.deleteSync(recursive: true));
      final file = File(
        p.join(root.path, Platform.isWindows ? 'git.exe' : 'git'),
      )..writeAsStringSync('fixture');
      expect(
        findGitExecutable({'Path': root.path}),
        file.resolveSymbolicLinksSync(),
      );
      expect(p.isAbsolute(findGitExecutable({'PATH': root.path})), isTrue);
      expect(
        () => findGitExecutable({'PATH': p.join(root.path, 'missing')}),
        throwsStateError,
      );
    },
  );
  test(
    'predecessor edits exactly one version marker, preserving all other bytes',
    () {
      const original = 'name: archway\nversion: 0.1.0\nother: untouched\n';
      expect(
        replacePackageVersion(original, predecessorVersion),
        'name: archway\nversion: 0.0.0-test\nother: untouched\n',
      );
      expect(
        () => replacePackageVersion('name: only\n', predecessorVersion),
        throwsFormatException,
      );
      expect(
        () => replacePackageVersion('$original$original', predecessorVersion),
        throwsFormatException,
      );
    },
  );
  test(
    'predecessor refuses an alias rather than editing a resolved scalar',
    () {
      const manifest = 'release: &release 0.2.0\nversion: *release\n';
      expect(
        () => replacePackageVersion(manifest, predecessorVersion),
        throwsStateError,
      );
    },
  );
  test('predecessor replaces the literal span without touching quoting neighbors', () {
    const original =
        "name: archway\r\nversion: '01.02.03-01.dev+pre.02' # keep\r\nother: untouched\r\n";
    expect(
      replacePackageVersion(original, predecessorVersion),
      'name: archway\r\nversion: 0.0.0-test # keep\r\nother: untouched\r\n',
    );
    for (final manifest in [
      'release: &release 0.2.0\nversion: *release\n',
      'version: &release 0.2.0\nother: *release\n',
      'defaults: &defaults {version: 0.2.0}\n<<: *defaults\n',
      'name: archway\n',
      'version: 0.2.0\nversion: 0.3.0\n',
      'version: [broken\n',
      'version: 42\n',
      'version: not-a-pub-version\n',
    ]) {
      expect(
        () => replacePackageVersion(manifest, predecessorVersion),
        throwsA(anything),
        reason: manifest,
      );
    }
  });
  test('predecessor owns direct BOM, indented and flow-root scalar spans', () {
    for (final (source, expected) in [
      ('\ufeffversion: 0.2.0\r\n', '\ufeffversion: 0.0.0-test\r\n'),
      ('  version: 0.2.0\n', '  version: 0.0.0-test\n'),
      (
        '{version: 0.2.0, other: untouched}\n',
        '{version: 0.0.0-test, other: untouched}\n',
      ),
    ]) {
      expect(replacePackageVersion(source, predecessorVersion), expected);
    }
  });
  test(
    'predecessor refuses a Pub-equal release with a different raw spelling',
    () {
      for (final version in ['00.00.00-test', '0.0.0-test']) {
        expect(
          () =>
              replacePackageVersion('version: $version\n', predecessorVersion),
          throwsA(
            isA<StateError>().having(
              (error) => error.message,
              'message',
              'Release version must differ from predecessor',
            ),
          ),
        );
      }
    },
  );
  test('version evidence requires exact output, success, and empty stderr', () {
    void check(String output, {int exit = 0, String error = ''}) =>
        verifyVersionOutput((
          exitCode: exit,
          stdout: utf8.encode(output),
          stderr: utf8.encode(error),
        ), '0.1.0');
    check('archway 0.1.0\n');
    check('archway 0.1.0\r\n');
    for (final output in [
      'archway 0.0.0-test\n',
      'archway 0.1.0',
      'archway 0.1.0\nextra\n',
    ]) {
      expect(() => check(output), throwsStateError);
    }
    expect(() => check('archway 0.1.0\n', exit: 1), throwsStateError);
    expect(() => check('archway 0.1.0\n', error: 'warning'), throwsStateError);
  });
}
