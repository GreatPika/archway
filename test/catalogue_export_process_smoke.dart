// Installed catalogue/export framing, safety, pagination and ordinary file output.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

import '../tool/validation/json_schema.dart';
import '../tool/validation/json_values.dart';
import 'support/json_values.dart';
import 'support/process_support.dart';

Future<void> main(List<String> arguments) async {
  if (arguments.length != 1) {
    stderr.writeln(
      'Usage: dart run test/catalogue_export_process_smoke.dart <executable>',
    );
    exitCode = 64;
    return;
  }
  final probe = _CatalogueProbe(
    File(arguments.single).resolveSymbolicLinksSync(),
  );
  try {
    await probe.checkEmptyPlan();
    // Prepare one graph for pagination and diagram export.
    probe.prepareCatalogueGraph();
    await probe.checkCataloguePages();
    final diagram = await probe.checkDiagram();
    await _checkFileOutputs(probe, diagram);
    await _checkConcurrentPublication(probe, diagram);
    await _checkRefusalTransport(probe);
  } finally {
    probe.dispose();
  }
  stdout.writeln(
    '${probe.count} native AOT catalogue/export/schema/safety cases passed',
  );
}

class _CatalogueProbe {
  _CatalogueProbe(this.executable);
  final String executable;
  final base = Directory(
    Directory.systemTemp
        .createTempSync('archway-export-')
        .resolveSymbolicLinksSync(),
  );
  final contracts = Directory.fromUri(
    Platform.script.resolve('../contracts/json/'),
  );
  late final root = Directory(p.join(base.path, 'root café'))..createSync();
  late final cwd = Directory(p.join(base.path, 'other cwd'))..createSync();
  late final policy = at('architecture.yaml');
  late final public = _schema(contracts, 'public-result');
  late final export = _schema(contracts, 'export-diagnostics');
  late final environment = {
    ...Platform.environment,
    'PATH': p.join(cwd.path, 'no-runtime-here'),
  };
  int count = 0;
  File at(String name) => File(p.join(root.path, name));
  Future<CapturedProcess> capture(
    List<String> args, {
    String? directory,
    Map<String, String>? env,
  }) => runProcess(
    [executable, ...args],
    timeout: const Duration(seconds: 10),
    workingDirectory: directory,
    environment: env ?? Platform.environment,
  );

  // One invocation verifies stdout, stderr, exit status, and the schema before publishing captured output.
  // ignore: source-lines-of-code, halstead-volume
  Future<CapturedProcess> invoke(List<String> args, int expected) async {
    final result = await capture(
      ['--root', root.path, ...args],
      directory: cwd.path,
      env: environment,
    );
    _check(result.exitCode == expected, '$args: $result');
    if (args.first == 'export') {
      if (expected != 0) {
        _check(result.stdout.isEmpty, '$args: unexpected stdout');
      }
      if (result.stderr.isNotEmpty) {
        _check(
          result.stderr.where((byte) => byte == 10).length == 1 &&
              result.stderr.last == 10,
          '$args: expected one export JSON line',
        );
        _validate(export, result.stderr);
        final value = _decoded(result.stderr);
        _check(value['exit_code'] == expected, '$args: envelope exit mismatch');
        _check(
          sameJson(value['tool_versions'], {
            'archway': jsonObject(value['tool_versions'])['archway'],
            'projects': <Object?>[],
          }),
          '$args: unexpected export version metadata',
        );
      }
    } else {
      _check(result.stderr.isEmpty, '$args: unexpected stderr');
      _check(
        result.stdout.where((byte) => byte == 10).length == 1 &&
            result.stdout.last == 10,
        '$args: expected one public JSON line',
      );
      _validate(public, result.stdout);
      _check(
        _decoded(result.stdout)['exit_code'] == expected,
        '$args: envelope exit mismatch',
      );
    }
    count++;
    return result;
  }

