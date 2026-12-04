// Real AOT package provenance over prepared manager outputs. No preparation here.
// The installed oracle needs independent schema, fixture pins, YAML/SemVer, checksums, paths, and real process support.
// ignore_for_file: number-of-imports, number-of-external-imports
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:pub_semver/pub_semver.dart';
import 'package:yaml/yaml.dart';

import '../tool/ci/fixture_pins.dart';
import '../tool/validation/json_schema.dart';
import '../tool/validation/json_values.dart';
import 'support/copy_process_fixture.dart' show copyTree;
import 'support/process_support.dart';
import 'support/json_values.dart';

void check(bool condition, String message) {
  if (!condition) throw StateError(message);
}

void write(String path, String text) {
  final file = File(path);
  file.parent.createSync(recursive: true);
  file.writeAsStringSync(text);
}

String policy(String directory, [String packageRoots = './']) =>
    '''version: 1
projects:
  - {id: app, adapter: dart, package_roots: [$packageRoots]}
scope: [$directory/]
exclude: []
nodes:
  - {id: app, responsibility: App, owns: [$directory/app/], allows: [], public: []}
  - {id: core, responsibility: Core, owns: [$directory/core/], allows: [], public: []}
''';

Map<String, String> snapshot(Directory root) => {
  for (final entity in root.listSync(recursive: true, followLinks: false))
    if (entity is Link)
      p.relative(entity.path, from: root.path): 'link:${entity.targetSync()}'
    else if (entity is File)
      p.relative(entity.path, from: root.path): sha256
          .convert(entity.readAsBytesSync())
          .toString(),
};

