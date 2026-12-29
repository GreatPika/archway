// Real policy, filesystem and lifecycle fixtures cross the private composition.
// These dependencies keep the independent assertions at their admitted seams.
// The SHA-256 library independently checks exact original policy bytes.
// ignore_for_file: number-of-imports, number-of-external-imports

import 'dart:convert';
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:archway/src/cli/cli.dart';
import 'package:archway/src/cli/cli_output.dart';
import 'package:archway/src/core/assessment/assessment.dart';
import 'package:archway/src/adapters/dart/dart_adapter.dart';
import 'package:archway/src/adapters/dart/resources.dart';
import 'package:archway/src/inspection/corpus.dart';
import 'package:archway/src/inspection/inspection.dart';
import 'package:archway/src/inspection/inspection_adapter_binding.dart';
import 'package:archway/src/observations/observations.dart';
import 'package:archway/src/observations/observed_inputs.dart';
import 'package:archway/src/core/assessment/project_evidence.dart';
import 'package:archway/src/core/plan/policy_definition.dart';
import 'package:archway/src/core/plan/plan.dart';
import 'package:archway/src/policy_loading/policy_loader.dart';
import 'package:archway/src/core/plan/project_format.dart';
import 'package:test/test.dart';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

import '../support/json_values.dart';
import '../support/dart_fixture.dart';
import '../../tool/validation/json_schema.dart';

// Delegate the real policy-read path, including both synchronous and async
// filesystem metadata operations; omitted File members stay unreachable.
// The faithful File boundary requires these 14 delegated/required methods.
// ignore: number-of-methods
final class _PolicyReadFile implements File {
  final File native;
  final List<String> reads;
  _PolicyReadFile(this.native, this.reads);

  @override
  String get path => native.path;
  @override
  Uri get uri => native.uri;
  @override
  Directory get parent => native.parent;
  @override
  File get absolute => native.absolute;
  @override
  Future<bool> exists() => native.exists();
  @override
  bool existsSync() => native.existsSync();
  @override
  Future<String> resolveSymbolicLinks() => native.resolveSymbolicLinks();
  @override
  String resolveSymbolicLinksSync() => native.resolveSymbolicLinksSync();
  @override
  Future<FileStat> stat() => native.stat();
  @override
  FileStat statSync() => native.statSync();
  @override
  Future<Uint8List> readAsBytes() {
    reads.add(path);
    return native.readAsBytes();
  }

  @override
  Uint8List readAsBytesSync() {
    reads.add(path);
    return native.readAsBytesSync();
  }

  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final _importRelation = DependencyRelation('import', participatesInGraph: true);
final _exportRelation = DependencyRelation('export', participatesInGraph: true);
final _partRelation = DependencyRelation('part', participatesInGraph: true);
final _partOfRelation = DependencyRelation(
  'part_of',
  participatesInGraph: false,
);

final _alternate = _format({'imports': true, 'patches': false}, {'.unit'}, {
  'sys',
});

ProjectFormat _format(
  Map<String, bool> sections,
  Set<String> extensions,
  Set<String> namespaces,
) => ProjectFormat(
  specifierComparison: SpecifierComparison.uriHead,
  adapterId: 'fixture',
  supportsTypeOnly: true,
  adapterLabel: 'Fixture',
  sourceExtensions: extensions,
  mainManifestBasename: 'unit.meta',
  declarationSections: sections,
  nativeNames: NativeNameAlphabet(
    starters: 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ'.split(''),
    continuations: 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ'.split(
      '',
    ),
  ),
  packageNamespace: 'unit',
  additionalUseNamespaces: namespaces,
);

