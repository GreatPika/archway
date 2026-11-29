// Maintainer-only SDK install/update/reinstall/uninstall of the original commit.
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

import 'installed_package_smoke.dart' as installed;
export 'installed_package_smoke.dart'
    show findGitExecutable, verifyVersionOutput;

const predecessorVersion = '0.0.0-test';

String replaceVersionMarker(String text, RegExp marker, String replacement) {
  if (marker.allMatches(text).length != 1) {
    throw StateError('Expected exactly one release version marker');
  }
  return text.replaceFirst(marker, replacement);
}

// Each observable transition uses its exact candidate SHA and version; one sandbox
// lifetime owns predecessor install, update, reinstall, uninstall, and fresh install.
// ignore: source-lines-of-code, halstead-volume
Future<void> main(List<String> args) async {
  if (args.length == 3 && args.first == '--probe') {
    await installed.probe([args[1]], expectedVersion: args[2]);
    return;
  }
  if (args.isNotEmpty) throw ArgumentError('No arguments expected');
  final source = File.fromUri(Platform.script).parent.parent
      .resolveSymbolicLinksSync();
  final sandbox = installed.InstallationSandbox('archway-lifecycle-');
  try {
    final git = installed.findGitExecutable(Platform.environment);
    final original = await sandbox.run([
      git,
      '-C',
      source,
      'rev-parse',
      'HEAD',
    ]);
    await sandbox.prepare(source, original);
    final originalTree = await sandbox.git(['rev-parse', '$original^{tree}']);
    final predecessor = await _createPredecessor(sandbox);
    final release = predecessor.release;
    await sandbox.install(
      url: sandbox.fixture.path,
      ref: predecessor.commit,
      commit: predecessor.commit,
      version: predecessorVersion,
    );
    await sandbox.verify(predecessorVersion, 'initial install');
    await sandbox.install(
      url: sandbox.fixture.path,
      ref: original,
      commit: original,
      version: release,
    );
    await sandbox.verify(release, 'update to original release commit');
    await sandbox.install(
      url: sandbox.fixture.path,
      ref: original,
      commit: original,
      version: release,
    );
    await sandbox.verify(release, 'same-ref reinstall');
    await sandbox.uninstall();
    await sandbox.install(
      url: sandbox.fixture.path,
      ref: original,
      commit: original,
      version: release,
    );
    await sandbox.verify(release, 'fresh reinstall after uninstall');
    await sandbox.uninstall();
    stdout.writeln(
      'Installation lifecycle passed; release commit $original; tree $originalTree.',
    );
  } finally {
    await sandbox.dispose();
  }
}

// Validate and rewrite both release markers, then admit the exact staged paths
// before committing; the returned SHA and release version describe this synthesis.
// ignore: halstead-volume
Future<({String commit, String release})> _createPredecessor(
  installed.InstallationSandbox sandbox,
) async {
  final pubspec = File(p.join(sandbox.fixture.path, 'pubspec.yaml'));
  final cli = File(
    p.join(sandbox.fixture.path, 'lib', 'src', 'cli', 'cli_output.dart'),
  );
  final pubspecText = pubspec.readAsStringSync();
  final cliText = cli.readAsStringSync();
  final release = (loadYaml(pubspecText) as Map)['version'] as String;
  if (release == predecessorVersion ||
      !cliText.contains("const archwayVersion = '$release';")) {
    throw StateError('Release version markers must agree');
  }
  pubspec.writeAsStringSync(
    replaceVersionMarker(
      pubspecText,
      RegExp(r'^version: [^\r\n]+$', multiLine: true),
      'version: $predecessorVersion',
    ),
  );
  cli.writeAsStringSync(
    replaceVersionMarker(
      cliText,
      RegExp(r"^const archwayVersion = '[^']+';", multiLine: true),
      "const archwayVersion = '$predecessorVersion';",
    ),
  );
  await sandbox.git(['add', 'pubspec.yaml', 'lib/src/cli/cli_output.dart']);
  final changed = (await sandbox.git([
    'diff',
    '--cached',
    '--name-only',
  ])).split('\n')..sort();
  if (changed.join('\n') != 'lib/src/cli/cli_output.dart\npubspec.yaml') {
    throw StateError('Predecessor changed more than release markers');
  }
  await sandbox.git(['commit', '-m', 'Temporary lifecycle predecessor']);
  final commit = await sandbox.git(['rev-parse', 'HEAD']);
  return (commit: commit, release: release);
}