  Future<void> checkEmptyPlan() async {
    policy.writeAsBytesSync(
      File(p.join(contracts.path, 'fixtures/policy-empty.json'))
          .readAsBytesSync(),
    );
    final empty = await invoke(['export', '--format', 'mermaid'], 0);
    _check(
      utf8.decode(empty.stdout).endsWith('flowchart LR\n'),
      'Empty diagram',
    );
    _check(
      empty.stderr.isEmpty,
      'Empty policy diagnostics',
    );
    _check(
      sameJson(_decoded((await invoke(['node'], 0)).stdout)['payload'], {
        'mode': 'catalogue',
        'nodes': <Object?>[],
        'total': 0,
        'omitted': 0,
        'offset': 0,
        'limit': null,
      }),
      'Empty catalogue',
    );
  }

  void prepareCatalogueGraph() {
    String nodeId(int index) => 'n${index.toString().padLeft(4, '0')}';
    final nodes = [
      for (var i = 0; i < 1001; i++)
        {
          'id': nodeId(i),
          'responsibility': 'Node $i',
          'owns': <Object?>[],
          'public': <Object?>[],
          'allows': [nodeId((i + 1) % 1001)],
        },
    ];
    policy.writeAsStringSync(
      jsonEncode({
        'version': 4,
        'subsystems': <Object?>[],
        'projects': [
          {
            'id': 'app',
            'adapter': 'dart',
            'package_roots': ['./'],
          },
        ],
        'scope': <Object?>[],
        'exclude': <Object?>[],
        'nodes': nodes.reversed.toList(),
      }),
    );
  }

  // Catalogue identity, policy hash and page boundaries use the same written policy.
  // ignore: source-lines-of-code, halstead-volume
  Future<void> checkCataloguePages() async {
    final catalogue = _decoded((await invoke(['node'], 0)).stdout);
    _check(
      jsonObjects(jsonObject(catalogue['payload'])['nodes']).length == 1001 &&
          jsonObject(catalogue['payload'])['omitted'] == 0,
      'Catalogue must retain all 1001 nodes',
    );
    _check(
      jsonObjects(jsonObject(catalogue['payload'])['nodes'])[0]['id'] ==
          'n0000',
      'First sorted node',
    );
    _check(
      jsonObjects(jsonObject(catalogue['payload'])['nodes']).last['id'] ==
          'n1000',
      'Last sorted node',
    );
    _check(
      catalogue['policy_hash'] ==
          'sha256:${sha256.convert(policy.readAsBytesSync())}',
      'Hash must identify the written policy bytes',
    );
    for (final (offset, limit, returned) in [
      (1, 2, 2),
      (1000, 8, 1),
      (1002, 1, 0),
      (1, 9223372036854775807, 1000),
      (9223372036854775807, 9223372036854775807, 0),
    ]) {
      final page = _decoded(
        (await invoke([
          'node',
          '--offset=$offset',
          '--limit=$limit',
        ], 0)).stdout,
      )['payload'];
      _check(
        sameJson(
          [
            jsonObject(page)['total'],
            jsonObject(page)['omitted'],
            jsonObject(page)['offset'],
            jsonObject(page)['limit'],
          ],
          [1001, 1001 - returned, offset, limit],
        ),
        'Pagination totals: $offset/$limit',
      );
      _check(
        jsonObjects(jsonObject(page)['nodes']).length == returned,
        'Pagination node count: $offset/$limit',
      );
    }
  }

  Future<List<int>> checkDiagram() async {
    final diagram = await invoke(['export', '--format', 'mermaid'], 0);
    final text = utf8.decode(diagram.stdout);
    _check(
      ' --> '.allMatches(text).length == 1001 &&
          '["'.allMatches(text).length == 1001,
      'Diagram must retain all edges and node labels',
    );
    _check(text.contains('n1000 --> n0\n'), 'Cycle-closing diagram edge');
    _check(
      sameJson(
        (await invoke(['export', '--format=mermaid'], 0)).stdout,
        diagram.stdout,
      ),
      'Equivalent format spelling changed diagram bytes',
    );
    _check(
      jsonObjects(_decoded(diagram.stderr)['diagnostics'])[0]['code'] ==
          'POLICY_CYCLE',
      'Cycle warning',
    );
    return diagram.stdout;
  }