// Each mixed boundary scenario keeps private effect providers and literal
// expectations beside its setup; splitting captures would hide lifecycle order.
// ignore: source-lines-of-code, halstead-volume, maximum-nesting-level, cyclomatic-complexity, maintainability-index
void main() {
  test(
    'duplicate bindings reject before any policy input is observed',
    () async {
      final root = await _root();
      await _writePolicy(root, {
        'version': 5,
        'projects': [
          {
            'id': 'app',
            'adapter': 'dart',
            'package_roots': ['./'],
          },
        ],
        'scope': <String>[],
        'exclude': <String>[],
        'subsystems': <Object?>[],
        'nodes': <Object?>[],
      });
      final events = <String>[];
      Object? caught;
      await IOOverrides.runZoned(
        () async {
          try {
            final bindings = InspectionBindings([
              dartAdapterBinding,
              dartAdapterBinding,
            ]);
            await Inspection(bindings: bindings)
                .check(RepositorySelection(root.path));
          } on Object catch (error) {
            if (error is! ArgumentError) rethrow;
            caught = error;
          }
        },
        createFile: (path) =>
            _PolicyReadFile(Zone.root.run(() => File(path)), events),
      );
      expect(
        {'rejected': caught is ArgumentError, 'reads': events},
        {'rejected': true, 'reads': <String>[]},
      );
    },
  );
  test('invalid preparation pairing releases every opened adapter despite cleanup failure', () async {
    final root = await _root();
    await _writePolicy(root, {
      'version': 5,
      'projects': [
        {
          'id': 'a',
          'adapter': 'dart',
          'package_roots': ['./'],
        },
        {
          'id': 'b',
          'adapter': 'fixture',
          'package_roots': ['./'],
        },
      ],
      'scope': <String>[],
      'exclude': <String>[],
      'subsystems': <Object?>[],
      'nodes': <Object?>[],
    });
    final handles = <String, RandomAccessFile>{};
    addTearDown(() async {
      for (final handle in handles.values) {
        try {
          await handle.close();
        } on FileSystemException {
          // Inspection already released this fallback handle.
        }
      }
    });
    for (final id in ['dart', 'fixture']) {
      await File('${root.path}/$id.bin').writeAsBytes([1, 2, 3]);
    }
    final cleanupFailure = StateError('first adapter cleanup failed');
    final events = <String>[];
    final bindings = InspectionBindings([
      for (final format in [dartAdapterBinding.format, _alternate])
        InspectionAdapterBinding(
          format: format,
          adapterVersion: 'pairing-fixture',
          repeatedEvidenceCode: 'FIXTURE_REPEAT',
          contextDescriptorRecovery:
              'Repair the fixture context descriptor, then rerun check.',
          contextMembershipRecovery:
              'Repair the fixture context membership, then rerun check.',
          canPrepareBeforeTraversal: format.adapterId == 'fixture',
          open: (runtime, selectedMainRoot) {
            final id = format.adapterId;
            events.add('open:$id');
            final handle = File('${root.path}/$id.bin').openSync();
            handles[id] = handle;
            return InspectionAdapter(
              admit: (request) async {
                events.add('admit:${request.project.id}');
                return ProjectSession(
                  ProjectEvidence(request, [], [], [], discoveryComplete: true),
                  acquire: () async => events.add('acquire'),
                  retire: () async => events.add('retire'),
                );
              },
              dispose: () {
                events.add('dispose:$id');
                handle.closeSync();
                if (id == 'dart') throw cleanupFailure;
              },
            );
          },
        ),
    ]);
    await expectLater(
      Inspection(bindings: bindings).check(RepositorySelection(root.path)),
      throwsA(
        isA<StateError>().having(
          (error) => error.message,
          'message',
          'Preparation capability requires paired start and discard operations.',
        ),
      ),
    );
    expect(handles.keys, ['dart', 'fixture']);
    for (final handle in handles.values) {
      await expectLater(handle.readByte(), throwsA(isA<FileSystemException>()));
    }
    expect(events, [
      'open:dart',
      'admit:a',
      'open:fixture',
      'retire',
      'dispose:dart',
      'dispose:fixture',
    ]);
  });
  test(
    'mixed bindings open lazily once and freeze empty admissions in ID order',
    () async {
      final root = await _root();
      final policy = _sharedVerdictPolicy(mixed: true);
      policy['projects'] = [
        {
          'id': 'c',
          'adapter': 'fixture',
          'package_roots': ['./'],
        },
        {
          'id': 'b',
          'adapter': 'dart',
          'package_roots': ['./'],
        },
        {
          'id': 'a',
          'adapter': 'fixture',
          'package_roots': ['./'],
        },
      ];
      policy['scope'] = <String>[];
      await _writePolicy(root, policy);
      final events = <String>[];
      final sessions = <ProjectSession>[];
      InspectionAdapterBinding binding(ProjectFormat format) =>
          InspectionAdapterBinding(
            format: format,
            adapterVersion: 'ordered-fixture',
            repeatedEvidenceCode: 'FIXTURE_REPEAT',
            contextDescriptorRecovery:
                'Repair the fixture context descriptor, then rerun check.',
            contextMembershipRecovery:
                'Repair the fixture context membership, then rerun check.',
            open: (runtime, selectedMainRoot) {
              events.add('open:${format.adapterId}');
              return InspectionAdapter(
                admit: (request) async {
                  events.add('admit:${request.project.id}');
                  expect(request.expectedFiles, isEmpty);
                  final session = ProjectSession(
                    ProjectEvidence(
                      request,
                      [],
                      [],
                      [],
                      discoveryComplete: true,
                    ),
                    acquire: () async =>
                        events.add('acquire:${request.project.id}'),
                    retire: () async =>
                        events.add('retire:${request.project.id}'),
                  );
                  sessions.add(session);
                  return session;
                },
              );
            },
          );
      final report = await Inspection(
        bindings: InspectionBindings([
          binding(dartAdapterBinding.format),
          binding(_alternate),
        ]),
      ).check(RepositorySelection(root.path));
      expect(report.status, 'ok');
      expect(events, [
        'open:fixture',
        'admit:a',
        'open:dart',
        'admit:b',
        'admit:c',
        'acquire:a',
        'acquire:b',
        'acquire:c',
        'retire:a',
        'retire:b',
        'retire:c',
      ]);
      for (final session in sessions) {
        await session.acquire();
        await session.retire();
      }
      expect(events, hasLength(11));
      expect(
        jsonObjects(jsonObject(report.payload['coverage'])['projects'])
            .map((row) => (row['project_id'], row['status'])),
        [('a', 'complete'), ('b', 'complete'), ('c', 'complete')],
      );
    },
  );
  for (final failureStage in ['open', 'admit']) {
    test(
      'explicit $failureStage failure preserves originals and independent Dart denial',
      () async {
        final policy = _sharedVerdictPolicy(mixed: true);
        policy['projects'] = [
          {
            'id': 'c',
            'adapter': 'fixture',
            'package_roots': ['./'],
          },
          {
            'id': 'native',
            'adapter': 'dart',
            'package_roots': ['./'],
          },
          {
            'id': 'a',
            'adapter': 'fixture',
            'package_roots': ['./'],
          },
        ];
        (policy['nodes'] as List<Map<String, Object?>>)[1]['allows'] =
            <String>[];
        final root = await dartFixture(policy: jsonEncode(policy));
        final marker = File('${root.path}/failed-original.txt');
        await marker.writeAsString('original failed supplier');
        final original = await observeInput(marker.path, 'source', 'a');
        final events = <String>[];
        final failure = InspectionAdapterFailure(
          observations: [original],
          toolErrors: [
            {
              'code': 'FIXTURE_OPERATION_FAILED',
              'message': 'Original operational failure.',
            },
          ],
          runtimeVersion: failureStage == 'admit' ? 'fixture-runtime' : null,
        );
        final alternate = InspectionAdapterBinding(
          format: _alternate,
          adapterVersion: 'failure-fixture',
          repeatedEvidenceCode: 'FIXTURE_REPEAT',
          contextDescriptorRecovery:
              'Repair the fixture context descriptor, then rerun check.',
          contextMembershipRecovery:
              'Repair the fixture context membership, then rerun check.',
          open: (runtime, selectedMainRoot) {
            events.add('open:fixture');
            if (failureStage == 'open') throw failure;
            return InspectionAdapter(
              admit: (request) async {
                events.add('admit:${request.project.id}');
                expect(request.expectedFiles, isEmpty);
                if (request.project.id == 'a') throw failure;
                return ProjectSession(
                  ProjectEvidence(request, [], [], [], discoveryComplete: true),
                  acquire: () async => events.add('acquire:c'),
                  retire: () async => events.add('retire:c'),
                );
              },
            );
          },
        );
        final report = await runZoned(
          () => Inspection(
            bindings: InspectionBindings([dartAdapterBinding, alternate]),
          ).check(RepositorySelection(root.path)),
          zoneValues: {
            #archwayBeforeInputRecheck: () =>
                marker.writeAsStringSync('changed failed supplier'),
          },
        );
        expect(report.status, 'incomplete');
        expect(
          events,
          failureStage == 'open'
              ? ['open:fixture']
              : ['open:fixture', 'admit:a', 'admit:c', 'acquire:c', 'retire:c'],
        );
        expect(
          jsonObjects(report.payload['violations']).map(
            (row) => (
              row['code'],
              row['project_id'],
              row['path'],
              row['rule_pointer'],
            ),
          ),
          [
            (
              'DEPENDENCY_NOT_ALLOWED',
              'native',
              'lib/app/main.dart',
              '/nodes/1/allows',
            ),
          ],
        );
        expect(
          jsonObjects(report.payload['unknowns'])
              .any((row) => row['code'] == 'INPUT_CHANGED'),
          true,
        );
        expect(
          jsonObjects(report.payload['tool_errors'])
              .map((row) => row['project_id']),
          failureStage == 'open' ? ['a', 'c'] : ['a'],
        );
        expect(
          jsonObjects(jsonObject(report.payload['coverage'])['projects'])
              .map((row) => (row['project_id'], row['status'])),
          [
            ('a', 'failed'),
            ('c', failureStage == 'open' ? 'failed' : 'complete'),
            ('native', 'complete'),
          ],
        );
        expect(
          jsonObjects(jsonObject(report.payload['facts'])['edges'])
              .single['source'],
          'lib/app/main.dart',
        );
      },
    );
  }
  test('one mixed check joins real Dart and private local facts', () async {
    final root = await dartFixture(
      policy: jsonEncode(_sharedVerdictPolicy(mixed: true)),
    );
    final loaded = await loadPlan(
      RepositorySelection(root.path),
      formats: ProjectFormats([dartAdapterBinding.format, _alternate]),
    );
    expect(loaded.diagnostics, isEmpty);
    final plan = loaded.plan;
    if (plan == null) fail('Expected the private mixed policy to load.');
    expect(await File('${root.path}/units/app/planned.unit').exists(), false);
    expect(plan.owner('units/app/planned.unit').ownerId, 'alternate_app');
    expect(plan.owner('lib/core/planned.dart').ownerId, 'shared');
    final allowed = plan.allowsPaths(
      'units/app/planned.unit',
      'lib/core/planned.dart',
    );
    expect(allowed.decision, 'allowed');
    expect(allowed.reason, 'declared_allow');
    expect(allowed.rulePointer, isNull);
    final denied = plan.allowsPaths(
      'units/app/planned.unit',
      'lib/app/planned.dart',
    );
    expect(denied.decision, 'denied');
    expect(denied.rulePointer, '/nodes/2/allows');
    final html = formatExplorerHtml(
      plan,
      'architecture.yaml',
      outputPath: null,
    );
    final graph = jsonObject(
      jsonDecode(
        html
            .split('<script type="application/json" id="archway-data">')[1]
            .split('</script>')[0],
      ),
    );
    expect(
      graph['links'],
      unorderedEquals([
        {'from': 'native_app', 'to': 'shared'},
        {'from': 'alternate_app', 'to': 'shared'},
      ]),
    );
    for (final path in ['units/app/main.unit', 'units/shared/base.unit']) {
      final file = File('${root.path}/$path');
      await file.parent.create(recursive: true);
      await file.writeAsString('private factual input');
    }
    var includeCrossFormatFact = true;
    final events = <String>[];
    final optionRequests = <String?>[];
    final alternate = InspectionAdapterBinding(
      format: _alternate,
      adapterVersion: 'mixed-fixture',
      repeatedEvidenceCode: 'FIXTURE_REPEAT',
      contextDescriptorRecovery:
          'Repair the fixture context descriptor, then rerun check.',
      contextMembershipRecovery:
          'Repair the fixture context membership, then rerun check.',
      open: (runtime, selectedMainRoot) {
        events.add('open');
        return InspectionAdapter(
          admit: (request) async {
            events.add('admit:${request.project.id}');
            optionRequests.add(request.option);
            expect(request.expectedFiles, [
              'units/app/main.unit',
              'units/shared/base.unit',
            ]);
            final cells = [
              for (final path in request.expectedFiles)
                SourceCell(path, 'alternate-context'),
            ];
            final evidence = ProjectEvidence(
              request,
              [
                ContextAdmission('alternate-context', {'fixture': true}, cells),
              ],
              [
                for (final path in request.expectedFiles)
                  await observeInput(
                    '${root.path}/$path',
                    'source',
                    request.project.id,
                  ),
              ],
              [],
              discoveryComplete: true,
            );
            return ProjectSession(
              evidence,
              acquire: () async {
                events.add('acquire');
                for (final cell in cells) {
                  cell.coverage = WorkCoverage.complete;
                }
                for (final target in [
                  'lib/app/main.dart',
                  if (includeCrossFormatFact) 'lib/core/private.dart',
                ]) {
                  evidence.facts.add(
                    DirectDependencyFact(
                      contextId: 'alternate-context',
                      source: 'units/app/main.unit',
                      span: (
                        startLine: 1,
                        startColumn: 1,
                        endLine: 1,
                        endColumn: 9,
                      ),
                      branch: 0,
                      kind: _importRelation,
                      specifier: target,
                      typeOnly: false,
                      target: DirectLocalTarget(
                        path: target,
                        canonicalFileUri: File('${root.path}/$target').uri
                            .toString(),
                        viaPath: null,
                      ),
                    ),
                  );
                }
              },
              retire: () async {
                events.add('retire');
              },
            );
          },
        );
      },
    );
    final bindings = InspectionBindings([dartAdapterBinding, alternate]);
    final report = await Inspection(bindings: bindings)
        .check(RepositorySelection(root.path));
    expect(
      report.status,
      'negative',
      reason: jsonEncode([report.diagnostics, report.payload]),
    );
    expect(report.payload['unknowns'], isEmpty);
    expect(report.payload['tool_errors'], isEmpty);
    expect(jsonObject(report.payload['observed'])['edges'], 3);
    expect(
      jsonObjects(jsonObject(report.payload['facts'])['edges'])
          .map(
            (edge) => (
              edge['project_id'],
              edge['source'],
              jsonObject(edge['resolution'])['path'],
            ),
          )
          .toSet(),
      {
        ('native', 'lib/app/main.dart', 'lib/core/private.dart'),
        ('alternate', 'units/app/main.unit', 'lib/app/main.dart'),
        ('alternate', 'units/app/main.unit', 'lib/core/private.dart'),
      },
    );
    final violation = jsonObjects(report.payload['violations']).single;
    expect(violation['code'], 'DEPENDENCY_NOT_ALLOWED');
    expect(violation['path'], 'units/app/main.unit');
    expect(violation['project_id'], 'alternate');
    expect(violation['rule_pointer'], '/nodes/2/allows');
    expect(events, ['open', 'admit:alternate', 'acquire', 'retire']);
    expect(jsonObject(report.payload['input_identity'])['rechecked'], true);
    includeCrossFormatFact = false;
    events.clear();
    final withoutFact = await Inspection(bindings: bindings)
        .check(RepositorySelection(root.path));
    expect(withoutFact.status, 'negative');
    expect(withoutFact.payload['violations'], report.payload['violations']);
    expect(jsonObject(withoutFact.payload['observed'])['edges'], 2);
    expect(
      jsonObjects(jsonObject(withoutFact.payload['facts'])['edges'])
          .map(
            (edge) => (
              edge['project_id'],
              edge['source'],
              jsonObject(edge['resolution'])['path'],
            ),
          )
          .toSet(),
      {
        ('native', 'lib/app/main.dart', 'lib/core/private.dart'),
        ('alternate', 'units/app/main.unit', 'lib/app/main.dart'),
      },
    );
    expect(
      {for (final node in plan.declaredProjection()) node.id: node.allows},
      {
        'shared': <String>[],
        'native_app': ['shared'],
        'alternate_app': ['shared'],
      },
    );
    expect(events, ['open', 'admit:alternate', 'acquire', 'retire']);
    final strictPolicy = _sharedVerdictPolicy(mixed: true);
    jsonObjects(strictPolicy['nodes'])[2]['allows'] = ['shared', 'native_app'];
    final nativeSource = File('${root.path}/lib/app/main.dart');
    await nativeSource.writeAsString('void main() {}\n');
    for (final strict in [false, true]) {
      strictPolicy['structure'] = {'strict_libraries': strict};
      await File('${root.path}/architecture.yaml')
          .writeAsString(jsonEncode(strictPolicy));
      optionRequests.clear();
      final allowed = await Inspection(bindings: bindings)
          .check(RepositorySelection(root.path));
      expect(
        allowed.status,
        'ok',
        reason: jsonEncode([allowed.diagnostics, allowed.payload]),
      );
      expect(allowed.payload['violations'], isEmpty);
      expect(allowed.payload['unknowns'], isEmpty);
      expect(allowed.payload['tool_errors'], isEmpty);
      expect(jsonObject(allowed.payload['observed'])['edges'], 1);
      expect(optionRequests, [null]);
    }
    // The escaped separator resolves normally but is not canonical URI spelling.
    await nativeSource.writeAsString(
      "import '..\\x2fcore/private.dart';\nvoid main() {}\n",
    );
    optionRequests.clear();
    final strictDart = await Inspection(bindings: bindings)
        .check(RepositorySelection(root.path));
    expect(strictDart.status, 'negative');
    expect(strictDart.payload['unknowns'], isEmpty);
    expect(strictDart.payload['tool_errors'], isEmpty);
    final nativeViolation = jsonObjects(strictDart.payload['violations'])
        .single;
    expect(nativeViolation['code'], 'NONCANONICAL_DEPENDENCY_URI');
    expect(nativeViolation['path'], 'lib/app/main.dart');
    expect(nativeViolation['project_id'], 'native');
    expect(nativeViolation['rule_pointer'], '/structure/strict_libraries');
    expect(optionRequests, [null]);
  });
  test('mixed verdict fixture has a healthy native Dart control', () async {
    final root = await dartFixture(
      policy: jsonEncode(_sharedVerdictPolicy(mixed: false)),
    );
    final report = await Inspection(
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
    expect(
      report.status,
      'ok',
      reason: jsonEncode([report.diagnostics, report.payload]),
    );
    expect(report.payload['unknowns'], isEmpty);
    expect(report.payload['tool_errors'], isEmpty);
    final edges = jsonObjects(jsonObject(report.payload['facts'])['edges']);
    expect(edges, hasLength(1));
    expect(edges.single['source'], 'lib/app/main.dart');
    expect(edges.single['resolution'], {
      'kind': 'local',
      'path': 'lib/core/private.dart',
      'canonical_file_uri': File('${root.path}/lib/core/private.dart').uri
          .toString(),
      'via_path': null,
    });
    expect(jsonObject(report.payload['input_identity'])['rechecked'], true);
  });
  // This callback asserts dormant rejection and active controls at loadPlan.
  // ignore: missing-test-assertion
  test(
    'only declared projects authorize supplied named vocabulary',
    _activeVocabulary,
  );

  // Assertions remain at the real loader boundary in this callback.
  // ignore: missing-test-assertion
  test(
    'mixed declarations retain native sections grammar and demands',
    _mixedDeclarations,
  );

  // Assertions remain at the real loader boundary in this callback.
  // ignore: missing-test-assertion
  test(
    'declaration placement keys belong to their referenced project',
    _projectPlacementKey,
  );

  // Assertions remain at the real loader boundary in this callback.
  // ignore: missing-test-assertion
  test(
    'duplicate project IDs precede dependent vocabulary diagnostics',
    _duplicateProjectPrecedence,
  );

  // Assertions remain at the real loader boundary in this callback.
  // ignore: missing-test-assertion
  test(
    'active claims fail at the later original project before vocabulary use',
    _extensionCollision,
  );

  // Assertions remain at the real loader boundary in this callback.
  // ignore: missing-test-assertion
  test(
    'active namespace collision retains the later adapter pointer',
    _namespaceCollision,
  );

  // Assertions remain at the real loader boundary in this callback.
  // ignore: missing-test-assertion
  test('mixed loader preserves each bound vocabulary', _mixedVocabulary);
  // The callback compares independently authored ordered operational rows.
  // ignore: missing-test-assertion
  test(
    'Dart stages retain distinct typed and generic causes for each supplier',
    _stageSummary,
  );

  // Complete authored fields are asserted by the callbacks at Inspection.check.
  // ignore: missing-test-assertion
  test(
    'project diagnostics preserve all fields and their original channels',
    _projectFields,
  );
  // The callback compares exact channels and native safe publication together.
  // ignore: missing-test-assertion
  test(
    'project projection preserves safe identities, exact order and opaque failures',
    _safeProjection,
  );

  // The callback observes the real common acquisition boundaries and report.
  // ignore: missing-test-assertion
  test(
    'failed examples stop reference corpus and adapter acquisition',
    _exampleAcquisition,
  );

  // This callback checks the complete common report at the bound adapter seam.
  // ignore: missing-test-assertion
  test(
    'named reachability masks exact proved URI pairs and reports original unused entries',
    _namedMasks,
  );

  // The callback asserts the common report and production rejection.
  // ignore: missing-test-assertion
  test(
    'qualified module cycles cross alternate projects and retain access decisions',
    _codeCycles,
  );
  // The fixture callback below asserts owning results; DCM does not follow assertions across this call.
  // ignore: missing-test-assertion
  test('captured alternate format governs policy admission', _policyCapture);
  // The fixture callback below asserts owning results; DCM does not follow assertions across this call.
  // ignore: missing-test-assertion
  test(
    'alternate filesystem census admits exact alternate sources',
    _physicalDomains,
  );
  // The fixture callback below asserts owning results; DCM does not follow assertions across this call.
  // ignore: missing-test-assertion
  test(
    'alternate check reaches real common decisions and original replay',
    _alternateCheck,
  );
}

// One literal shared-owner policy preserves original declaration pointers in
// native and mixed controls; extracting node fragments would obscure that oracle.
// The literal fixture has 42 source lines.
// ignore: source-lines-of-code
Map<String, Object?> _sharedVerdictPolicy({required bool mixed}) => {
  'version': 5,
  'subsystems': <Object?>[],
  'projects': [
    {
      'id': 'native',
      'adapter': 'dart',
      'package_roots': ['./'],
    },
    if (mixed)
      {
        'id': 'alternate',
        'adapter': 'fixture',
        'package_roots': ['./'],
      },
  ],
  'scope': ['./'],
  'exclude': <String>[],
  'nodes': [
    {
      'id': 'shared',
      'responsibility': 'Shared language-independent boundary',
      'owns': ['lib/core/', 'units/shared/'],
      'allows': <String>[],
      'public': 'all',
    },
    {
      'id': 'native_app',
      'responsibility': 'Native Dart application',
      'owns': ['lib/app/'],
      'allows': ['shared'],
      'public': 'all',
    },
    {
      'id': 'alternate_app',
      'responsibility': 'Private alternate application',
      'owns': ['units/app/'],
      'allows': ['shared'],
      'public': 'all',
    },
  ],
};

// One descriptor selection and literal rules compare dormant and active admission
// across the actual selector-bearing policy boundaries.
// ignore: source-lines-of-code, halstead-volume, maintainability-index
Future<void> _activeVocabulary() async {
  final root = await _root();
  final formats = ProjectFormats([dartAdapterBinding.format, _alternate]);
  for (final (fields, pointer) in <(Map<String, Object?>, String)>[
    (
      {
        'external_dependencies': {
          'modules': {
            'app': {
              'allow': ['unit:alpha'],
            },
          },
        },
      },
      '/external_dependencies/modules/app/allow/0',
    ),
    (
      {
        'external_dependencies': {
          'modules': {
            'app': {
              'entrypoints': {
                'unit:alpha': {
                  'specifiers': {
                    'allow': ['unit:alpha/api'],
                  },
                  'targets': {
                    'deny': ['private.unit'],
                  },
                },
              },
            },
          },
        },
      },
      '/external_dependencies/modules/app/entrypoints/unit:alpha',
    ),
    (
      {
        'external_dependencies': {
          'owners': {'unit:alpha': 'app'},
        },
      },
      '/external_dependencies/owners/unit:alpha',
    ),
    (
      {
        'structure': {
          'dependency_roots': {'unit:alpha': 'lib/api.unit'},
        },
      },
      '/structure/dependency_roots/unit:alpha',
    ),
    (
      {
        'forbidden_dependencies': {
          'r': {
            'from': [
              {'module': 'app'},
            ],
            'to': [
              {'dependency': 'unit:alpha'},
            ],
          },
        },
      },
      '/forbidden_dependencies/r/to/0/dependency',
    ),
    (
      {
        'forbidden_dependencies': {
          'r': {
            'from': [
              {'module': 'app'},
            ],
            'to': [
              {'dependency': 'unit:alpha', 'target_file': 'api.unit'},
            ],
          },
        },
      },
      '/forbidden_dependencies/r/to/0/dependency',
    ),
    (
      {
        'forbidden_reachability': {
          'r': {
            'from': [
              {'module': 'app'},
            ],
            'to': [
              {'dependency': 'unit:alpha'},
            ],
          },
        },
      },
      '/forbidden_reachability/r/to/0/dependency',
    ),
    (
      {
        'forbidden_reachability': {
          'r': {
            'from': [
              {'module': 'app'},
            ],
            'to': [
              {'module': 'app'},
            ],
            'ignore_edges': [
              {
                'from': 'lib/a.dart',
                'to': {'dependency': 'unit:alpha', 'uri': 'unit:alpha/api'},
              },
            ],
          },
        },
      },
      '/forbidden_reachability/r/ignore_edges/0/to/dependency',
    ),
    (
      {
        'examples': [
          {
            'from': 'lib/a.dart',
            'to': {'dependency': 'unit:alpha', 'specifier': 'unit:alpha/api'},
            'expect': 'allowed',
          },
        ],
      },
      '/examples/0/to/dependency',
    ),
  ]) {
    final projects = <Map<String, Object?>>[
      {
        'id': 'dartApp',
        'adapter': 'dart',
        'package_roots': ['./'],
      },
    ];
    final policy = <String, Object?>{
      'version': 5,
      'projects': projects,
      'scope': ['lib/'],
      'exclude': <String>[],
      'subsystems': <Object?>[],
      'nodes': [
        {
          'id': 'app',
          'responsibility': 'App',
          'owns': ['lib/'],
          'allows': <String>[],
          'public': 'all',
        },
      ],
      ...fields,
    };
    await _writePolicy(root, policy);
    final dormant = await loadPlan(
      RepositorySelection(root.path),
      formats: formats,
    );
    expect(
      dormant.policyHash,
      'sha256:${sha256.convert(utf8.encode(jsonEncode(policy)))}',
    );
    expect(dormant.plan, isNull, reason: pointer);
    expect(dormant.diagnostics.single.rulePointer, pointer);
    projects.add({
      'id': 'nativeApp',
      'adapter': 'fixture',
      'package_roots': ['./'],
    });
    await _writePolicy(root, policy);
    final active = await loadPlan(
      RepositorySelection(root.path),
      formats: formats,
      evaluateExamples: true,
    );
    expect(
      active.diagnostics.map((row) => [row.code, row.message, row.rulePointer]),
      isEmpty,
      reason: pointer,
    );
    expect(
      active.policyHash,
      'sha256:${sha256.convert(utf8.encode(jsonEncode(policy)))}',
    );
    final plan = active.plan as Plan;
    expect(
      identical(
        plan.projectsById['dartApp']!.format,
        dartAdapterBinding.format,
      ),
      true,
    );
    expect(identical(plan.projectsById['nativeApp']!.format, _alternate), true);
    expect(plan.formatsByNamespace.keys, ['package', 'dart', 'unit', 'sys']);
  }
}

// Literal inputs and their exact loader outcomes form one admission experiment.
// ignore: source-lines-of-code, halstead-volume, maintainability-index
Future<void> _mixedDeclarations() async {
  final root = await _root();
  final packages = <Map<String, Object?>>[
    {
      'project': 'dartApp',
      'root': './',
      'dependencies': {
        'allow': ['alpha', 'alpha2'],
        'required': ['alpha'],
      },
    },
    {
      'project': 'nativeApp',
      'root': './',
      'imports': {
        'allow': ['alpha'],
        'required': ['alpha'],
      },
    },
    {
      'project': 'nativeAgain',
      'root': './',
      'imports': {
        'deny': ['beta'],
      },
    },
  ];
  final profiles = <String, Object?>{
    for (final id in ['dartApp', 'nativeApp'])
      id: {
        'project': id,
        'bindings': ['./'],
        'scope': ['./'],
        'exclude': <String>[],
        'source_roots': ['lib/'],
        'membership': {
          'declaration_presence': [
            {
              'root': './',
              'owner': 'app',
              'main_required': ['alpha'],
            },
          ],
        },
      },
  };
  final policy = <String, Object?>{
    'version': 5,
    'projects': [
      for (final id in ['dartApp', 'nativeApp', 'nativeAgain'])
        {
          'id': id,
          'adapter': id == 'dartApp' ? 'dart' : 'fixture',
          'package_roots': ['./'],
        },
    ],
    'scope': ['./'],
    'exclude': <String>[],
    'subsystems': <Object?>[],
    'nodes': [
      {
        'id': 'app',
        'responsibility': 'App',
        'owns': ['./'],
        'allows': <String>[],
        'public': 'all',
      },
    ],
    'external_dependencies': {'packages': packages},
    'structure': {'discovery': profiles},
  };
  final formats = ProjectFormats([dartAdapterBinding.format, _alternate]);
  await _writePolicy(root, policy);
  final loaded = await loadPlan(
    RepositorySelection(root.path),
    formats: formats,
  );
  expect(loaded.diagnostics, isEmpty);
  final plan = loaded.plan as Plan;
  expect(plan.selectedDependencies('dartApp').single.sections.keys, [
    'dependencies',
  ]);
  expect(plan.selectedDependencies('nativeApp').single.sections.keys, [
    'imports',
  ]);
  expect(plan.selectedDependencies('nativeAgain').single.sections.keys, [
    'imports',
  ]);
  expect(plan.requiredDependencies('dartApp').single.names.keys, ['alpha']);
  expect(plan.requiredDependencies('nativeApp').single.names.keys, ['alpha']);
  expect(plan.requiredDependencies('nativeAgain'), isEmpty);
  expect(plan.structure.discovery['nativeApp']!.project.id, 'nativeApp');
  for (final (field, value, pointer) in [
    (
      'dependencies',
      <String, Object?>{},
      '/external_dependencies/packages/1/dependencies',
    ),
    (
      'unknown',
      <String, Object?>{},
      '/external_dependencies/packages/1/unknown',
    ),
    (
      'patches',
      {
        'required': ['alpha'],
      },
      '/external_dependencies/packages/1/patches/required',
    ),
    (
      'imports',
      {
        'allow': ['alpha2'],
      },
      '/external_dependencies/packages/1/imports/allow/0',
    ),
  ]) {
    final original = Map<String, Object?>.of(packages[1]);
    packages[1][field] = value;
    await _writePolicy(root, policy);
    final rejected = await loadPlan(
      RepositorySelection(root.path),
      formats: formats,
    );
    expect(rejected.plan, isNull);
    expect(rejected.diagnostics.single.rulePointer, pointer);
    packages[1]
      ..clear()
      ..addAll(original);
  }
  final profile = profiles['nativeApp'] as Map<String, Object?>;
  final presence =
      (profile['membership'] as Map<String, Object?>)['declaration_presence']
          as List<Map<String, Object?>>;
  presence.single['main_required'] = ['alpha2'];
  await _writePolicy(root, policy);
  final rejected = await loadPlan(
    RepositorySelection(root.path),
    formats: formats,
  );
  expect(rejected.plan, isNull);
  expect(
    rejected.diagnostics.single.rulePointer,
    '/structure/discovery/nativeApp/membership/declaration_presence/0/main_required/0',
  );
}

// Literal inputs and their exact loader outcomes form one admission experiment.
// ignore: source-lines-of-code, halstead-volume
Future<void> _projectPlacementKey() async {
  final root = await _root();
  final policy = <String, Object?>{
    'version': 5,
    'projects': [
      {
        'id': 'dartApp',
        'adapter': 'dart',
        'package_roots': ['./'],
      },
      {
        'id': 'nativeApp',
        'adapter': 'fixture',
        'package_roots': ['./'],
      },
    ],
    'scope': ['./'],
    'exclude': <String>[],
    'subsystems': <Object?>[],
    'nodes': [
      {
        'id': 'app',
        'responsibility': 'App',
        'owns': ['./'],
        'allows': <String>[],
        'public': 'all',
      },
    ],
    'external_dependencies': {
      'packages': [
        {
          'project': 'dartApp',
          'root': './',
          'dependencies': {
            'allow': ['alpha'],
          },
        },
        {
          'project': 'nativeApp',
          'root': './',
          'imports': {
            'allow': ['alpha'],
          },
        },
      ],
      'declarations': {
        'unit:alpha': [
          {'project': 'dartApp', 'root': './'},
        ],
      },
    },
  };
  await _writePolicy(root, policy);
  final loaded = await loadPlan(
    RepositorySelection(root.path),
    formats: ProjectFormats([dartAdapterBinding.format, _alternate]),
  );
  expect(loaded.plan, isNull);
  expect(
    loaded.diagnostics.single.rulePointer,
    '/external_dependencies/declarations/unit:alpha',
  );
}

Future<void> _duplicateProjectPrecedence() async {
  final root = await _root();
  await _writePolicy(root, {
    'version': 5,
    'projects': [
      {
        'id': 'same',
        'adapter': 'fixture',
        'package_roots': ['./'],
      },
      {
        'id': 'same',
        'adapter': 'fixture',
        'package_roots': ['./'],
      },
    ],
    'scope': ['./'],
    'exclude': <String>[],
    'subsystems': <Object?>[],
    'nodes': <Object?>[],
    'external_dependencies': {
      'owners': {'dormant:alpha': 'missing'},
    },
  });
  final loaded = await loadPlan(
    RepositorySelection(root.path),
    formats: ProjectFormats([_alternate]),
  );
  expect(loaded.plan, isNull);
  expect(loaded.diagnostics.single.code, 'DUPLICATE_PROJECT_ID');
  expect(loaded.diagnostics.single.rulePointer, '/projects/1/id');
}

// Literal inputs and their exact loader outcomes form one admission experiment.
// ignore: halstead-volume
Future<void> _extensionCollision() async {
  final root = await _root();
  final collision = ProjectFormat(
    specifierComparison: SpecifierComparison.uriHead,
    adapterId: 'conflict',
    adapterLabel: 'Conflict',
    sourceExtensions: {'.unit'},
    mainManifestBasename: 'unit.meta',
    declarationSections: {'imports': true},
    nativeNames: _alternate.nativeNames,
    packageNamespace: 'other',
    additionalUseNamespaces: {},
  );
  await _writePolicy(root, {
    'version': 5,
    'projects': [
      {
        'id': 'left',
        'adapter': 'fixture',
        'package_roots': ['./'],
      },
      {
        'id': 'right',
        'adapter': 'conflict',
        'package_roots': ['./'],
      },
    ],
    'scope': ['./'],
    'exclude': <String>[],
    'subsystems': <Object?>[],
    'nodes': <Object?>[],
  });
  final loaded = await loadPlan(
    RepositorySelection(root.path),
    formats: ProjectFormats([_alternate, collision]),
  );
  expect(loaded.plan, isNull);
  expect(loaded.status, 'invalid_policy');
  expect(loaded.diagnostics.single.rulePointer, '/projects/1/adapter');
}

// Literal inputs and their exact loader outcomes form one admission experiment.
// ignore: halstead-volume
Future<void> _namespaceCollision() async {
  final root = await _root();
  final collision = ProjectFormat(
    specifierComparison: SpecifierComparison.uriHead,
    adapterId: 'conflict',
    adapterLabel: 'Conflict',
    sourceExtensions: {'.other'},
    mainManifestBasename: 'unit.meta',
    declarationSections: {'imports': true},
    nativeNames: _alternate.nativeNames,
    packageNamespace: 'unit',
    additionalUseNamespaces: {},
  );
  await _writePolicy(root, {
    'version': 5,
    'projects': [
      {
        'id': 'left',
        'adapter': 'fixture',
        'package_roots': ['./'],
      },
      {
        'id': 'right',
        'adapter': 'conflict',
        'package_roots': ['./'],
      },
    ],
    'scope': ['./'],
    'exclude': <String>[],
    'subsystems': <Object?>[],
    'nodes': <Object?>[],
  });
  final loaded = await loadPlan(
    RepositorySelection(root.path),
    formats: ProjectFormats([_alternate, collision]),
  );
  expect(loaded.plan, isNull);
  expect(loaded.status, 'invalid_policy');
  expect(loaded.diagnostics.single.rulePointer, '/projects/1/adapter');
}

Future<void> _mixedVocabulary() async {
  final root = await _root();
  await _writePolicy(root, {
    'version': 5,
    'projects': [
      {
        'id': 'dartApp',
        'adapter': 'dart',
        'package_roots': ['./'],
      },
      {
        'id': 'nativeApp',
        'adapter': 'fixture',
        'package_roots': ['./'],
      },
    ],
    'scope': ['./'],
    'exclude': <String>[],
    'subsystems': <Object?>[],
    'nodes': <Object?>[],
  });
  final loaded = await loadPlan(
    RepositorySelection(root.path),
    formats: ProjectFormats([dartAdapterBinding.format, _alternate]),
  );
  expect(loaded.diagnostics.map((row) => row.rulePointer), isEmpty);
  expect(loaded.status, 'ok');
  expect((loaded.plan as Plan).projects.map((row) => row.adapter), [
    'dart',
    'fixture',
  ]);
}

// The binding supplies native vocabulary; common Inspection owns all verdicts.
// Keep the literal policy, independent ranked facts and two observed orientations
// together: all controls judge this same cross-project check and production refusal.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index
Future<void> _codeCycles() async {
  final root = await _root();
  final names = ['a', 'b', 'c', 'd', 'e', 'f'];
  final policy = <String, Object?>{
    'version': 5,
    'projects': [
      for (final id in ['left', 'right'])
        {
          'id': id,
          'adapter': 'fixture',
          'package_roots': ['./'],
        },
    ],
    'scope': ['./'],
    'exclude': <String>[],
    'subsystems': <Object?>[],
    'nodes': [
      for (final id in names)
        {
          'id': id,
          'responsibility': id,
          'owns': ['$id/'],
          'allows': id == 'a'
              ? ['b']
              : id == 'c'
              ? ['d']
              : id == 'd'
              ? ['c']
              : <String>[],
          'public': ['$id/one.unit'],
        },
    ],
  };
  await _writePolicy(root, policy);
  for (final id in names) {
    await Directory('${root.path}/$id').create();
    await File('${root.path}/$id/one.unit').writeAsString('native fixture');
  }
  await File('${root.path}/unowned.unit').writeAsString('unowned');
  await File('${root.path}/a/z.unit').writeAsString('parallel source');
  // Explicit coordinate operands challenge each independent numeric rank position.
  // ignore: number-of-parameters
  DirectDependencyFact edge(
    String source,
    String target, {
    DependencyRelation? kind,
    int? branch = 0,
    int line = 1,
    int column = 1,
    int endLine = 1,
    int endColumn = 17,
    String basename = 'one.unit',
    String targetBasename = 'one.unit',
    bool typeOnly = false,
  }) => DirectDependencyFact(
    source: '$source/$basename',
    contextId: '$source-context',
    span: (
      startLine: line,
      startColumn: column,
      endLine: endLine,
      endColumn: endColumn,
    ),
    branch: branch,
    kind: kind ?? _importRelation,
    specifier: target,
    typeOnly: typeOnly,
    target: DirectLocalTarget(
      path: '$target/$targetBasename',
      canonicalFileUri: 'file:///native/$target/$targetBasename',
      viaPath: null,
    ),
  );
  final supplied = [
    edge('a', 'a', basename: 'z.unit'),
    edge('a', 'a', targetBasename: 'z.unit'),
    edge('a', 'b', basename: 'z.unit'),
    edge('a', 'b', line: 10, endLine: 10),
    edge('a', 'b', column: 2),
    edge('a', 'b', endLine: 2),
    edge('a', 'b', endColumn: 18),
    edge('a', 'b', typeOnly: true),
    edge('b', 'a', kind: _exportRelation, line: 2, endLine: 2),
    edge('c', 'd', kind: _partRelation, branch: null),
    edge('d', 'c'),
    edge('e', 'f', kind: _partRelation, branch: null),
    edge('f', 'e', kind: _partOfRelation, branch: null),
    edge('a', 'a'),
    edge('e', 'missing'),
  ];
  final events = <String>[];
  var repeatedNamed = false;
  var namedKeyDisagreement = false;
  final binding = InspectionAdapterBinding(
    format: _alternate,
    adapterVersion: 'cycle-fixture',
    repeatedEvidenceCode: 'FIXTURE_REPEAT',
    contextDescriptorRecovery:
        'Repair the fixture context descriptor, then rerun check.',
    contextMembershipRecovery:
        'Repair the fixture context membership, then rerun check.',
    open: (runtime, selectedMainRoot) => InspectionAdapter(
      admit: (request) async {
        final id = request.project.id;
        events.add('admit:$id');
        final sources = id == 'left' ? ['a', 'c', 'e'] : ['b', 'd', 'f'];
        final cells = [
          for (final source in sources)
            SourceCell('$source/one.unit', '$source-context'),
          if (id == 'left') SourceCell('a/z.unit', 'a-context'),
          if (id == 'left') SourceCell('unowned.unit', 'unowned-context'),
          if (id == 'left' && repeatedNamed)
            SourceCell('e/one.unit', 'e-context'),
          if (id == 'right') SourceCell('a/one.unit', 'a-context'),
        ].where((cell) => request.admitsSource(cell.file)).toList();
        final contextCells = <String, List<SourceCell>>{};
        for (final cell in cells) {
          contextCells.putIfAbsent(cell.contextId, () => []).add(cell);
        }
        final evidence = ProjectEvidence(
          request,
          [
            for (final entry in contextCells.entries)
              ContextAdmission(entry.key, {'native': entry.key}, entry.value),
          ],
          [],
          [],
          discoveryComplete: true,
        );
        return ProjectSession(
          evidence,
          acquire: () async {
            events.add('acquire:$id');
            for (final cell in evidence.cells) {
              cell.coverage = WorkCoverage.complete;
            }
            final facts = supplied
                .where(
                  (fact) => sources.any(
                    (source) => fact.source.startsWith('$source/'),
                  ),
                )
                .toList();
            if (id == 'right') {
              facts.add(edge('a', 'b'));
            }
            if (id == 'left') {
              for (final (source, context, target)
                  in <(String, String, DirectTarget)>[
                    (
                      'unowned.unit',
                      'unowned-context',
                      const DirectLocalTarget(
                        path: 'e/one.unit',
                        canonicalFileUri: 'file:///native/e/one.unit',
                        viaPath: null,
                      ),
                    ),
                    (
                      'e/one.unit',
                      'e-context',
                      const DirectLocalTarget(
                        path: 'unowned.unit',
                        canonicalFileUri: 'file:///native/unowned.unit',
                        viaPath: null,
                      ),
                    ),
                    (
                      'e/one.unit',
                      'e-context',
                      const DirectLocalTarget(
                        path: null,
                        canonicalFileUri: 'file:///outside.unit',
                        viaPath: null,
                      ),
                    ),
                    ('e/one.unit', 'e-context', const DirectUnresolvedTarget()),
                  ]) {
                facts.add(
                  DirectDependencyFact(
                    source: source,
                    contextId: context,
                    span: (
                      startLine: 4,
                      startColumn: 1,
                      endLine: 4,
                      endColumn: 9,
                    ),
                    branch: 0,
                    kind: _importRelation,
                    specifier: 'native-control',
                    typeOnly: false,
                    target: target,
                  ),
                );
              }
              facts.add(
                DirectDependencyFact(
                  contextId: 'e-context',
                  source: 'e/one.unit',
                  span: (
                    startLine: 3,
                    startColumn: 1,
                    endLine: 3,
                    endColumn: 8,
                  ),
                  branch: 0,
                  kind: _importRelation,
                  specifier: 'unit:remote',
                  typeOnly: false,
                  target: const DirectNamedTarget(
                    DirectNamedTargetKind.external,
                    'remote',
                    'unit:remote',
                  ),
                ),
              );
            }
            DirectDependencyFact? repeatedPeer;
            if (id == 'left' && repeatedNamed) {
              // Each repeated source cell emits and records its actual operand.
              // Different optional file facets preserve the same proved endpoint.
              facts.removeWhere(
                (fact) =>
                    fact.source == 'e/one.unit' && fact.span.startLine != 21,
              );
              final original = facts.singleWhere(
                (fact) => fact.source == 'e/one.unit',
              );
              final target = original.target as DirectNamedTarget;
              final peer = DirectDependencyFact(
                source: original.source,
                contextId: original.contextId,
                span: original.span,
                branch: original.branch,
                kind: original.kind,
                specifier: original.specifier,
                typeOnly: original.typeOnly,
                target: DirectNamedTarget(
                  target.kind,
                  target.identity,
                  namedKeyDisagreement ? 'sys:other' : target.dependencyKey,
                  entryFile: 'd/one.unit',
                ),
              );
              repeatedPeer = peer;
              facts.add(peer);
            }
            for (final fact in facts) {
              final peers = evidence
                  .memberships(fact.source)
                  .where((cell) => cell.contextId == fact.contextId)
                  .toList();
              if (peers.isEmpty) continue;
              final cell = peers[identical(fact, repeatedPeer) ? 1 : 0];
              CellRecorder(evidence, cell).record(fact, fact.span.startLine);
            }
          },
          retire: () async {
            events.add('retire:$id');
          },
        );
      },
    ),
  );
  for (final invalid in <Object?>[null, 'true', 1]) {
    policy['intra_module_file_cycles'] = invalid;
    await _writePolicy(root, policy);
    events.clear();
    final rejected = await Inspection(bindings: InspectionBindings([binding]))
        .check(RepositorySelection(root.path));
    expect(rejected.status, 'invalid_policy');
    expect(
      rejected.diagnostics.single['rule_pointer'],
      '/intra_module_file_cycles',
    );
    expect(events, isEmpty);
  }
  for (final setting in ['', 'false', 'true']) {
    policy.remove('intra_module_file_cycles');
    if (setting.isNotEmpty) {
      policy['intra_module_file_cycles'] = setting == 'true';
    }
    await _writePolicy(root, policy);
    for (final reverse in [false, true]) {
      if (reverse) {
        final ordered = supplied.reversed.toList();
        supplied
          ..clear()
          ..addAll(ordered);
      }
      events.clear();
      final report = await Inspection(bindings: InspectionBindings([binding]))
          .check(RepositorySelection(root.path));
      expect(
        report.payload['policy_valid'],
        true,
        reason: jsonEncode(report.payload) + report.diagnostics.toString(),
      );
      final findings = jsonObjects(report.payload['violations']);
      final cycles = findings
          .where((row) => row['code'] == 'MODULE_DEPENDENCY_CYCLE')
          .toList();
      expect(cycles.map((row) => row['message']), [
        'Module dependency cycle: a → b → a. Edges: "a/one.unit":1:1-1:17; "b/one.unit":2:1-2:17.',
        'Module dependency cycle: c → d → c. Edges: "c/one.unit":1:1-1:17; "d/one.unit":1:1-1:17.',
      ]);
      final fileCycles = findings.where(
        (row) => row['code'] == 'INTRA_MODULE_FILE_CYCLE',
      );
      if (setting != 'true') {
        expect(fileCycles, isEmpty);
      } else {
        expect(fileCycles, hasLength(1));
        expect(fileCycles.single, {
          'witness': [
            for (final (source, target) in [
              ('a/one.unit', 'a/z.unit'),
              ('a/z.unit', 'a/one.unit'),
            ])
              {
                'dependency': {
                  'source': source,
                  'target': target,
                  'source_module_id': 'a',
                  'target_module_id': 'a',
                  'kind': 'import',
                  'branch': 0,
                },
                'project_id': 'left',
                'context_id': 'a-context',
                'source_range': {
                  'path': source,
                  'start': {'line': 1, 'column': 1},
                  'end': {'line': 1, 'column': 17},
                },
              },
          ],
          'code': 'INTRA_MODULE_FILE_CYCLE',
          'severity': 'error',
          'message': 'Intra-module file cycle: "a/one.unit" → "a/z.unit" → "a/one.unit". Edges: "a/one.unit":1:1-1:17; "a/z.unit":1:1-1:17.',
          'rule_pointer': '/intra_module_file_cycles',
          'path': 'a/one.unit',
          'project_id': 'left',
          'source_range': {
            'path': 'a/one.unit',
            'start': {'line': 1, 'column': 1},
            'end': {'line': 1, 'column': 17},
          },
          'recovery_hints': <String>[],
        });
      }
      expect(cycles.first, containsPair('project_id', 'left'));
      expect(cycles.first, containsPair('path', 'a/one.unit'));
      expect(cycles.first['source_range'], {
        'path': 'a/one.unit',
        'start': {'line': 1, 'column': 1},
        'end': {'line': 1, 'column': 17},
      });
      expect(
        cycles.every(
          (row) => row['rule_pointer'] == null && row['severity'] == 'error',
        ),
        true,
      );
      expect(
        findings.any(
          (row) =>
              row['code'] == 'DEPENDENCY_NOT_ALLOWED' &&
              row['path'] == 'b/one.unit',
        ),
        true,
      );
      _expectAdmittedCycleFacts(report.payload);
      expect(events, [
        'admit:left',
        'admit:right',
        'acquire:left',
        'acquire:right',
        'retire:left',
        'retire:right',
      ]);
    }
  }
  // Forward order prefers e → c → a/z → terminal; reverse order must choose
  // e → d → a/one → terminal, so the two proof orders cannot agree by accident.
  supplied.addAll([
    edge('e', 'd', line: 8, endLine: 8),
    edge('e', 'c', line: 7, endLine: 7),
    edge('d', 'a', line: 10, endLine: 10),
    edge('c', 'a', targetBasename: 'z.unit', line: 9, endLine: 9),
    edge('a', 'terminal', line: 11, endLine: 11, basename: 'z.unit'),
    edge('a', 'terminal', line: 12, endLine: 12),
  ]);
  policy['forbidden_reachability'] = {
    for (final (id, from, to) in [
      ('direct', ['a/one.unit'], ['b/one.unit']),
      ('shortest_tie', ['e/one.unit'], ['terminal/one.unit']),
      ('multi', ['a/z.unit', 'a/one.unit'], ['b/one.unit']),
      ('return', ['b/one.unit'], ['b/one.unit']),
      ('overlap', ['a/one.unit'], ['a/one.unit']),
      ('unowned', ['e/'], ['unowned.unit']),
      ('terminal', ['e/'], ['missing/one.unit']),
      ('reverse', ['f/'], ['e/']),
      ('unresolved', ['e/'], ['never.unit']),
      ('connected', ['b/one.unit'], ['a/z.unit']),
    ])
      id: {
        'from': [
          for (final path in from) {'path': path},
        ],
        'to': [
          for (final path in to) {'path': path},
        ],
      },
  };
  for (final node in policy['nodes'] as List) {
    final row = node as Map<String, Object?>;
    row['allows'] = names.where((id) => id != row['id']).toList();
    if (row['id'] == 'a') row['public'] = ['a/one.unit', 'a/z.unit'];
  }
  for (final reverse in [false, true]) {
    if (reverse) {
      final reordered = supplied.reversed.toList();
      supplied
        ..clear()
        ..addAll(reordered);
    }
    await _writePolicy(root, policy);
    final report = await Inspection(bindings: InspectionBindings([binding]))
        .check(RepositorySelection(root.path));
    final reach = jsonObjects(report.payload['violations'])
        .where((row) => row['code'] == 'REACHABILITY_FORBIDDEN')
        .toList();
    expect(reach.map((row) => row['rule_pointer']).toSet(), {
      for (final id in [
        'direct',
        'shortest_tie',
        'multi',
        'return',
        'overlap',
        'unowned',
        'terminal',
        'connected',
      ])
        '/forbidden_reachability/$id',
    });
    final direct = reach.singleWhere(
      (row) => row['rule_pointer'] == '/forbidden_reachability/direct',
    );
    expect(direct, {
      'witness': [
        {
          'dependency': {
            'source': 'a/one.unit',
            'target': 'b/one.unit',
            'source_module_id': 'a',
            'target_module_id': 'b',
            'kind': 'import',
            'branch': 0,
          },
          'project_id': 'left',
          'context_id': 'a-context',
          'source_range': {
            'path': 'a/one.unit',
            'start': {'line': 1, 'column': 1},
            'end': {'line': 1, 'column': 17},
          },
        },
      ],
      'code': 'REACHABILITY_FORBIDDEN',
      'severity': 'error',
      'message': 'Forbidden reachability rule "direct": "a/one.unit" → "b/one.unit". Edges: "a/one.unit":1:1-1:17 (project "left", context "a-context").',
      'rule_pointer': '/forbidden_reachability/direct',
      'path': 'a/one.unit',
      'project_id': 'left',
      'source_range': {
        'path': 'a/one.unit',
        'start': {'line': 1, 'column': 1},
        'end': {'line': 1, 'column': 17},
      },
      'recovery_hints': <String>[],
    });
    expect(
      reach.singleWhere(
        (row) => row['rule_pointer'] == '/forbidden_reachability/shortest_tie',
      ),
      {
        'witness': [
          {
            'dependency': {
              'source': 'e/one.unit',
              'target': 'd/one.unit',
              'source_module_id': 'e',
              'target_module_id': 'd',
              'kind': 'import',
              'branch': 0,
            },
            'project_id': 'left',
            'context_id': 'e-context',
            'source_range': {
              'path': 'e/one.unit',
              'start': {'line': 8, 'column': 1},
              'end': {'line': 8, 'column': 17},
            },
          },
          {
            'dependency': {
              'source': 'd/one.unit',
              'target': 'a/one.unit',
              'source_module_id': 'd',
              'target_module_id': 'a',
              'kind': 'import',
              'branch': 0,
            },
            'project_id': 'right',
            'context_id': 'd-context',
            'source_range': {
              'path': 'd/one.unit',
              'start': {'line': 10, 'column': 1},
              'end': {'line': 10, 'column': 17},
            },
          },
          {
            'dependency': {
              'source': 'a/one.unit',
              'target': 'terminal/one.unit',
              'source_module_id': 'a',
              'target_module_id': null,
              'kind': 'import',
              'branch': 0,
            },
            'project_id': 'left',
            'context_id': 'a-context',
            'source_range': {
              'path': 'a/one.unit',
              'start': {'line': 12, 'column': 1},
              'end': {'line': 12, 'column': 17},
            },
          },
        ],
        'code': 'REACHABILITY_FORBIDDEN',
        'severity': 'error',
        'message': 'Forbidden reachability rule "shortest_tie": "e/one.unit" → "d/one.unit" → "a/one.unit" → "terminal/one.unit". Edges: "e/one.unit":8:1-8:17 (project "left", context "e-context"); "d/one.unit":10:1-10:17 (project "right", context "d-context"); "a/one.unit":12:1-12:17 (project "left", context "a-context").',
        'rule_pointer': '/forbidden_reachability/shortest_tie',
        'path': 'e/one.unit',
        'project_id': 'left',
        'source_range': {
          'path': 'e/one.unit',
          'start': {'line': 8, 'column': 1},
          'end': {'line': 8, 'column': 17},
        },
        'recovery_hints': <String>[],
      },
      reason: 'Fact order reversed: $reverse',
    );
    expect(
      reach.singleWhere(
        (row) => row['rule_pointer'] == '/forbidden_reachability/multi',
      )['message'],
      'Forbidden reachability rule "multi": "a/one.unit" → "b/one.unit". Edges: "a/one.unit":1:1-1:17 (project "left", context "a-context").',
    );
    expect(
      reach.singleWhere(
        (row) => row['rule_pointer'] == '/forbidden_reachability/return',
      )['message'],
      'Forbidden reachability rule "return": "b/one.unit" → "a/one.unit" → "b/one.unit". Edges: "b/one.unit":2:1-2:17 (project "right", context "b-context"); "a/one.unit":1:1-1:17 (project "left", context "a-context").',
    );
    expect(
      reach.singleWhere(
        (row) => row['rule_pointer'] == '/forbidden_reachability/overlap',
      )['message'],
      'Forbidden reachability rule "overlap": "a/one.unit" → "a/one.unit". Edges: "a/one.unit":1:1-1:17 (project "left", context "a-context").',
    );
    expect(
      jsonObjects(report.payload['violations'])
          .where((row) => row['code'] == 'DEPENDENCY_NOT_ALLOWED'),
      isEmpty,
    );
  }
  final originalRules = policy['forbidden_reachability'];
  policy['subsystems'] = [
    {'id': 'outer', 'responsibility': 'Outer'},
    {'id': 'inner', 'responsibility': 'Inner', 'parent': 'outer'},
  ];
  final structuralNodes = policy['nodes'] as List;
  for (final raw in structuralNodes) {
    final node = raw as Map<String, Object?>;
    if (node['id'] == 'b') {
      node['parent'] = 'inner';
      node['owns'] = ['b/', 'terminal/'];
    }
    if (node['id'] == 'e') node['parent'] = 'outer';
    if (['c', 'd'].contains(node['id'])) node['public'] = <String>[];
  }
  policy['scope'] = ['a/', 'b/', 'd/', 'e/', 'f/', 'terminal/', 'unowned.unit'];
  policy['exclude'] = ['d/'];
  policy['forbidden_reachability'] = {
    for (final (id, from, to) in <(String, List<Object?>, List<Object?>)>[
      (
        'glob_path',
        [
          {'path': 'e/*.unit'},
        ],
        [
          {'path': 'terminal/**/one.unit'},
        ],
      ),
      (
        'glob_separator',
        [
          {'path': 'e/*.unit'},
        ],
        [
          {'path': 'terminal/*/one.unit'},
        ],
      ),
      (
        'glob_source_separator',
        [
          {'path': 'e/*/one.unit'},
        ],
        [
          {'path': 'terminal/**'},
        ],
      ),

      (
        'nested',
        [
          {'module': 'a'},
        ],
        [
          {'subsystem': 'outer'},
        ],
      ),
      (
        'outer_source',
        [
          {'subsystem': 'outer'},
        ],
        [
          {'module': 'a'},
        ],
      ),
      (
        'module_or',
        [
          {'module': 'f'},
          {'module': 'a'},
        ],
        [
          {'module': 'b'},
        ],
      ),
      (
        'terminal_group',
        [
          {'module': 'e'},
        ],
        [
          {'module': 'b'},
          {'subsystem': 'inner'},
        ],
      ),
      (
        'excluded_target',
        [
          {'path': 'e/'},
        ],
        [
          {'module': 'd'},
        ],
      ),
      (
        'outside_target',
        [
          {'path': 'e/'},
        ],
        [
          {'module': 'c'},
        ],
      ),
      (
        'excluded_source',
        [
          {'module': 'd'},
        ],
        [
          {'path': 'c/'},
        ],
      ),
      (
        'outside_source',
        [
          {'module': 'c'},
        ],
        [
          {'path': 'd/'},
        ],
      ),
      (
        'unowned_source',
        [
          {'subsystem': 'inner'},
        ],
        [
          {'path': 'e/'},
        ],
      ),
      (
        'excluded_path',
        [
          {'path': 'e/'},
        ],
        [
          {'path': 'd/'},
        ],
      ),
      (
        'outside_path',
        [
          {'path': 'e/'},
        ],
        [
          {'path': 'c/'},
        ],
      ),
      (
        'unowned_path',
        [
          {'path': 'e/'},
        ],
        [
          {'path': 'unowned.unit'},
        ],
      ),
    ])
      id: {'from': from, 'to': to},
  };
  await _writePolicy(root, policy);
  final structuralEdge = edge('e', 'a', line: 13, endLine: 13);
  supplied.add(structuralEdge);
  final structuralReport = await Inspection(
    bindings: InspectionBindings([binding]),
  ).check(RepositorySelection(root.path));
  expect(
    structuralReport.payload['policy_valid'],
    true,
    reason: structuralReport.diagnostics.toString(),
  );
  final structuralFindings = jsonObjects(structuralReport.payload['violations'])
      .where((row) => row['code'] == 'REACHABILITY_FORBIDDEN');
  expect(structuralFindings.map((row) => row['rule_pointer']).toSet(), {
    for (final id in [
      'glob_path',
      'nested',
      'outer_source',
      'module_or',
      'terminal_group',
      'excluded_path',
      'outside_path',
      'unowned_path',
    ])
      '/forbidden_reachability/$id',
  });
  expect(
    structuralFindings.singleWhere(
      (row) => row['rule_pointer'] == '/forbidden_reachability/nested',
    )['message'],
    contains('"a/one.unit" → "b/one.unit"'),
  );
  supplied.remove(structuralEdge);
  policy['subsystems'] = <Object?>[];
  policy['scope'] = ['./'];
  policy['exclude'] = <String>[];
  for (final raw in structuralNodes) {
    final node = raw as Map<String, Object?>;
    node.remove('parent');
    if (['c', 'd'].contains(node['id'])) {
      node['public'] = ['${node['id']}/one.unit'];
    }
    node['owns'] = ['${node['id']}/'];
  }
  policy['forbidden_reachability'] = {
    for (final id in ['masked', 'other'])
      id: {
        'from': [
          {'path': 'a/one.unit'},
        ],
        'to': [
          {'path': 'b/one.unit'},
        ],
        if (id == 'masked')
          'ignore_edges': [
            {
              'from': r'a\one.unit',
              'to': {'path': 'b/one.unit'},
            },
            {
              'from': 'a/one.unit',
              'to': {'path': r'b\one.unit'},
            },
            {
              'from': 'e/one.unit',
              'to': {'path': 'f/one.unit'},
            },
          ],
      },
  };
  await _writePolicy(root, policy);
  final masked = await Inspection(bindings: InspectionBindings([binding]))
      .check(RepositorySelection(root.path));
  expect(
    jsonObjects(masked.payload['violations'])
        .where((row) => row['code'] == 'REACHABILITY_FORBIDDEN')
        .toList(),
    [
      {
        'witness': [
          {
            'dependency': {
              'source': 'a/one.unit',
              'target': 'a/z.unit',
              'source_module_id': 'a',
              'target_module_id': 'a',
              'kind': 'import',
              'branch': 0,
            },
            'project_id': 'left',
            'context_id': 'a-context',
            'source_range': {
              'path': 'a/one.unit',
              'start': {'line': 1, 'column': 1},
              'end': {'line': 1, 'column': 17},
            },
          },
          {
            'dependency': {
              'source': 'a/z.unit',
              'target': 'b/one.unit',
              'source_module_id': 'a',
              'target_module_id': 'b',
              'kind': 'import',
              'branch': 0,
            },
            'project_id': 'left',
            'context_id': 'a-context',
            'source_range': {
              'path': 'a/z.unit',
              'start': {'line': 1, 'column': 1},
              'end': {'line': 1, 'column': 17},
            },
          },
        ],
        'code': 'REACHABILITY_FORBIDDEN',
        'severity': 'error',
        'message': 'Forbidden reachability rule "masked": "a/one.unit" → "a/z.unit" → "b/one.unit". Edges: "a/one.unit":1:1-1:17 (project "left", context "a-context"); "a/z.unit":1:1-1:17 (project "left", context "a-context").',
        'rule_pointer': '/forbidden_reachability/masked',
        'path': 'a/one.unit',
        'project_id': 'left',
        'source_range': {
          'path': 'a/one.unit',
          'start': {'line': 1, 'column': 1},
          'end': {'line': 1, 'column': 17},
        },
        'recovery_hints': <String>[],
      },
      {
        'witness': [
          {
            'dependency': {
              'source': 'a/one.unit',
              'target': 'b/one.unit',
              'source_module_id': 'a',
              'target_module_id': 'b',
              'kind': 'import',
              'branch': 0,
            },
            'project_id': 'left',
            'context_id': 'a-context',
            'source_range': {
              'path': 'a/one.unit',
              'start': {'line': 1, 'column': 1},
              'end': {'line': 1, 'column': 17},
            },
          },
        ],
        'code': 'REACHABILITY_FORBIDDEN',
        'severity': 'error',
        'message': 'Forbidden reachability rule "other": "a/one.unit" → "b/one.unit". Edges: "a/one.unit":1:1-1:17 (project "left", context "a-context").',
        'rule_pointer': '/forbidden_reachability/other',
        'path': 'a/one.unit',
        'project_id': 'left',
        'source_range': {
          'path': 'a/one.unit',
          'start': {'line': 1, 'column': 1},
          'end': {'line': 1, 'column': 17},
        },
        'recovery_hints': <String>[],
      },
    ],
  );
  expect(
    jsonObjects(masked.payload['warnings'])
        .where((row) => row['code'] == 'REACHABILITY_EXCEPTION_UNUSED'),
    isEmpty,
  );
  policy['forbidden_reachability'] = originalRules;
  // One service file cannot stand in for a different file in the same module.
  supplied.removeWhere(
    (fact) =>
        fact.source == 'a/one.unit' &&
        fact.target is DirectLocalTarget &&
        (fact.target as DirectLocalTarget).path == 'a/z.unit',
  );
  await _writePolicy(root, policy);
  final split = await Inspection(bindings: InspectionBindings([binding]))
      .check(RepositorySelection(root.path));
  expect(
    jsonObjects(split.payload['violations']).where(
      (row) => row['rule_pointer'] == '/forbidden_reachability/connected',
    ),
    isEmpty,
  );
  supplied.removeWhere(
    (fact) =>
        fact.source == 'a/one.unit' &&
        fact.target is DirectLocalTarget &&
        (fact.target as DirectLocalTarget).path == 'a/one.unit',
  );
  final noReturn = await Inspection(bindings: InspectionBindings([binding]))
      .check(RepositorySelection(root.path));
  expect(
    jsonObjects(
      noReturn.payload['violations'],
    ).where((row) => row['rule_pointer'] == '/forbidden_reachability/overlap'),
    hasLength(1),
  );
  // Remove the real incoming return too: selector overlap alone is no proof.
  supplied.removeWhere((fact) => fact.source == 'b/one.unit');
  final noEdge = await Inspection(bindings: InspectionBindings([binding]))
      .check(RepositorySelection(root.path));
  expect(
    jsonObjects(
      noEdge.payload['violations'],
    ).where((row) => row['rule_pointer'] == '/forbidden_reachability/overlap'),
    isEmpty,
  );
  supplied
    ..clear()
    ..add(edge('a', 'e'));
  DirectDependencyFact named(
    DirectTarget target,
    int line, {
    DependencyRelation? kind,
    int? branch = 0,
  }) => DirectDependencyFact(
    source: 'e/one.unit',
    contextId: 'e-context',
    span: (startLine: line, startColumn: 2, endLine: line, endColumn: 31),
    branch: branch,
    kind: kind ?? _importRelation,
    specifier: 'unit:looksLocal',
    typeOnly: true,
    target: target,
  );
  supplied.addAll([
    named(
      const DirectNamedTarget(
        DirectNamedTargetKind.builtin,
        'file:///sdk/io.unit',
        'sys:io',
      ),
      21,
    ),
    named(
      const DirectLocalTarget(
        path: 'f/one.unit',
        canonicalFileUri: 'unit:lookalike',
        viaPath: null,
      ),
      22,
    ),
    named(const DirectUnresolvedTarget(), 23),
    named(
      const DirectNamedTarget(
        DirectNamedTargetKind.external,
        'unit:reverse',
        'unit:reverse',
      ),
      24,
      kind: _partOfRelation,
      branch: null,
    ),
  ]);
  policy['external_dependencies'] = {
    'modules': {
      'e': {
        'deny': ['sys:io'],
      },
    },
  };
  policy['forbidden_reachability'] = {
    'named': {
      'from': [
        {'path': 'a/one.unit'},
      ],
      'to': [
        {'dependency': 'sys:io'},
      ],
    },
    'lookalike': {
      'from': [
        {'path': 'a/one.unit'},
      ],
      'to': [
        {'dependency': 'unit:lookalike'},
      ],
    },
    'unresolved': {
      'from': [
        {'path': 'a/one.unit'},
      ],
      'to': [
        {'dependency': 'unit:missing'},
      ],
    },
    'reverse': {
      'from': [
        {'path': 'a/one.unit'},
      ],
      'to': [
        {'dependency': 'unit:reverse'},
      ],
    },
    'beyond': {
      'from': [
        {'path': 'a/one.unit'},
      ],
      'to': [
        {'path': 'c/one.unit'},
      ],
    },
  };
  final expectedNamed = <Map<String, Object?>>[
    {
      'witness': [
        {
          'dependency': {
            'source': 'a/one.unit',
            'target': 'e/one.unit',
            'source_module_id': 'a',
            'target_module_id': 'e',
            'kind': 'import',
            'branch': 0,
          },
          'project_id': 'left',
          'context_id': 'a-context',
          'source_range': {
            'path': 'a/one.unit',
            'start': {'line': 1, 'column': 1},
            'end': {'line': 1, 'column': 17},
          },
        },
        {
          'dependency': {
            'source': 'e/one.unit',
            'target': 'sys:io',
            'source_module_id': 'e',
            'target_module_id': null,
            'kind': 'import',
            'branch': 0,
          },
          'project_id': 'left',
          'context_id': 'e-context',
          'source_range': {
            'path': 'e/one.unit',
            'start': {'line': 21, 'column': 2},
            'end': {'line': 21, 'column': 31},
          },
        },
      ],
      'code': 'REACHABILITY_FORBIDDEN',
      'severity': 'error',
      'message': 'Forbidden reachability rule "named": "a/one.unit" → "e/one.unit" → dependency("sys:io", "file:///sdk/io.unit"). Edges: "a/one.unit":1:1-1:17 (project "left", context "a-context"); "e/one.unit":21:2-21:31 (project "left", context "e-context").',
      'rule_pointer': '/forbidden_reachability/named',
      'path': 'a/one.unit',
      'project_id': 'left',
      'source_range': {
        'path': 'a/one.unit',
        'start': {'line': 1, 'column': 1},
        'end': {'line': 1, 'column': 17},
      },
      'recovery_hints': <String>[],
    },
  ];
  for (final entryFile in <String?>[null, 'c/one.unit']) {
    supplied[1] = named(
      DirectNamedTarget(
        DirectNamedTargetKind.builtin,
        'file:///sdk/io.unit',
        'sys:io',
        entryFile: entryFile,
      ),
      21,
    );
    await _writePolicy(root, policy);
    final report = await Inspection(bindings: InspectionBindings([binding]))
        .check(RepositorySelection(root.path));
    final findings = jsonObjects(report.payload['violations'])
        .where((row) => row['code'] == 'REACHABILITY_FORBIDDEN')
        .toList();
    expect(findings, expectedNamed);
    expect(
      jsonObjects(report.payload['violations']).map((row) => row['code']),
      contains('EXTERNAL_DEPENDENCY_NOT_ALLOWED'),
    );
  }
  repeatedNamed = true;
  policy['external_dependencies'] = {
    'modules': {
      'e': {
        'entrypoints': {
          'sys:io': {
            'targets': {
              'allow': ['c/one.unit'],
            },
          },
        },
      },
    },
  };
  await _writePolicy(root, policy);
  final disputed = await Inspection(bindings: InspectionBindings([binding]))
      .check(RepositorySelection(root.path));
  expect(disputed.status, 'incomplete');
  expect(
    jsonObjects(disputed.payload['violations'])
        .where((row) => row['code'] == 'REACHABILITY_FORBIDDEN'),
    expectedNamed,
  );
  expect(
    jsonObjects(disputed.payload['unknowns'])
        .where((row) => row['code'] == 'EXTERNAL_DEPENDENCY_ANALYSIS_FAILED'),
    [
      {
        'code': 'EXTERNAL_DEPENDENCY_ANALYSIS_FAILED',
        'severity': 'error',
        'message': 'Compatible repeated contexts supplied conflicting or incomplete entry-file evidence for external dependency sys:io.',
        'rule_pointer': null,
        'path': 'e/one.unit',
        'project_id': 'left',
        'source_range': {
          'path': 'e/one.unit',
          'start': {'line': 21, 'column': 2},
          'end': {'line': 21, 'column': 31},
        },
        'recovery_hints': [
          'Reconcile the prepared entry-file evidence for this directive operand across its supplying contexts, then rerun check.',
        ],
      },
    ],
  );
  expect(
    jsonObjects(disputed.payload['unknowns'])
        .where((row) => row['code'] == 'FIXTURE_REPEAT'),
    isEmpty,
  );
  final disputedCoverage = jsonObject(disputed.payload['coverage']);
  expect(
    jsonObjects(disputedCoverage['files'])
        .singleWhere((row) => row['path'] == 'e/one.unit'),
    allOf(
      containsPair('assignment', 'assigned'),
      containsPair('analysis', 'partial'),
    ),
  );
  expect(
    jsonObjects(disputedCoverage['projects'])
        .singleWhere((row) => row['project_id'] == 'left')['status'],
    'partial',
  );
  expect(
    jsonObjects(jsonObject(disputed.payload['facts'])['edges'])
        .where((row) => row['source'] == 'e/one.unit'),
    [
      {
        'project_id': 'left',
        'context_id': 'e-context',
        'source': 'e/one.unit',
        'source_range': {
          'path': 'e/one.unit',
          'start': {'line': 21, 'column': 2},
          'end': {'line': 21, 'column': 31},
        },
        'kind': 'import',
        'specifier': 'unit:looksLocal',
        'type_only': true,
        'resolution': {'kind': 'builtin', 'identity': 'file:///sdk/io.unit'},
      },
    ],
  );
  namedKeyDisagreement = true;
  final baseConflict = await Inspection(bindings: InspectionBindings([binding]))
      .check(RepositorySelection(root.path));
  expect(
    jsonObjects(baseConflict.payload['violations'])
        .where((row) => row['code'] == 'REACHABILITY_FORBIDDEN'),
    isEmpty,
  );
  expect(
    jsonObjects(baseConflict.payload['unknowns'])
        .where((row) => row['code'] == 'FIXTURE_REPEAT'),
    [
      {
        'code': 'FIXTURE_REPEAT',
        'severity': 'error',
        'message':
            'Fixture context e-context has inconsistent repeated evidence.',
        'rule_pointer': null,
        'path': 'e/one.unit',
        'project_id': 'left',
        'source_range': null,
        'recovery_hints': [
          'Rerun check against stable source inputs and a consistent analysis context so repeated directive evidence agrees.',
        ],
      },
    ],
  );
  expect(
    jsonObjects(jsonObject(baseConflict.payload['facts'])['edges'])
        .where((row) => row['source'] == 'e/one.unit'),
    isEmpty,
  );
  repeatedNamed = false;
  policy.remove('external_dependencies');
  for (final bad in <Object?>[
    null,
    {
      'ban': {
        'from': <Object?>[],
        'to': [
          {'path': 'a/'},
        ],
      },
    },
    {
      'ban': {
        'from': [
          {'path': 'a/'},
        ],
        'to': [
          {'dependency': 'other:io'},
        ],
      },
    },
  ]) {
    policy['forbidden_reachability'] = bad;
    await _writePolicy(root, policy);
    events.clear();
    final rejected = await Inspection(bindings: InspectionBindings([binding]))
        .check(RepositorySelection(root.path));
    expect(rejected.status, 'invalid_policy');
    expect(events, isEmpty);
  }
  policy.remove('forbidden_reachability');
  await _writePolicy(root, policy);
  final stdout = StringBuffer(), stderr = StringBuffer();
  expect(
    await CLI().run([
      '--root',
      root.path,
      'check',
      '--detail',
      'full',
    ], CliStreams(stdout, stderr)),
    2,
  );
  final rejected = jsonObject(jsonDecode(stdout.toString()));
  expect(rejected['status'], 'invalid_policy');
  expect(
    jsonObjects(rejected['diagnostics']).first['rule_pointer'],
    '/projects/0/adapter',
  );
  expect(stderr.toString(), isEmpty);
}

// One complete adapter check observes rule-local masks, original warning pointers
// and unchanged original facts under both supplied evidence orders.
// Keep the authored policies and complete warning/proof expectations at this one seam.
// ignore: source-lines-of-code, halstead-volume, maintainability-index
Future<void> _namedMasks() async {
  final root = await _root();
  await Directory('${root.path}/src').create();
  for (final file in ['start', 'next', 'local']) {
    await File('${root.path}/src/$file.unit').writeAsString('native fixture');
  }
  final policy = <String, Object?>{
    'version': 5,
    'projects': [
      {
        'id': 'app',
        'adapter': 'fixture',
        'package_roots': ['./'],
      },
    ],
    'scope': ['./'],
    'exclude': <String>[],
    'subsystems': <Object?>[],
    'nodes': [
      {
        'id': 'app',
        'responsibility': 'App',
        'owns': ['src/'],
        'allows': <String>[],
        'public': <String>[],
      },
    ],
    'forbidden_reachability': {
      'masked': {
        'from': [
          {'path': 'src/start.unit'},
        ],
        'to': [
          {'dependency': 'unit:remote'},
        ],
        'ignore_edges': [
          {
            'from': 'src/next.unit',
            'to': {'dependency': 'unit:remote', 'uri': 'file:///remote/a.unit'},
          },
          {
            'from': r'src\next.unit',
            'to': {'dependency': 'unit:remote', 'uri': 'file:///remote/a.unit'},
          },
          {
            'from': 'src/next.unit',
            'to': {
              'dependency': 'unit:remote',
              'uri': 'file:///remote/%61.unit',
            },
          },
        ],
      },
      'other': {
        'from': [
          {'path': 'src/start.unit'},
        ],
        'to': [
          {'dependency': 'unit:remote'},
        ],
      },
      'mixed': {
        'from': [
          {'path': 'src/next.unit'},
        ],
        'to': [
          {'dependency': 'unit:remote'},
          {'path': 'src/local.unit'},
        ],
      },
    },
  };
  DirectDependencyFact fact(String source, DirectTarget target, int line) =>
      DirectDependencyFact(
        source: 'src/$source.unit',
        contextId: 'native-context',
        span: (startLine: line, startColumn: 1, endLine: line, endColumn: 19),
        branch: 0,
        kind: _importRelation,
        specifier: 'unrelated spelling',
        typeOnly: false,
        target: target,
      );
  final supplied = [
    fact(
      'start',
      const DirectLocalTarget(
        path: 'src/next.unit',
        canonicalFileUri: 'file:///native/next.unit',
        viaPath: null,
      ),
      1,
    ),
    fact(
      'next',
      const DirectNamedTarget(
        DirectNamedTargetKind.external,
        'file:///remote/a.unit',
        'unit:remote',
      ),
      2,
    ),
    fact(
      'next',
      const DirectNamedTarget(
        DirectNamedTargetKind.external,
        'file:///remote/b.unit',
        'unit:remote',
      ),
      3,
    ),
    fact(
      'next',
      const DirectLocalTarget(
        path: 'src/local.unit',
        canonicalFileUri: 'file:///native/local.unit',
        viaPath: null,
      ),
      4,
    ),
  ];
  final binding = InspectionAdapterBinding(
    format: _alternate,
    adapterVersion: 'named-fixture',
    repeatedEvidenceCode: 'FIXTURE_REPEAT',
    contextDescriptorRecovery:
        'Repair the fixture context descriptor, then rerun check.',
    contextMembershipRecovery:
        'Repair the fixture context membership, then rerun check.',
    open: (runtime, mainRoot) => InspectionAdapter(
      admit: (request) async {
        final cells = [
          for (final name in ['start', 'next', 'local'])
            SourceCell('src/$name.unit', 'native-context'),
        ];
        final evidence = ProjectEvidence(
          request,
          [
            ContextAdmission('native-context', {'native': true}, cells),
          ],
          [],
          [],
          discoveryComplete: true,
        );
        return ProjectSession(
          evidence,
          acquire: () async {
            for (final cell in cells) {
              cell.coverage = WorkCoverage.complete;
            }
            evidence.facts.addAll(supplied);
          },
          retire: () => Future<void>.value(),
        );
      },
    ),
  );
  final expectedFacts = _expectedNamedMaskFacts();
  List<Map<String, Object?>>? originalFacts;
  for (final reverse in [false, true]) {
    if (reverse) {
      final reversed = supplied.reversed.toList();
      supplied
        ..clear()
        ..addAll(reversed);
    }
    await _writePolicy(root, policy);
    final report = await Inspection(bindings: InspectionBindings([binding]))
        .check(RepositorySelection(root.path));
    expect(report.payload['analysis_complete'], true);
    final facts = jsonObjects(jsonObject(report.payload['facts'])['edges']);
    expect(facts, unorderedEquals(expectedFacts));
    originalFacts ??= facts;
    expect(facts, originalFacts);
    final findings = jsonObjects(report.payload['violations'])
        .where((row) => row['code'] == 'REACHABILITY_FORBIDDEN')
        .toList();
    expect(findings, hasLength(3));
    for (final (rule, suffix) in [('masked', 'b'), ('other', 'a')]) {
      expect(
        findings.singleWhere(
          (row) => row['rule_pointer'] == '/forbidden_reachability/$rule',
        )['message'],
        'Forbidden reachability rule "$rule": "src/start.unit" → "src/next.unit" → dependency("unit:remote", "file:///remote/$suffix.unit"). Edges: "src/start.unit":1:1-1:19 (project "app", context "native-context"); "src/next.unit":${suffix == 'a' ? 2 : 3}:1-${suffix == 'a' ? 2 : 3}:19 (project "app", context "native-context").',
      );
    }
    expect(
      findings.singleWhere(
        (row) => row['rule_pointer'] == '/forbidden_reachability/mixed',
      )['message'],
      'Forbidden reachability rule "mixed": "src/next.unit" → "src/local.unit". Edges: "src/next.unit":4:1-4:19 (project "app", context "native-context").',
    );
    expect(
      jsonObjects(report.payload['warnings'])
          .where((row) => row['code'] == 'REACHABILITY_EXCEPTION_UNUSED'),
      [
        {
          'code': 'REACHABILITY_EXCEPTION_UNUSED',
          'severity': 'warning',
          'message': 'Unused reachability exception for rule "masked": "src/next.unit" → dependency("unit:remote", "file:///remote/%61.unit").',
          'rule_pointer': '/forbidden_reachability/masked/ignore_edges/2',
          'path': null,
          'project_id': null,
          'source_range': null,
          'recovery_hints': <String>[],
        },
      ],
    );
  }
}

List<Map<String, Object?>> _expectedNamedMaskFacts() => [
  _expectedNamedMaskFact('src/start.unit', 1, {
    'kind': 'local',
    'path': 'src/next.unit',
    'canonical_file_uri': 'file:///native/next.unit',
    'via_path': null,
  }),
  _expectedNamedMaskFact('src/next.unit', 2, {
    'kind': 'external',
    'identity': 'file:///remote/a.unit',
  }),
  _expectedNamedMaskFact('src/next.unit', 3, {
    'kind': 'external',
    'identity': 'file:///remote/b.unit',
  }),
  _expectedNamedMaskFact('src/next.unit', 4, {
    'kind': 'local',
    'path': 'src/local.unit',
    'canonical_file_uri': 'file:///native/local.unit',
    'via_path': null,
  }),
];

Map<String, Object?> _expectedNamedMaskFact(
  String source,
  int line,
  Map<String, Object?> resolution,
) => {
  'project_id': 'app',
  'context_id': 'native-context',
  'source': source,
  'source_range': {
    'path': source,
    'start': {'line': line, 'column': 1},
    'end': {'line': line, 'column': 19},
  },
  'kind': 'import',
  'specifier': 'unrelated spelling',
  'type_only': false,
  'resolution': resolution,
};

void _expectAdmittedCycleFacts(Map<String, Object?> payload) {
  expect(
    jsonObjects(payload['unknowns']).map((row) => row['code']),
    isNot(contains('ANALYSIS_CONTEXT_DISCOVERY_FAILED')),
  );
  final coverage = jsonObject(payload['coverage']);
  final files = {
    for (final file in jsonObjects(coverage['files'])) file['path']: file,
  };
  expect(files['a/one.unit'], containsPair('assignment', 'ambiguous'));
  expect(files['a/z.unit'], containsPair('assignment', 'assigned'));
  final edges = jsonObjects(jsonObject(payload['facts'])['edges']);
  expect(edges, hasLength(21));
  _expectFactMemberships(edges, files, jsonObjects(coverage['projects']));
}

void _expectFactMemberships(
  List<Map<String, Object?>> edges,
  Map<Object?, Map<String, Object?>> files,
  List<Map<String, Object?>> projects,
) {
  final contexts = {
    for (final project in projects)
      for (final context in jsonObjects(project['contexts']))
        (project['project_id'], context['context_id']),
  };
  for (final edge in edges) {
    final source = edge['source'];
    final membership = _projectContext(edge);
    expect(contexts, contains(membership), reason: '$source');
    expect(
      jsonObjects(files[source]?['candidates'] ?? const <Object?>[])
          .map(_projectContext),
      contains(membership),
      reason: '$source',
    );
  }
}

(Object?, Object?) _projectContext(Map<String, Object?> row) =>
    (row['project_id'], row['context_id']);

Future<Directory> _root() async {
  final temporary = await Directory.systemTemp.createTemp('archway-format-');
  addTearDown(() => temporary.delete(recursive: true));
  return Directory(await temporary.resolveSymbolicLinks());
}

// Literal alternate policy data keeps expected namespaces, section capabilities and original pointers visible together.
// ignore: halstead-volume, source-lines-of-code
Map<String, Object?> _policy() => jsonObject(
  jsonDecode(
    jsonEncode({
      'version': 5,
      'projects': [
        {
          'id': 'app',
          'adapter': 'fixture',
          'package_roots': ['./'],
        },
      ],
      'scope': ['./'],
      'exclude': <String>[],
      'nodes': [
        {
          'id': 'app',
          'responsibility': 'App',
          'owns': ['src/', 'unit.meta', 'pkg/'],
          'allows': <String>[],
          'public': <String>[],
        },
        {
          'id': 'other',
          'responsibility': 'Other',
          'owns': ['other/'],
          'allows': <String>[],
          'public': <String>[],
        },
      ],
      'subsystems': <Object?>[],
      'external_dependencies': {
        'modules': {
          'app': {
            'allow': ['unit:alpha', 'sys:core'],
          },
        },
        'owners': {'unit:owned': 'app'},
        'packages': [
          {
            'project': 'app',
            'root': './',
            'imports': {
              'allow': ['alpha'],
              'required': ['alpha'],
            },
          },
          {'project': 'app', 'root': 'other/'},
        ],
        'declarations': {
          'unit:alpha': [
            {'project': 'app', 'root': './'},
          ],
        },
      },
    }),
  ),
);

Future<void> _writePolicy(Directory root, Map<String, Object?> policy) async {
  await File('${root.path}/architecture.yaml')
      .writeAsString(jsonEncode(policy));
}

// Admission, original pointers, frozen caller containers and reloaded bytes
// belong to one generation experiment; separate tests would lose that identity.
// The same loaded generation is compared before and after caller-container and real policy-byte mutation.
// ignore: halstead-volume, maintainability-index, source-lines-of-code
Future<void> _policyCapture() async {
  final root = await _root();
  final sections = {'imports': true, 'patches': false};
  final extensions = {'.unit'};
  final namespaces = {'sys'};
  final format = _format(sections, extensions, namespaces);
  final policy = _policy();
  await _writePolicy(root, policy);
  final selection = RepositorySelection(root.path);
  final loaded = await loadPlan(selection, formats: ProjectFormats([format]));
  expect(loaded.status, 'ok');
  final plan = loaded.plan as Plan;
  expect(identical(plan.projects.single.format, format), true);
  sections.clear();
  extensions.clear();
  namespaces.clear();
  expect(
    plan
        .selectedDependencies('app')
        .map((row) => [row.root, row.sections.keys.toList()]),
    [
      [
        './',
        ['imports', 'patches'],
      ],
      [
        'other/',
        ['imports', 'patches'],
      ],
    ],
  );
  expect(plan.nonlocalUse('app', 'unit:alpha').decision, 'allowed');
  expect(plan.nonlocalUse('app', 'sys:core').decision, 'allowed');
  expect(
    plan.nonlocalUse('app', 'unit:missing').rulePointer,
    '/external_dependencies/modules/app/allow',
  );
  expect(
    plan.nonlocalUse('other', 'unit:owned').rulePointer,
    '/external_dependencies/owners/unit:owned',
  );
  expect(
    plan.declarationPermission('app', 'other/', 'imports', 'alpha').rulePointer,
    '/external_dependencies/declarations/unit:alpha',
  );
  expect(
    plan.declarationPermission('app', './', 'imports', 'alpha').decision,
    'allowed',
  );
  expect(
    plan.declarationPermission('app', './', 'imports', 'beta').decision,
    'denied',
  );
  const required = '/external_dependencies/packages/0/imports/required/0';
  expect(
    plan
        .requiredDeclarationPermission(
          'app',
          './',
          'imports',
          'alpha',
          present: false,
          namesComplete: true,
        )
        .rulePointer,
    required,
  );
  expect(
    plan
        .requiredDeclarationPermission(
          'app',
          './',
          'imports',
          'alpha',
          present: true,
          namesComplete: true,
        )
        .decision,
    'allowed',
  );
  expect(
    plan
        .requiredDeclarationPermission(
          'app',
          './',
          'imports',
          'alpha',
          present: false,
          namesComplete: false,
        )
        .decision,
    'undetermined',
  );
  final external = policy['external_dependencies']! as Map<String, Object?>;
  final packages = (external['packages']! as List<Object?>)
      .cast<Map<String, Object?>>();
  packages[1]['imports'] = {
    'required': ['alpha'],
  };
  await _writePolicy(root, policy);
  final impossible = await loadPlan(
    selection,
    formats: ProjectFormats([format]),
  );
  expect(impossible.diagnostics.single.code, 'REQUIRED_DEPENDENCY_CONFLICT');
  expect(
    impossible.diagnostics.single.rulePointer,
    '/external_dependencies/packages/1/imports/required/0',
  );
  packages[1].remove('imports');
  packages[0]['patches'] = {
    'required': ['alpha'],
  };
  await _writePolicy(root, policy);
  expect(
    (await loadPlan(
      selection,
      formats: ProjectFormats([format]),
    )).diagnostics.single.rulePointer,
    '/external_dependencies/packages/0/patches/required',
  );
  packages[0].remove('patches');
  packages[0]['imports'] = {
    'required': ['alpha2'],
  };
  await _writePolicy(root, policy);
  expect(
    (await loadPlan(
      selection,
      formats: ProjectFormats([format]),
    )).diagnostics.single.rulePointer,
    required,
  );
  packages[0]['imports'] = {
    'required': ['beta'],
  };
  await _writePolicy(root, policy);
  final reloaded = await loadPlan(selection, formats: ProjectFormats([format]));
  expect(reloaded.status, 'ok');
  expect(reloaded.policyHash, isNot(loaded.policyHash));
  expect(plan.requiredDependencies('app').single.names.keys, ['alpha']);
  expect(
    (reloaded.plan as Plan).requiredDependencies('app').single.names.keys,
    ['beta'],
  );
  expect(plan.isSourcePath('x.unit'), true);
  expect(plan.projects.single.format.sourceExtensions, {'.unit'});
  final foreignNamespacePolicy = <String, Object?>{
    'version': 5,
    'projects': [
      {
        'id': 'app',
        'adapter': format.adapterId,
        'package_roots': ['./'],
      },
    ],
    'scope': ['lib/'],
    'exclude': <String>[],
    'nodes': [
      {
        'id': 'app',
        'responsibility': 'App',
        'owns': ['lib/'],
        'allows': <String>[],
        'public': <String>[],
      },
    ],
    'subsystems': <Object?>[],
    'external_dependencies': {
      'modules': {
        'app': {
          'allow': ['dart:a'],
        },
      },
    },
  };
  await _writePolicy(root, foreignNamespacePolicy);
  final rejected = await loadPlan(selection, formats: ProjectFormats([format]));
  expect(rejected.status, 'invalid_policy');
  expect(rejected.plan, isNull);
  expect(rejected.diagnostics.single.code, 'POLICY_SCHEMA_INVALID');
  expect(
    rejected.diagnostics.single.rulePointer,
    '/external_dependencies/modules/app/allow/0',
  );
}

// The exact admitted source set and independent package inventory come from real
// no-follow traversal, while explicit native observation retains an alias route.
// One real filesystem fixture distinguishes admitted sources, no-follow discovery and explicit native MAIN role evidence.
// ignore: halstead-volume, maintainability-index, source-lines-of-code
Future<void> _physicalDomains() async {
  final root = await _root();
  final policy = _policy()..['exclude'] = ['drop/'];
  final external = policy['external_dependencies']! as Map<String, Object?>;
  ((external['packages']! as List<Object?>).cast<Map<String, Object?>>()).add({
    'project': 'app',
    'root': 'pkg/',
  });
  final app = (policy['nodes']! as List<Object?>).first as Map<String, Object?>;
  (app['owns']! as List<Object?>).addAll(['real.unit', 'unread/']);
  policy['structure'] = {
    'forbidden_paths': [
      {
        'select': [
          {
            'kind': 'source',
            'path': {'prefix': 'unread/', 'suffix': 'nit'},
          },
        ],
      },
      {
        'select': [
          {
            'kind': 'source',
            'path': {'prefix': 'unread/', 'suffix': '.dart'},
          },
        ],
      },
      {
        'select': [
          {
            'kind': 'source',
            'path': {'exact': 'real.unit'},
          },
        ],
      },
    ],
    'discovery': {
      'workspace': {
        'project': 'app',
        'bindings': ['pkg/'],
        'scope': ['./'],
        'exclude': <String>[],
        'source_roots': ['lib/'],
      },
    },
  };
  await _writePolicy(root, policy);
  for (final path in [
    'real.unit',
    '.unit',
    'incomplete.nit',
    'decoy.dart',
    'pkg/lib/member.unit',
    'pkg/unit.meta',
    'pkg/pubspec.yaml',
    'decoy/pubspec.yaml',
    'drop/hidden.unit',
    'other/actual.meta',
    'unread/hidden.unit',
  ]) {
    final file = File(p.joinAll([root.path, ...path.split('/')]));
    await file.parent.create(recursive: true);
    await file.writeAsString('fixture');
  }
  await Directory(p.join(root.path, 'decoy', 'lib')).create();
  await Link(p.join(root.path, 'linked.unit')).create('real.unit');
  await Link(p.join(root.path, 'alias')).create('pkg');
  final explicitMainAlias = p.join(root.path, 'pkg', 'explicit.meta');
  await Link(explicitMainAlias).create(p.join('..', 'other', 'actual.meta'));
  final loaded = await loadPlan(
    RepositorySelection(root.path),
    formats: ProjectFormats([_alternate]),
  );
  expect(
    loaded.status,
    'ok',
    reason: '${loaded.diagnostics.map((d) => (d.code, d.rulePointer))}',
  );
  final plan = loaded.plan as Plan;
  final inputs = ObservedInputs(root.path);
  final unknowns = <Map<String, Object?>>[];
  final nativeZone = Zone.current;
  // The unique fixture basename also selects extended native listing paths.
  var unreadListRefused = false;
  final corpus = await IOOverrides.runZoned(
    () => enumerateCorpus(plan, inputs, unknowns, [], isCancelled: () => false),
    createDirectory: (path) => p.basename(path) == 'unread'
        ? _UnreadDirectory(path, () => unreadListRefused = true)
        : nativeZone.run(() => Directory(path)),
  );
  expect(unreadListRefused, true);
  expect(corpus.sourceGaps, contains('unread/'));
  expect(corpus.files, ['pkg/lib/member.unit', 'real.unit']);
  final search = corpus.packageSearches['workspace']!;
  expect(search.packages['pkg/']!.isCandidate, true);
  expect(
    search.packages.entries
        .where((entry) => entry.value.isCandidate)
        .map((entry) => entry.key),
    ['pkg/'],
  );
  expect(search.packages.containsKey('alias/'), false);
  expect(plan.isSourcePath('.unit'), false);
  expect(plan.sourceSuffixMayMatch('nit'), true);
  expect(plan.isSourcePath('incomplete.nit'), false);
  expect(plan.sourceSuffixMayMatch('.dart'), false);
  final original = await observeInput(explicitMainAlias, 'manifest', 'app');
  expect(original.native, explicitMainAlias);
  expect(
    original.canonical,
    Uri.file(p.join(root.path, 'other', 'actual.meta')).toString(),
  );
  expect(original.symlinkHops, isNotEmpty);
  final request = ProjectRequest(
    RepositorySelection(root.path),
    plan.projects.single,
    corpus.sourceViews([
      plan.projects.single.format,
    ])[plan.projects.single.format]!,
    adapterLabel: 'Fixture',
    repeatedEvidenceCode: 'FIXTURE_REPEAT',
    contextDescriptorRecovery:
        'Repair the fixture context descriptor, then rerun check.',
    contextMembershipRecovery:
        'Repair the fixture context membership, then rerun check.',
  );
  final evidence = ProjectEvidence(
    request,
    [],
    [original],
    [],
    discoveryComplete: true,
    declarations: {
      './': PackageDeclarationRoot(
        {},
        mainManifest: (
          canonical: original.canonical as String,
          path: 'other/actual.meta',
        ),
      ),
    },
  );
  final assessment = assignEvidence(plan, corpus.files, {'app': evidence});
  assessment.projectEvidence(plan, {'app': evidence}, {});
  assessment.assessPackageMembership(plan, corpus, {'app': evidence}, {}, []);
  assessment.assessFilePlacements(plan);
  assessment.assessForbiddenPaths(
    plan,
    corpus,
    (paths: <String>[], originalChanged: (_) => false),
    {'app': evidence},
  );
  expect(
    assessment.violations.singleWhere(
      (row) => row['code'] == 'STRUCTURE_PATH_FORBIDDEN',
    )['rule_pointer'],
    '/structure/forbidden_paths/2',
  );
  expect(
    assessment.unknowns.any(
      (row) => row['rule_pointer'] == '/structure/forbidden_paths/0',
    ),
    true,
  );
  expect(
    assessment.unknowns.any(
      (row) => row['rule_pointer'] == '/structure/forbidden_paths/1',
    ),
    false,
  );
  expect(
    assessment.unknowns.any(
      (row) =>
          row['code'] == 'PACKAGE_DEPENDENCY_ANALYSIS_FAILED' &&
          row['path'] == 'unit.meta',
    ),
    true,
  );
  final absent = assignEvidence(plan, corpus.files, {'app': evidence});
  absent.assessPackageMains(plan, corpus, {'app': evidence}, []);
  expect(absent.unknowns.any((row) => row['path'] == 'pkg/unit.meta'), true);
}

// The supplier reports only native facts. Real common assignment, Plan decisions,
// retirement and G replay produce the independently asserted final report.
// One two-project invocation observes admission, extraction, retirement and late replay beside the independent Plan denial.
// ignore: halstead-volume, maintainability-index, source-lines-of-code
Future<void> _alternateCheck() async {
  final root = await _root();
  final policy = _policy();
  policy['projects'] = [
    {
      'id': 'b',
      'adapter': 'fixture',
      'package_roots': ['./'],
    },
    {
      'id': 'app',
      'adapter': 'fixture',
      'package_roots': ['./'],
    },
  ];
  await _writePolicy(root, policy);
  await Directory('${root.path}/src').create();
  await File('${root.path}/src/one.unit').writeAsString('use forbidden');
  await File('${root.path}/src/decoy.dart').writeAsString('decoy');
  final events = <String>[];
  List<String>? sharedCorpus;
  final binding = InspectionAdapterBinding(
    format: _alternate,
    adapterVersion: 'fixture-release',
    repeatedEvidenceCode: 'FIXTURE_REPEAT',
    contextDescriptorRecovery:
        'Repair the fixture context descriptor, then rerun check.',
    contextMembershipRecovery:
        'Repair the fixture context membership, then rerun check.',
    open: (runtime, selectedMainRoot) {
      events.add('open');
      return InspectionAdapter(
        admit: (request) async {
          final project = request.project.id;
          events.add('admit:$project');
          expect(request.expectedFiles, ['src/one.unit']);
          expect(
            sharedCorpus == null ||
                identical(sharedCorpus, request.expectedFiles),
            true,
          );
          sharedCorpus = request.expectedFiles;
          final cell = SourceCell('src/one.unit', '$project-context');
          final observed = await observeInput(
            '${root.path}/src/one.unit',
            'source',
            project,
          );
          final evidence = ProjectEvidence(
            request,
            [
              ContextAdmission('$project-context', {
                'fixture': project,
              }, project == 'app' ? [cell] : []),
            ],
            [observed],
            [],
            discoveryComplete: true,
            runtimeVersion: 'fixture-runtime',
          );
          return ProjectSession(
            evidence,
            acquire: () async {
              events.add('acquire:$project');
              if (project == 'app') {
                cell.coverage = WorkCoverage.complete;
                evidence.facts.add(
                  DirectDependencyFact(
                    contextId: cell.contextId,
                    source: cell.file,
                    span: (
                      startLine: 1,
                      startColumn: 1,
                      endLine: 1,
                      endColumn: 14,
                    ),
                    branch: 0,
                    kind: _importRelation,
                    specifier: 'unit:forbidden',
                    typeOnly: false,
                    target: const DirectNamedTarget(
                      DirectNamedTargetKind.external,
                      'native-unit',
                      'unit:forbidden',
                    ),
                  ),
                );
              } else {
                evidence.unknowns.add({
                  'code': 'FIXTURE_INCOMPLETE',
                  'message': 'Independent sibling failure.',
                });
              }
            },
            retire: () async {
              events.add('retire:$project');
              if (project == 'app') {
                evidence.toolErrors.add({
                  'code': 'DART_ANALYSIS_FAILED',
                  'message': 'Dart analysis context close failed.',
                });
              }
              if (project == 'b') {
                await File('${root.path}/src/one.unit')
                    .writeAsString('changed after extraction');
              }
            },
          );
        },
      );
    },
  );
  final report = await Inspection(bindings: InspectionBindings([binding]))
      .check(RepositorySelection(root.path));
  expect(events, [
    'open',
    'admit:app',
    'admit:b',
    'acquire:app',
    'acquire:b',
    'retire:app',
    'retire:b',
  ]);
  expect(report.status, 'incomplete');
  expect(
    report.projectVersions.map((row) => row['adapter_version']),
    everyElement('fixture-release'),
  );
  expect(
    report.projectVersions.map((row) => row['runtime_version']),
    everyElement('fixture-runtime'),
  );
  _expectNoAssignmentFailure(report, 1);
  expect(report.payload['tool_errors'], [
    {
      'code': 'DART_ANALYSIS_FAILED',
      'severity': 'error',
      'message': 'Dart analysis context close failed.',
      'project_id': 'app',
      'path': null,
      'rule_pointer': null,
      'source_range': null,
      'recovery_hints': <String>[],
    },
  ]);
  final denied = jsonObjects(report.payload['violations'])
      .singleWhere((row) => row['code'] == 'EXTERNAL_DEPENDENCY_NOT_ALLOWED');
  expect(denied['rule_pointer'], '/external_dependencies/modules/app/allow');
  expect(denied['path'], 'src/one.unit');
  expect(
    jsonObjects(report.payload['unknowns'])
        .any((row) => row['code'] == 'FIXTURE_INCOMPLETE'),
    true,
  );
  expect(
    jsonObjects(report.payload['unknowns'])
        .any((row) => row['code'] == 'INPUT_CHANGED'),
    true,
  );
  final stdout = StringBuffer(), stderr = StringBuffer();
  final exit = await CLI().run([
    '--root',
    root.path,
    'check',
    '--detail',
    'full',
  ], CliStreams(stdout, stderr));
  expect(exit, 2);
  final production = jsonObject(jsonDecode(stdout.toString()));
  expect(production['status'], 'invalid_policy');
  expect(
    jsonObjects(production['diagnostics']).single['rule_pointer'],
    '/projects/0/adapter',
  );
  expect(stderr.toString(), isEmpty);
}

/// Only the external directory-list effect is refused; the real tree and kinds remain observable.
class _UnreadDirectory implements Directory {
  @override
  final String path;
  final void Function() _onList;
  _UnreadDirectory(this.path, this._onList);
  @override
  Stream<FileSystemEntity> list({
    bool recursive = false,
    bool followLinks = true,
  }) {
    _onList();
    return Stream.error(FileSystemException('Unread fixture directory', path));
  }

  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// One disposable declared project compares refused admission with a control
// reaching actual reference probes, corpus traversal and the bound adapter.
// ignore: source-lines-of-code, halstead-volume, maintainability-index
Future<void> _exampleAcquisition() async {
  final root = await _root();
  await Directory('${root.path}/src').create();
  await File('${root.path}/src/one.unit').writeAsString('unit');
  final policy = _policy();
  policy.remove('external_dependencies');
  final nodes = jsonObjects(policy['nodes']);
  nodes[0]['contracts'] = ['reference.md'];
  final row = <String, Object?>{
    'from': 'src/future.unit',
    'to': {'path': 'other/future.unit'},
    'expect': 'allowed',
  };
  policy['examples'] = [row];
  final outer = Zone.current;
  for (final mode in ['mismatch', 'base-invalid', 'passing']) {
    row['expect'] = mode == 'passing' ? 'denied' : 'allowed';
    nodes[0]['allows'] = mode == 'base-invalid' ? ['missing'] : <String>[];
    await _writePolicy(root, policy);
    var references = 0, directories = 0, opens = 0;
    final types = <String>[];
    final binding = InspectionAdapterBinding(
      format: _alternate,
      adapterVersion: 'fixture',
      repeatedEvidenceCode: 'FIXTURE_REPEAT',
      contextDescriptorRecovery:
          'Repair the fixture context descriptor, then rerun check.',
      contextMembershipRecovery:
          'Repair the fixture context membership, then rerun check.',
      open: (runtime, selectedMain) {
        opens++;
        throw StateError('adapter reached');
      },
    );
    Future<Report> check() => IOOverrides.runZoned(
      () =>
          Inspection(bindings: InspectionBindings([binding]))
              .check(RepositorySelection(root.path)),
      createFile: (path) {
        if (path.endsWith('/reference.md')) references++;
        return outer.run(() => File(path));
      },
      createDirectory: (path) {
        directories++;
        return outer.run(() => Directory(path));
      },
      fseGetType: (path, followLinks) {
        types.add(path);
        return outer.run(
          () => FileSystemEntity.type(path, followLinks: followLinks),
        );
      },
    );
    if (mode == 'passing') {
      await expectLater(
        check(),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            'adapter reached',
          ),
        ),
      );
      expect(opens, 1);
      expect(references, 1);
      expect(directories, greaterThan(0));
      expect(types.any((path) => !path.endsWith('/architecture.yaml')), true);
    } else {
      final report = await check();
      expect(report.status, 'invalid_policy');
      expect(report.payload['policy_valid'], false);
      final diagnostic = report.diagnostics.single;
      expect(
        diagnostic['code'],
        mode == 'mismatch' ? 'POLICY_EXAMPLE_MISMATCH' : 'UNKNOWN_NODE_ID',
      );
      expect(
        diagnostic['rule_pointer'],
        mode == 'mismatch' ? '/examples/0' : '/nodes/0/allows/0',
      );
      expect(opens, 0);
      expect(references, 0);
      expect(directories, 0);
      expect(types.every((path) => path.endsWith('/architecture.yaml')), true);
    }
  }
}

