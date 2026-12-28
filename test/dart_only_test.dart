// Explicit descriptor and adapter imports keep policy-only acquisition assertions at their actual boundaries.
// ignore_for_file: number-of-imports

import 'package:archway/src/core/plan/project_format.dart';
import 'package:archway/src/adapters/dart/project_format.dart';
import 'package:archway/src/adapters/dart/dart_adapter.dart';

import 'dart:convert';
import 'dart:io';

import 'package:archway/src/cli/cli.dart';
import 'package:archway/src/inspection/inspection.dart';
import 'package:archway/src/inspection/inspection_adapter_binding.dart';
import 'package:archway/src/core/plan/policy_definition.dart';
import 'package:archway/src/policy_loading/policy_loader.dart';
import 'package:test/test.dart';

import 'support/json_values.dart';

// Public composition admits Dart and TypeScript while private formats stay
// unavailable. Literal unsupported-input, no-write and explicitly injected
// Dart-only corpus controls distinguish refusal from silent acceptance.
// ignore: source-lines-of-code, halstead-volume, maintainability-index
void main() {
  test('public TypeScript starter preserves dry-run and creates an admitted policy', () async {
    final root = await fixture(scope: []);
    await File('${root.path}/architecture.yaml').delete();
    for (final dryRun in [true, false]) {
      final output = StringBuffer(), errors = StringBuffer();
      final code = await CLI().run([
        '--root',
        root.path,
        'init',
        '--template',
        'typescript',
        '--no-skill',
        if (dryRun) '--dry-run',
      ], CliStreams(output, errors));
      expect(code, 0, reason: output.toString());
      expect(errors.toString(), isEmpty);
      final result = jsonObject(jsonDecode(output.toString()));
      expect(jsonObject(result['payload'])['template'], 'typescript');
      expect(await File('${root.path}/architecture.yaml').exists(), !dryRun);
    }
    final output = StringBuffer(), errors = StringBuffer();
    expect(
      await CLI().run([
        '--root',
        root.path,
        'validate',
      ], CliStreams(output, errors)),
      0,
      reason: output.toString(),
    );
    final policy = await File('${root.path}/architecture.yaml').readAsString();
    expect(policy, contains('adapter: typescript'));
    expect(policy, contains('tsconfig: tsconfig.json'));
    expect(await root.list().length, 1);
  });

  test('public planned TypeScript commands keep bracket paths literal without native inputs', () async {
    final root = await fixture(
      scope: ['src/'],
      projects: [
        {
          'id': 'web',
          'adapter': 'typescript',
          'package_roots': ['./'],
          'tsconfig': 'tsconfig.json',
        },
      ],
    );
    final policyFile = File('${root.path}/architecture.yaml');
    final policy = jsonObject(jsonDecode(await policyFile.readAsString()));
    policy['nodes'] = [
      {
        'id': 'app',
        'responsibility': 'Application',
        'owns': ['src/[id]/'],
        'allows': <String>[],
        'public': 'all',
      },
    ];
    policy['external_dependencies'] = {
      'modules': {
        'app': {
          'allow': ['npm:@Scope/2.pkg', 'node:fs/promises', 'ts_lib:es2024'],
        },
      },
    };
    await policyFile.writeAsString(jsonEncode(policy));
    for (final command in <List<String>>[
      ['validate'],
      ['owner', 'src/[id]/planned.ts'],
      ['node', '--path', 'src/[id]/planned.ts'],
      [
        'allows',
        '--dependency',
        'src/[id]/planned.ts',
        'npm:@Scope/2.pkg',
        '--specifier',
        'npm:@Scope/2.pkg/subpath',
      ],
      [
        'allows',
        '--dependency',
        'src/[id]/planned.ts',
        'node:fs/promises',
        '--specifier',
        'node:fs/promises',
      ],
      [
        'allows',
        '--dependency',
        'src/[id]/planned.ts',
        'ts_lib:es2024',
        '--specifier',
        'es2024',
      ],
      ['export', '--format', 'mermaid'],
      ['export', '--format', 'html'],
    ]) {
      final output = StringBuffer(), errors = StringBuffer();
      final code = await CLI().run([
        '--root',
        root.path,
        ...command,
      ], CliStreams(output, errors));
      expect(code, 0, reason: '$command: $output $errors');
      expect(errors.toString(), isEmpty);
    }
    final output = StringBuffer(), errors = StringBuffer();
    expect(
      await CLI().run([
        '--root',
        root.path,
        'owner',
        'src/i/planned.ts',
      ], CliStreams(output, errors)),
      1,
    );
    expect(
      jsonObject(
        jsonObject(jsonDecode(output.toString()))['payload'],
      )['ownership'],
      'unowned',
    );
    expect(await root.list().length, 1);
  });

  test('early public errors use result seven', () async {
    final output = StringBuffer(), errors = StringBuffer();
    expect(
      await CLI().run(['unknown-command'], CliStreams(output, errors)),
      64,
    );
    expect(jsonObject(jsonDecode(output.toString()))['schema_version'], 7);
    expect(errors.toString(), isEmpty);
  });

  test('private mixed policy queries never open native bindings and public defaults reject them', () async {
    final root = await fixture(
      scope: ['src/'],
      projects: [
        {
          'id': 'native',
          'adapter': 'dart',
          'package_roots': ['./'],
        },
        {
          'id': 'alternate',
          'adapter': 'fixture',
          'package_roots': ['./'],
        },
      ],
    );
    final policyFile = File('${root.path}/architecture.yaml');
    final policy = jsonObject(jsonDecode(await policyFile.readAsString()));
    policy['nodes'] = [
      {
        'id': 'app',
        'responsibility': 'Application',
        'owns': ['src/'],
        'allows': <String>[],
        'public': 'all',
      },
    ];
    policy['external_dependencies'] = {
      'modules': {
        'app': {
          'allow': ['unit:alpha'],
        },
      },
    };
    await policyFile.writeAsString(jsonEncode(policy));
    final alternate = ProjectFormat(
      specifierComparison: SpecifierComparison.uriHead,
      adapterId: 'fixture',
      adapterLabel: 'Fixture',
      sourceExtensions: {'.unit'},
      mainManifestBasename: 'unit.meta',
      declarationSections: {'imports': true},
      nativeNames: dartProjectFormat.nativeNames,
      packageNamespace: 'unit',
      additionalUseNamespaces: {'sys'},
    );
    final events = <String>[];
    final bindings = InspectionBindings([
      for (final format in [dartProjectFormat, alternate])
        InspectionAdapterBinding(
          format: format,
          adapterVersion: 'policy-only-fixture',
          repeatedEvidenceCode: 'FIXTURE_REPEAT',
          contextDescriptorRecovery:
              'Repair the fixture context descriptor, then rerun check.',
          contextMembershipRecovery:
              'Repair the fixture context membership, then rerun check.',
          open: (runtime, selectedMainRoot) {
            events.add('open:${format.adapterId}');
            throw StateError('Policy-only command attempted native opening.');
          },
        ),
    ]);
    for (final command in <List<String>>[
      ['validate'],
      ['owner', 'src/planned.unit'],
      [
        'allows',
        '--dependency',
        'src/planned.unit',
        'unit:alpha',
        '--specifier',
        'unit:alpha/api',
      ],
    ]) {
      final output = StringBuffer(), errors = StringBuffer();
      final exit = await CLI(bindings: bindings)
          .run(['--root', root.path, ...command], CliStreams(output, errors));
      expect(exit, 0, reason: output.toString());
      expect(jsonObject(jsonDecode(output.toString()))['status'], 'ok');
      expect(errors.toString(), isEmpty);
      expect(events, isEmpty);
    }
    expect(await File('${root.path}/src/planned.unit').exists(), false);
    final output = StringBuffer(), errors = StringBuffer();
    final exit = await CLI().run([
      '--root',
      root.path,
      'check',
    ], CliStreams(output, errors));
    expect(exit, 2);
    final rejected = jsonObject(jsonDecode(output.toString()));
    expect(rejected['status'], 'invalid_policy');
    expect(
      jsonObjects(rejected['diagnostics']).single['rule_pointer'],
      '/projects/1/adapter',
    );
    expect(events, isEmpty);
    expect(errors.toString(), isEmpty);
  });
  test('init defaults to Dart without requiring a template option', () async {
    final root = await fixture(scope: []);
    await File('${root.path}/architecture.yaml').delete();
    final stdout = StringBuffer(), stderr = StringBuffer();
    final code = await CLI().run([
      '--root',
      root.path,
      'init',
      '--dry-run',
    ], CliStreams(stdout, stderr));
    expect(code, 0);
    expect(stderr.toString(), isEmpty);
    final result = jsonObject(jsonDecode(stdout.toString()));
    expect(jsonObject(result['payload'])['template'], 'dart');
    expect(jsonObject(result['payload'])['outcome'], 'planned');
    expect(await root.list().length, 0);
  });

  for (final template in ['go', 'mixed']) {
    test(
      'init rejects unsupported $template template without writes',
      () async {
        final root = await fixture(scope: []);
        await File('${root.path}/architecture.yaml').delete();
        final stdout = StringBuffer(), stderr = StringBuffer();
        final code = await CLI().run([
          '--root',
          root.path,
          'init',
          '--template',
          template,
          '--dry-run',
        ], CliStreams(stdout, stderr));
        expect(code, 64);
        expect(await root.list().length, 0);
      },
    );
  }

  test(
    'TypeScript policy declaration is rejected at its adapter pointer',
    () async {
      final root = await fixture(
        scope: [],
        projects: [
          {'id': 'web', 'adapter': 'typescript', 'tsconfig': 'tsconfig.json'},
        ],
      );
      final result = await loadPlan(
        RepositorySelection(root.path),
        formats: ProjectFormats([dartProjectFormat]),
      );
      expect(result.status, 'invalid_policy');
      expect(result.diagnostics.single.rulePointer, '/projects/0/adapter');
    },
  );

  test(
    'directory corpus includes Dart but ignores incidental JS and TS files',
    () async {
      final root = await fixture(scope: ['src/']);
      await Directory('${root.path}/src').create();
      for (final file in ['main.dart', 'build.js', 'tools.ts']) {
        await File('${root.path}/src/$file').writeAsString('');
      }
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(jsonObject(report.payload['observed'])['files'], 1);
      final coverage = jsonObject(report.payload['coverage']);
      expect(jsonObjects(coverage['files']).map((f) => f['path']), [
        'src/main.dart',
      ]);
      expect(report.projectVersions.single['adapter_version'], '0.1.0');
    },
  );

  test(
    'explicit non-Dart file scope is surfaced as unsupported warning',
    () async {
      final root = await fixture(scope: ['tools.ts']);
      await File('${root.path}/tools.ts').writeAsString('');
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(jsonObject(report.payload['observed'])['files'], 0);
      expect(
        jsonObjects(report.payload['warnings']).map((w) => w['code']),
        contains('UNSUPPORTED_SCOPE_FILE'),
      );
    },
  );
}

Future<Directory> fixture({
  required List<String> scope,
  List<Map<String, Object>> projects = const [
    {
      'id': 'app',
      'adapter': 'dart',
      'package_roots': ['./'],
    },
  ],
}) async {
  final root = await Directory.systemTemp.createTemp('archway-dart-only-');
  addTearDown(() => root.delete(recursive: true));
  await File('${root.path}/architecture.yaml').writeAsString(
    jsonEncode({
      'version': 5,
      'subsystems': <Object?>[],
      'projects': projects,
      'scope': scope,
      'exclude': <String>[],
      'nodes': <Object?>[],
    }),
  );
  return root;
}
