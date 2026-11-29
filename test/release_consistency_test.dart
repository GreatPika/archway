import 'dart:io';

import 'package:archway/src/cli/cli.dart';
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

// Release version, tag, and workflow evidence are compared together to detect cross-surface drift.
// ignore: halstead-volume
void main() {
  final package = loadYaml(File('pubspec.yaml').readAsStringSync()) as YamlMap;
  final version = package['version'] as String;
  final tag = 'v$version';
  test('package and executable declare the same release version', () async {
    expect(archwayVersion, version);
    expect(package['publish_to'], 'none');
    final out = StringBuffer(), err = StringBuffer();
    expect(await CLI().run(['--version'], CliStreams(out, err)), 0);
    expect(out.toString(), 'archway $version\n');
    expect(err.toString(), isEmpty);
  });
  test('installation documentation pins the same release tag', () {
    for (final name in ['README.md', 'contracts/compatibility/delivery.md']) {
      final text = File(name).readAsStringSync();
      expect(text, contains('ref: $tag'));
      expect(text, isNot(contains('ref: dart-only')));
    }
  });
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
  test('latest release matches the package and retains history', () {
    final headings = RegExp(r'^## (.+)$', multiLine: true)
        .allMatches(File('CHANGELOG.md').readAsStringSync())
        .map((m) => m[1])
        .toList();
    expect(headings.where((entry) => entry != 'Unreleased').first, version);
    expect(headings, contains('0.1.0'));
    expect(headings.toSet().length, headings.length);
  });
}