Future<Report> _diagnosticCheck(
  Directory root,
  List<Map<String, Object?>> unknowns,
  List<Map<String, Object?>> errors,
) => Inspection(
  bindings: InspectionBindings([
    InspectionAdapterBinding(
      format: _alternate,
      adapterVersion: 'fixture-release',
      repeatedEvidenceCode: 'FIXTURE_REPEAT',
      contextDescriptorRecovery:
          'Repair the fixture context descriptor, then rerun check.',
      contextMembershipRecovery:
          'Repair the fixture context membership, then rerun check.',
      open: (runtime, selectedMainRoot) => InspectionAdapter(
        admit: (request) async => ProjectSession(
          ProjectEvidence(request, [], [], errors, discoveryComplete: true)
            ..unknowns.addAll(unknowns),
          acquire: () => Future<void>.value(),
          retire: () => Future<void>.value(),
        ),
      ),
    ),
  ]),
).check(RepositorySelection(root.path));

// Keep the independent complete rows and post-publication mutation at the same
// public-seam observation; separating fields would weaken channel attribution.
// ignore: source-lines-of-code, halstead-volume
Future<void> _projectFields() async {
  final root = await _root();
  final policy = _policy()..remove('external_dependencies');
  await _writePolicy(root, policy);
  final unknownHints = [
    'Repair the selected input.',
    'Retry the check.',
    'Retry the check.',
  ];
  final toolHints = ['Restore the tool prerequisite.', 'Retry the check.'];
  final unknown = <String, Object?>{
    'code': 'FIXTURE_UNKNOWN',
    'severity': 'warning',
    'message': 'Independent evidence gap.',
    'project_id': 'supplied-project',
    'path': 'src/one.unit',
    'source_range': {
      'path': 'src/one.unit',
      'start': {'line': 2, 'column': 3},
      'end': {'line': 2, 'column': 8},
    },
    'rule_pointer': '/nodes/0/public',
    'recovery_hints': unknownHints,
  };
  final tool = <String, Object?>{
    'code': 'FIXTURE_TOOL_FAILURE',
    'severity': 'info',
    'message': 'Independent acquisition refusal.',
    'project_id': 'another-supplied-project',
    'path': 'src/two.unit',
    'source_range': {
      'path': 'src/two.unit',
      'start': {'line': 4, 'column': 1},
      'end': {'line': 5, 'column': 2},
    },
    'rule_pointer': '/projects/0/package_roots',
    'recovery_hints': toolHints,
  };
  final report = await _diagnosticCheck(root, [unknown], [tool]);
  unknownHints.add('Late caller mutation.');
  toolHints.clear();
  expect(report.payload['unknowns'], [
    {
      'code': 'FIXTURE_UNKNOWN',
      'severity': 'warning',
      'message': 'Independent evidence gap.',
      'project_id': 'app',
      'path': 'src/one.unit',
      'source_range': {
        'path': 'src/one.unit',
        'start': {'line': 2, 'column': 3},
        'end': {'line': 2, 'column': 8},
      },
      'rule_pointer': '/nodes/0/public',
      'recovery_hints': [
        'Repair the selected input.',
        'Retry the check.',
        'Retry the check.',
      ],
    },
  ]);
  expect(report.payload['tool_errors'], [
    {
      'code': 'FIXTURE_TOOL_FAILURE',
      'severity': 'info',
      'message': 'Independent acquisition refusal.',
      'project_id': 'app',
      'path': 'src/two.unit',
      'source_range': {
        'path': 'src/two.unit',
        'start': {'line': 4, 'column': 1},
        'end': {'line': 5, 'column': 2},
      },
      'rule_pointer': '/projects/0/package_roots',
      'recovery_hints': ['Restore the tool prerequisite.', 'Retry the check.'],
    },
  ]);
}

