import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:archway/src/cli/cli.dart';
import 'package:archway/src/plan/policy_definition.dart';
import 'package:archway/src/plan/policy_loader.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import 'support/json_values.dart';

// Catalogue pagination and export output scenarios stay together at their CLI proof owner.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index
void main() {
  test(
    'CLI maximum pagination retains exact metadata and JSON transport',
    () async {
      final root = await graphRoot();
      const maximum = 9223372036854775807;
      for (final (offset, payload) in [
        (
          1,
          {
            'mode': 'catalogue',
            'nodes': [
              {'id': 'core', 'responsibility': 'Core', 'owns_count': 1},
              {'id': 'leaf', 'responsibility': 'Leaf', 'owns_count': 0},
            ],
            'total': 3,
            'omitted': 1,
            'offset': 1,
            'limit': maximum,
          },
        ),
        (
          maximum,
          {
            'mode': 'catalogue',
            'nodes': <Object?>[],
            'total': 3,
            'omitted': 3,
            'offset': maximum,
            'limit': maximum,
          },
        ),
      ]) {
        final result = await run(root, [
          'node',
          '--offset',
          '$offset',
          '--limit',
          '9223372036854775807',
        ]);
        expect(result.$1, 0);
        expect(result.$3, '');
        final value = jsonObject(jsonDecode(result.$2));
        expect(value['payload'], payload, reason: 'offset $offset');
      }
    },
  );
  test(
    'CLI catalogue exposes full and explicitly paginated payloads',
    () async {
      final root = await graphRoot();
      final full = await run(root, ['node']);
      expect(full.$1, 0);
      expect(full.$3, '');
      final value = jsonObject(jsonDecode(full.$2));
      expect(value['policy_hash'], matches(r'^sha256:[0-9a-f]{64}$'));
      expect(value['payload'], {
        'mode': 'catalogue',
        'nodes': [
          {'id': 'app', 'responsibility': 'App', 'owns_count': 1},
          {'id': 'core', 'responsibility': 'Core', 'owns_count': 1},
          {'id': 'leaf', 'responsibility': 'Leaf', 'owns_count': 0},
        ],
        'total': 3,
        'omitted': 0,
        'offset': 0,
        'limit': null,
      });
      final page = await run(root, ['node', '--limit=1', '--offset', '1']);
      expect(page.$1, 0);
      expect(jsonObject(jsonDecode(page.$2))['payload'], {
        'mode': 'catalogue',
        'nodes': [
          {'id': 'core', 'responsibility': 'Core', 'owns_count': 1},
        ],
        'total': 3,
        'omitted': 2,
        'offset': 1,
        'limit': 1,
      });
      final beyond = await run(root, ['node', '--offset', '99']);
      expect(beyond.$1, 0);
      expect(beyond.$3, '');
      expect(jsonObject(jsonDecode(beyond.$2))['payload'], {
        'mode': 'catalogue',
        'nodes': <Object?>[],
        'total': 3,
        'omitted': 3,
        'offset': 99,
        'limit': null,
      });
    },
  );
  test(
    'export is deterministic pure declared Mermaid with no runtime',
    () async {
      final root = await graphRoot();
      final hash = (await loadPlan(RepositorySelection(root.path))).policyHash;
      final result = await run(root, ['export', '--format=mermaid']);
      expect(result.$1, 0);
      expect(result.$3, '');
      expect(
        result.$2,
        '%% Declared policy permissions\n'
        '%% Policy hash: $hash\n'
        'flowchart LR\n'
        '  n0["app: App"]\n'
        '  n1["core: Core"]\n'
        '  n2["leaf: Leaf"]\n'
        '  n0 --> n1\n'
        '  n1 --> n2\n',
      );
      expect(await run(root, ['export', '--format', 'mermaid']), result);
      final file = File('${root.path}/architecture.yaml');
      final policy = jsonObject(jsonDecode(await file.readAsString()));
      for (final subsystems in <List<Object?>>[
        [],
        [
          {'id': 'group', 'responsibility': 'Group'},
        ],
      ]) {
        policy.addAll({'version': 2, 'subsystems': subsystems});
        await file.writeAsString(jsonEncode(policy));
        final v2hash = (await loadPlan(RepositorySelection(root.path)))
            .policyHash;
        final expected = result.$2
            .replaceFirst(
              'Declared policy permissions',
              'Declared allows before layer restrictions',
            )
            .replaceFirst('$hash', '$v2hash');
        expect(await run(root, ['export', '--format=mermaid']), (
          0,
          expected,
          '',
        ));
        final output = 'v2-${subsystems.length}.mmd';
        expect(
          await run(root, ['export', '--format=mermaid', '--out', output]),
          (0, '', ''),
        );
        expect(await File('${root.path}/$output').readAsString(), expected);
      }
      final modules = jsonObjects(policy['nodes']);
      for (final module in modules.where((m) => m['id'] != 'leaf')) {
        module['parent'] = 'group';
      }
      policy['subsystems'] = [
        {
          'id': 'group',
          'responsibility': 'Group',
          'layers': [
            {
              'id': 'first',
              'members': ['core'],
            },
            {
              'id': 'last',
              'members': ['app'],
            },
          ],
        },
      ];
      await file.writeAsString(jsonEncode(policy));
      final layered = await loadPlan(RepositorySelection(root.path));
      expect(layered.plan?.allows('app', 'core').reason, 'layer_not_allowed');
      expect(await run(root, ['export', '--format=mermaid']), (
        0,
        result.$2
            .replaceFirst(
              'Declared policy permissions',
              'Declared allows before layer restrictions',
            )
            .replaceFirst('$hash', '${layered.policyHash}'),
        '',
      ));
      policy['subsystems'] = [
        {'id': 'group', 'responsibility': 'Group', 'parent': 'group'},
      ];
      await file.writeAsString(jsonEncode(policy));
      final invalid = await run(root, [
        'export',
        '--format=mermaid',
        '--out',
        'blocked.mmd',
      ]);
      expect(invalid.$1, 2);
      expect(invalid.$2, isEmpty);
      expect(
        jsonObjects(jsonObject(jsonDecode(invalid.$3))['diagnostics'])
            .single['code'],
        'SUBSYSTEM_PARENT_CYCLE',
      );
      expect(await File('${root.path}/blocked.mmd').exists(), false);
    },
  );
  test(
    'export escapes user labels and renders cycle warnings separately',
    () async {
      for (final (responsibility, body) in [
        (
          'App',
          'flowchart LR\n'
              '  n0["app: App"]\n'
              '  n1["core: Core"]\n'
              '  n2["leaf: Leaf"]\n'
              '  n0 --> n1\n'
              '  n1 --> n2\n'
              '  n2 --> n0\n',
        ),
        (
          '"<>[]&;#\n%%{x} café 😀',
          'flowchart LR\n'
              '  n0["app: #34;#60;#62;#91;#93;#38;#59;#35;#10;#37;#37;#123;x#125; caf#233; #128512;"]\n'
              '  n1["core: Core"]\n'
              '  n2["leaf: Leaf"]\n'
              '  n0 --> n1\n'
              '  n1 --> n2\n'
              '  n2 --> n0\n',
        ),
      ]) {
        final root = await graphRoot();
        final file = File('${root.path}/architecture.yaml');
        final policy = jsonObject(jsonDecode(await file.readAsString()));
        jsonObjects(policy['nodes'])[0]['allows'] = ['app'];
        jsonObjects(policy['nodes'])[2]['responsibility'] = responsibility;
        await file.writeAsString(jsonEncode(policy));
        final result = await run(root, ['export', '--format', 'mermaid']);
        expect(result.$1, 0);
        expect(
          result.$2.split('\n').skip(2).join('\n'),
          body,
          reason: responsibility,
        );
        final diagnostics = jsonObject(jsonDecode(result.$3));
        expect(diagnostics['command'], 'export');
        expect(diagnostics['status'], 'ok');
        expect(diagnostics['exit_code'], 0);
        expect(diagnostics['payload'], {'format': 'mermaid', 'out': null});
        expect(
          jsonObjects(diagnostics['diagnostics'])
              .map((d) => d['code'])
              .toList(),
          ['POLICY_CYCLE'],
        );
        expect(result.$3.split('\n'), hasLength(2));
      }
    },
  );
  test('export usage retains recognized format and normalized output without writes', () async {
    final root = await graphRoot();
    final result = await run(root, [
      'export',
      '--format',
      'mermaid',
      '--out',
      './graph.mmd',
      '--bogus',
    ]);
    expect(result.$1, 64);
    expect(result.$2, '');
    final value = jsonObject(jsonDecode(result.$3));
    expect(value['payload'], {'format': 'mermaid', 'out': 'graph.mmd'});
    expect(value['policy_hash'], isNull);
    expect(jsonObjects(value['diagnostics'])[0]['code'], 'USAGE_ERROR');
    expect(await File('${root.path}/graph.mmd').exists(), false);
  });
  test(
    'file export exclusively creates output and requires explicit overwrite',
    () async {
      final runnerTemp = Platform.environment['RUNNER_TEMP'];
      final temporary = await graphRoot(
        base: Platform.isWindows && runnerTemp != null
            ? Directory(runnerTemp)
            : null,
      );
      final root = Directory(await temporary.resolveSymbolicLinks());
      print('OVERWRITE_TEST_ROOT=${root.path}');
      final expected = (await run(root, ['export', '--format', 'mermaid'])).$2;
      final args = ['export', '--format', 'mermaid', '--out', './graph.mmd'];
      expect(await run(root, args), (0, '', ''));
      final file = File('${root.path}/graph.mmd');
      expect(await file.readAsString(), expected);
      await file.writeAsString('keep this');
      final conflict = await run(root, args);
      expect(conflict.$1, 2);
      expect(conflict.$2, '');
      expect(
        jsonObjects(
          jsonObject(jsonDecode(conflict.$3))['diagnostics'],
        )[0]['code'],
        'EXPORT_TARGET_EXISTS',
        reason: conflict.$3,
      );
      expect(jsonObject(jsonDecode(conflict.$3))['payload'], {
        'format': 'mermaid',
        'out': 'graph.mmd',
      });
      expect(await file.readAsString(), 'keep this');
      expect(await run(root, [...args, '--overwrite']), (0, '', ''));
      final directory = Directory('${root.path}/directory.mmd')..createSync();
      final linkedFile = File('${root.path}/linked-target.mmd')
        ..writeAsStringSync('keep linked work');
      final live = Link('${root.path}/live.mmd')
        ..createSync('linked-target.mmd');
      final dangling = Link('${root.path}/dangling.mmd')
        ..createSync('absent-target.mmd');
      for (final entry in [directory.path, live.path, dangling.path]) {
        final rejected = await run(root, [
          'export',
          '--format',
          'mermaid',
          '--out',
          p.basename(entry),
        ]);
        expect(rejected.$1, 2, reason: rejected.$3);
        expect(rejected.$2, '');
        expect(
          jsonObjects(
            jsonObject(jsonDecode(rejected.$3))['diagnostics'],
          )[0]['code'],
          'EXPORT_TARGET_EXISTS',
          reason: rejected.$3,
        );
      }
      expect(directory.existsSync(), isTrue);
      expect(live.targetSync(), 'linked-target.mmd');
      expect(dangling.targetSync(), 'absent-target.mmd');
      expect(File('${root.path}/absent-target.mmd').existsSync(), isFalse);
      expect(linkedFile.readAsStringSync(), 'keep linked work');
      expect(await file.readAsString(), expected);
    },
  );
  test('file export exclusively creates output through existing child directories', () async {
    final runnerTemp = Platform.environment['RUNNER_TEMP'];
    final temporary = await graphRoot(
      base: Platform.isWindows && runnerTemp != null
          ? Directory(runnerTemp)
          : null,
    );
    // Isolate directory traversal from aliases such as macOS /var -> /private.
    final root = Directory(await temporary.resolveSymbolicLinks());
    print('NESTED_EXPORT_TEST_ROOT=${root.path}');
    final directory = await Directory('${root.path}/nested/deeper')
        .create(recursive: true);
    final stdoutExport = await run(root, ['export', '--format', 'mermaid']);
    expect(stdoutExport.$1, 0, reason: stdoutExport.$3);
    expect(stdoutExport.$3, '');
    final result = await run(root, [
      'export',
      '--format',
      'mermaid',
      '--out',
      'nested/deeper/graph.mmd',
    ]);
    expect(result, (0, '', ''), reason: result.$3);
    expect(
      await File('${directory.path}/graph.mmd').readAsString(),
      stdoutExport.$2,
    );
    expect(await File('${root.path}/graph.mmd').exists(), false);
  });
  test(
    'ordinary overwrite preserves existing hardlink path semantics',
    () async {
      final root = await graphRoot();
      final expected = (await run(root, ['export', '--format', 'mermaid'])).$2;
      final original = File('${root.path}/original.mmd');
      await original.writeAsString('old');
      final destination = File('${root.path}/graph.mmd').absolute.path;
      final systemRoot = Platform.environment['SystemRoot'];
      if (Platform.isWindows) expect(systemRoot, isNotNull);
      final linked = Platform.isWindows
          ? await Process.run('$systemRoot/System32/fsutil.exe', [
              'hardlink',
              'create',
              destination,
              original.absolute.path,
            ])
          : await Process.run('ln', [original.path, destination]);
      expect(linked.exitCode, 0, reason: linked.stderr.toString());
      expect(
        await run(root, [
          'export',
          '--format',
          'mermaid',
          '--out',
          'graph.mmd',
          '--overwrite',
        ]),
        (0, '', ''),
      );
      expect(await original.readAsString(), expected);
      expect(await File('${root.path}/graph.mmd').readAsString(), expected);
    },
  );
  test(
    'export refuses intermediate child symlinks for create and overwrite',
    () async {
      final root = await graphRoot();
      final outside = await Directory.systemTemp.createTemp('archway-outside-');
      addTearDown(() => outside.delete(recursive: true));
      await Link('${root.path}/escape').create(outside.path);
      final existing = File('${outside.path}/existing.mmd');
      await existing.writeAsString('outside work');
      for (final target in ['new.mmd', 'existing.mmd']) {
        final result = await run(root, [
          'export',
          '--format',
          'mermaid',
          '--out',
          'escape/$target',
          if (target == 'existing.mmd') '--overwrite',
        ]);
        expect(result.$1, 2);
        expect(result.$2, '');
        expect(
          jsonObjects(
            jsonObject(jsonDecode(result.$3))['diagnostics'],
          )[0]['code'],
          'EXPORT_WRITE_FAILED',
        );
      }
      expect(await File('${outside.path}/new.mmd').exists(), false);
      expect(await existing.readAsString(), 'outside work');
    },
  );
  test(
    'catalogue and export reject incompatible grammar before policy I/O',
    () async {
      final root = await graphRoot();
      await File('${root.path}/architecture.yaml').delete();
      for (final args in <List<String>>[
        ['export', '--format', 'mermaid', '--overwrite'],
        ['export'],
        ['export', '--format', 'json'],
        ['export', '--format', 'mermaid', '--out', '../escape'],
        ['export', '--format', 'mermaid', '--out', 'dir/'],
        ['export', '--format', 'mermaid', '--out', 'a/..'],
        ['export', '--format', 'mermaid', '--out', '/tmp/out'],
        [
          'export',
          '--format',
          'mermaid',
          '--out',
          'graph.mmd',
          '--overwrite=true',
        ],
        ['export', '--format', 'mermaid', '--format', 'mermaid'],
        ['export', '--format', 'mermaid', 'extra'],
        ['export', '--format', 'mermaid', '--json'],
        ['export', '--format', 'mermaid', '--limit', '1'],
        ['node', '--limit', '0'],
        ['node', '--offset', '-1'],
        ['node', '--limit', '1.0'],
        ['node', '--offset', '+1'],
        ['node', '--limit', '999999999999999999999999'],
        ['node', 'app', '--limit', '1'],
        ['node', '--path', 'src/app/a', '--offset', '0'],
        ['node', '--limit', '1', '--limit', '2'],
        ['node', '--limit='],
        ['node', 'app', 'core'],
        ['node', '--overwrite'],
        ['node', '--format', 'mermaid'],
        ['node', '--out', 'graph.mmd'],
      ]) {
        final result = await run(root, args);
        expect(result.$1, 64, reason: args.toString());
        final export = args.first == 'export';
        expect(export ? result.$2 : result.$3, '');
        final value = jsonObject(jsonDecode(export ? result.$3 : result.$2));
        expect(value['status'], 'usage_error');
        expect(value['policy_hash'], isNull);
        expect(jsonObjects(value['diagnostics'])[0]['code'], 'USAGE_ERROR');
        if (args.length == 1 && args.single == 'export') {
          expect(value['command'], 'export');
          expect(value['payload'], {'format': null, 'out': null});
          expect(
            jsonObjects(value['diagnostics'])[0]['message'],
            contains('--format mermaid'),
          );
        }
      }
    },
  );
  test(
    'offline help documents catalogue and export grammar and streams',
    () async {
      final nodeOut = StringBuffer();
      final nodeExit = await CLI().run([
        'node',
        '--help',
      ], CliStreams(nodeOut, StringBuffer()));
      final node = (nodeExit, nodeOut.toString());
      expect(node.$1, 0);
      expect(node.$2, contains('[--limit N] [--offset N]'));
      expect(node.$2, isNot(contains('deferred')));
      final exportOut = StringBuffer();
      final exportErr = StringBuffer();
      final exportExit = await CLI().run([
        'export',
        '--help',
      ], CliStreams(exportOut, exportErr));
      final export = (exportExit, exportOut.toString());
      expect(export.$1, 0);
      expect(
        export.$2,
        'archway [--root ROOT] export [--policy PATH] --format mermaid '
        '[--out PATH [--overwrite]]\n'
        'Exports the complete declared graph. Mermaid goes to stdout or the file; '
        'JSON diagnostics go to stderr.\n',
      );
      expect(exportErr.toString(), '');
      final out = StringBuffer();
      expect(await CLI().run(['--help'], CliStreams(out, StringBuffer())), 0);
      expect(out.toString(), contains('Mermaid'));
      expect(out.toString(), isNot(contains('export are deferred')));
    },
  );
}