  void dispose() => base.deleteSync(recursive: true);
}

// The output-admission matrix binds create/conflict/overwrite, alias and nonregular refusals to one diagram baseline and independent no-effects witnesses.
// ignore: source-lines-of-code, halstead-volume, maintainability-index
Future<void> _checkFileOutputs(_CatalogueProbe probe, List<int> diagram) async {
  final fileArgs = ['export', '--format', 'mermaid', '--out', 'graph.mmd'];
  await probe.invoke(fileArgs, 0);
  _check(
    sameJson(probe.at('graph.mmd').readAsBytesSync(), diagram),
    'Created diagram bytes',
  );
  await probe.invoke(fileArgs, 2);
  _check(
    sameJson(probe.at('graph.mmd').readAsBytesSync(), diagram),
    'Conflict changed output',
  );
  await probe.invoke([...fileArgs, '--overwrite'], 0);
  _check(
    sameJson(probe.at('graph.mmd').readAsBytesSync(), diagram),
    'Overwritten diagram bytes',
  );
  final link = Link(probe.at('link.mmd').path)..createSync('missing-target');
  final conflict = await probe.invoke([
    'export',
    '--format',
    'mermaid',
    '--out',
    'link.mmd',
  ], 2);
  _check(
    jsonObjects(_decoded(conflict.stderr)['diagnostics']).last['code'] ==
        'EXPORT_TARGET_EXISTS',
    'Dangling link conflict: ${utf8.decode(conflict.stderr)}',
  );
  _check(
    link.existsSync() && !probe.at('missing-target').existsSync(),
    'Dangling link was altered',
  );
  await probe.invoke([
    'export',
    '--format',
    'mermaid',
    '--out',
    'missing/graph.mmd',
  ], 2);
  final outside = Directory(p.join(probe.base.path, 'outside'))..createSync();
  Link(probe.at('escape').path).createSync(outside.path);
  final old = File(p.join(outside.path, 'old.mmd'))
    ..writeAsStringSync('outside work');
  for (final (name, flags) in [
    ('new.mmd', <String>[]),
    ('old.mmd', ['--overwrite']),
  ]) {
    await probe.invoke([
      'export',
      '--format',
      'mermaid',
      '--out',
      'escape/$name',
      ...flags,
    ], 2);
  }
  _check(
    !File(p.join(outside.path, 'new.mmd')).existsSync(),
    'Created output outside root',
  );
  _check(
    sameJson(old.readAsBytesSync(), utf8.encode('outside work')),
    'Overwrote outside work',
  );
  Directory(probe.at('nested').path).createSync();
  final rootAlias = Link(p.join(probe.base.path, 'selected-root-link'))
    ..createSync(probe.root.path);
  final selected = await probe.capture([
    '--root',
    rootAlias.path,
    'export',
    '--format',
    'mermaid',
    '--out',
    'nested/graph.mmd',
  ], env: probe.environment);
  _check(
    selected.exitCode == 0 && selected.stdout.isEmpty,
    'Selected root alias transport: $selected',
  );
  _validate(probe.export, selected.stderr);
  _check(
    sameJson(probe.at('nested/graph.mmd').readAsBytesSync(), diagram),
    'Selected alias output bytes',
  );
  probe.count++;
  final directory = Directory(probe.at('directory.mmd').path)..createSync();
  await probe.invoke([
    'export',
    '--format',
    'mermaid',
    '--out',
    'directory.mmd',
    '--overwrite',
  ], 2);
  _check(directory.existsSync(), 'Nonregular output directory was replaced');
  if (!Platform.isWindows) {
    final pipe = probe.at('pipe.mmd');
    final created = await Process.run('mkfifo', [pipe.path]);
    _check(created.exitCode == 0, 'Cannot prepare FIFO: ${created.stderr}');
    try {
      // Without the pre-open type check this write hangs waiting for a reader.
      await probe.invoke([
        'export',
        '--format',
        'mermaid',
        '--out',
        'pipe.mmd',
        '--overwrite',
      ], 2);
    } finally {
      pipe.deleteSync();
    }
  }
}

