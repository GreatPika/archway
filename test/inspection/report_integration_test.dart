// Real Dart and TypeScript suppliers share the same Assessment/report boundary.
// ignore_for_file: number-of-imports

import 'package:archway/src/adapters/typescript/compiler_build.dart';
import 'package:archway/src/adapters/typescript/typescript_adapter.dart';

import '../support/typescript/manifest_fixture.dart';

import 'package:archway/src/inspection/inspection_adapter_binding.dart';
import 'package:archway/src/adapters/dart/dart_adapter.dart';

import 'dart:io';
import 'dart:convert';

import 'package:archway/src/cli/cli.dart';

import 'package:archway/src/inspection/inspection.dart';
import 'package:archway/src/core/plan/policy_definition.dart';
import 'package:test/test.dart';

import '../support/dart_fixture.dart'
    show dartFixture, dartPolicy, layeredPolicy;
import '../support/json_values.dart';

// Check reports end to end across policy admission, incomplete analysis,
// compiler membership, and target boundary decisions.
// ignore: halstead-volume, source-lines-of-code, maintainability-index
void main() {
  _mixedTypeScriptParity();
  test('TypeScript demanded declarations survive an unavailable compiler in the real report', () async {
    final temporary = await Directory.systemTemp.createTemp(
      'archway-ts-report-',
    );
    final root = Directory(await temporary.resolveSymbolicLinks());
    addTearDown(() => temporary.delete(recursive: true));
    final fixture = TypeScriptManifestFixture(root);
    await fixture.workspace('pnpm');
    await fixture.write('packages/app/package.json', {
      'name': 'app',
      'optionalDependencies': {'forbidden': '^1'},
    });
    await fixture.write('architecture.yaml', {
      'version': 4,
      'projects': [
        {
          'id': 'app',
          'adapter': 'typescript',
          'package_roots': ['packages/app/'],
          'tsconfig': 'tsconfig.json',
        },
      ],
      'scope': ['packages/app/'],
      'exclude': <String>[],
      'nodes': [
        {
          'id': 'app',
          'responsibility': 'App',
          'owns': ['packages/app/'],
          'allows': <String>[],
          'public': <String>[],
        },
      ],
      'subsystems': <Object?>[],
      'external_dependencies': {
        'packages': [
          {
            'project': 'app',
            'root': 'packages/app/',
            'optional_dependencies': {
              'deny': ['forbidden'],
              'required': ['missing'],
            },
          },
        ],
      },
    });
    final report = await Inspection(
      bindings: InspectionBindings([
        typescriptAdapterBinding(
          const CompilerBuild.development(
            '/missing/archway-ts-helper',
            'missing',
            'darwin-arm64',
          ),
        ),
      ]),
    ).check(RepositorySelection(root.path));
    expect(report.diagnostics, isEmpty);
    expect(
      jsonObjects(report.payload['violations']).map((v) => v['code']).toSet(),
      {'PACKAGE_DEPENDENCY_NOT_ALLOWED', 'PACKAGE_DEPENDENCY_REQUIRED_MISSING'},
    );
    expect(report.status, 'incomplete');
    final paths = jsonObjects(
      jsonObject(report.payload['input_identity'])['inputs'],
    ).map((i) => jsonObject(i['location'])['path']);
    expect(paths, contains('packages/app/package.json'));
  });
  test('invalid policy stops inspection before compiler discovery', () async {
    final root = await Directory.systemTemp.createTemp('archway-inspection-');
    addTearDown(() => root.delete(recursive: true));
    await File('${root.path}/architecture.yaml').writeAsString(
      'version: 4\nprojects: [{id: app, adapter: dart, package_roots: [./]}]\nscope: []\nexclude: []\nnodes: []\nsubsystems: [{id: loop, responsibility: Loop, parent: loop}]\n',
    );
    final report = await Inspection(
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
    expect(report.status, 'invalid_policy');
    expect(report.diagnostics.single['code'], 'SUBSYSTEM_PARENT_CYCLE');
    expect(report.payload['policy_valid'], false);
    expect(report.payload['analysis_complete'], false);
    expect(report.payload['observed'], {
      'files': 0,
      'analyzed_files': 0,
      'edges': 0,
    });
    expect(report.payload['coverage'], {
      'files': <Object?>[],
      'projects': <Object?>[],
    });
    expect(report.projectVersions, isEmpty);
  });

  test(
    'a known violation survives an unresolved import in an incomplete report',
    () async {
      final root = await dartFixture(
        main: "export '../core/private.dart';\nimport './missing.dart';\n",
        policy: layeredPolicy.replaceFirst(
          'owns: [lib/core/]\n    allows: []\n    public: []',
          'owns: [lib/core/]\n    allows: []\n    public: [lib/core/private.dart]',
        ),
      );
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(report.status, 'incomplete');
      expect(report.payload['observed'], {
        'files': 2,
        'analyzed_files': 2,
        'edges': 2,
      });
      expect(
        jsonObjects(report.payload['violations']).single['code'],
        'DEPENDENCY_NOT_ALLOWED',
      );
      expect(
        jsonObjects(report.payload['violations']).single['rule_pointer'],
        '/nodes/0/allows',
      );
      expect(
        jsonObjects(report.payload['unknowns']).map((d) => d['code']),
        contains('UNRESOLVED_IMPORT'),
      );
      final inputs = jsonObjects(
        jsonObject(report.payload['input_identity'])['inputs'],
      );
      expect(
        inputs.any(
          (i) =>
              i['presence'] == 'absent' &&
              jsonObject(i['location'])['path'] == 'lib/app/missing.dart',
        ),
        true,
      );
      expect(inputs.any((i) => i['kind'] == 'inventory'), true);
    },
  );

  test('two compiler memberships remain ambiguous rather than choosing the first project', () async {
    final root = await dartFixture(
      policy: dartPolicy.replaceFirst(
        'scope:',
        '  - id: other\n    adapter: dart\n    package_roots: [./]\nscope:',
      ),
    );
    final report = await Inspection(
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
    expect(report.status, 'incomplete');
    final rows = jsonObjects(jsonObject(report.payload['coverage'])['files']);
    expect(
      rows.every(
        (f) =>
            f['assignment'] == 'ambiguous' &&
            f['project_id'] == null &&
            f['context_id'] == null,
      ),
      true,
    );
    expect(jsonObjects(rows.first['candidates']).map((c) => c['project_id']), [
      'app',
      'other',
    ]);
    expect(jsonObject(report.payload['facts'])['edges'], hasLength(2));
  });

  test(
    'target exclusion precedes module permission even for an unowned source',
    () async {
      final policy = layeredPolicy
          .replaceFirst('exclude: []', 'exclude: [lib/ignored/]')
          .replaceFirst('owns: [lib/app/]', 'owns: [lib/app/known.dart]');
      final root = await dartFixture(
        policy: policy,
        main: "import '../ignored/target.dart';",
      );
      await Directory('${root.path}/lib/ignored').create();
      await File('${root.path}/lib/ignored/target.dart')
          .writeAsString('class Ignored {}');
      await File('${root.path}/lib/app/known.dart')
          .writeAsString("import '../core/private.dart';");
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(report.status, 'negative');
      expect(
        jsonObjects(report.payload['violations']).map((d) => d['code']).toSet(),
        {'SOURCE_UNOWNED', 'LOCAL_TARGET_EXCLUDED', 'DEPENDENCY_NOT_ALLOWED'},
      );
      expect(jsonObject(report.payload['facts'])['edges'], hasLength(2));
    },
  );

  test(
    'a Dart directory alias retains canonical target boundary evidence',
    () async {
      final root = await dartFixture(
        main: "import '../alias/private.dart';\n",
        policy: dartPolicy.replaceFirst(
          'scope: [lib/]',
          'scope: [lib/app/, lib/core/]',
        ),
      );
      await Link('${root.path}/lib/alias').create('${root.path}/lib/core');
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(report.status, 'negative');
      expect(
        jsonObjects(report.payload['violations']).map((d) => d['code']),
        contains('DEPENDENCY_NOT_ALLOWED'),
      );
    },
  );

  test(
    'Inspection uses the same exact public-target predicate as Plan',
    () async {
      final privatePolicy = dartPolicy
          .replaceFirst('allows: []', 'allows: [core]')
          .replaceFirst('nodes:\n  - id: app', 'nodes:\n  - id: z_app');
      final root = await dartFixture(policy: privatePolicy);
      final denied = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      final violation = jsonObjects(denied.payload['violations']).single;
      expect(violation['code'], 'TARGET_NOT_PUBLIC');
      expect(violation['rule_pointer'], '/nodes/1/public');
      await File('${root.path}/architecture.yaml').writeAsString(
        privatePolicy.replaceFirst(
          'owns: [lib/core/]\n    allows: []\n    public: []',
          'owns: [lib/core/]\n    allows: []\n    public: [lib/core/private.dart]',
        ),
      );
      final allowed = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(allowed.status, 'ok');
      expect(allowed.payload['violations'], isEmpty);
    },
  );
}

// These are independent translations of one authored graph. Native suppliers
// must preserve each rule, pointer and witness across both project boundaries.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index
void _mixedTypeScriptParity() {
  final buildPath = Platform.environment['ARCHWAY_TYPESCRIPT_BUILD'];
  test('real mixed graph preserves shared rule families planned answers and exports', () async {
    final root = await dartFixture();
    final fixture = TypeScriptManifestFixture(root);
    final receipt = jsonObject(
      jsonDecode(await File('$buildPath/build.json').readAsString()),
    );
    final bindings = InspectionBindings([
      dartAdapterBinding,
      typescriptAdapterBinding(
        CompilerBuild.development(
          buildPath ?? (throw StateError('Native build was not selected')),
          receipt['sha256']! as String,
          receipt['target']! as String,
        ),
      ),
    ]);
    final policy = <String, Object?>{
      'version': 4,
      'projects': [
        {
          'id': 'dart',
          'adapter': 'dart',
          'package_roots': ['./'],
        },
        {
          'id': 'ts',
          'adapter': 'typescript',
          'package_roots': ['./'],
          'tsconfig': 'ts/tsconfig.json',
        },
      ],
      'scope': ['lib/', 'ts/'],
      'exclude': <String>[],
      'subsystems': <Object?>[],
      'nodes': [
        {
          'id': 'app',
          'responsibility': 'Application',
          'owns': ['lib/app/', 'ts/app/'],
          'allows': ['core'],
          'public': 'all',
        },
        {
          'id': 'core',
          'responsibility': 'Core',
          'owns': ['lib/core/', 'ts/core/'],
          'allows': <String>[],
          'public': 'all',
        },
      ],
    };
    await fixture.write('ts/tsconfig.json', {
      'compilerOptions': {'noLib': true, 'module': 'nodenext'},
      'include': ['**/*.ts'],
    });
    Future<void> sources({
      bool self = false,
      bool reverse = false,
      bool terminal = false,
    }) async {
      await fixture.write(
        'lib/app/main.dart',
        self ? "import './main.dart';" : "import '../core/private.dart';",
      );
      await fixture.write(
        'ts/app/main.ts',
        self ? 'import "./main";' : 'import "../core/private";',
      );
      await fixture.write(
        'lib/core/private.dart',
        reverse
            ? "import '../app/main.dart';"
            : terminal
            ? "import './terminal.dart';"
            : 'class Value {}',
      );
      await fixture.write(
        'ts/core/private.ts',
        reverse
            ? 'import "../app/main";'
            : terminal
            ? 'import "./terminal";'
            : 'export {};',
      );
      if (terminal) {
        await fixture.write('lib/core/terminal.dart', 'class Terminal {}');
        await fixture.write('ts/core/terminal.ts', 'export {};');
      }
    }

    Future<Report> inspect(Map<String, Object?> value) async {
      await fixture.write('architecture.yaml', value);
      final report = await Inspection(bindings: bindings)
          .check(RepositorySelection(root.path));
      expect(report.diagnostics, isEmpty);
      expect(
        report.payload['analysis_complete'],
        true,
        reason: report.payload.toString(),
      );
      return report;
    }

    Map<String, Object?> copy() => jsonObject(jsonDecode(jsonEncode(policy)));
    await sources();
    final granted = await inspect(policy);
    expect(granted.status, 'ok');
    expect(
      jsonObjects(jsonObject(granted.payload['facts'])['edges'])
          .map(
            (f) => (
              f['project_id'],
              f['source'],
              jsonObject(f['resolution'])['path'],
            ),
          )
          .toSet(),
      {
        ('dart', 'lib/app/main.dart', 'lib/core/private.dart'),
        ('ts', 'ts/app/main.ts', 'ts/core/private.ts'),
      },
    );
    for (final (key, value, code) in [
      ('scope', ['lib/app/', 'ts/app/'], 'LOCAL_TARGET_OUTSIDE_SCOPE'),
      ('exclude', ['lib/core/', 'ts/core/'], 'LOCAL_TARGET_EXCLUDED'),
    ]) {
      final changed = copy()..[key] = value;
      final result = await inspect(changed);
      expect(
        jsonObjects(result.payload['violations'])
            .map((v) => (v['code'], v['rule_pointer'], v['path']))
            .toSet(),
        {(code, null, 'lib/app/main.dart'), (code, null, 'ts/app/main.ts')},
      );
    }
    final unowned = copy();
    jsonObjects(unowned['nodes'])[1]['owns'] = [
      'lib/core/planned.dart',
      'ts/core/planned.ts',
    ];
    final unownedReport = await inspect(unowned);
    expect(
      jsonObjects(unownedReport.payload['violations'])
          .map((v) => (v['code'], v['rule_pointer'], v['path']))
          .toSet(),
      {
        ('SOURCE_UNOWNED', null, 'lib/core/private.dart'),
        ('SOURCE_UNOWNED', null, 'ts/core/private.ts'),
        ('LOCAL_TARGET_UNOWNED', null, 'lib/app/main.dart'),
        ('LOCAL_TARGET_UNOWNED', null, 'ts/app/main.ts'),
      },
    );
    final layered = copy()
      ..['layers'] = [
        {
          'id': 'first',
          'members': ['core'],
        },
        {
          'id': 'last',
          'members': ['app'],
        },
      ];
    await fixture.write('architecture.yaml', layered);
    final layeredReport = await Inspection(bindings: bindings)
        .check(RepositorySelection(root.path));
    expect(layeredReport.payload['policy_valid'], false);
    expect(
      layeredReport.diagnostics.map((v) => (v['code'], v['rule_pointer'])),
      [('POLICY_ALLOW_DENIED_BY_LAYER', '/nodes/0/allows/0')],
    );
    layered['layers'] = (layered['layers'] as List<Object?>).reversed.toList();
    expect((await inspect(layered)).payload['violations'], isEmpty);
    await sources(terminal: true);
    await fixture.write('lib/core/terminal.dart', "import './private.dart';");
    await fixture.write('ts/core/terminal.ts', 'import "./private";');
    final fileCycles = await inspect(
      copy()..['intra_module_file_cycles'] = true,
    );
    expect(
      jsonObjects(fileCycles.payload['violations'])
          .map((v) => (v['code'], v['rule_pointer'])),
      [
        ('INTRA_MODULE_FILE_CYCLE', '/intra_module_file_cycles'),
        ('INTRA_MODULE_FILE_CYCLE', '/intra_module_file_cycles'),
      ],
    );
    expect(
      jsonObjects(fileCycles.payload['violations'])
          .map(
            (v) =>
                jsonObjects(v['witness'])
                    .map((e) => jsonObject(e['dependency'])['source'])
                    .toList(),
          )
          .toList(),
      [
        ['lib/core/private.dart', 'lib/core/terminal.dart'],
        ['ts/core/private.ts', 'ts/core/terminal.ts'],
      ],
    );
    await File('${root.path}/lib/core/terminal.dart').delete();
    await File('${root.path}/ts/core/terminal.ts').delete();
    await sources();
    await fixture.write('ts/app/script.ts', 'const script = true;');
    for (final (config, detection) in [
      ('one.json', 'legacy'),
      ('two.json', 'force'),
    ]) {
      await fixture.write('ts/$config', {
        'compilerOptions': {
          'noLib': true,
          'module': 'nodenext',
          'moduleDetection': detection,
        },
        'include': ['**/*.ts'],
      });
    }
    await fixture.write('ts/tsconfig.json', {
      'files': <String>[],
      'references': [
        {'path': './one.json'},
        {'path': './two.json'},
      ],
    });
    final uncertainPolicy = copy()..['structure'] = {'strict_modules': true};
    jsonObjects(uncertainPolicy['nodes'])[0]['allows'] = <String>[];
    await fixture.write('architecture.yaml', uncertainPolicy);
    final uncertain = await Inspection(bindings: bindings)
        .check(RepositorySelection(root.path));
    expect(uncertain.status, 'incomplete');
    expect(
      jsonObjects(uncertain.payload['unknowns'])
          .map((v) => (v['code'], v['path'], v['rule_pointer'])),
      [
        (
          'SOURCE_IDENTITY_CONFLICT',
          'ts/app/script.ts',
          '/structure/strict_modules',
        ),
      ],
    );
    expect(
      jsonObjects(uncertain.payload['violations'])
          .map((v) => (v['code'], v['path'], v['rule_pointer']))
          .toSet(),
      {
        ('DEPENDENCY_NOT_ALLOWED', 'lib/app/main.dart', '/nodes/0/allows'),
        ('DEPENDENCY_NOT_ALLOWED', 'ts/app/main.ts', '/nodes/0/allows'),
      },
    );
    await File('${root.path}/ts/app/script.ts').delete();
    await fixture.write('ts/tsconfig.json', {
      'compilerOptions': {'noLib': true, 'module': 'nodenext'},
      'include': ['**/*.ts'],
    });
    final private = copy();
    jsonObjects(private['nodes'])[1]['public'] = <String>[];
    final privateReport = await inspect(private);
    expect(
      jsonObjects(privateReport.payload['violations'])
          .map((v) => (v['code'], v['rule_pointer']))
          .toList(),
      [
        ('TARGET_NOT_PUBLIC', '/nodes/1/public'),
        ('TARGET_NOT_PUBLIC', '/nodes/1/public'),
      ],
    );
    final denied = copy();
    jsonObjects(denied['nodes'])[0]['allows'] = <String>[];
    final deniedReport = await inspect(denied);
    expect(
      jsonObjects(deniedReport.payload['violations'])
          .map((v) => (v['code'], v['rule_pointer']))
          .toList(),
      [
        ('DEPENDENCY_NOT_ALLOWED', '/nodes/0/allows'),
        ('DEPENDENCY_NOT_ALLOWED', '/nodes/0/allows'),
      ],
    );
    final direct = copy()
      ..['forbidden_dependencies'] = {
        'direct': {
          'from': [
            {'module': 'app'},
          ],
          'to': [
            {'module': 'core'},
          ],
        },
      };
    final directReport = await inspect(direct);
    expect(
      jsonObjects(directReport.payload['violations'])
          .map((v) => (v['code'], v['rule_pointer']))
          .toList(),
      [
        ('DEPENDENCY_FORBIDDEN', '/forbidden_dependencies/direct'),
        ('DEPENDENCY_FORBIDDEN', '/forbidden_dependencies/direct'),
      ],
    );
    final exceptionPolicy = jsonObject(jsonDecode(jsonEncode(direct)));
    jsonObject(
      jsonObject(exceptionPolicy['forbidden_dependencies'])['direct'],
    )['except_from'] = [
      {'path': 'lib/app/main.dart'},
      {'path': 'ts/app/main.ts'},
    ];
    final excepted = await inspect(exceptionPolicy);
    expect(excepted.payload['violations'], isEmpty);
    await sources(self: true);
    final self = copy()..['structure'] = {'forbid_self_dependencies': true};
    final selfReport = await inspect(self);
    expect(
      jsonObjects(selfReport.payload['violations']).map((v) => v['code']),
      ['SELF_DEPENDENCY', 'SELF_DEPENDENCY'],
    );
    await sources(reverse: true);
    final cyclic = copy();
    jsonObjects(cyclic['nodes'])[1]['allows'] = ['app'];
    final cycle = await inspect(cyclic);
    expect(jsonObjects(cycle.payload['violations']).map((v) => v['code']), [
      'MODULE_DEPENDENCY_CYCLE',
    ]);
    await sources(terminal: true);
    final reachability = copy()
      ..['forbidden_reachability'] = {
        for (final (name, app, target) in [
          ('dart', 'lib/app/main.dart', 'lib/core/terminal.dart'),
          ('ts', 'ts/app/main.ts', 'ts/core/terminal.ts'),
        ])
          name: {
            'from': [
              {'path': app},
            ],
            'to': [
              {'path': target},
            ],
          },
      };
    final transitive = await inspect(reachability);
    expect(
      jsonObjects(transitive.payload['violations']).map((v) => v['code']),
      ['REACHABILITY_FORBIDDEN', 'REACHABILITY_FORBIDDEN'],
    );
    final witnesses = jsonObjects(transitive.payload['violations'])
        .map(
          (v) =>
              jsonObjects(v['witness'])
                  .map((e) => jsonObject(e['dependency'])['source'])
                  .toList(),
        )
        .toList();
    expect(witnesses, [
      ['lib/app/main.dart', 'lib/core/private.dart'],
      ['ts/app/main.ts', 'ts/core/private.ts'],
    ]);
    final required = copy()
      ..['external_dependencies'] = {
        'packages': [
          {'project': 'dart', 'root': './'},
          {'project': 'ts', 'root': './'},
        ],
      }
      ..['structure'] = {
        'required_files': [
          {'project': 'dart', 'root': './', 'path': 'lib/core/missing.dart'},
          {'project': 'ts', 'root': './', 'path': 'ts/core/missing.ts'},
        ],
      };
    await fixture.write('package.json', {'name': 'mixed'});
    final missing = await inspect(required);
    expect(jsonObjects(missing.payload['violations']).map((v) => v['code']), [
      'STRUCTURE_REQUIRED_MISSING',
      'STRUCTURE_REQUIRED_MISSING',
    ]);
    await sources();
    await inspect(policy);
    Future<(int, String)> command(List<String> arguments) async {
      final out = StringBuffer(), err = StringBuffer();
      final exit = await CLI(bindings: bindings)
          .run(['--root', root.path, ...arguments], CliStreams(out, err));
      expect(err.toString(), isEmpty);
      return (exit, out.toString());
    }

    final planned = await command([
      'allows',
      '--paths',
      'ts/app/planned.ts',
      'lib/core/planned.dart',
    ]);
    expect(planned.$1, 0);
    final exports = <String, String>{};
    for (final format in ['mermaid', 'html']) {
      final output = await command(['export', '--format', format]);
      expect(output.$1, 0);
      expect(
        output.$2,
        contains(format == 'mermaid' ? 'n0 --> n1' : 'Application'),
      );
      exports[format] = output.$2;
    }
    await fixture.write('ts/app/main.ts', 'export {};');
    final removed = await inspect(policy);
    expect(
      jsonObjects(jsonObject(removed.payload['facts'])['edges'])
          .where((f) => f['project_id'] == 'ts'),
      isEmpty,
    );
    for (final format in ['mermaid', 'html']) {
      expect(
        (await command(['export', '--format', format])).$2,
        exports[format],
      );
    }
  }, skip: buildPath == null ? 'Requires authenticated native build' : false);
}