// One authored multi-channel inventory checks ordering, exact duplicates and
// safe anchors beside the original native exception publication boundary.
// ignore: source-lines-of-code, halstead-volume, maintainability-index
Future<void> _safeProjection() async {
  final root = await _root();
  await Directory('${root.path}/src').create();
  await _writePolicy(
    root,
    _policy()
      ..remove('external_dependencies')
      ..['scope'] = ['src/'],
  );
  final external = await _root();
  final first = File('${external.path}/one.unit');
  final second = File('${root.path}/bad[one].unit');
  await first.writeAsString('\n\n\n\n\n\nSOURCE_BODY_SENTINEL\n');
  await second.writeAsString('\n\nENVIRONMENT_DUMP_SENTINEL\n');
  await _prepareDistinctPosixRoutes([external, root]);
  final rows = <Map<String, Object?>>[
    {
      'code': 'FIXTURE_LOCATION',
      'message': 'External gap.',
      'path': first.path,
      'source_range': {
        'path': first.path,
        'start': {'line': 7, 'column': 2},
        'end': {'line': 7, 'column': 9},
      },
    },
    {
      'code': 'FIXTURE_LOCATION',
      'message': 'Unportable gap.',
      'path': 'bad[one].unit',
      'source_range': {
        'path': 'bad[one].unit',
        'start': {'line': 3, 'column': 1},
        'end': {'line': 3, 'column': 4},
      },
    },
    {'code': 'FIXTURE_PROJECT', 'message': 'Project-only gap.'},
    if (!Platform.isWindows)
      for (final path in [
        '${external.path}/routes/alias/../leaf.unit',
        '${external.path}/routes/leaf.unit',
        './routes/alias/../leaf.unit',
        './routes/leaf.unit',
      ])
        {
          'code': 'FIXTURE_ROUTE',
          'message': 'Native route refused.',
          'path': path,
          'source_range': {
            'path': path,
            'start': {'line': 1, 'column': 1},
            'end': {'line': 1, 'column': 2},
          },
        },
    {
      'code': 'FIXTURE_TIE',
      'message': 'Same gap.',
      'recovery_hints': ['Z'],
    },
    {
      'code': 'FIXTURE_TIE',
      'message': 'Same gap.',
      'recovery_hints': ['A'],
    },
    {
      'code': 'FIXTURE_TIE',
      'message': 'Same gap.',
      'recovery_hints': ['A'],
    },
  ];
  final report = await _diagnosticCheck(root, rows, rows);
  final expected = [
    {
      'code': 'FIXTURE_LOCATION',
      'severity': 'error',
      'message': 'External gap. Resource: ${first.uri}:7:2-7:9.',
      'path': null,
      'source_range': null,
      'project_id': 'app',
      'rule_pointer': null,
      'recovery_hints': <String>[],
    },
    {
      'code': 'FIXTURE_LOCATION',
      'severity': 'error',
      'message': 'Unportable gap. Resource: bad%5Bone%5D.unit:3:1-3:4.',
      'path': null,
      'source_range': null,
      'project_id': 'app',
      'rule_pointer': null,
      'recovery_hints': <String>[],
    },
    {
      'code': 'FIXTURE_PROJECT',
      'severity': 'error',
      'message': 'Project-only gap.',
      'path': null,
      'source_range': null,
      'project_id': 'app',
      'rule_pointer': null,
      'recovery_hints': <String>[],
    },
    if (!Platform.isWindows)
      for (final message in [
        'Native route refused. Resource: ./routes/alias/../leaf.unit:1:1-1:2.',
        'Native route refused. Resource: ./routes/leaf.unit:1:1-1:2.',
        'Native route refused. Resource: ${external.uri}routes/alias/../leaf.unit:1:1-1:2.',
        'Native route refused. Resource: ${external.uri}routes/leaf.unit:1:1-1:2.',
      ])
        {
          'code': 'FIXTURE_ROUTE',
          'severity': 'error',
          'message': message,
          'path': null,
          'source_range': null,
          'project_id': 'app',
          'rule_pointer': null,
          'recovery_hints': <String>[],
        },
    {
      'code': 'FIXTURE_TIE',
      'severity': 'error',
      'message': 'Same gap.',
      'path': null,
      'source_range': null,
      'project_id': 'app',
      'rule_pointer': null,
      'recovery_hints': ['A'],
    },
    {
      'code': 'FIXTURE_TIE',
      'severity': 'error',
      'message': 'Same gap.',
      'path': null,
      'source_range': null,
      'project_id': 'app',
      'rule_pointer': null,
      'recovery_hints': ['Z'],
    },
  ];
  final schemaValue = jsonObject(
    jsonDecode(
      File('contracts/json/public-result.schema.json').readAsStringSync(),
    ),
  );
  final schema = ContractSchema(schemaValue);
  final diagnosticSchema = ContractSchema({
    r'$ref': r'#/$defs/diagnostic',
    r'$defs': schemaValue[r'$defs'],
  });
  final envelope = CliOutcome.inspection(
    CliIdentity('check', root.path, 'architecture.yaml', report.policyHash),
    report,
  ).toJson();
  final nativeRoot = await dartFixture(main: 'class Main {}');
  final out = StringBuffer(), err = StringBuffer();
  final exit = await runZoned(
    () => CLI().run(['--root', nativeRoot.path, 'check'], CliStreams(out, err)),
    zoneValues: {
      #archwayDartContextAdmission:
          (String stage, String project, Object context) {
            if (stage == 'candidate') {
              throw const FormatException(
                'credential=https://user:PASSWORD_SENTINEL@example.invalid/',
                'SOURCE_BODY_SENTINEL ENVIRONMENT_DUMP_SENTINEL',
                4,
              );
            }
          },
    },
  );
  expect(exit, 2);
  expect(err.toString(), '');
  final native = jsonObject(jsonDecode(out.toString()));
  expect(schema.errors(native), isEmpty);
  expect(jsonObject(native['payload'])['tool_errors'], [
    {
      'code': 'DART_ANALYSIS_FAILED',
      'severity': 'error',
      'message': 'Dart context admission failed (FormatException).',
      'path': null,
      'source_range': null,
      'project_id': 'app',
      'rule_pointer': null,
      'recovery_hints': [
        'Repair the reported context admission prerequisites, then rerun check.',
      ],
    },
  ]);
  for (final channel in ['unknowns', 'tool_errors']) {
    for (final row in jsonObjects(report.payload[channel])) {
      expect(diagnosticSchema.errors(row), isEmpty);
    }
  }
  expect(report.payload['unknowns'], expected);
  expect(report.payload['tool_errors'], expected);
  for (final sentinel in [
    'PASSWORD_SENTINEL',
    'SOURCE_BODY_SENTINEL',
    'ENVIRONMENT_DUMP_SENTINEL',
  ]) {
    expect(jsonEncode([envelope, native]), isNot(contains(sentinel)));
  }
}