Future<Directory> graphRoot({Directory? base}) async {
  final root = await (base ?? Directory.systemTemp).createTemp(
    'archway-export-',
  );
  addTearDown(() => root.delete(recursive: true));
  await File('${root.path}/architecture.yaml').writeAsString(
    jsonEncode({
      'version': 1,
      'projects': <Object?>[],
      'scope': ['src/'],
      'exclude': <Object?>[],
      'nodes': [
        {
          'id': 'leaf',
          'responsibility': 'Leaf',
          'owns': <Object?>[],
          'public': <Object?>[],
          'allows': <Object?>[],
        },
        {
          'id': 'core',
          'responsibility': 'Core',
          'owns': ['src/core/'],
          'public': <Object?>[],
          'allows': ['leaf'],
        },
        {
          'id': 'app',
          'responsibility': 'App',
          'owns': ['src/app/', 'src/app/'],
          'public': <Object?>[],
          'allows': ['core', 'core', 'app'],
        },
      ],
    }),
  );
  return root;
}

Future<(int, String, String)> run(Directory root, List<String> args) async {
  final out = StringBuffer();
  final err = StringBuffer();
  final exit = await CLI().run([
    '--root',
    root.path,
    ...args,
  ], CliStreams(out, err));
  return (exit, out.toString(), err.toString());
}
