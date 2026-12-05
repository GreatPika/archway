import 'dart:io';

import 'package:archway/src/cli/cli.dart';
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

void main() {
  _testVersionPreparation();
  _testInvalidManifest();
  _testCompiledIdentity();
  _testReleaseIdentity();
  _testPackageWorkflow();
  _testPublishedHistory();
}

// Keep successive derivative states together to verify refresh and read-only checks.
// Every transition must preserve the independently authored manifest and schema bytes.
// ignore: source-lines-of-code, halstead-volume
void _testVersionPreparation() {
  test(
    'source-only release preparation preserves manifest spelling and schemas',
    () async {
      final fixture = _ReleaseFixture.create();
      addTearDown(fixture.dispose);
      final manifest = fixture.manifest
        ..writeAsStringSync('name: archway\nversion: 01.02.03-01.dev+pre.02\n');
      final generated = fixture.generated;
      generated.writeAsStringSync('stale compiled value\n');
      final schema = fixture.schema;
      schema.writeAsStringSync('unchanged export schema\n');
      final stale = await fixture.invoke('--check-package-version');
      expect(stale.exitCode, isNot(0));
      expect(stale.stderr, contains('Package version derivative is stale'));
      expect(generated.readAsStringSync(), 'stale compiled value\n');
      expect(schema.readAsStringSync(), 'unchanged export schema\n');
      final refresh = await fixture.invoke('--refresh-package-version');
      expect(refresh.exitCode, 0, reason: '${refresh.stderr}');
      expect(
        generated.readAsStringSync(),
        contains("'01.02.03-01.dev+pre.02'"),
      );
      final bytes = generated.readAsBytesSync();
      expect(schema.readAsStringSync(), 'unchanged export schema\n');
      expect((await fixture.invoke('--refresh-package-version')).exitCode, 0);
      expect(generated.readAsBytesSync(), bytes);
      expect(schema.readAsStringSync(), 'unchanged export schema\n');
      expect((await fixture.invoke('--check-package-version')).exitCode, 0);
      expect(generated.readAsBytesSync(), bytes);
      expect(schema.readAsStringSync(), 'unchanged export schema\n');
      expect(
        manifest.readAsStringSync(),
        'name: archway\nversion: 01.02.03-01.dev+pre.02\n',
      );
      generated.writeAsBytesSync([0xef, 0xbb, 0xbf, ...bytes]);
      final withBom = generated.readAsBytesSync();
      final bomCheck = await fixture.invoke('--check-package-version');
      expect(bomCheck.exitCode, isNot(0));
      expect(bomCheck.stderr, contains('Package version derivative is stale'));
      expect(generated.readAsBytesSync(), withBom);
      expect(schema.readAsStringSync(), 'unchanged export schema\n');
      generated.deleteSync();
      final missing = await fixture.invoke('--check-package-version');
      expect(missing.exitCode, isNot(0));
      expect(missing.stderr, contains('Package version derivative is missing'));
      expect(generated.existsSync(), isFalse);
      expect(schema.readAsStringSync(), 'unchanged export schema\n');
    },
  );
}

// Invalid manifest shapes and generated-file presence are orthogonal controls for
// one refresh operation; every rejected case must preserve both derivative states.
// ignore: halstead-volume
void _testInvalidManifest() {
  test('invalid manifest refresh never mutates either derivative', () async {
    final fixture = _ReleaseFixture.create();
    addTearDown(fixture.dispose);
    final manifest = fixture.manifest;
    final generated = fixture.generated;
    final schema = fixture.schema;
    for (final (input, diagnosis) in [
      ('name: archway\n', 'Package version must be a YAML string'),
      ('version: 0.2.0\nversion: 0.3.0\n', 'Duplicate mapping key'),
      ('version: [broken\n', 'expected'),
      ('version: 42\n', 'Package version must be a YAML string'),
      ('version: not-a-pub-version\n', 'Could not parse'),
    ]) {
      manifest.writeAsStringSync(input);
      for (final present in [true, false]) {
        if (generated.existsSync()) generated.deleteSync();
        if (present) generated.writeAsStringSync('original compiled bytes\r\n');
        schema.writeAsStringSync('original schema bytes\r\n');
        final result = await fixture.invoke('--refresh-package-version');
        expect(result.exitCode, isNot(0), reason: input);
        expect(result.stderr, contains(diagnosis), reason: input);
        expect(generated.existsSync(), present, reason: input);
        if (present) {
          expect(generated.readAsStringSync(), 'original compiled bytes\r\n');
        }
        expect(schema.readAsStringSync(), 'original schema bytes\r\n');
        expect(manifest.readAsStringSync(), input);
      }
    }
  });
}

