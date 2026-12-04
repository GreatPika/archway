import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archway/src/inspection/inspection.dart';
import 'package:archway/src/plan/policy_definition.dart';
import 'package:test/test.dart';

import '../support/json_values.dart';
import '../../tool/validation/json_schema.dart';

void main() {
  for (final nativeSegment in [r'native\root', 'cafe\u0301']) {
    test(
      'nonportable native MAIN remains unknown without changing its identity: $nativeSegment',
      () async {
        final temporary = await Directory.systemTemp.createTemp(
          'archway-main-path-',
        );
        final root = await temporary.resolveSymbolicLinks();
        addTearDown(() => temporary.delete(recursive: true));
        final nativeRoot = '$root/retired/$nativeSegment';
        await Directory('$nativeRoot/lib').create(recursive: true);
        await File('$nativeRoot/pubspec.yaml').writeAsString('name: native\n');
        await File('$nativeRoot/lib/api.dart').writeAsString('class Api {}\n');
        if (!Directory('$root/retired')
            .listSync()
            .any((entry) => entry.path == nativeRoot)) {
          markTestSkipped('Host does not expose the planted native spelling.');
          return;
        }
        await Link('$root/allowed').create(nativeRoot);
        await Directory('$root/source').create();
        await File('$root/source/pubspec.yaml').writeAsString(
          "name: source\ndependencies: {native: {path: '../retired/$nativeSegment'}}\n",
        );
        await File('$root/architecture.yaml').writeAsString('''
version: 1
projects: [{id: app, adapter: dart, package_roots: [./]}]
scope: [./]
exclude: []
nodes:
  - {id: owner, responsibility: Proof, owns: [source/, allowed/, retired/], public: [], allows: []}
  - {id: impossible, responsibility: No owned paths, owns: [], public: [], allows: []}
  - {id: unrelated, responsibility: Another branch, owns: [unrelated/], public: [], allows: []}
external_dependencies:
  packages:
    - project: app
      root: source/
      owner: owner
      dependencies:
        constraints:
          native:
            source: path
            roots: [{project: app, root: allowed/}]
            entrypoint: lib/api.dart
    - {project: app, root: allowed/, owner: owner}
structure:
  forbidden_paths:
    - select: [{kind: main, owner: owner, path: {exact: source/pubspec.yaml}}]
    - select: [{kind: main, path: {prefix: ./}}]
      exempt: [source/pubspec.yaml]
    - select: [{kind: main, owner: owner, path: {prefix: ./}}]
      exempt: [source/pubspec.yaml]
    - select: [{kind: main, path: {prefix: unrelated/}}]
    - select: [{kind: main, owner: impossible, path: {prefix: ./}}]
    - select: [{kind: main, owner: unrelated, path: {prefix: ./}}]
''');
        final report = await Inspection(
          startProcess:
              (
                command,
                arguments, {
                required workingDirectory,
                required environment,
              }) async =>
                  throw ProcessException(command, arguments, 'Unavailable SDK'),
        ).check(RepositorySelection(root));
        expect(report.diagnostics, isEmpty);
        expect(
          jsonObjects(report.payload['violations'])
              .where((row) => row['code'] == 'STRUCTURE_PATH_FORBIDDEN')
              .map((row) => (row['rule_pointer'], row['path'])),
          [('/structure/forbidden_paths/0', 'source/pubspec.yaml')],
        );
        expect(
          jsonObjects(report.payload['unknowns'])
              .where(
                (row) =>
                    (row['rule_pointer'] as String?)?.startsWith(
                      '/structure/forbidden_paths/',
                    ) ??
                    false,
              )
              .map((row) => (row['rule_pointer'], row['code'], row['path'])),
          unorderedEquals([
            ('/structure/forbidden_paths/1', 'STRUCTURE_UNAVAILABLE', null),
            ('/structure/forbidden_paths/2', 'STRUCTURE_UNAVAILABLE', null),
          ]),
        );
        final schemaDocument = jsonObject(
          jsonDecode(
            File('contracts/json/public-result.schema.json').readAsStringSync(),
          ),
        );
        final diagnosticSchema = ContractSchema({
          r'$schema': schemaDocument[r'$schema'],
          r'$defs': schemaDocument[r'$defs'],
          r'$ref': r'#/$defs/diagnostic',
        });
        for (final family in [
          'violations',
          'unknowns',
          'warnings',
          'tool_errors',
        ]) {
          for (final diagnostic in jsonObjects(report.payload[family])) {
            expect(
              diagnosticSchema.errors(diagnostic),
              isEmpty,
              reason: '$family: $diagnostic',
            );
          }
        }
        final identity = jsonObject(report.payload['input_identity']);
        expect(identity['rechecked'], true);
        expect(identity['changed_inputs'], isEmpty);
        expect(
          jsonObjects(identity['inputs'])
              .map((row) => jsonObject(row['location'])['canonical_file_uri']),
          contains(File('$nativeRoot/pubspec.yaml').uri.toString()),
        );
      },
      skip: Platform.isWindows
          ? 'Requires literal POSIX filename spelling and symlinks.'
          : false,
    );
  }

  test(
    'a refused MAIN route cannot become a qualified positive after conflict',
    () async {
      final temporary = await Directory.systemTemp.createTemp(
        'archway-refusal-',
      );
      final root = await temporary.resolveSymbolicLinks();
      addTearDown(() => temporary.delete(recursive: true));
      final blocked = File('$root/blocked');
      await blocked.writeAsString('The original route stops at this file.');
      await Directory('$root/stable/lib').create(recursive: true);
      await File('$root/stable/pubspec.yaml').writeAsString('name: stable\n');
      await File('$root/architecture.yaml').writeAsString('''
version: 1
projects: [{id: app, adapter: dart, package_roots: [./]}]
scope: []
exclude: []
nodes: []
external_dependencies:
  packages: [{project: app, root: blocked/}, {project: app, root: stable/}]
structure:
  discovery:
    selected:
      project: app
      bindings: [blocked/, stable/]
      scope: []
      exclude: []
      source_roots: [lib/]
  forbidden_paths:
    - select: [{kind: main, path: {exact: blocked/pubspec.yaml}}]
    - select: [{kind: main, path: {exact: stable/pubspec.yaml}}]
''');
      final report = await runZoned(
        () => Inspection(
          startProcess:
              (
                command,
                arguments, {
                required workingDirectory,
                required environment,
              }) async =>
                  throw ProcessException(command, arguments, 'Unavailable SDK'),
        ).check(RepositorySelection(root)),
        zoneValues: {
          #archwayBeforeProjectInspection: (String _) {
            blocked.deleteSync();
            Directory('${blocked.path}/lib').createSync(recursive: true);
            File('${blocked.path}/pubspec.yaml')
                .writeAsStringSync('name: blocked\n');
          },
        },
      );
      expect(report.diagnostics, isEmpty);
      expect(
        jsonObjects(report.payload['violations'])
            .where((row) => row['code'] == 'STRUCTURE_PATH_FORBIDDEN')
            .map((row) => (row['path'], row['rule_pointer'])),
        [('stable/pubspec.yaml', '/structure/forbidden_paths/1')],
      );
      expect(
        jsonObjects(report.payload['unknowns'])
            .where(
              (row) => row['rule_pointer'] == '/structure/forbidden_paths/0',
            )
            .map((row) => (row['code'], row['path'])),
        [('STRUCTURE_UNAVAILABLE', 'blocked/pubspec.yaml')],
      );
      final identity = jsonObject(report.payload['input_identity']);
      expect(identity['rechecked'], true);
      expect(
        jsonObjects(identity['changed_inputs']).map((row) => row['path']),
        contains('blocked'),
      );
      expect(
        jsonObjects(identity['changed_inputs']).map((row) => row['path']),
        isNot(contains('blocked/pubspec.yaml')),
      );
    },
  );

  test(
    'only a MAIN-capable name selector reads a discovered noncandidate',
    () async {
      final (root, policy, discoveredMain) = await _discoveryFixture();
      for (final (mainBranch, sources) in [
        (_namedMainBranch, true),
        (null, true),
        (_unnamedMainBranch, true),
        (_namedMainBranch, false),
      ]) {
        await policy.writeAsString(
          jsonEncode(_policy(mainBranch, sources: sources)),
        );
        final reads = <String>[];
        final report = await _inspect(root, discoveredMain, reads);
        expect(report.diagnostics, isEmpty);
        expect(
          jsonObjects(report.payload['violations'])
              .where((row) => row['code'] == 'STRUCTURE_PATH_FORBIDDEN')
              .map((row) => row['path']),
          unorderedEquals([
            if (sources) 'app/lib/source.dart',
            if (mainBranch != null) 'retired/pubspec.yaml',
          ]),
        );
        expect(
          reads,
          mainBranch == _namedMainBranch ? contains('sync completed') : isEmpty,
          reason: '${mainBranch ?? 'source-only rule'}',
        );
      }
    },
  );
}

