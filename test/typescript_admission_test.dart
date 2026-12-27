import 'dart:convert';
import 'dart:io';

import 'package:archway/src/adapters/dart/project_format.dart';
import 'package:archway/src/adapters/typescript/project_format.dart';
import 'package:archway/src/core/assessment/project_evidence.dart';
import 'package:archway/src/core/plan/policy_definition.dart';
import 'package:archway/src/inspection/inspection.dart';
import 'package:archway/src/inspection/inspection_adapter_binding.dart';
import 'package:test/test.dart';

import 'support/json_values.dart';

// Each request/precedence witness keeps its authored shape beside the opener
// observation; the paired assignment matrix protects format compatibility.
// ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code, maintainability-index
void main() {
  late Directory root;
  late List<ProjectRequest> requests;
  late InspectionBindings bindings;
  setUp(() async {
    final temporary = await Directory.systemTemp.createTemp(
      'archway-ts-request-',
    );
    root = Directory(await temporary.resolveSymbolicLinks());
    addTearDown(() => temporary.delete(recursive: true));
    requests = [];
    bindings = InspectionBindings([
      for (final format in [dartProjectFormat, typescriptProjectFormat])
        InspectionAdapterBinding(
          format: format,
          adapterVersion: 'request-observer',
          repeatedEvidenceCode: 'REQUEST_REPEAT',
          contextDescriptorRecovery: 'Repair configurations.',
          contextMembershipRecovery: 'Repair membership.',
          open: (runtime, selectedMainRoot) => InspectionAdapter(
            admit: (request) async {
              requests.add(request);
              return ProjectSession(
                ProjectEvidence(request, [], [], [], discoveryComplete: true),
                acquire: () => Future<void>.value(),
                retire: () => Future<void>.value(),
              );
            },
          ),
        ),
    ]);
  });

  Future<void> write(
    List<Map<String, Object?>> projects, {
    Object? structure,
  }) => File('${root.path}/architecture.yaml').writeAsString(
    jsonEncode({
      'version': 4,
      'projects': projects,
      'scope': ['src/'],
      'exclude': <String>[],
      'nodes': <Object?>[],
      'subsystems': <Object?>[],
      'structure': ?structure,
    }),
  );

  test('explicit planned config reaches the detached request with roots and options', () async {
    await Directory('${root.path}/src').create();
    await File('${root.path}/src/main.ts').writeAsString('export {};');
    await write(
      [
        {
          'id': 'ts',
          'adapter': 'typescript',
          'package_roots': ['./', 'src/', './'],
          'tsconfig': './configs/tsconfig.json',
        },
        {
          'id': 'dart',
          'adapter': 'dart',
          'package_roots': ['./'],
        },
      ],
      structure: {'strict_modules': true},
    );
    final report = await Inspection(bindings: bindings)
        .check(RepositorySelection(root.path));
    expect(
      report.payload['policy_valid'],
      true,
      reason: report.diagnostics.toString(),
    );
    expect(requests.map((r) => r.project.id), ['dart', 'ts']);
    final request = requests.last;
    expect(request.project.configFile, 'configs/tsconfig.json');
    expect(request.project.packageRoots, ['./', 'src/']);
    expect(request.expectedFiles, ['src/main.ts']);
    expect(request.option, 'strict_modules');
    expect(requests.first.project.configFile, isNull);
    expect(requests.first.option, isNull);
    expect(await File('${root.path}/configs/tsconfig.json').exists(), false);
  });

  final invalid =
      <({String name, Map<String, Object?> project, String pointer})>[
        (
          name: 'missing TS config',
          project: {
            'id': 'app',
            'adapter': 'typescript',
            'package_roots': ['./'],
          },
          pointer: '/projects/0/tsconfig',
        ),
        for (final value in [
          null,
          7,
          '',
          './',
          '../tsconfig.json',
          '/tsconfig.json',
          'src/*.json',
          'src/',
        ])
          (
            name: 'invalid TS config $value',
            project: {
              'id': 'app',
              'adapter': 'typescript',
              'package_roots': ['./'],
              'tsconfig': value,
            },
            pointer: '/projects/0/tsconfig',
          ),
        (
          name: 'Dart config is foreign',
          project: {
            'id': 'app',
            'adapter': 'dart',
            'package_roots': ['./'],
            'tsconfig': 'tsconfig.json',
          },
          pointer: '/projects/0/tsconfig',
        ),
        (
          name: 'unknown field precedes missing config',
          project: {
            'id': 'app',
            'adapter': 'typescript',
            'package_roots': ['./'],
            'foreign': true,
          },
          pointer: '/projects/0/foreign',
        ),
        (
          name: 'unknown adapter precedes foreign fields',
          project: {
            'id': 'app',
            'adapter': 'foreign',
            'package_roots': ['./'],
            'tsconfig': 'tsconfig.json',
          },
          pointer: '/projects/0/adapter',
        ),
        (
          name: 'empty roots',
          project: {
            'id': 'app',
            'adapter': 'typescript',
            'package_roots': <String>[],
            'tsconfig': 'tsconfig.json',
          },
          pointer: '/projects/0/package_roots',
        ),
      ];
  for (final value in invalid) {
    test('rejects ${value.name} before opening a supplier', () async {
      await write([value.project]);
      var opened = false;
      final guarded = InspectionBindings([
        for (final binding in bindings.byAdapter.values)
          InspectionAdapterBinding(
            format: binding.format,
            adapterVersion: binding.adapterVersion,
            repeatedEvidenceCode: binding.repeatedEvidenceCode,
            contextDescriptorRecovery: binding.contextDescriptorRecovery,
            contextMembershipRecovery: binding.contextMembershipRecovery,
            open: (runtime, mainRoot) {
              opened = true;
              return binding.open(runtime, mainRoot);
            },
          ),
      ]);
      final report = await Inspection(bindings: guarded)
          .check(RepositorySelection(root.path));
      expect(report.status, 'invalid_policy');
      expect(report.diagnostics.single['rule_pointer'], value.pointer);
      expect(opened, false);
      expect(requests, isEmpty);
    });
  }

  test(
    'duplicate IDs retain their pointer before any supplier opens',
    () async {
      await write([
        {
          'id': 'app',
          'adapter': 'typescript',
          'package_roots': ['./'],
          'tsconfig': 'tsconfig.json',
        },
        {
          'id': 'app',
          'adapter': 'dart',
          'package_roots': ['./'],
        },
      ]);
      final report = await Inspection(bindings: bindings)
          .check(RepositorySelection(root.path));
      expect(report.diagnostics.single['code'], 'DUPLICATE_PROJECT_ID');
      expect(report.diagnostics.single['rule_pointer'], '/projects/1/id');
      expect(requests, isEmpty);
    },
  );

  for (final format in [dartProjectFormat, typescriptProjectFormat]) {
    for (final projectCount in [1, 2]) {
      test(
        '${format.adapterId} keeps $projectCount project assignments distinct from context cells',
        () async {
          final file = 'src/main${format.sourceExtensions.first}';
          await Directory('${root.path}/src').create();
          await File('${root.path}/$file').writeAsString('// source');
          await write([
            for (var index = 0; index < projectCount; index++)
              {
                'id': 'p$index',
                'adapter': format.adapterId,
                'package_roots': ['./'],
                if (format == typescriptProjectFormat)
                  'tsconfig': 'tsconfig.json',
              },
          ]);
          final binding = InspectionAdapterBinding(
            format: format,
            adapterVersion: 'native-context-port',
            repeatedEvidenceCode: 'REPEAT',
            contextDescriptorRecovery: 'Repair configurations.',
            contextMembershipRecovery: 'Repair membership.',
            open: (runtime, selectedMainRoot) => InspectionAdapter(
              admit: (request) async {
                final evidence = ProjectEvidence(
                  request,
                  [
                    for (final context in ['first', 'second'])
                      ContextAdmission(
                        context,
                        {'context': context},
                        [SourceCell(file, context)],
                      ),
                  ],
                  [],
                  [],
                  discoveryComplete: true,
                );
                return ProjectSession(
                  evidence,
                  acquire: () => Future<void>.value(),
                  retire: () => Future<void>.value(),
                );
              },
            ),
          );
          final report = await Inspection(
            bindings: InspectionBindings([binding]),
          ).check(RepositorySelection(root.path));
          final row = jsonObjects(
            jsonObject(report.payload['coverage'])['files'],
          ).single;
          final assigned =
              format == typescriptProjectFormat && projectCount == 1;
          expect(row['assignment'], assigned ? 'assigned' : 'ambiguous');
          expect(row['project_id'], assigned ? 'p0' : null);
          expect(row['context_id'], isNull);
          expect(row['candidates'], hasLength(projectCount * 2));
          expect(row['analysis'], 'not_attempted');
        },
      );
    }
  }
}