// Independently classify hosted placement, contradictory or missing locks, outside path, workspace and pinned Git targets through the installed command.
// ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code, maintainability-index
Future<void> main(List<String> args) async {
  if (args.length != 5) {
    stderr.writeln(
      'Usage: dart run test/package_provenance_process_smoke.dart '
      '<executable> <repository> <prepared pub> <prepared Git> <output>',
    );
    exitCode = 64;
    return;
  }
  final executable = File(File(args[0]).resolveSymbolicLinksSync());
  final repo = Directory(args[1]).resolveSymbolicLinksSync();
  final pub = Directory(args[2]).resolveSymbolicLinksSync();
  final git = Directory(args[3]).resolveSymbolicLinksSync();
  final output = Directory(p.absolute(args[4]))..createSync(recursive: true);
  final fixtures = Directory(
    p.join(output.resolveSymbolicLinksSync(), 'fixtures'),
  );
  check(!fixtures.existsSync(), 'Fixture output must be fresh');
  fixtures.createSync();
  final schema = ContractSchema(
    jsonDecode(
      File(p.join(repo, 'contracts/json/public-result.schema.json'))
          .readAsStringSync(),
    ),
  );
  final results = <Map<String, Object?>>[];

  // Each real process probe pairs its complete expected exit, resolution, identity, and violations with schema, freshness, and no-write checks.
  // ignore: halstead-volume, number-of-parameters, source-lines-of-code, maintainability-index
  Future<Map<String, Object?>> invoke(
    String name,
    String root,
    String kind,
    String specifier, {
    int code = 1,
    String? violation = 'DEPENDENCY_NOT_ALLOWED',
    String? identity,
  }) async {
    final before = snapshot(Directory(root));
    final result = await runProcess(
      [executable.path, '--root', root, 'check'],
      workingDirectory: output.path,
      timeout: const Duration(seconds: 90),
    );
    File(p.join(output.path, '$name.stdout.json'))
        .writeAsBytesSync(result.stdout);
    File(p.join(output.path, '$name.stderr.txt'))
        .writeAsBytesSync(result.stderr);
    check(
      result.exitCode == code,
      '$name: exit ${result.exitCode}, '
      '${utf8.decode(result.stdout)} ${utf8.decode(result.stderr)}',
    );
    check(result.stderr.isEmpty, '$name: stderr ${result.stderr}');
    check(
      result.stdout.isNotEmpty &&
          result.stdout.last == 10 &&
          result.stdout.where((byte) => byte == 10).length == 1,
      '$name: JSON framing',
    );
    final value = jsonObject(jsonDecode(utf8.decode(result.stdout)));
    check(schema.errors(value).isEmpty, '$name: ${schema.errors(value)}');
    check(value['exit_code'] == code, '$name: public exit');
    check(
      value['status'] == {0: 'ok', 1: 'negative', 2: 'incomplete'}[code],
      '$name: status',
    );
    final payload = jsonObject(value['payload']);
    check(
      jsonObject(payload['input_identity'])['rechecked'] == true,
      '$name: freshness',
    );
    check(payload['analysis_complete'] == (code != 2), '$name: completeness');
    check(
      sameJson(payload['tool_errors'], []),
      '$name: ${payload['tool_errors']}',
    );
    final edges = jsonObjects(jsonObject(payload['facts'])['edges']);
    final edge = jsonObject(
      edges.firstWhere((e) => e['specifier'] == specifier),
    );
    check(jsonObject(edge['resolution'])['kind'] == kind, '$name: $edge');
    if (identity != null) {
      check(
        jsonObject(edge['resolution'])['identity'] == identity,
        '$name: $edge',
      );
    }
    final codes = [
      for (final v in jsonObjects(payload['violations'])) v['code'],
    ];
    if (violation != null) {
      check(
        codes.contains(violation) && codes.contains('DEPENDENCY_NOT_ALLOWED'),
        '$name: $codes',
      );
    } else {
      check(codes.isEmpty, '$name: $codes');
    }
    if (code == 2) {
      check(
        jsonObjects(payload['unknowns']).isNotEmpty,
        '$name: missing unknowns',
      );
      check(
        edges.any((e) => jsonObject(e['resolution'])['kind'] == 'local'),
        '$name: independent local fact',
      );
    }
    check(
      sameJson(before, snapshot(Directory(root))),
      '$name: check wrote project inputs',
    );
    results.add({
      'case': name,
      'exit': code,
      'status': value['status'],
      'kind': kind,
      'violations': codes,
      'unknowns': [for (final u in jsonObjects(payload['unknowns'])) u['code']],
    });
    stdout.writeln('PASS $name: exit=$code kind=$kind');
    write(
      p.join(output.path, 'summary.json'),
      '${const JsonEncoder.withIndent('  ').convert(results)}\n',
    );
    return value;
  }

  copyTree(Directory(pub), Directory(p.join(fixtures.path, 'pub')));
  String dart(String name, String specifier) {
    final root = p.join(fixtures.path, 'pub', name);
    write(p.join(root, 'architecture.yaml'), policy('lib'));
    write(
      p.join(root, 'lib/app/main.dart'),
      "import '$specifier';\nimport '../core/private.dart';\nimport 'dart:io';\n",
    );
    write(p.join(root, 'lib/core/private.dart'), 'class Value {}\n');
    return root;
  }

  var root = dart('hosted', 'package:collection/collection.dart');
  await invoke(
    'pub-hosted',
    root,
    'external',
    'package:collection/collection.dart',
  );
  // Literal transport adds a new rule pointer while retaining the actual origin,
  // local finding and the same JSON2 framing across negative/incomplete exits.
  final literalPolicy = File(p.join(root, 'architecture.yaml'));
  final originalPolicy = literalPolicy.readAsStringSync();
  final literalSource = File(p.join(root, 'lib/app/main.dart'));
  final originalSource = literalSource.readAsStringSync();
  for (final role in ['specifiers', 'targets']) {
    final literalPointer =
        '/external_dependencies/modules/app/entrypoints/package:collection/$role/deny/0';
    literalPolicy.writeAsStringSync(
      '$originalPolicy\nexternal_dependencies: ${jsonEncode({
        'modules': {
          'app': {
            'entrypoints': {
              'package:collection': {
                role: {
                  'deny': role == 'targets' ? ['lib/../collection.dart', 'collection.dart'] : ['package:collection/collection.dart', 'package:collection/collection.dart'],
                },
              },
            },
          },
        },
      })}\n',
    );
    for (final incomplete in [false, true]) {
      literalSource.writeAsStringSync(
        '$originalSource${incomplete ? "import 'missing.dart';\n" : ''}',
      );
      final delivered = await invoke(
        'pub-$role-${incomplete ? 'incomplete' : 'negative'}',
        root,
        'external',
        'package:collection/collection.dart',
        code: incomplete ? 2 : 1,
        violation: 'EXTERNAL_DEPENDENCY_NOT_ALLOWED',
        identity: 'package:collection/collection.dart',
      );
      final payload = jsonObject(delivered['payload']);
      final named = jsonObjects(
        payload['violations'],
      ).singleWhere((row) => row['code'] == 'EXTERNAL_DEPENDENCY_NOT_ALLOWED');
      check(
        named['rule_pointer'] == literalPointer &&
            named['project_id'] == 'app' &&
            named['path'] == 'lib/app/main.dart',
        'Entry attribution: $named',
      );
      check(
        sameJson(named['source_range'], {
          'path': 'lib/app/main.dart',
          'start': {'line': 1, 'column': 1},
          'end': {'line': 1, 'column': 45},
        }),
        'Entry directive range: $named',
      );
    }
  }
  literalSource.writeAsStringSync(originalSource);
  literalPolicy.writeAsStringSync(originalPolicy);
  final inside = p.join(fixtures.path, 'pub/hosted-inside');
  copyTree(Directory(root), Directory(inside));
  final config = jsonObject(
    jsonDecode(
      File(p.join(inside, '.dart_tool/package_config.json')).readAsStringSync(),
    ),
  );
  final entry = jsonObject(
    jsonObjects(config['packages'])
        .firstWhere((e) => e['name'] == 'collection'),
  );
  final uri = Uri.parse(entry['rootUri'] as String);
  check(
    uri.scheme == 'file' &&
        uri.hasAbsolutePath &&
        !uri.hasQuery &&
        !uri.hasFragment &&
        uri.userInfo.isEmpty &&
        !uri.hasPort,
    'Expected absolute package file URI',
  );
  final original = Directory.fromUri(uri);
  final vendor = Directory(p.join(inside, 'lib/app/vendor/collection'));
  vendor.parent.createSync(recursive: true);
  copyTree(original, vendor);
  for (final entity in vendor.listSync(recursive: true, followLinks: false)) {
    if (entity is File && p.basename(entity.path) == 'analysis_options.yaml') {
      entity.writeAsStringSync('{}');
    }
  }
  entry['rootUri'] = '../lib/app/vendor/collection/';
  write(p.join(inside, '.dart_tool/package_config.json'), jsonEncode(config));
  write(
    p.join(inside, 'architecture.yaml'),
    policy('lib').replaceFirst('exclude: []', 'exclude: [lib/app/vendor/]'),
  );
  await invoke(
    'pub-hosted-inside-root',
    inside,
    'external',
    'package:collection/collection.dart',
  );
  final spec = File(p.join(root, 'pubspec.yaml'));
  final originalSpec = spec.readAsStringSync();
  _stageHostedConflict(spec, originalSpec);
  await invoke(
    'pub-version-conflict',
    root,
    'unresolved',
    'package:collection/collection.dart',
    code: 2,
  );
  spec.writeAsStringSync(originalSpec);
  File(p.join(root, 'pubspec.lock')).deleteSync();
  await invoke(
    'pub-missing-lock',
    root,
    'unresolved',
    'package:collection/collection.dart',
    code: 2,
  );
  root = dart('path', 'package:outside_pkg/value.dart');
  // This stock command must acquire and replay the raw native route, whose
  // actual outside package differs from the lexical in-project decoy.
  Directory(p.join(fixtures.path, 'pub', 'route-child')).createSync();
  Directory(p.join(root, 'outside')).createSync();
  final nativeAlias = Link(p.join(root, 'native-alias'))
    ..createSync('../route-child');
  for (final name in ['pubspec.yaml', 'pubspec.lock']) {
    final file = File(p.join(root, name));
    file.writeAsStringSync(
      file.readAsStringSync().replaceFirst(
        '../outside',
        'native-alias/../outside',
      ),
    );
  }
  final nativeResult = await invoke(
    'pub-outside-path',
    root,
    'local',
    'package:outside_pkg/value.dart',
    violation: 'LOCAL_TARGET_OUTSIDE_SCOPE',
  );
  final nativeIdentity = jsonObject(
    jsonObject(nativeResult['payload'])['input_identity'],
  );
  final nativeTarget = File(p.join(fixtures.path, 'pub', 'outside'));
  check(
    jsonObjects(nativeIdentity['aliases']).any(
      (alias) =>
          alias['observed_file_uri'] == '${nativeAlias.uri}/../outside' &&
          alias['canonical_file_uri'] == nativeTarget.uri.toString(),
    ),
    'pub-outside-path: original native route or actual baseline lost',
  );
  check(
    jsonObjects(nativeIdentity['inputs']).any(
      (input) =>
          input['kind'] == 'inventory' &&
          input['presence'] == 'present' &&
          jsonObject(input['location'])['canonical_file_uri'] ==
              nativeTarget.uri.toString(),
    ),
    'pub-outside-path: actual target was not acquired',
  );
  check(
    sameJson(nativeIdentity['changed_inputs'], []),
    'pub-outside-path: stable native replay changed',
  );
  root = p.join(fixtures.path, 'pub/workspace');
  write(
    p.join(root, 'architecture.yaml'),
    policy('packages', 'packages/app, packages/core'),
  );
  write(
    p.join(root, 'packages/app/lib/main.dart'),
    "import 'package:core/value.dart';\n",
  );
  await invoke(
    'pub-workspace-hosted-constraint',
    root,
    'local',
    'package:core/value.dart',
  );
  copyTree(Directory(git), Directory(p.join(fixtures.path, 'pub/git')));
  root = dart('git', 'package:path/path.dart');
  await invoke('pub-pinned-git', root, 'external', 'package:path/path.dart');
  check(results.length == 11, 'Expected all eleven Dart provenance cases');
  stdout.writeln(
    '${results.length} package provenance AOT process checks passed; host-only evidence.',
  );
}