void _testCompiledIdentity() {
  test(
    'checked-in compiled identity passes the read-only maintainer gate',
    () async {
      final output = File('lib/src/cli/package_version.g.dart');
      final schema = File('contracts/json/export-diagnostics.schema.json');
      final bytes = output.readAsBytesSync(),
          schemaBytes = schema.readAsBytesSync();
      final result = await Process.run(Platform.resolvedExecutable, [
        '--packages=${File('.dart_tool/package_config.json').absolute.path}',
        File('tool/installation_lifecycle.dart').absolute.path,
        '--check-package-version',
      ]);
      expect(result.exitCode, 0, reason: '${result.stderr}');
      expect(output.readAsBytesSync(), bytes);
      expect(schema.readAsBytesSync(), schemaBytes);
    },
  );
}

void _testReleaseIdentity() {
  test('package and executable declare the same release version', () async {
    final package =
        loadYaml(File('pubspec.yaml').readAsStringSync()) as YamlMap;
    final version = package['version'] as String;
    expect(archwayVersion, version);
    expect(package['publish_to'], 'none');
    final out = StringBuffer(), err = StringBuffer();
    expect(await CLI().run(['--version'], CliStreams(out, err)), 0);
    expect(out.toString(), 'archway $version\n');
    expect(err.toString(), isEmpty);
  });
}

void _testPackageWorkflow() {
  test(
    'package workflow checks main and version tags with read-only access',
    () {
      final workflow = loadYaml(
        File('.github/workflows/dart-package.yml').readAsStringSync(),
      ) as YamlMap;
      final triggers = workflow['on'] as YamlMap;
      final push = triggers['push'] as YamlMap;
      expect(push['branches'], ['main']);
      expect(push['tags'], ['v*']);
      expect((workflow['permissions'] as YamlMap)['contents'], 'read');
    },
  );
}

void _testPublishedHistory() {
  test('changelog retains unique headings and published release history', () {
    final headings = RegExp(r'^## (.+)$', multiLine: true)
        .allMatches(File('CHANGELOG.md').readAsStringSync())
        .map((m) => m[1])
        .toList();
    expect(headings, containsAll(['0.2.0', '0.1.0']));
    expect(headings.toSet().length, headings.length);
  });
}

class _ReleaseFixture {
  _ReleaseFixture._(this.root);

  final Directory root;

  factory _ReleaseFixture.create() {
    final fixture = _ReleaseFixture._(
      Directory.systemTemp.createTempSync('archway-release-'),
    );
    fixture.generated.parent.createSync(recursive: true);
    fixture.schema.parent.createSync(recursive: true);
    return fixture;
  }

  File get manifest => File('${root.path}/pubspec.yaml');
  File get generated => File('${root.path}/lib/src/cli/package_version.g.dart');
  File get schema =>
      File('${root.path}/contracts/json/export-diagnostics.schema.json');

  Future<ProcessResult> invoke(String option) =>
      Process.run(Platform.resolvedExecutable, [
        '--packages=${File('.dart_tool/package_config.json').absolute.path}',
        File('tool/installation_lifecycle.dart').absolute.path,
        option,
      ], workingDirectory: root.path);

  void dispose() => root.deleteSync(recursive: true);
}