// POSIX resolves parent segments after the alias, so these paths reach actual
// different files without relying on URI normalization or a simulated provider.
Future<void> _prepareDistinctPosixRoutes(List<Directory> directories) async {
  if (Platform.isWindows) return;
  for (final directory in directories) {
    await Directory('${directory.path}/routes').create();
    await Directory('${directory.path}/other/child').create(recursive: true);
    await File('${directory.path}/routes/leaf.unit').writeAsString('base');
    await File('${directory.path}/other/leaf.unit').writeAsString('other');
    await Link('${directory.path}/routes/alias').create('../other/child');
    expect(
      await File('${directory.path}/routes/alias/../leaf.unit').readAsString(),
      'other',
    );
    expect(
      await File('${directory.path}/routes/leaf.unit').readAsString(),
      'base',
    );
  }
}

// Six native contexts retain original refusal ordering and independent positive
// peers across one corpus, with independent public report oracles below.
// ignore: halstead-volume, source-lines-of-code
Future<void> _stageSummary() async {
  final root = await _stageProjects();
  const options = DartOperationalFailure(
    'DART_OPTIONS_INVALID',
    'Selected options are invalid.',
    ['Repair the selected options before check.'],
  );
  const package = DartOperationalFailure(
    'DART_PACKAGE_CONFIG_INVALID',
    'Selected package map is invalid.',
    ['Prepare the selected package map outside check.'],
  );
  for (final typed in [0, 1, 3]) {
    final counts = <String, int>{};
    final report = await runZoned(
      () =>
          Inspection(bindings: InspectionBindings([dartAdapterBinding]))
              .check(RepositorySelection(root.path)),
      zoneValues: {
        #archwayDartContextAdmission:
            (String stage, String project, Object context) {
              if (stage != 'complete') return;
              final ordinal = counts.update(
                project,
                (value) => value + 1,
                ifAbsent: () => 0,
              );
              if (ordinal == 5) return;
              if (ordinal < typed) throw ordinal == 1 ? package : options;
              throw DartDiagnosticFailure(
                ordinal.isEven
                    ? 'Independent first refusal.'
                    : 'Independent second refusal.',
              );
            },
      },
    );
    expect(counts, {'left': 5, 'right': 5});
    expect(report.status, 'incomplete');
    expect(report.payload['tool_errors'], _stageErrors(typed));
    _expectStageImpact(report);
    expect(
      jsonObjects(report.payload['unknowns']).any(
        (row) => [
          'DART_OPTIONS_INVALID',
          'DART_PACKAGE_CONFIG_INVALID',
        ].contains(row['code']),
      ),
      false,
    );
  }
  await _assignmentFailureControls(root);
  await _zeroAssignmentImpact(root, options);
  await _listingFailures();
}

