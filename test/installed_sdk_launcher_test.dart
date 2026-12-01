import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../tool/installed_package_smoke.dart';

// Named callbacks independently verify source descriptors, persisted root-lock identity and Windows batch grammar.
// ignore: source-lines-of-code, halstead-volume, maintainability-index
void main() {
  test(
    'Git installation keeps HTTPS descriptors and canonicalizes local sources',
    () {
      const url = 'https://github.com/GreatPika/archway.git';
      expect(installedGitSource(url), url);
      expect(
        installedGitSource('.'),
        Directory.current.resolveSymbolicLinksSync(),
      );
    },
  );
  test('SDK bundle evidence binds the root package to the expected Git revision', () {
    final base = Directory.systemTemp.createTempSync('archway-bundle-');
    addTearDown(() => base.deleteSync(recursive: true));
    final root = Directory(base.resolveSymbolicLinksSync());
    const commit = '0123456789abcdef0123456789abcdef01234567';
    const url = 'https://github.com/GreatPika/archway.git';
    final distribution = Directory(
      p.join(root.path, 'app-bundles', 'archway', 'git', commit),
    );
    final executable = File(
      p.join(
        distribution.path,
        'bundle',
        'bin',
        Platform.isWindows ? 'archway.exe' : 'archway',
      ),
    );
    executable.parent.createSync(recursive: true);
    executable.writeAsStringSync('SDK executable fixture');
    final launcher = File(
      p.join(root.path, 'bin', Platform.isWindows ? 'archway.bat' : 'archway'),
    );
    launcher.parent.createSync();
    if (Platform.isWindows) {
      launcher.writeAsStringSync(
        '@ECHO OFF\nREM target_file_path_marker\n"${executable.path}" %*\nEXIT /B %ERRORLEVEL%\n',
      );
    } else {
      Link(launcher.path).createSync(executable.path);
    }
    File(p.join(distribution.path, 'pubspec.yaml')).writeAsStringSync(
      'name: archway\nversion: 0.2.0\nexecutables:\n  archway:\n',
    );
    final lock = File(p.join(distribution.path, 'pubspec.lock'));
    const validLock =
        """packages:
  archway:
    dependency: direct main
    description:
      path: .
      ref: v0.2.0
      resolved-ref: $commit
      url: $url
    source: git
    version: 0.2.0
  decoy:
    dependency: transitive
    description:
      path: .
      ref: wrong
      resolved-ref: wrong
      url: https://example.invalid/decoy.git
    source: git
    version: 0.2.0
""";
    lock.writeAsStringSync(validLock);
    String inspect() => verifyInstalledBundle(
      launcher.path,
      url: url,
      ref: 'v0.2.0',
      commit: commit,
      version: '0.2.0',
    );
    expect(inspect(), executable.resolveSymbolicLinksSync());
    for (final (before, after) in [
      ('dependency: direct main', 'dependency: transitive'),
      ('ref: v0.2.0', 'ref: other'),
      (
        'resolved-ref: $commit',
        'resolved-ref: 0000000000000000000000000000000000000000',
      ),
      ('url: $url', 'url: https://example.invalid/wrong.git'),
      ('path: .', 'path: subpackage'),
      ('source: git', 'source: hosted'),
      ('version: 0.2.0', 'version: 0.1.0'),
    ]) {
      lock.writeAsStringSync(validLock.replaceFirst(before, after));
      expect(inspect, throwsStateError, reason: after);
    }
  });
  test('SDK batch template yields only its exact native target', () {
    const target = r'C:\owned café\bundle\bin\archway.exe';
    const script =
        '@ECHO OFF\nREM target_file_path_marker\n"$target" %*\nEXIT /B %ERRORLEVEL%\n';
    expect(sdkWindowsBundleTarget(script), target);
    expect(sdkWindowsBundleTarget(script.replaceAll('\n', '\r\n')), target);
    for (final bad in [
      '${script}echo extra\n',
      '$script\n',
      script.replaceFirst('REM', 'CALL'),
      script.replaceFirst(target, 'relative.exe'),
    ]) {
      expect(() => sdkWindowsBundleTarget(bad), throwsFormatException);
    }
  });
}