Future<(String, File, File)> _discoveryFixture() async {
  final temporary = await Directory.systemTemp.createTemp('archway-forbidden-');
  final root = await temporary.resolveSymbolicLinks();
  addTearDown(() => temporary.delete(recursive: true));
  final rootUri = Directory(root).uri;
  final discoveredMain = File.fromUri(rootUri.resolve('retired/pubspec.yaml'));
  await discoveredMain.create(recursive: true);
  await discoveredMain.writeAsString('name: retired\n');
  final appMain = File.fromUri(rootUri.resolve('app/pubspec.yaml'));
  await appMain.create(recursive: true);
  await appMain.writeAsString('name: app\n');
  await File.fromUri(rootUri.resolve('app/lib/source.dart'))
      .create(recursive: true);
  return (
    root,
    File.fromUri(rootUri.resolve('architecture.yaml')),
    discoveredMain,
  );
}

const _namedSourceBranch = {
  'kind': 'source',
  'package_name': 'app',
  'path': {'exact': 'app/lib/source.dart'},
};

const _unnamedMainBranch = {
  'kind': 'main',
  'path': {'exact': 'retired/pubspec.yaml'},
};

const _namedMainBranch = {
  'package_name': 'retired',
  'path': {'exact': 'retired/pubspec.yaml'},
};