// One complete independent path/coverage oracle retains its authored expectations.
// Splitting these literal facets would fragment the same qualified-row guarantee.
// ignore: halstead-volume
void _expectStageImpact(Report report) {
  final coverage = jsonObject(report.payload['coverage']);
  final rows = jsonObjects(coverage['files']);
  expect(report.failedAssignmentCount, 200);
  expect(rows, hasLength(200));
  expect(
    rows.map((row) => row['path']),
    unorderedEquals([
      for (final project in ['left', 'right'])
        for (var package = 0; package < 6; package++) ...[
          '$project/$package/lib/main.dart',
          for (var file = 1; file < (package < 5 ? 16 : 20); file++)
            '$project/$package/lib/extra_$file.dart',
        ],
    ]),
  );
  expect(rows.map((row) => row['assignment']), everyElement('failed'));
  expect(
    rows.map((row) => row['unresolved_project_ids']),
    everyElement(['left', 'right']),
  );
  expect(
    rows.where((row) => jsonObjects(row['candidates']).isNotEmpty),
    hasLength(40),
  );
  expect(jsonObject(report.payload['observed'])['analyzed_files'], 40);
  expect(
    jsonObjects(coverage['projects']).map((row) => row['analyzed_files']),
    [20, 20],
  );
}

// Extraction and late replay share the same native run and complete assignment
// oracle. Keeping both controls here preserves their identical noncausal boundary.
Future<void> _assignmentFailureControls(Directory root) async {
  for (final fault in ['extraction', 'late']) {
    final report = await runZoned(
      () =>
          Inspection(bindings: InspectionBindings([dartAdapterBinding]))
              .check(RepositorySelection(root.path)),
      zoneValues: {
        #archwayDartContextUse:
            (String project, String file, Object context, Object parsed) {
              if (fault == 'extraction') {
                throw const DartDiagnosticFailure('Extraction refused.');
              }
            },
        #archwayBeforeInputRecheck: () {
          if (fault == 'late') {
            File('${root.path}/left/0/lib/main.dart')
                .writeAsStringSync('class Changed {}');
          }
        },
      },
    );
    expect(report.status, 'incomplete');
    _expectNoAssignmentFailure(report, 200);
    if (fault == 'extraction') {
      expect(jsonObjects(report.payload['tool_errors']), hasLength(2));
    } else {
      expect(
        jsonObjects(report.payload['unknowns']).map((row) => row['code']),
        contains('INPUT_CHANGED'),
      );
    }
  }
}