Future<void> _checkConcurrentPublication(
  _CatalogueProbe probe,
  List<int> diagram,
) async {
  final outcomes = await Future.wait([
    for (var i = 0; i < 8; i++)
      probe.capture([
        '--root',
        probe.root.path,
        'export',
        '--format',
        'mermaid',
        '--out',
        'race.mmd',
      ], env: probe.environment),
  ]);
  final codes = outcomes.map((result) => result.exitCode).toList()..sort();
  _check(
    sameJson(codes, [0, 2, 2, 2, 2, 2, 2, 2]),
    'Race must have exactly one winner: $codes',
  );
  _check(
    sameJson(probe.at('race.mmd').readAsBytesSync(), diagram),
    'Racing loser truncated winner',
  );
  for (final outcome in outcomes) {
    _check(outcome.stdout.isEmpty, 'Race emitted stdout');
    _validate(probe.export, outcome.stderr);
  }
  probe.count += 8;
}

// Usage, policy and root admission must select the right envelope and preserve output before any rendering or publication effects.
// ignore: source-lines-of-code, halstead-volume
Future<void> _checkRefusalTransport(_CatalogueProbe probe) async {
  for (final args in [
    ['export'],
    ['export', '--format', 'json'],
    ['export', '--format', 'mermaid', '--overwrite'],
    ['export', '--format', 'mermaid', '--out', '../outside'],
    ['node', '--limit', '0'],
    ['node', '--offset', '-1'],
  ]) {
    await probe.invoke(args, 64);
  }
  probe.policy.writeAsStringSync('[');
  final invalid = await probe.invoke([
    'export',
    '--format',
    'mermaid',
    '--out',
    'invalid.mmd',
  ], 2);
  final value = _decoded(invalid.stderr);
  _check(
    value['status'] == 'invalid_policy' && value['policy_hash'] != null,
    'Malformed policy retains hash',
  );
  _check(
    !probe.at('invalid.mmd').existsSync(),
    'Malformed policy created output',
  );
  probe.policy.deleteSync();
  _check(
    _decoded(
          (await probe.invoke(['export', '--format', 'mermaid'], 2)).stderr,
        )['status'] ==
        'error',
    'Missing policy status',
  );
  final missing = await probe.capture([
    '--root',
    probe.at('missing').path,
    'export',
    '--format',
    'mermaid',
  ]);
  _check(
    missing.exitCode == 64 && missing.stdout.isEmpty,
    'Missing root transport: $missing',
  );
  _validate(probe.export, missing.stderr);
  _check(
    sameJson(_decoded(missing.stderr)['payload'], {
      'format': 'mermaid',
      'out': null,
    }),
    'Missing root payload',
  );
  probe.count++;
}

ContractSchema _schema(Directory contracts, String name) => ContractSchema(
  jsonObject(
    jsonDecode(
      File(p.join(contracts.path, '$name.schema.json')).readAsStringSync(),
    ),
  ),
);

Map<String, Object?> _decoded(List<int> bytes) =>
    jsonObject(jsonDecode(utf8.decode(bytes)));

void _validate(ContractSchema schema, List<int> bytes) {
  final errors = schema.errors(_decoded(bytes));
  _check(errors.isEmpty, 'Invalid schema: $errors');
}

void _check(bool valid, String message) {
  if (!valid) throw StateError(message);
}
