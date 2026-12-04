import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archway/src/inspection/inspection.dart';
import 'package:archway/src/plan/policy_definition.dart';
import 'package:test/test.dart';

import '../support/json_values.dart';

void main() {
  test(
    'only a MAIN-capable name selector reads a discovered noncandidate',
    () async {
      final (root, policy, discoveredMain) = await _discoveryFixture();
      for (final mainBranch in [_namedMainBranch, null, _unnamedMainBranch]) {
        await policy.writeAsString(jsonEncode(_policy(mainBranch)));
        final reads = <String>[];
        final report = await _inspect(root, discoveredMain, reads);
        expect(report.diagnostics, isEmpty);
        expect(
          jsonObjects(report.payload['violations'])
              .where((row) => row['code'] == 'STRUCTURE_PATH_FORBIDDEN')
              .map((row) => row['path']),
          unorderedEquals([
            'app/lib/source.dart',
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

Map<String, Object?> _policy(Map<String, Object?>? mainBranch) => {
  'version': 1,
  'projects': [
    {
      'id': 'app',
      'adapter': 'dart',
      'package_roots': ['./'],
    },
  ],
  'scope': ['app/'],
  'exclude': <Object?>[],
  'nodes': <Object?>[],
  'external_dependencies': {
    'packages': [
      {'project': 'app', 'root': 'app/'},
    ],
  },
  'structure': {
    'discovery': {
      'workspace': {
        'project': 'app',
        'bindings': ['app/'],
        'scope': ['./'],
        'exclude': <Object?>[],
        'source_roots': ['lib/'],
        'membership': <String, Object?>{},
      },
    },
    'forbidden_paths': [
      {
        'profile': 'workspace',
        'select': [_namedSourceBranch, ?mainBranch],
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