// These common final-row guarantees apply to native extraction/replay and close.
void _expectNoAssignmentFailure(Report report, int files) {
  final rows = jsonObjects(jsonObject(report.payload['coverage'])['files']);
  expect(rows, hasLength(files));
  expect(report.failedAssignmentCount, 0);
  expect(rows.map((row) => row['assignment']), everyElement('assigned'));
  expect(
    jsonObjects(report.payload['tool_errors']).map((row) => row['message']),
    everyElement(
      isNot(contains('Failed source assignments for this project:')),
    ),
  );
}

// Empty source scope still reaches real admission. The complete literal wire
// oracle must stay independent of production diagnostic formatting.
// ignore: halstead-volume
Future<void> _zeroAssignmentImpact(
  Directory root,
  DartOperationalFailure options,
) async {
  final policy = File('${root.path}/architecture.yaml');
  await policy.writeAsString(
    (await policy.readAsString()).replaceFirst(
      'scope: [left/, right/]',
      'scope: []',
    ),
  );
  final empty = await runZoned(
    () =>
        Inspection(bindings: InspectionBindings([dartAdapterBinding]))
            .check(RepositorySelection(root.path)),
    zoneValues: {
      #archwayDartContextAdmission:
          (String stage, String project, Object context) {
            if (stage == 'complete') throw options;
          },
    },
  );
  expect(empty.failedAssignmentCount, 0);
  expect(jsonObjects(jsonObject(empty.payload['coverage'])['files']), isEmpty);
  expect(
    jsonObjects(empty.payload['tool_errors'])
        .where((row) => row['code'] == 'DART_ANALYSIS_FAILED'),
    [
      for (final project in ['left', 'right'])
        {
          'code': 'DART_ANALYSIS_FAILED',
          'severity': 'error',
          'message': 'Dart context admission failed; see the specific operational causes. Failed source assignments for this project: 0.',
          'rule_pointer': null,
          'source_range': null,
          'project_id': project,
          'path': null,
          'recovery_hints': <String>[],
        },
    ],
  );
}