Map<String, Object?> _policy(
  Map<String, Object?>? mainBranch, {
  bool sources = true,
}) => {
  'version': 1,
  'projects': [
    {
      'id': 'app',
      'adapter': 'dart',
      'package_roots': ['./'],
    },
  ],
  'scope': [if (sources) 'app/'],
  'exclude': <Object?>[],
  'nodes': <Object?>[],
  'external_dependencies': {
    'packages': [
      if (sources) {'project': 'app', 'root': 'app/'},
    ],
  },
  'structure': {
    'discovery': {
      'workspace': {
        'project': 'app',
        'bindings': [if (sources) 'app/'],
        'scope': [sources ? './' : 'retired/'],
        'exclude': <Object?>[],
        'source_roots': ['lib/'],
        'membership': <String, Object?>{},
      },
    },
    'forbidden_paths': [
      {
        'profile': 'workspace',
        'select': [if (sources) _namedSourceBranch, ?mainBranch],
      },
    ],
  },
};

Future<Report> _inspect(String root, File discoveredMain, List<String> reads) {
  final nativeZone = Zone.current;
  return IOOverrides.runZoned(
    () => Inspection(
      startProcess: (
        command,
        arguments, {
        required workingDirectory,
        required environment,
      }) async => throw ProcessException(command, arguments, 'Unavailable SDK'),
    ).check(RepositorySelection(root)),
    createFile: (path) => path == discoveredMain.path
        ? _ReadTraceFile(discoveredMain, reads)
        : nativeZone.run(() => File(path)),
  );
}

class _ReadTraceFile implements File {
  final File native;
  final List<String> reads;
  _ReadTraceFile(this.native, this.reads);

  @override
  String get path => native.path;

  @override
  Uri get uri => native.uri;

  @override
  String resolveSymbolicLinksSync() => native.resolveSymbolicLinksSync();

  @override
  Future<String> resolveSymbolicLinks() => native.resolveSymbolicLinks();

  @override
  Uint8List readAsBytesSync() {
    reads.add('sync attempted');
    final bytes = native.readAsBytesSync();
    reads.add('sync completed');
    return bytes;
  }

  @override
  Future<Uint8List> readAsBytes() async {
    reads.add('async attempted');
    final bytes = await native.readAsBytes();
    reads.add('async completed');
    return bytes;
  }

  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
