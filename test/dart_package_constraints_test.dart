import 'package:archway/src/inspection/inspection_adapter_binding.dart';
// Explicit composition and direct owning seams require these imports; a barrel would obscure dependency direction.
// ignore_for_file: number-of-imports

import 'package:archway/src/adapters/dart/dart_adapter.dart';

import 'dart:convert';
import 'dart:io';

import 'package:archway/src/inspection/inspection.dart';
import 'package:archway/src/core/plan/policy_definition.dart';
import 'package:pub_semver/pub_semver.dart';
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

import '../tool/ci/fixture_pins.dart';

import 'support/dart_package_fixtures.dart'
    show hostedFixture, prepare, verifyHostedCollection;
import 'support/json_values.dart';
import 'support/yaml_scalar.dart' show replaceYamlScalar;

// Effective ordinary, workspace and override constraints must agree with the
// genuinely installed instance. Compatible ranges and real local overrides
// distinguish valid provenance from stale locked metadata and version conflicts.
// ignore: halstead-volume, source-lines-of-code, maintainability-index
void main() {
  test(
    'nested workspace must not become external with stale hosted row',
    () async {
      final root = await hostedFixture();
      final lock = await File('${root.path}/pubspec.lock').readAsString();
      final manifest = File('${root.path}/pubspec.yaml');
      await manifest.writeAsString(
        '${await manifest.readAsString()}workspace:\n  - packages/middle\n',
      );
      final middle = Directory('${root.path}/packages/middle');
      final nested = Directory('${middle.path}/nested');
      await Directory('${nested.path}/lib').create(recursive: true);
      await File('${middle.path}/pubspec.yaml').writeAsString(
        'name: middle\nenvironment:\n  sdk: ^3.13.0\nresolution: workspace\nworkspace:\n  - nested\n',
      );
      await File('${nested.path}/pubspec.yaml').writeAsString(
        'name: collection\nversion: 1.19.1\nenvironment:\n  sdk: ^3.13.0\nresolution: workspace\n',
      );
      await File('${nested.path}/lib/collection.dart')
          .writeAsString('class LocalCollection {}');
      final effectiveManifest = await manifest.readAsString();
      final hostedDependency = _settings(manifest)['dependencies'] as Map;
      expect(hostedDependency, {'collection': fixtureCollectionVersion});
      final dependencyBlock = loadYaml(effectiveManifest) as YamlMap;
      final span = dependencyBlock.nodes['dependencies']!.span;
      final start = effectiveManifest.lastIndexOf(
        'dependencies:',
        span.start.offset,
      );
      expect(start, isNonNegative);
      await manifest.writeAsString(
        effectiveManifest.replaceRange(start, span.end.offset, ''),
      );
      expect(_settings(manifest).containsKey('dependencies'), isFalse);
      final lockFile = File('${root.path}/pubspec.lock');
      final staleRow =
          (_settings(lockFile)['packages'] as YamlMap)['collection'] as Map;
      expect(staleRow['source'], 'hosted');
      expect(staleRow['version'], fixtureCollectionVersion);
      await lockFile.delete();
      final packageConfig = File('${root.path}/.dart_tool/package_config.json');
      await packageConfig.delete();
      await prepare(root);
      final entry = jsonObjects(
        jsonObject(jsonDecode(await packageConfig.readAsString()))['packages'],
      ).singleWhere((entry) => entry['name'] == 'collection');
      expect(
        await Directory.fromUri(
          packageConfig.uri.resolve(entry['rootUri'] as String),
        ).resolveSymbolicLinks(),
        await nested.resolveSymbolicLinks(),
      );
      await manifest.writeAsString(effectiveManifest);
      expect(_settings(manifest)['dependencies'], hostedDependency);
      await lockFile.writeAsString(lock);
      expect(
        (_settings(lockFile)['packages'] as YamlMap)['collection'],
        staleRow,
      );
      expect(await lockFile.readAsString(), lock);
      await File('${root.path}/lib/app/main.dart').writeAsString(
        "import 'package:collection/collection.dart'; import '../core/private.dart'; import 'dart:io';",
      );
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      final edges = jsonObjects(jsonObject(report.payload['facts'])['edges']);
      expect(report.status, 'incomplete', reason: jsonEncode(report.payload));
      expect(edges.map((e) => jsonObject(e['resolution'])['kind']), [
        'unresolved',
        'local',
        'builtin',
      ]);
      expect(
        jsonObjects(report.payload['violations']).single['code'],
        'DEPENDENCY_NOT_ALLOWED',
      );
    },
  );
  test('an effective version override cannot reuse an incompatible hosted instance', () async {
    final root = await hostedFixture();
    await File('${root.path}/pubspec_overrides.yaml')
        .writeAsString('dependency_overrides:\n  collection: $_nextMajor\n');
    _expectRange(
      File('${root.path}/pubspec_overrides.yaml'),
      'dependency_overrides',
      _nextMajor,
      false,
    );
    await File('${root.path}/lib/app/main.dart').writeAsString(
      "import 'package:collection/collection.dart'; import '../core/private.dart'; import 'dart:io';",
    );
    final report = await Inspection(
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
    expect(report.status, 'incomplete', reason: jsonEncode(report.payload));
    expect(
      jsonObjects(jsonObject(report.payload['facts'])['edges'])
          .map((e) => jsonObject(e['resolution'])['kind']),
      ['unresolved', 'local', 'builtin'],
    );
    expect(
      jsonObjects(report.payload['violations']).single['code'],
      'DEPENDENCY_NOT_ALLOWED',
    );
  });

  for (final constraint in [
    _nextMajor,
    '^$_nextMajor',
    '>=$_nextMajor <${_installed.major + 2}.0.0',
    'not-a-version',
  ]) {
    test(
      'ordinary effective constraint $constraint must agree with the installed version',
      () async {
        final root = await hostedFixture();
        final manifest = File('${root.path}/pubspec.yaml');
        await replaceYamlScalar(
          manifest,
          _collectionDependencyPath,
          fixtureCollectionVersion,
          constraint,
        );
        if (constraint == 'not-a-version') {
          expect(
            () =>
                VersionConstraint.parse(_constraint(manifest, 'dependencies')),
            throwsFormatException,
          );
        } else {
          _expectRange(manifest, 'dependencies', constraint, false);
        }
        final report = await Inspection(
          bindings: InspectionBindings([dartAdapterBinding]),
        ).check(RepositorySelection(root.path));
        expect(report.status, 'incomplete');
        expect(
          jsonObjects(jsonObject(report.payload['facts'])['edges'])
              .single['resolution'],
          {'kind': 'unresolved'},
        );
      },
    );
  }
  for (final constraint in [
    _caret,
    '>=$fixtureCollectionVersion <$_nextMajor',
    'any',
  ]) {
    test(
      'a compatible effective range $constraint preserves the prepared external instance',
      () async {
        final root = await hostedFixture();
        final manifest = File('${root.path}/pubspec.yaml');
        await replaceYamlScalar(
          manifest,
          _collectionDependencyPath,
          fixtureCollectionVersion,
          _nextMajor,
        );
        _expectRange(manifest, 'dependencies', _nextMajor, false);
        final override = File('${root.path}/pubspec_overrides.yaml');
        await override.writeAsString(
          'dependency_overrides:\n  collection:\n    version: "$constraint"\n',
        );
        _expectRange(override, 'dependency_overrides', constraint, true);
        final report = await Inspection(
          bindings: InspectionBindings([dartAdapterBinding]),
        ).check(RepositorySelection(root.path));
        expect(report.status, 'ok', reason: jsonEncode(report.payload));
        expect(
          jsonObject(
            jsonObjects(jsonObject(report.payload['facts'])['edges'])
                .single['resolution'],
          )['kind'],
          'external',
        );
      },
    );
  }
  test(
    'a mapping-form version override cannot bypass constraint validation',
    () async {
      final root = await hostedFixture();
      final override = File('${root.path}/pubspec_overrides.yaml');
      await override.writeAsString(
        'dependency_overrides:\n  collection:\n    version: ^$_nextMajor\n',
      );
      _expectRange(override, 'dependency_overrides', '^$_nextMajor', false);
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(report.status, 'incomplete');
      expect(
        jsonObjects(jsonObject(report.payload['facts'])['edges'])
            .single['resolution'],
        {'kind': 'unresolved'},
      );
    },
  );
  test('shared workspace version constraints cannot contradict the installed instance', () async {
    final root = await hostedFixture();
    final manifest = File('${root.path}/pubspec.yaml');
    await manifest.writeAsString(
      '${await manifest.readAsString()}workspace: [member]\n',
    );
    await Directory('${root.path}/member').create();
    final member = File('${root.path}/member/pubspec.yaml');
    await member.writeAsString(
      'name: member\nresolution: workspace\nenvironment:\n  sdk: ^3.13.0\ndependencies:\n  collection: "$_caret"\n',
    );
    _expectRange(member, 'dependencies', _caret, true);
    await prepare(root);
    await verifyHostedCollection(root);
    await replaceYamlScalar(
      member,
      _collectionDependencyPath,
      _caret,
      '^$_nextMajor',
    );
    _expectRange(member, 'dependencies', '^$_nextMajor', false);
    final report = await Inspection(
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
    expect(report.status, 'incomplete');
    expect(
      jsonObjects(jsonObject(report.payload['facts'])['edges'])
          .single['resolution'],
      {'kind': 'unresolved'},
    );
  });
  for (final location in ['', 'member/']) {
    test(
      'real prepared ${location}override supersedes incompatible ordinary workspace constraints',
      () async {
        final root = await hostedFixture();
        final manifest = File('${root.path}/pubspec.yaml');
        await replaceYamlScalar(
          manifest,
          _collectionDependencyPath,
          fixtureCollectionVersion,
          _nextMajor,
        );
        await manifest.writeAsString(
          '${await manifest.readAsString()}workspace: [member]\n',
        );
        _expectRange(manifest, 'dependencies', _nextMajor, false);
        await Directory('${root.path}/member').create();
        final member = File('${root.path}/member/pubspec.yaml');
        await member.writeAsString(
          'name: member\nresolution: workspace\nenvironment:\n  sdk: ^3.13.0\ndependencies:\n  collection: ^$_nextMajor\n',
        );
        _expectRange(member, 'dependencies', '^$_nextMajor', false);
        final override = File('${root.path}/${location}pubspec_overrides.yaml');
        await override.writeAsString(
          'dependency_overrides:\n  collection: "$_caret"\n',
        );
        _expectRange(override, 'dependency_overrides', _caret, true);
        await prepare(root);
        await verifyHostedCollection(root);
        final report = await Inspection(
          bindings: InspectionBindings([dartAdapterBinding]),
        ).check(RepositorySelection(root.path));
        expect(report.status, 'ok', reason: jsonEncode(report.payload));
        expect(
          jsonObject(
            jsonObjects(jsonObject(report.payload['facts'])['edges'])
                .single['resolution'],
          )['kind'],
          'external',
        );
      },
    );
  }
}

final _installed = Version.parse(fixtureCollectionVersion);
final _nextMajor = '${_installed.major + 1}.0.0';
const _caret = '^$fixtureCollectionVersion';
const _collectionDependencyPath = ['dependencies', 'collection'];

YamlMap _settings(File file) => loadYaml(file.readAsStringSync()) as YamlMap;

String _constraint(File file, String section) {
  final value = (_settings(file)[section] as YamlMap)['collection'];
  return (value is Map ? value['version'] : value) as String;
}

void _expectRange(File file, String section, String expected, bool allows) {
  final written = _constraint(file, section);
  expect(written, expected);
  expect(VersionConstraint.parse(written).allows(_installed), allows);
}