void _stageHostedConflict(File spec, String original) {
  final dependencies = (loadYaml(original) as Map)['dependencies'] as YamlMap;
  final row = dependencies.nodes['collection']!;
  check(
    row.value == fixtureCollectionVersion,
    'Hosted dependency must match the admitted pin',
  );
  _verifyHostedCollection(spec.parent);
  final version = Version.parse(fixtureCollectionVersion);
  final conflict = '^${version.major + 1}.0.0';
  spec.writeAsStringSync(
    original.replaceRange(
      row.span.start.offset,
      row.span.end.offset,
      jsonEncode(conflict),
    ),
  );
  final written =
      ((loadYaml(spec.readAsStringSync()) as YamlMap)['dependencies']
              as YamlMap)['collection']
          as String;
  check(
    written == conflict &&
        written != row.value &&
        !VersionConstraint.parse(written).allows(version),
    'Staged collection dependency must exclude the admitted hosted version',
  );
}

// The admitted dependency is one join across the lock, selected config root, and installed manifest; retain all agreement checks together.
// ignore: halstead-volume
void _verifyHostedCollection(Directory root) {
  final lock = loadYaml(
    File(p.join(root.path, 'pubspec.lock')).readAsStringSync(),
  ) as Map;
  final locked = (lock['packages'] as YamlMap)['collection'] as Map;
  final config = File(p.join(root.path, '.dart_tool', 'package_config.json'));
  final package = jsonObjects(
    jsonObject(jsonDecode(config.readAsStringSync()))['packages'],
  ).singleWhere((entry) => entry['name'] == 'collection');
  final directory = Directory.fromUri(
    config.uri.resolve(package['rootUri'] as String),
  );
  final installed = loadYaml(
    File.fromUri(directory.uri.resolve('pubspec.yaml')).readAsStringSync(),
  ) as Map;
  check(
    locked['source'] == 'hosted' &&
        (locked['description'] as YamlMap)['name'] == 'collection' &&
        locked['version'] == fixtureCollectionVersion &&
        installed['name'] == 'collection' &&
        installed['version'] == fixtureCollectionVersion,
    'Expected the admitted hosted collection dependency, lock and installed manifest',
  );
}