// Genuine independent packages yield six original native contexts per project.
Future<Directory> _stageProjects() async {
  final root = await dartFixture(main: 'class Main {}');
  for (final project in ['left', 'right']) {
    for (var index = 0; index < 6; index++) {
      final package = Directory('${root.path}/$project/$index');
      await _writeStagePackage(package, index);
    }
  }
  await File('${root.path}/architecture.yaml').writeAsString("""version: 5
subsystems: []
projects:
  - {id: left, adapter: dart, package_roots: [left/0/, left/1/, left/2/, left/3/, left/4/, left/5/]}
  - {id: right, adapter: dart, package_roots: [right/0/, right/1/, right/2/, right/3/, right/4/, right/5/]}
scope: [left/, right/]
exclude: []
nodes: [{id: code, responsibility: Source, owns: [left/, right/], allows: [], public: []}]
""");
  return root;
}

// Prepare one genuine package atom before its native context can be discovered.
Future<void> _writeStagePackage(Directory package, int index) async {
  await Directory('${package.path}/lib').create(recursive: true);
  await Directory('${package.path}/.dart_tool').create();
  await File('${package.path}/lib/main.dart').writeAsString('class Main {}');
  for (var file = 1; file < (index < 5 ? 16 : 20); file++) {
    await File('${package.path}/lib/extra_$file.dart')
        .writeAsString('const value = 1;');
  }
  await File('${package.path}/pubspec.yaml')
      .writeAsString('name: fixture_$index');
  await File('${package.path}/.dart_tool/package_config.json').writeAsString(
    jsonEncode({
      'configVersion': 2,
      'packages': [
        {
          'name': 'fixture_$index',
          'rootUri': '../',
          'packageUri': 'lib/',
          'languageVersion': '3.13',
        },
      ],
    }),
  );
}

// Independently authored full rows own the stage publication oracle; these are
// separate from both the controlled causes and production projection helpers.
// Full independent diagnostic values retain the eight-field wire oracle.
// ignore: halstead-volume, source-lines-of-code
List<Map<String, Object?>> _stageErrors(int typed) => <Map<String, Object?>>[
  for (final project in ['left', 'right']) ...[
    if (typed > 0)
      {
        'code': 'DART_ANALYSIS_FAILED',
        'severity': 'error',
        'message': 'Dart context admission failed; see the specific operational causes. Failed source assignments for this project: 200.',
        'path': null,
        'source_range': null,
        'project_id': project,
        'rule_pointer': null,
        'recovery_hints': <String>[],
      },
    for (final refusal in ['first', 'second'])
      {
        'code': 'DART_ANALYSIS_FAILED',
        'severity': 'error',
        'message':
            'Dart context admission: FormatException: Independent $refusal refusal.',
        'path': null,
        'source_range': null,
        'project_id': project,
        'rule_pointer': null,
        'recovery_hints': [
          'Repair the reported context admission prerequisites, then rerun check.',
        ],
      },
  ],
  if (typed > 0)
    for (final project in ['left', 'right'])
      {
        'code': 'DART_OPTIONS_INVALID',
        'severity': 'error',
        'message': 'Selected options are invalid.',
        'path': null,
        'source_range': null,
        'project_id': project,
        'rule_pointer': null,
        'recovery_hints': ['Repair the selected options before check.'],
      },
  if (typed > 1)
    for (final project in ['left', 'right'])
      {
        'code': 'DART_PACKAGE_CONFIG_INVALID',
        'severity': 'error',
        'message': 'Selected package map is invalid.',
        'path': null,
        'source_range': null,
        'project_id': project,
        'rule_pointer': null,
        'recovery_hints': ['Prepare the selected package map outside check.'],
      },
];

// The physical refusal window and literal rows share one native lifetime; keep
// final replay recovery beside the original attempts rather than a second fixture.
// ignore: halstead-volume, source-lines-of-code
Future<void> _listingFailures() async {
  final root = await siblingContextFixture();
  final native = Zone.current;
  var admitting = false;
  final attempts = <String>[];
  final refused = [
    for (final name in ['a', 'z']) p.join(root.path, name, 'lib'),
  ];
  final report = await IOOverrides.runZoned(
    () => runZoned(
      () =>
          Inspection(bindings: InspectionBindings([dartAdapterBinding]))
              .check(RepositorySelection(root.path)),
      zoneValues: {
        #archwayBeforeInputRecheck: () => admitting = false,
        #archwayDartContextAdmission:
            (String stage, String project, Object context) {
              if (stage == 'candidate') admitting = true;
            },
      },
    ),
    createDirectory: (path) {
      final directory = native.run(() => Directory(path));
      return admitting && refused.contains(path)
          ? _RefusedNativeListing(directory, () => attempts.add(path))
          : directory;
    },
  );
  expect(attempts, containsAll(refused));
  expect(report.status, 'incomplete');
  expect(report.payload['tool_errors'], [
    for (final path in refused)
      {
        'code': 'DART_ANALYSIS_FAILED',
        'severity': 'error',
        'message':
            'Dart context admission failed (FileSystemException) at ${File(path).uri}.',
        'path': null,
        'source_range': null,
        'project_id': 'combined',
        'rule_pointer': null,
        'recovery_hints': [
          'Repair the reported context admission prerequisites, then rerun check.',
        ],
      },
  ]);
}

class _RefusedNativeListing implements Directory {
  final Directory _directory;
  final void Function() _onList;
  _RefusedNativeListing(this._directory, this._onList);
  @override
  String get path => _directory.path;
  @override
  Stream<FileSystemEntity> list({
    bool recursive = false,
    bool followLinks = true,
  }) => _directory.list(recursive: recursive, followLinks: followLinks);
  @override
  bool existsSync() => _directory.existsSync();
  @override
  String resolveSymbolicLinksSync() => _directory.resolveSymbolicLinksSync();
  @override
  List<FileSystemEntity> listSync({
    bool recursive = false,
    bool followLinks = true,
  }) {
    _onList();
    throw FileSystemException('Untrusted listing body PASSWORD_SENTINEL', path);
  }

  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
