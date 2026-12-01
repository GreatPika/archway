// Maintainer-only SDK install/update/reinstall/uninstall of the original commit.
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:pub_semver/pub_semver.dart';
import 'package:yaml/yaml.dart';

import 'installed_package_smoke.dart' as installed;
export 'installed_package_smoke.dart'
    show findGitExecutable, verifyVersionOutput;

const predecessorVersion = '0.0.0-test';

// Only this literal's source span belongs to the top-level version key. A YAML
// alias points at somebody else's span, even when its decoded value is valid.
// Distinct versions, scalar kind and same-line literal ownership admit the one
// replacement span; keeping the proof here prevents editing a referenced node.
// ignore: halstead-volume
String replacePackageVersion(String manifest, String replacement) {
  final admitted = _packageVersion(manifest);
  final document = admitted.document;
  if (admitted.parsed == Version.parse(replacement)) {
    throw StateError('Release version must differ from predecessor');
  }
  final key = document.nodes.keys.cast<YamlNode>().singleWhere(
    (key) => key.value == 'version',
  );
  final value = document.nodes[key]!;
  final literal = value.span.text;
  if (value is! YamlScalar ||
      value.span.start.line != key.span.end.line ||
      value.span.end.line != value.span.start.line ||
      value.span.start.offset <= key.span.end.offset ||
      !(literal == value.value ||
          literal.startsWith("'") ||
          literal.startsWith('"'))) {
    throw StateError('Predecessor requires a directly owned version literal');
  }
  return manifest.replaceRange(
    value.span.start.offset,
    value.span.end.offset,
    replacement,
  );
}

// Pub admits the decoded manifest string; keep its spelling rather than Version's
// normalized rendering. Acquisition and derivation never enter the product CLI.
({YamlMap document, String version, Version parsed}) _packageVersion(
  String manifest,
) {
  final document = loadYamlNode(manifest);
  if (document is! YamlMap || document['version'] is! String) {
    throw const FormatException('Package version must be a YAML string');
  }
  final version = document['version'] as String;
  final parsed = Version.parse(version);
  return (document: document, version: version, parsed: parsed);
}

String _renderPackageVersion(String version) =>
    '// Generated from pubspec.yaml; do not edit.\n'
    "const packageVersion = '$version';\n";

void _preparePackageVersion(Directory root, {required bool check}) {
  final version = _packageVersion(
    File(p.join(root.path, 'pubspec.yaml')).readAsStringSync(),
  );
  final output = File(p.join(root.path, 'lib/src/cli/package_version.g.dart'));
  final expected = _renderPackageVersion(version.version);
  if (check) {
    if (!output.existsSync()) {
      throw StateError('Package version derivative is missing; refresh it');
    }
    final bytes = output.readAsBytesSync();
    final expectedBytes = utf8.encode(expected);
    if (bytes.length != expectedBytes.length ||
        bytes.indexed.any((entry) => entry.$2 != expectedBytes[entry.$1])) {
      throw StateError('Package version derivative is stale; refresh it');
    }
    return;
  }
  output.writeAsStringSync(expected);
}

// Each observable transition uses its exact candidate SHA and version; one sandbox
// lifetime owns predecessor install, update, reinstall, uninstall, and fresh install.
// ignore: source-lines-of-code, halstead-volume
Future<void> main(List<String> args) async {
  if (args.length == 3 && args.first == '--probe') {
    await installed.probe([args[1]], expectedVersion: args[2]);
    return;
  }
  if (args.length == 1 &&
      {
        '--refresh-package-version',
        '--check-package-version',
      }.contains(args[0])) {
    _preparePackageVersion(
      Directory.current,
      check: args[0] == '--check-package-version',
    );
    return;
  }
  if (args.isNotEmpty) throw ArgumentError('No arguments expected');
  final source = File.fromUri(Platform.script).parent.parent
      .resolveSymbolicLinksSync();
  _preparePackageVersion(Directory(source), check: true);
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

// Admit original freshness and scalar ownership, then prepare both exact outputs
// before mutation. Only manifest and compiled derivative belong to this commit.
// ignore: halstead-volume
Future<({String commit, String release})> _createPredecessor(
  installed.InstallationSandbox sandbox,
) async {
  _preparePackageVersion(sandbox.fixture, check: true);
  final pubspec = File(p.join(sandbox.fixture.path, 'pubspec.yaml'));
  final generated = File(
    p.join(sandbox.fixture.path, 'lib/src/cli/package_version.g.dart'),
  );
  final pubspecBytes = pubspec.readAsBytesSync();
  final pubspecText = utf8.decode(pubspecBytes);
  final release = _packageVersion(pubspecText).version;
  final predecessor = replacePackageVersion(pubspecText, predecessorVersion);
  final compiled = _renderPackageVersion(_packageVersion(predecessor).version);
  // UTF-8 decoding discards a BOM; retain that original byte prefix outside
  // the admitted scalar span rather than silently normalizing the manifest.
  pubspec.writeAsBytesSync([
    if (pubspecBytes.length >= 3 &&
        pubspecBytes[0] == 0xef &&
        pubspecBytes[1] == 0xbb &&
        pubspecBytes[2] == 0xbf)
      ...pubspecBytes.take(3),
    ...utf8.encode(predecessor),
  ]);
  generated.writeAsStringSync(compiled);
  await sandbox.git([
    'add',
    'pubspec.yaml',
    'lib/src/cli/package_version.g.dart',
  ]);
  final changed = (await sandbox.git([
    'diff',
    '--cached',
    '--name-only',
  ])).split('\n')..sort();
  if (changed.join('\n') !=
      'lib/src/cli/package_version.g.dart\npubspec.yaml') {
    throw StateError('Predecessor changed more than release identity');
  }
  await sandbox.git(['commit', '-m', 'Temporary lifecycle predecessor']);
  final commit = await sandbox.git(['rev-parse', 'HEAD']);
  return (commit: commit, release: release);
}
