import 'package:archway/src/core/plan/project_format.dart';
// Explicit composition and direct owning seams require these imports; a barrel would obscure dependency direction.
// ignore_for_file: number-of-imports

import 'package:archway/src/adapters/dart/project_format.dart';

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:archway/src/cli/cli.dart';
import 'package:archway/src/cli/cli_output.dart'
    show RenderedExport, CliIdentity, CliOutcome, CliRenderer, CliStatus;
import 'package:archway/src/core/assessment/project_evidence.dart';
import 'package:archway/src/inspection/inspection_adapter_binding.dart';
import 'package:archway/src/core/plan/policy_definition.dart';
import 'package:archway/src/policy_loading/policy_loader.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../tool/validation/json_schema.dart';
import 'support/json_values.dart';

// Keep platform export-route setup, permission skips, and byte-preservation
// assertions together in each CLI scenario; their nesting is fixture control.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index, maximum-nesting-level
void main() {
  for (final entries in [
    ['private.dart', 'other.dart'],
    ['other.dart', 'private.dart'],
    ['private.dart', null],
    [null, 'private.dart'],
    ['proved.dart', 'proved.dart'],
  ]) {
    test('actual map qualifies the repeated named target $entries', () async {
      final root = await graphRoot();
      File('${root.path}/src/core/b.dart')
        ..createSync(recursive: true)
        ..writeAsStringSync("import 'package:river/public.dart';");
      final out = StringBuffer();
      final err = StringBuffer();
      final cli = CLI(
        bindings: InspectionBindings([_repeatedBinding(entries)]),
      );
      final exit = await cli.run([
        '--root',
        root.path,
        ..._actual,
      ], CliStreams(out, err));
      expect(exit, 0, reason: err.toString());
      final document = out.toString();
      expect(document, contains('package#58;river'));
      expect(document, isNot(contains('private.dart')));
      expect(document, isNot(contains('other.dart')));
      expect(document.contains('proved.dart'), entries.first == 'proved.dart');
    });
  }

  for (final (status, exit, directive, code) in [
    ('ok', 0, "import 'dart:io';", ''),
    ('negative', 1, "import '../app/a.dart';", 'DEPENDENCY_NOT_ALLOWED'),
    (
      'incomplete',
      2,
      "import '../app/a.dart'; import 'missing.dart';",
      'UNRESOLVED_IMPORT',
    ),
  ]) {
    test(
      'actual Mermaid publishes $status with check exit and evidence',
      () async {
        final root = await _preparedGraph(directive);
        var completed = 0;
        final out = StringBuffer();
        final err = StringBuffer();
        final result = await CLI(onCheckedInputs: (_) => completed++)
            .run(['--root', root.path, ..._actual], CliStreams(out, err));
        expect(result, exit, reason: err.toString());
        expect(completed, status == 'incomplete' ? 0 : 1);
        if (exit == 0) {
          expect(err.toString(), isEmpty);
        } else {
          _expectDiagnostic(
            (result, out.toString(), err.toString()),
            exit,
            status,
            code,
          );
        }
        _expectMermaid(out.toString(), status, exit);
      },
    );
  }
  test(
    'actual export preserves negative output and protects existing inputs',
    () async {
      final root = await _preparedGraph("import '../app/a.dart';");
      const file = [..._actual, '--out', 'map.mmd'];
      final saved = await run(root, file);
      _expectDiagnostic(saved, 1, 'negative', 'DEPENDENCY_NOT_ALLOWED');
      expect(saved.$2, isEmpty);
      final target = File('${root.path}/map.mmd');
      final bytes = target.readAsBytesSync();
      expect(utf8.decode(bytes), contains('negative'));
      _expectDiagnostic(
        await run(root, file),
        2,
        'error',
        'EXPORT_TARGET_EXISTS',
      );
      expect(target.readAsBytesSync(), bytes);
      final policy = File('${root.path}/architecture.yaml');
      final original = policy.readAsBytesSync();
      _expectDiagnostic(
        await run(root, [
          ..._actual,
          '--out',
          'architecture.yaml',
          '--overwrite',
        ]),
        2,
        'error',
        'EXPORT_WRITE_FAILED',
      );
      expect(policy.readAsBytesSync(), original);
    },
  );
  test('actual admission failures never publish a document', () async {
    final root = await graphRoot();
    File('${root.path}/architecture.yaml').writeAsStringSync('version: 4');
    for (final (args, exit, status) in [
      ([..._actual, '--actual'], 64, 'usage_error'),
      (['export', '--actual=true', '--format', 'html'], 64, 'usage_error'),
      (_actual, 2, 'invalid_policy'),
    ]) {
      final result = await run(root, [...args, '--out', 'map']);
      expect(result.$1, exit);
      expect(result.$2, isEmpty);
      _expectStatus(result.$3, status);
      expect(File('${root.path}/map').existsSync(), isFalse);
    }
    final missing = Directory('${root.path}/absent');
    _expectDiagnostic(
      await run(missing, _actual),
      64,
      'usage_error',
      'USAGE_ERROR',
    );
  });
  test(
    'actual cancellation before policy publication writes only diagnostics',
    () async {
      final root = await graphRoot();
      final out = StringBuffer();
      final err = StringBuffer();
      final exit = await CLI(cancelled: Future<void>.value())
          .run(['--root', root.path, ..._actual], CliStreams(out, err));
      expect(exit, 2);
      expect(out.toString(), isEmpty);
      _expectStatus(err.toString(), 'error');
    },
  );

  test(
    'HTML resolves contracts from the normalized output directory',
    () async {
      final root = await graphRoot();
      await Directory('${root.path}/build/maps').create(recursive: true);
      final result = await run(root, [
        'export',
        '--format=html',
        '--out=build/./maps/graph.html',
      ]);
      expect(result.$1, 0, reason: result.$3);
      final html = await File('${root.path}/build/maps/graph.html')
          .readAsString();
      final data = jsonObject(
        jsonDecode(
          html.split('id="archway-data">').last.split('</script>').first,
        ),
      );
      expect(jsonObject(data['source'])['project_root'], '../../');
    },
  );

  test('HTML carries a partial Explorer dictionary as inert data', () async {
    final root = await graphRoot();
    const placeholder = 'Поиск </script> & "';
    final dictionary = {
      'version': 1,
      'locale': 'ru',
      'entries': {
        'search.placeholder': placeholder,
        'links.count': {'one': '{count} связь', 'other': '{count} связей'},
      },
    };
    await File('${root.path}/ru.json').writeAsString(jsonEncode(dictionary));

    final (exitCode, html, stderr) = await run(root, [
      'export',
      '--format',
      'html',
      '--explorer-dictionary',
      'ru.json',
    ]);

    expect(exitCode, 0, reason: stderr);
    expect(stderr, isEmpty);
    expect(html, isNot(contains(placeholder)));
    final dictionaryJson = html
        .split('id="archway-explorer-dictionary">')
        .last
        .split('</script>')
        .first;
    expect(jsonDecode(dictionaryJson), dictionary);
  });

  test(
    'invalid Explorer dictionaries preserve policy identity and output',
    () async {
      final root = await graphRoot();
      final input = File('${root.path}/ru.json');
      final output = await File('${root.path}/report.html')
          .writeAsString('old');
      final invalidEntries = <Object?>[
        {'search.placehoder': 'Поиск'},
        {'module.openAriaLabel': 'Открыть'},
        {'module.openAriaLabel': 'Открыть {{id}}'},
        {
          'links.count': {'few': '{count} связи'},
        },
      ];
      for (final entries in invalidEntries) {
        await input.writeAsString(
          jsonEncode({'version': 1, 'locale': 'ru', 'entries': entries}),
        );
        final (status, stdout, stderr) = await run(root, [
          'export',
          '--format=html',
          '--explorer-dictionary=./ru.json',
          '--out=report.html',
          '--overwrite',
        ]);
        expect(status, 2, reason: stderr);
        expect(stdout, isEmpty);
        final result = jsonObject(jsonDecode(stderr));
        expect(result['policy_hash'], matches(r'^sha256:[0-9a-f]{64}$'));
        final diagnostic = jsonObjects(result['diagnostics']).single;
        expect(diagnostic['code'], 'EXPORT_DICTIONARY_INVALID');
        expect(diagnostic['path'], 'ru.json');
        expect(await output.readAsString(), 'old');
      }
    },
  );

  test(
    'HTML export refuses to overwrite the selected Explorer dictionary',
    () async {
      final root = await graphRoot();
      const contents = '{"version":1,"locale":"ru","entries":{}}';
      final input = await File('${root.path}/ru.json').writeAsString(contents);
      final (status, stdout, stderr) = await run(root, [
        'export',
        '--format=html',
        '--explorer-dictionary=ru.json',
        '--out=ru.json',
        '--overwrite',
      ]);
      expect(status, 2, reason: stderr);
      expect(stdout, isEmpty);
      final result = jsonObject(jsonDecode(stderr));
      expect(
        jsonObjects(result['diagnostics']).single['code'],
        'EXPORT_WRITE_FAILED',
      );
      expect(await input.readAsString(), contents);
    },
  );

  test('only HTML accepts an Explorer dictionary path', () async {
    final root = await graphRoot();
    final (status, stdout, stderr) = await run(root, [
      'export',
      '--format=mermaid',
      '--explorer-dictionary=ru.json',
    ]);
    expect(status, 64);
    expect(stdout, isEmpty);
    final result = jsonObject(jsonDecode(stderr));
    expect(
      jsonObjects(result['diagnostics']).single['message'],
      '--explorer-dictionary requires --format html.',
    );
  });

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
    'HTML carries the complete declared graph and inert policy text',
    () async {
      final root = await graphRoot();
      const description = '</script><script>alert(1)</script> Пример';
      final policy = jsonObject(jsonDecode(jsonEncode(_graphPolicy)));
      final modules = jsonObjects(policy['nodes']);
      for (final module in modules.where((m) => m['id'] != 'leaf')) {
        module['parent'] = 'group';
      }
      policy['layers'] = [
        {
          'id': 'first',
          'members': ['group'],
        },
        {
          'id': 'last',
          'members': ['leaf'],
        },
      ];
      modules.last['responsibility'] = description;
      modules.last['public'] = ['src/app/main.dart'];
      modules.last['contracts'] = ['docs/app.md'];
      policy['subsystems'] = [
        {
          'id': 'group',
          'responsibility': 'Group',
          'layers': [
            {
              'id': 'first',
              'members': ['app'],
            },
            {
              'id': 'last',
              'members': ['core'],
            },
          ],
        },
      ];
      await File('${root.path}/custom.yaml').writeAsString(jsonEncode(policy));
      const args = ['export', '--format=html', '--policy', 'custom.yaml'];
      final (exit, page, errors) = await run(root, args);
      expect(exit, 0, reason: errors);
      final warning = jsonObject(jsonDecode(errors));
      expect(
        jsonObjects(warning['diagnostics']).single['code'],
        'CONTRACT_NOT_FOUND',
      );
      expect(warning['payload'], {'format': 'html', 'out': null});
      expect(page, startsWith('<!doctype html>'));
      expect(page, isNot(contains(description)));
      final data = jsonObject(
        jsonDecode(
          page.split('id="archway-data">').last.split('</script>').first,
        ),
      );
      expect(jsonObject(data['source'])['policy_path'], 'custom.yaml');
      expect(data['root_layers'], policy['layers']);
      final group = jsonObjects(data['subsystems']).single;
      expect(
        group['layers'],
        jsonObjects(policy['subsystems']).single['layers'],
      );
      expect(group['children'], [
        {'id': 'app'},
        {'id': 'core'},
      ]);
      // Repeating every ancestor chain would make a deep export quadratic.
      expect(group, isNot(contains('ancestor_ids')));
      final nodes = jsonObjects(data['modules']);
      expect(nodes.map((n) => n['id']), ['app', 'core', 'leaf']);
      expect(nodes.first, {
        'id': 'app',
        'parent_id': 'group',
        'responsibility': description,
        'public': ['src/app/main.dart'],
        'contracts': ['docs/app.md'],
        'owns': ['src/app/'],
      });
      expect(data['links'], [
        {'from': 'app', 'to': 'core'},
        {'from': 'core', 'to': 'leaf'},
      ]);
      final written = await run(root, [...args, '--out', 'map.html']);
      expect(written.$1, 0);
      expect(written.$2, isEmpty);
      expect(jsonObject(jsonDecode(written.$3))['payload'], {
        'format': 'html',
        'out': 'map.html',
      });
      expect(await File('${root.path}/map.html').readAsString(), page);
    },
  );

  test(
    'export is deterministic pure declared Mermaid with no runtime',
    () async {
      final root = await graphRoot();
      final hash = (await loadPlan(
        RepositorySelection(root.path),
        formats: ProjectFormats([dartProjectFormat]),
      )).policyHash;
      final result = await run(root, ['export', '--format=mermaid']);
      expect(result.$1, 0);
      expect(result.$3, '');
      expect(
        result.$2,
        '%% Declared module dependencies\n'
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
        policy['subsystems'] = subsystems;
        await file.writeAsString(jsonEncode(policy));
        final variantHash = (await loadPlan(
          RepositorySelection(root.path),
          formats: ProjectFormats([dartProjectFormat]),
        )).policyHash;
        final expected = result.$2.replaceFirst('$hash', '$variantHash');
        expect(await run(root, ['export', '--format=mermaid']), (
          0,
          expected,
          '',
        ));
        final output = 'v3-${subsystems.length}.mmd';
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
      final existing = File('${root.path}/existing.html');
      await existing.writeAsString('previous output');
      for (final (format, path, overwrite) in [
        ('mermaid', 'conflict.mmd', false),
        ('html', 'existing.html', true),
      ]) {
        final (exit, output, stderr) = await run(root, [
          'export',
          '--format=$format',
          '--out',
          path,
          if (overwrite) '--overwrite',
        ]);
        expect(exit, 2);
        expect(output, isEmpty);
        final error = jsonObject(jsonDecode(stderr));
        expect(error['status'], 'invalid_policy');
        expect(
          jsonObjects(error['diagnostics']).single['code'],
          'POLICY_ALLOW_DENIED_BY_LAYER',
        );
      }
      expect(await File('${root.path}/conflict.mmd').exists(), false);
      expect(await existing.readAsString(), 'previous output');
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
  for (final route in ['direct', 'selected link', 'hardlink']) {
    test(
      'overwrite protects the selected policy through a $route route',
      () async {
        final root = await graphRoot();
        final policy = File(p.join(root.path, 'architecture.yaml'));
        final selected = route == 'selected link'
            ? 'selected.yaml'
            : 'architecture.yaml';
        final out = route == 'hardlink' ? 'hardlink.mmd' : 'architecture.yaml';
        final selectedFile = File(p.join(root.path, selected));
        final destination = File(p.join(root.path, out));
        if (route == 'selected link') {
          try {
            await Link(selectedFile.path).create(policy.path);
          } on FileSystemException catch (error) {
            if (!Platform.isWindows ||
                !{5, 1314}.contains(error.osError?.errorCode)) {
              rethrow;
            }
            markTestSkipped(
              'File symlink creation unavailable: ${error.osError}',
            );
            return;
          }
          expect(
            FileSystemEntity.identicalSync(selectedFile.path, policy.path),
            isFalse,
          );
        }
        if (route == 'hardlink') {
          final linked = await _createHardlink(policy, destination);
          expect(linked.exitCode, 0, reason: linked.stderr.toString());
        }
        expect(
          FileSystemEntity.identicalSync(
            selectedFile.resolveSymbolicLinksSync(),
            destination.path,
          ),
          isTrue,
        );
        final before = await policy.readAsBytes();
        final selection = RepositorySelection(
          root.resolveSymbolicLinksSync(),
          selected,
        );
        final admitted = await loadPlan(
          selection,
          formats: ProjectFormats([dartProjectFormat]),
        );
        expect(admitted.plan, isNotNull);
        expect(admitted.diagnostics, isEmpty);
        _expectWriteFailure(
          await run(root, [
            ..._mermaidExport,
            '--policy',
            './$selected',
            '--out',
            './$out',
            '--overwrite',
          ]),
          out,
          selection,
          admitted.policyHash ?? fail('admitted policy must provide its hash'),
        );
        expect(await selectedFile.readAsBytes(), before);
        expect(await destination.readAsBytes(), before);
        expect(await policy.readAsBytes(), before);
      },
    );
  }
  test(
    'overwrite refuses a missing selected identity after policy admission',
    () async {
      final root = await graphRoot();
      final selection = RepositorySelection(root.resolveSymbolicLinksSync());
      final admitted = await loadPlan(
        selection,
        formats: ProjectFormats([dartProjectFormat]),
      );
      expect(admitted.plan, isNotNull);
      expect(admitted.diagnostics, isEmpty);
      final hash =
          admitted.policyHash ?? fail('admitted policy must provide its hash');
      final diagram = await run(root, _mermaidExport);
      expect(diagram.$1, 0);
      expect(diagram.$2, contains(hash));
      expect(diagram.$3, isEmpty);

      const out = 'existing.mmd';
      const sentinel = [0, 255, 10, 13];
      final destination = File(p.join(selection.root, out))
        ..writeAsBytesSync(sentinel);
      final policy = File(p.join(selection.root, selection.policyPath));
      expect(
        FileSystemEntity.identicalSync(policy.path, destination.path),
        isFalse,
      );
      await policy.delete();
      expect(
        FileSystemEntity.typeSync(policy.path, followLinks: false),
        FileSystemEntityType.notFound,
      );
      expect(
        FileSystemEntity.typeSync(destination.path, followLinks: false),
        FileSystemEntityType.file,
      );

      final stdout = StringBuffer();
      final stderr = StringBuffer();
      final exit = await CliRenderer(CliStreams(stdout, stderr)).export(
        CliOutcome(
          CliIdentity('export', selection.root, selection.policyPath, hash),
          CliStatus.ok,
          const {'format': 'mermaid', 'out': out},
          const [],
        ),
        RenderedExport(selection, diagram.$2, out, true),
      );
      _expectWriteFailure(
        (exit, stdout.toString(), stderr.toString()),
        out,
        selection,
        hash,
      );
      expect(await destination.readAsBytes(), sentinel);
    },
  );
  test(
    'overwrite accepts a distinct file with the same bytes as the policy',
    () async {
      final root = await graphRoot();
      final policy = File(p.join(root.path, 'architecture.yaml'));
      final bytes = await policy.readAsBytes();
      final destination = await policy.copy(p.join(root.path, 'graph.mmd'));
      expect(await destination.readAsBytes(), bytes);
      expect(
        FileSystemEntity.identicalSync(policy.path, destination.path),
        isFalse,
      );

      final diagram = await run(root, _mermaidExport);
      expect(diagram.$1, 0);
      expect(diagram.$2, startsWith('%%'));
      expect(diagram.$3, isEmpty);
      expect(
        await run(root, [
          ..._mermaidExport,
          '--out',
          'graph.mmd',
          '--overwrite',
        ]),
        (0, '', ''),
      );
      expect(await destination.readAsBytes(), utf8.encode(diagram.$2));
      expect(await policy.readAsBytes(), bytes);
    },
  );
  test(
    'ordinary overwrite preserves existing hardlink path semantics',
    () async {
      final root = await graphRoot();
      final policy = File(p.join(root.path, 'architecture.yaml'));
      final policyBytes = await policy.readAsBytes();
      final diagram = await run(root, _mermaidExport);
      expect(diagram.$1, 0);
      expect(diagram.$3, isEmpty);
      final original = File(p.join(root.path, 'original.mmd'));
      await original.writeAsString('old');
      final destination = File(p.join(root.path, 'graph.mmd'));
      final linked = await _createHardlink(original, destination);
      expect(linked.exitCode, 0, reason: linked.stderr.toString());
      expect(
        FileSystemEntity.identicalSync(original.path, destination.path),
        isTrue,
      );
      expect(
        FileSystemEntity.identicalSync(policy.path, destination.path),
        isFalse,
      );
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
      expect(
        FileSystemEntity.identicalSync(original.path, destination.path),
        isTrue,
      );
      expect(await original.readAsBytes(), utf8.encode(diagram.$2));
      expect(await destination.readAsBytes(), utf8.encode(diagram.$2));
      expect(await policy.readAsBytes(), policyBytes);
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
        'archway [--root ROOT] export [--policy PATH] [--actual] --format mermaid|html '
        '[--explorer-dictionary PATH] [--out PATH [--overwrite]]\n'
        'Exports declared permissions by default. --actual checks prepared projects and maps observed dependencies, including violations and gaps. Mermaid or standalone HTML goes to stdout or the file; '
        'JSON diagnostics go to stderr. --explorer-dictionary supplies a root-relative Explorer interface dictionary for HTML only.\n',
      );
      expect(exportErr.toString(), '');
      final out = StringBuffer();
      expect(await CLI().run(['--help'], CliStreams(out, StringBuffer())), 0);
      expect(out.toString(), contains('Mermaid'));
      expect(out.toString(), isNot(contains('export are deferred')));
    },
  );
}

const _graphPolicy = {
  'version': 5,
  'subsystems': <Object?>[],
  'projects': [
    {
      'id': 'app',
      'adapter': 'dart',
      'package_roots': ['./'],
    },
  ],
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
};

Future<Directory> graphRoot({Directory? base}) async {
  final root = await (base ?? Directory.systemTemp).createTemp(
    'archway-export-',
  );
  addTearDown(() => root.delete(recursive: true));
  await File('${root.path}/architecture.yaml')
      .writeAsString(jsonEncode(_graphPolicy));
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

const _mermaidExport = ['export', '--format', 'mermaid'];

Future<ProcessResult> _createHardlink(File original, File destination) {
  if (!Platform.isWindows) {
    return Process.run('ln', [original.path, destination.path]);
  }
  final systemRoot = Platform.environment['SystemRoot'];
  expect(systemRoot, isNotNull);
  return Process.run('$systemRoot/System32/fsutil.exe', [
    'hardlink',
    'create',
    destination.absolute.path,
    original.absolute.path,
  ]);
}

void _expectWriteFailure(
  (int, String, String) result,
  String out,
  RepositorySelection selection,
  String hash,
) {
  expect(result.$1, 2);
  expect(result.$2, isEmpty);
  expect(result.$3, matches(r'^\{[^\r\n]*\}\n$'));
  final frame = jsonObject(jsonDecode(result.$3));
  expect(frame, {
    'command': 'export',
    'schema_version': 7,
    'tool_versions': {'archway': archwayVersion, 'projects': <Object?>[]},
    'resolved_root': selection.root,
    'policy_path': selection.policyPath,
    'policy_hash': hash,
    'status': 'error',
    'exit_code': 2,
    'payload': {'format': 'mermaid', 'out': out},
    'diagnostics': [
      {
        'code': 'EXPORT_WRITE_FAILED',
        'severity': 'error',
        'message': allOf(isA<String>(), isNotEmpty),
        'rule_pointer': null,
        'source_range': null,
        'project_id': null,
        'path': out,
        'recovery_hints': <Object?>[],
      },
    ],
  });
}

const _actual = [..._mermaidExport, '--actual'];
final _exportSchema = ContractSchema(
  jsonDecode(
    File('contracts/json/export-diagnostics.schema.json').readAsStringSync(),
  ),
);
void _expectDiagnostic(
  (int, String, String) result,
  int exit,
  String status,
  String code,
) {
  expect(result.$1, exit, reason: result.$3);
  expect(result.$3, matches(r'^\{[^\r\n]*\}\n$'));
  final frame = jsonObject(jsonDecode(result.$3));
  expect(_exportSchema.errors(frame), isEmpty);
  expect(frame['status'], status);
  expect(frame['exit_code'], exit);
  expect(
    jsonObjects(frame['diagnostics']).map((d) => d['code']),
    contains(code),
  );
}

Future<Directory> _preparedGraph(String directive) async {
  final root = await graphRoot();
  for (final entry in {
    'pubspec.yaml': 'name: app\nenvironment: {sdk: ^3.14.0}',
    '.dart_tool/package_config.json': '{"configVersion":2,"packages":[{"name":"app","rootUri":"../","packageUri":"lib/","languageVersion":"3.14"}]}',
    'src/app/a.dart': '',
    'src/core/b.dart': directive,
  }.entries) {
    File('${root.path}/${entry.key}')
      ..createSync(recursive: true)
      ..writeAsStringSync(entry.value);
  }
  return root;
}

void _expectMermaid(String source, String status, int exit) {
  final document = source.replaceAllMapped(
    RegExp(r'#(\d+);'),
    (m) => String.fromCharCode(int.parse(m[1] as String)),
  );
  expect(document, contains('flowchart LR'));
  expect(document, contains(status));
  expect(document, contains('dart:app:'));
  expect(document, contains('src/core/b.dart:1:1'));
  expect(document, contains(exit == 0 ? 'dart:io' : 'src/app/a.dart'));
  expect(document, isNot(contains('leaf')));
  expect(' -->'.allMatches(document), hasLength(1));
  if (exit != 0) expect(document, contains('/nodes/1/allows'));
  if (status == 'incomplete') expect(document, contains('missing.dart'));
}

void _expectStatus(String stderr, String status) {
  final frame = jsonObject(jsonDecode(stderr));
  expect(_exportSchema.errors(frame), isEmpty);
  expect(frame['status'], status);
}

InspectionAdapterBinding _repeatedBinding(List<String?> files) =>
    InspectionAdapterBinding(
      format: dartProjectFormat,
      adapterVersion: 'fixture',
      repeatedEvidenceCode: 'DART_ANALYSIS_FAILED',
      contextDescriptorRecovery: 'Repair descriptor',
      contextMembershipRecovery: 'Repair membership',
      open: (_, _) => InspectionAdapter(
        admit: (request) async {
          final cells = [
            for (final _ in files) SourceCell('src/core/b.dart', 'ctx'),
          ];
          final evidence = ProjectEvidence(
            request,
            [
              ContextAdmission('ctx', {'root': './'}, cells),
            ],
            [],
            [],
            discoveryComplete: true,
          );
          return ProjectSession(
            evidence,
            acquire: () async {
              for (final (index, cell) in cells.indexed) {
                cell.coverage = WorkCoverage.complete;
                CellRecorder(
                  evidence,
                  cell,
                ).record(_riverImport(cell, files[index]), 0);
              }
            },
            retire: () => Future<void>.value(),
          );
        },
      ),
    );

DirectDependencyFact _riverImport(SourceCell cell, String? entry) =>
    DirectDependencyFact(
      source: cell.file,
      contextId: cell.contextId,
      span: (startLine: 1, startColumn: 1, endLine: 1, endColumn: 36),
      branch: 0,
      kind: DependencyRelation('import', participatesInGraph: true),
      specifier: 'package:river/public.dart',
      typeOnly: false,
      target: DirectNamedTarget(
        DirectNamedTargetKind.external,
        'package:river/public.dart',
        'package:river',
        entryFile: entry,
      ),
    );
