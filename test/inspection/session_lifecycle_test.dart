// Typed binding composition requires its direct owning import beside native/test boundaries.
// ignore_for_file: number-of-imports

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:archway/src/adapters/dart/project_format.dart';
import 'package:archway/src/adapters/dart/dart_adapter.dart';
import 'package:archway/src/adapters/typescript/compiler_channel.dart';
import 'package:archway/src/adapters/typescript/typescript_adapter.dart';
import 'package:archway/src/core/assessment/project_evidence.dart';
import 'package:archway/src/core/plan/policy_definition.dart';
import 'package:archway/src/core/plan/project_format.dart';
import 'package:archway/src/inspection/inspection.dart';
import 'package:archway/src/inspection/inspection_adapter_binding.dart';
import 'package:archway/src/observations/observations.dart'
    show canIsolateObservations;
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../support/json_values.dart';

// Each lifecycle case keeps setup, action and its literal ownership trace together.
// splitting this matrix would require shared mutable handles and mode plumbing.
// ignore: source-lines-of-code, halstead-volume, maximum-nesting-level, cyclomatic-complexity, maintainability-index
void main() {
  _typescriptCases();
  test(
    'distinct bindings detach all sessions before throwing retirement reentry',
    () async {
      final temporary = await Directory.systemTemp.createTemp(
        'archway-mixed-retire-',
      );
      final root = await temporary.resolveSymbolicLinks();
      addTearDown(() => temporary.delete(recursive: true));
      await File('$root/architecture.yaml').writeAsString(
        jsonEncode({
          'version': 4,
          'subsystems': <Object?>[],
          'scope': <String>[],
          'exclude': <String>[],
          'nodes': <Object?>[],
          'projects': [
            {
              'id': 'b',
              'adapter': 'fixture',
              'package_roots': ['./'],
            },
            {
              'id': 'a',
              'adapter': 'dart',
              'package_roots': ['./'],
            },
          ],
        }),
      );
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
      final sessions = <String, ProjectSession>{};
      final handles = <RandomAccessFile>[];
      final events = <String>[];
      final sentinel = StateError('first distinct retirement failed');
      for (final id in ['a', 'b']) {
        await File('$root/$id.bin').writeAsBytes([1, 2, 3]);
      }
      final bindings = InspectionBindings([
        for (final format in [dartProjectFormat, alternate])
          InspectionAdapterBinding(
            format: format,
            adapterVersion: 'retirement-fixture',
            repeatedEvidenceCode: 'FIXTURE_REPEAT',
            contextDescriptorRecovery:
                'Repair the fixture context descriptor, then rerun check.',
            contextMembershipRecovery:
                'Repair the fixture context membership, then rerun check.',
            open: (runtime, selectedMainRoot) {
              events.add('open:${format.adapterId}');
              return InspectionAdapter(
                admit: (request) async {
                  final id = request.project.id;
                  events.add('admit:$id');
                  final handle = await File('$root/$id.bin').open();
                  handles.add(handle);
                  addTearDown(() async {
                    try {
                      await handle.close();
                    } on FileSystemException {
                      // Correct retirement already closed this fallback handle.
                    }
                  });
                  final session = ProjectSession(
                    ProjectEvidence(
                      request,
                      [],
                      [],
                      [],
                      discoveryComplete: true,
                    ),
                    acquire: () async {
                      events.add('acquire:$id');
                      await handle.readByte();
                    },
                    retire: () async {
                      events.add('retire:$id');
                      await handle.close();
                      events.add('released:$id');
                      if (id == 'a') {
                        await sessions['b']!.acquire();
                        await sessions['b']!.retire();
                        throw sentinel;
                      }
                    },
                  );
                  sessions[id] = session;
                  return session;
                },
              );
            },
          ),
      ]);
      await expectLater(
        Inspection(bindings: bindings).check(RepositorySelection(root)),
        throwsA(same(sentinel)),
      );
      expect(events, [
        'open:dart',
        'admit:a',
        'open:fixture',
        'admit:b',
        'acquire:a',
        'acquire:b',
        'retire:a',
        'released:a',
        'retire:b',
        'released:b',
      ]);
      for (final handle in handles) {
        await expectLater(
          handle.readByte(),
          throwsA(isA<FileSystemException>()),
        );
      }
      for (final session in sessions.values) {
        await session.acquire();
        await session.retire();
      }
      expect(events, hasLength(10));
    },
  );
  _pairedPreparationCases();
  test('delivered enumeration cancellation prevents opening and version queries', () async {
    final temporary = await Directory.systemTemp.createTemp(
      'archway-enumeration-',
    );
    final root = await temporary.resolveSymbolicLinks();
    addTearDown(() => temporary.delete(recursive: true));
    await Directory('$root/lib').create();
    await File('$root/architecture.yaml').writeAsString(_policy);
    final source = p.join(root, 'lib', 'cancel.dart');
    await File(source).writeAsString('// retained source\n');
    final cancelled = Completer<void>();
    final events = <String>[];
    final binding = InspectionAdapterBinding(
      format: dartProjectFormat,
      adapterVersion: 'lifecycle-fixture',
      repeatedEvidenceCode: 'DART_ANALYSIS_FAILED',
      contextDescriptorRecovery: 'Repair the context roots, options, package configuration and SDK so repeated admissions of this context agree, then rerun check.',
      contextMembershipRecovery: 'Repair analyzer inclusion, exclusion and source inventory so repeated admissions of this context agree, then rerun check.',
      open: (runtime, selectedMainRoot) {
        events.add('open:cancelled=${runtime.cancelled}');
        return InspectionAdapter(
          admit: (request) async {
            events.add('admit:${request.project.id}');
            return ProjectSession(
              ProjectEvidence(request, [], [], [], discoveryComplete: true),
              acquire: () async => events.add('acquire:${request.project.id}'),
              retire: () async => events.add('retire:${request.project.id}'),
            );
          },
        );
      },
    );
    final report = await runZoned(
      () => Inspection(
        bindings: InspectionBindings([binding]),
        cancelled: cancelled.future,
      ).check(RepositorySelection(root)),
      zoneValues: {
        #archwayBeforeObservationCanonical: (String path) {
          if (path == source && !cancelled.isCompleted) cancelled.complete();
        },
      },
    );
    expect(cancelled.isCompleted, isTrue);
    final coverage = report.payload['coverage'] as Map<String, Object?>;
    expect(
      {
        'events': events,
        'status': report.status,
        'analysis_complete': report.payload['analysis_complete'],
        'project_versions': report.projectVersions,
        'observed': report.payload['observed'],
        'projects': coverage['projects'],
        'files': coverage['files'],
        'tool_errors': report.payload['tool_errors'],
      },
      {
        'events': <String>[],
        'status': 'incomplete',
        'analysis_complete': false,
        'project_versions': [
          {
            'project_id': 'a',
            'adapter_version': 'lifecycle-fixture',
            'runtime_version': null,
          },
          {
            'project_id': 'b',
            'adapter_version': 'lifecycle-fixture',
            'runtime_version': null,
          },
        ],
        'observed': {'files': 1, 'analyzed_files': 0, 'edges': 0},
        'projects': [
          {
            'project_id': 'a',
            'adapter': 'dart',
            'status': 'failed',
            'contexts': <Object?>[],
            'files': 0,
            'analyzed_files': 0,
          },
          {
            'project_id': 'b',
            'adapter': 'dart',
            'status': 'failed',
            'contexts': <Object?>[],
            'files': 0,
            'analyzed_files': 0,
          },
        ],
        // The in-flight source observation finishes before corpus publication.
        // No later source is needed to infer this retained admission.
        'files': [
          {
            'path': 'lib/cancel.dart',
            'project_id': null,
            'context_id': null,
            'candidates': <Object?>[],
            'assignment': 'failed',
            'analysis': 'not_attempted',
            'discovery_complete': false,
            'unresolved_project_ids': ['a', 'b'],
          },
        ],
        'tool_errors': [
          {
            'code': 'INSPECTION_CANCELLED',
            'severity': 'error',
            'message': 'Inspection cancellation observed during source enumeration; retained known files: 1; analyzed files: 0; facts: 0; projects: 2.',
            'rule_pointer': null,
            'source_range': null,
            'project_id': null,
            'path': null,
            'recovery_hints': [
              'Run check again without cancellation to complete the remaining work.',
            ],
          },
        ],
      },
    );
  });
  for (final mode in [
    'healthy',
    'retirement failure',
    'wrong request retirement failure',
    'cancel admit',
    'cancel acquire',
  ]) {
    final wrongRequest = mode == 'wrong request retirement failure';
    final failing = mode == 'retirement failure' || wrongRequest;
    final cancelAdmission = mode == 'cancel admit';
    final cancelAcquisition = mode == 'cancel acquire';
    final cancelling = cancelAdmission || cancelAcquisition;
    test(
      wrongRequest
          ? 'rejected native session cannot reacquire during sibling retirement'
          : failing
          ? 'cleanup disables every session before reentry and releases siblings after a throw'
          : cancelling
          ? '$mode drains issued work without scheduling more'
          : 'healthy inspection freezes admissions and releases every resource once',
      () async {
        final temporary = await Directory.systemTemp.createTemp(
          'archway-life-',
        );
        final root = await temporary.resolveSymbolicLinks();
        addTearDown(() => temporary.delete(recursive: true));
        await Directory('$root/lib').create();
        await File('$root/architecture.yaml').writeAsString(_policy);
        for (final id in ['a', 'b']) {
          await File('$root/lib/$id.dart').writeAsString('// $id\n');
        }
        final events = <String>[];
        final sessions = <String, ProjectSession>{};
        final handles = <String, RandomAccessFile>{};
        final cancelled = Completer<void>();
        final sentinel = StateError('first retirement failed');
        final failureStack = StackTrace.current;
        final binding = InspectionAdapterBinding(
          format: dartProjectFormat,
          adapterVersion: 'lifecycle-fixture',
          repeatedEvidenceCode: 'DART_ANALYSIS_FAILED',
          contextDescriptorRecovery: 'Repair the context roots, options, package configuration and SDK so repeated admissions of this context agree, then rerun check.',
          contextMembershipRecovery: 'Repair analyzer inclusion, exclusion and source inventory so repeated admissions of this context agree, then rerun check.',
          open: (runtime, selectedMainRoot) {
            events.add('open');
            Future<void> cancel() async {
              cancelled.complete();
              // Wait for actual runtime delivery, without timer assumptions.
              while (!runtime.cancelled) {
                await Future<void>.value();
              }
              events.add('cancelled');
            }

            return InspectionAdapter(
              admit: (request) async {
                final id = request.project.id;
                events.add('admit:$id');
                final handle = await File('$root/lib/$id.dart').open();
                handles[id] = handle;
                // The test must reclaim a leaked handle after observing failure.
                addTearDown(() async {
                  try {
                    await handle.close();
                  } on FileSystemException {
                    // Correct retirement already closed it.
                  }
                });
                final cell = SourceCell('lib/$id.dart', '$id-context');
                final evidence = ProjectEvidence(
                  wrongRequest && id == 'b'
                      ? sessions['a']!.evidence.request
                      : request,
                  [
                    ContextAdmission(cell.contextId, {'root': root}, [cell]),
                  ],
                  [],
                  [],
                  discoveryComplete: true,
                );
                final session = ProjectSession(
                  evidence,
                  acquire: () async {
                    events.add('acquire:$id');
                    if (cancelAcquisition && id == 'a') await cancel();
                    // A real resource read distinguishes renewed work from an
                    // inert call on a retired session.
                    await handle.setPosition(0);
                    await handle.readByte();
                    cell.coverage = WorkCoverage.complete;
                    if (cancelAcquisition && id == 'a') events.add('settled:a');
                  },
                  retire: () async {
                    events.add('retire:$id');
                    await handle.close();
                    events.add('released:$id');
                    if (failing && id == 'a') {
                      events.add('reenter:b');
                      await sessions['b']!.acquire();
                      Error.throwWithStackTrace(sentinel, failureStack);
                    }
                  },
                );
                sessions[id] = session;
                if (cancelAdmission && id == 'a') {
                  await cancel();
                  events.add('returned:a');
                }
                return session;
              },
            );
          },
        );
        Object? caught;
        StackTrace? caughtStack;
        Report? report;
        try {
          report = await Inspection(
            bindings: InspectionBindings([binding]),
            cancelled: cancelling ? cancelled.future : null,
          ).check(RepositorySelection(root));
        } on Object catch (error, stack) {
          caught = error;
          caughtStack = stack;
        }
        if (failing) {
          expect(caught, same(sentinel));
          expect(caughtStack?.toString(), failureStack.toString());
        } else if (cancelling) {
          expect(caught, isNull);
        } else {
          expect(caught, isNull);
          final completedReport = report;
          if (completedReport == null) {
            fail('Expected a completed inspection report.');
          }
          expect(completedReport.status, 'ok');
          final coverage =
              completedReport.payload['coverage'] as Map<String, Object?>;
          final files = (coverage['files'] as List<Object?>)
              .cast<Map<String, Object?>>();
          expect(files.map((row) => row['path']), ['lib/a.dart', 'lib/b.dart']);
        }
        if (!cancelling && !wrongRequest) {
          expect(events, [
            'open',
            'admit:a',
            'admit:b',
            'acquire:a',
            'acquire:b',
            'retire:a',
            'released:a',
            if (failing) 'reenter:b',
            'retire:b',
            'released:b',
          ]);
        }
        for (final handle in handles.values) {
          await expectLater(
            handle.readByte(),
            throwsA(isA<FileSystemException>()),
          );
        }
        final terminalEvents = events.toList();
        for (final session in sessions.values) {
          await session.acquire();
          await session.retire();
        }
        expect(events, terminalEvents);
        if (wrongRequest) {
          expect(events, [
            'open',
            'admit:a',
            'admit:b',
            'acquire:a',
            'retire:a',
            'released:a',
            'reenter:b',
            'retire:b',
            'released:b',
          ]);
        }
        if (cancelling) {
          final completedReport = report;
          if (completedReport == null) {
            fail('Expected a cancelled inspection report.');
          }
          final coverage =
              completedReport.payload['coverage'] as Map<String, Object?>;
          final projects = (coverage['projects'] as List<Object?>)
              .cast<Map<String, Object?>>();
          final analyzed = cancelAdmission ? 0 : 1;
          final stage = cancelAdmission
              ? 'project admission'
              : 'source acquisition';
          expect(
            {
              'events': events,
              'status': completedReport.status,
              'policy_valid': completedReport.payload['policy_valid'],
              'analysis_complete': completedReport.payload['analysis_complete'],
              'observed': completedReport.payload['observed'],
              'projects': projects
                  .map(
                    (row) => (
                      row['project_id'],
                      row['status'],
                      row['files'],
                      row['analyzed_files'],
                    ),
                  )
                  .toList(),
              'files': coverage['files'],
              'cells': sessions.map(
                (id, session) =>
                    MapEntry(id, session.evidence.cells.single.coverage),
              ),
              'tool_errors': completedReport.payload['tool_errors'],
            },
            {
              'events': cancelAdmission
                  ? [
                      'open',
                      'admit:a',
                      'cancelled',
                      'returned:a',
                      'retire:a',
                      'released:a',
                    ]
                  : [
                      'open',
                      'admit:a',
                      'admit:b',
                      'acquire:a',
                      'cancelled',
                      'settled:a',
                      'retire:a',
                      'released:a',
                      'retire:b',
                      'released:b',
                    ],
              'status': 'incomplete',
              'policy_valid': true,
              'analysis_complete': false,
              'observed': {'files': 2, 'analyzed_files': analyzed, 'edges': 0},
              'projects': cancelAdmission
                  ? [('a', 'partial', 1, 0), ('b', 'failed', 0, 0)]
                  : [('a', 'complete', 1, 1), ('b', 'partial', 1, 0)],
              'files': cancelAdmission
                  ? [
                      {
                        'path': 'lib/a.dart',
                        'project_id': null,
                        'context_id': null,
                        'candidates': [
                          {'project_id': 'a', 'context_id': 'a-context'},
                        ],
                        'assignment': 'failed',
                        'analysis': 'not_attempted',
                        'discovery_complete': false,
                        'unresolved_project_ids': ['b'],
                      },
                      {
                        'path': 'lib/b.dart',
                        'project_id': null,
                        'context_id': null,
                        'candidates': <Object?>[],
                        'assignment': 'failed',
                        'analysis': 'not_attempted',
                        'discovery_complete': false,
                        'unresolved_project_ids': ['b'],
                      },
                    ]
                  : [
                      {
                        'path': 'lib/a.dart',
                        'project_id': 'a',
                        'context_id': 'a-context',
                        'candidates': [
                          {'project_id': 'a', 'context_id': 'a-context'},
                        ],
                        'assignment': 'assigned',
                        'analysis': 'complete',
                        'discovery_complete': true,
                        'unresolved_project_ids': <String>[],
                      },
                      {
                        'path': 'lib/b.dart',
                        'project_id': 'b',
                        'context_id': 'b-context',
                        'candidates': [
                          {'project_id': 'b', 'context_id': 'b-context'},
                        ],
                        'assignment': 'assigned',
                        'analysis': 'not_attempted',
                        'discovery_complete': true,
                        'unresolved_project_ids': <String>[],
                      },
                    ],
              'cells': cancelAdmission
                  ? {'a': WorkCoverage.notAttempted}
                  : {
                      'a': WorkCoverage.complete,
                      'b': WorkCoverage.notAttempted,
                    },
              'tool_errors': [
                {
                  'code': 'INSPECTION_CANCELLED',
                  'severity': 'error',
                  'message':
                      'Inspection cancellation observed during $stage; retained known files: 2; analyzed files: $analyzed; facts: 0; projects: 2.',
                  'rule_pointer': null,
                  'source_range': null,
                  'project_id': null,
                  'path': null,
                  'recovery_hints': [
                    'Run check again without cancellation to complete the remaining work.',
                  ],
                },
              ],
            },
          );
        }
      },
    );
  }
}

// The root-zone cases keep real resource operations beside their literal outcomes.
// extracting callbacks would obscure the paired ownership and error-zone proof.
// ignore: source-lines-of-code, halstead-volume, maximum-nesting-level, cyclomatic-complexity, maintainability-index
void _pairedPreparationCases() {
  for (final failing in [false, true]) {
    test(
      'root paired preparation ${failing ? 'preserves its primary failure' : 'settles before admission and detaches before cleanup'}',
      () async {
        if (!Zone.root.run(() => canIsolateObservations)) {
          markTestSkipped(
            'Requires root-zone detached observation support without filesystem overrides on a multicore host.',
          );
          return;
        }
        final temporary = await Directory.systemTemp.createTemp(
          'archway-paired-',
        );
        final root = await temporary.resolveSymbolicLinks();
        await File('$root/architecture.yaml')
            .writeAsString(_policy.replaceFirst('scope: [lib/]', 'scope: []'));
        final resource = File('$root/prepared.bin');
        await resource.writeAsBytes([1, 2, 3]);
        RandomAccessFile? prepared;
        // Register fallback cleanup in the test zone before any root-zone work.
        addTearDown(() async {
          try {
            await prepared?.close();
          } on FileSystemException {
            // The real discard already released the resource.
          }
          await temporary.delete(recursive: true);
        });
        final events = <String>[];
        final sessions = <ProjectSession>[];
        final admissionReady = <bool>[];
        final views = <List<String>>[];
        var preparationSettled = false;
        var rootEligible = false;
        final primary = StateError('issued preparation primary failure');
        final primaryStack = StackTrace.current;
        final cleanup = StateError('independent preparation cleanup failure');
        final binding = InspectionAdapterBinding(
          format: dartProjectFormat,
          adapterVersion: 'lifecycle-fixture',
          repeatedEvidenceCode: 'DART_ANALYSIS_FAILED',
          contextDescriptorRecovery: 'Repair the context roots, options, package configuration and SDK so repeated admissions of this context agree, then rerun check.',
          contextMembershipRecovery: 'Repair analyzer inclusion, exclusion and source inventory so repeated admissions of this context agree, then rerun check.',
          canPrepareBeforeTraversal: true,
          open: (runtime, selectedMainRoot) {
            rootEligible = canIsolateObservations;
            events.add('open');
            return InspectionAdapter(
              preparation: (
                start: (path, project) async {
                  events.add('prepare:${project.id}');
                  try {
                    prepared = await resource.open();
                    events.add('allocated');
                    if (failing) {
                      events.add('primary-threw');
                      Error.throwWithStackTrace(primary, primaryStack);
                    }
                  } finally {
                    preparationSettled = true;
                    events.add('preparation-settled');
                  }
                },
                discard: () async {
                  events.add('discard');
                  final handle = prepared;
                  if (handle == null) {
                    fail('Expected the issued preparation resource.');
                  }
                  await handle.close();
                  events.add('released');
                  for (final session in sessions) {
                    events.add('reenter');
                    await session.acquire();
                  }
                  if (failing) {
                    events.add('cleanup-threw');
                    throw cleanup;
                  }
                  return null;
                },
              ),
              admit: (request) async {
                final id = request.project.id;
                events.add('admit:$id');
                admissionReady.add(preparationSettled && prepared != null);
                views.add(request.expectedFiles.toList());
                final session = ProjectSession(
                  ProjectEvidence(request, [], [], [], discoveryComplete: true),
                  acquire: () async {
                    events.add('acquire:$id');
                    final handle = prepared;
                    if (handle == null) {
                      fail('Expected the prepared acquisition resource.');
                    }
                    await handle.setPosition(0);
                    await handle.readByte();
                  },
                  retire: () async => events.add('retire:$id'),
                );
                sessions.add(session);
                return session;
              },
            );
          },
        );
        Object? caught;
        StackTrace? caughtStack;
        Report? report;
        await Zone.root.run(() async {
          try {
            report = await Inspection(bindings: InspectionBindings([binding]))
                .check(RepositorySelection(root));
          } on Object catch (error, stack) {
            caught = error;
            caughtStack = stack;
          }
        });
        final handle = prepared;
        if (handle == null) {
          fail('Expected a preparation resource to verify release.');
        }
        await expectLater(
          handle.readByte(),
          throwsA(isA<FileSystemException>()),
        );
        final terminalEvents = events.toList();
        for (final session in sessions) {
          await session.acquire();
          await session.retire();
        }
        expect(events, terminalEvents);
        expect(
          {
            'root_eligible': rootEligible,
            'events': events,
            'admission_ready': admissionReady,
            'views': views,
            'status': report?.status,
            'parallel_wait_error': caught is ParallelWaitError,
            'primary_identity': failing
                ? identical(caught, primary)
                : caught == null,
            'primary_stack': failing
                ? caughtStack?.toString() == primaryStack.toString()
                : caughtStack == null,
          },
          {
            'root_eligible': true,
            'events': failing
                ? [
                    'open',
                    'prepare:a',
                    'allocated',
                    'primary-threw',
                    'preparation-settled',
                    'discard',
                    'released',
                    'cleanup-threw',
                  ]
                : [
                    'open',
                    'prepare:a',
                    'allocated',
                    'preparation-settled',
                    'admit:a',
                    'admit:b',
                    'acquire:a',
                    'acquire:b',
                    'discard',
                    'released',
                    'reenter',
                    'reenter',
                    'retire:a',
                    'retire:b',
                  ],
            'admission_ready': failing ? <bool>[] : [true, true],
            'views': failing ? <Object?>[] : [<String>[], <String>[]],
            'status': failing ? null : 'ok',
            'parallel_wait_error': false,
            'primary_identity': true,
            'primary_stack': true,
          },
        );
      },
    );
  }
}

const _policy = '''
version: 4
projects:
  - {id: b, adapter: dart, package_roots: ['./']}
  - {id: a, adapter: dart, package_roots: ['./']}
scope: [lib/]
exclude: []
nodes:
  - id: app
    responsibility: Application
    owns: [lib/]
    allows: []
    public: []
subsystems: []
''';

// Real compiler memberships are joined to a separately created corpus. The
// process observer never supplies descriptors, membership or cell receipts.
// Keep each physical mutation, native lifetime and independently expected
// coverage together; splitting this matrix would require shared mutable state.
// ignore: cyclomatic-complexity, halstead-volume, maximum-nesting-level, source-lines-of-code, maintainability-index
void _typescriptCases() {
  final buildPath = Platform.environment['ARCHWAY_TYPESCRIPT_BUILD'];
  group('TypeScript admission barrier', () {
    late Directory root;
    late CompilerBuild build;
    setUp(() async {
      final temporary = await Directory.systemTemp.createTemp(
        'archway-ts-lifetime-',
      );
      root = Directory(await temporary.resolveSymbolicLinks());
      addTearDown(() => temporary.delete(recursive: true));
      final receipt = jsonDecode(
        File('$buildPath/build.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      build = CompilerBuild.development(
        buildPath ?? (throw StateError('Missing authenticated build')),
        receipt['sha256'] as String,
        receipt['target'] as String,
      );
      void write(String name, String content) {
        final file = File('${root.path}/$name');
        file.parent.createSync(recursive: true);
        file.writeAsStringSync(content);
      }

      write(
        'architecture.yaml',
        jsonEncode({
          'version': 4,
          'projects': [
            {
              'id': 'z',
              'adapter': 'dart',
              'package_roots': ['dart/'],
            },
            {
              'id': 'a',
              'adapter': 'typescript',
              'package_roots': ['ts/'],
              'tsconfig': 'ts/tsconfig.json',
            },
          ],
          'scope': ['ts/', 'dart/lib/'],
          'exclude': ['ts/excluded.ts'],
          'subsystems': <Object?>[],
          'nodes': [
            {
              'id': 'all',
              'responsibility': 'Fixture sources',
              'owns': ['ts/', 'dart/'],
              'allows': <String>[],
              'public': 'all',
            },
          ],
        }),
      );
      write(
        'ts/tsconfig.json',
        '{"files":[],"references":[{"path":"b"},{"path":"c"}]}',
      );
      write(
        'ts/b/tsconfig.json',
        '{"compilerOptions":{"module":"nodenext"},"files":["../shared.ts","../excluded.ts"]}',
      );
      write(
        'ts/c/tsconfig.json',
        '{"compilerOptions":{"module":"preserve"},"files":["../shared.ts"]}',
      );
      write('ts/shared.ts', 'import "not-yet-collected"; export {};');
      write('ts/excluded.ts', 'export {};');
      write('ts/uncovered.ts', 'export {};');
      write('dart/lib/main.dart', 'void main() {}');
      write(
        'dart/pubspec.yaml',
        'name: independent\nenvironment:\n  sdk: ">=3.0.0 <4.0.0"\n',
      );
      write(
        'dart/.dart_tool/package_config.json',
        '{"configVersion":2,"packages":[{"name":"independent","rootUri":"../","packageUri":"lib/","languageVersion":"3.13"}]}',
      );
    });

    test('positive context cells survive freeze without early extraction or a live child', () async {
      final events = <String>[];
      final exited = <int>{};
      final admissions = <String, ProjectEvidence>{};
      final bindings = InspectionBindings([
        for (final binding in [
          typescriptAdapterBinding(build),
          dartAdapterBinding,
        ])
          InspectionAdapterBinding(
            format: binding.format,
            adapterVersion: binding.adapterVersion,
            repeatedEvidenceCode: binding.repeatedEvidenceCode,
            contextDescriptorRecovery: binding.contextDescriptorRecovery,
            contextMembershipRecovery: binding.contextMembershipRecovery,
            canPrepareBeforeTraversal: binding.canPrepareBeforeTraversal,
            open: (runtime, mainRoot) {
              final adapter = binding.open(runtime, mainRoot);
              return InspectionAdapter(
                preparation: adapter.preparation,
                dispose: adapter.dispose,
                admit: (request) async {
                  events.add('admit:${request.project.id}');
                  final session = await adapter.admit(request);
                  admissions[request.project.id] = session.evidence;
                  expect(session.evidence.facts, isEmpty);
                  expect(
                    session.evidence.cells.every(
                      (cell) => cell.coverage == WorkCoverage.notAttempted,
                    ),
                    true,
                  );
                  expect(
                    exited.length,
                    events.where((e) => e.startsWith('child:')).length,
                  );
                  events.add('frozen:${request.project.id}');
                  return session;
                },
              );
            },
          ),
      ]);
      final inspection = Inspection(
        bindings: bindings,
        startProcess:
            (
              executable,
              arguments, {
              required workingDirectory,
              required environment,
            }) async {
              if (p.basename(executable).startsWith('archway-typescript')) {
                final index = events
                    .where((e) => e.startsWith('child:'))
                    .length;
                expect(exited.length, index);
                if (index == 1) expect(events, contains('frozen:z'));
                events.add('child:$index');
                final process = await Process.start(
                  executable,
                  arguments,
                  workingDirectory: workingDirectory,
                  environment: environment,
                  includeParentEnvironment: false,
                );
                unawaited(process.exitCode.then((_) => exited.add(index)));
                return process;
              }
              return Process.start(
                executable,
                arguments,
                workingDirectory: workingDirectory,
                environment: environment,
                includeParentEnvironment: false,
              );
            },
      );
      final report = await inspection.check(RepositorySelection(root.path));
      expect(events, [
        'admit:a',
        'child:0',
        'frozen:a',
        'admit:z',
        'frozen:z',
        'child:1',
      ], reason: jsonEncode(report.payload));
      expect(exited, {0, 1});
      final ts = admissions['a']!;
      expect(ts.admission, hasLength(3));
      expect(ts.admission.map((c) => c.descriptor['config']), [
        'ts/tsconfig.json',
        'ts/b/tsconfig.json',
        'ts/c/tsconfig.json',
      ]);
      expect(
        ts.admission.map((c) => c.cells.map((s) => s.file).toList()).toList(),
        [
          <String>[],
          ['ts/shared.ts'],
          ['ts/shared.ts'],
        ],
      );
      expect(ts.cells.every((c) => c.coverage == WorkCoverage.partial), true);
      expect(ts.facts, hasLength(2));
      expect(ts.observations.any((o) => o.role == 'source'), true);
      expect(ts.runtimeVersion, '7.1.2');
      expect(report.status, 'incomplete');
      final coverage = jsonObject(report.payload['coverage']);
      final files = jsonObjects(coverage['files']);
      expect(files.map((f) => f['path']), [
        'dart/lib/main.dart',
        'ts/shared.ts',
        'ts/uncovered.ts',
      ]);
      expect(
        files.first['assignment'],
        'assigned',
        reason: report.payload.toString(),
      );
      expect(files.first['analysis'], 'complete');
      expect(files[1]['assignment'], 'assigned');
      expect(files[1]['candidates'], hasLength(2));
      expect(files[1]['analysis'], 'partial');
      expect(files.last['assignment'], 'missing');
      expect(
        jsonObjects(report.payload['unknowns']).map((r) => r['code']),
        contains('TYPESCRIPT_DEPENDENCY_UNRESOLVED'),
      );
    });

    for (final diagnostic in [
      (
        kind: 'required_plugin',
        config: '{"files":["../shared.ts"],"compilerOptions":{"plugins":[{"name":"never-execute"}]}}',
        path: 'ts/c/tsconfig.json',
      ),
      (
        kind: 'missing_source',
        config: '{"files":["../missing.ts"]}',
        path: 'ts/missing.ts',
      ),
      (
        kind: 'reference_cycle',
        config: '{"files":[],"references":[{"path":"../tsconfig.json"}]}',
        path: 'ts/tsconfig.json',
      ),
    ]) {
      test(
        'admission retains ${diagnostic.kind} with its original include route',
        () async {
          File('${root.path}/ts/c/tsconfig.json')
              .writeAsStringSync(diagnostic.config);
          final report = await Inspection(
            bindings: InspectionBindings([
              typescriptAdapterBinding(build),
              dartAdapterBinding,
            ]),
          ).check(RepositorySelection(root.path));
          final issues = jsonObjects(report.payload['tool_errors']);
          final issue = issues.singleWhere(
            (row) =>
                row['code'] ==
                'TYPESCRIPT_CONFIG_${diagnostic.kind.toUpperCase()}',
            orElse: () => <String, Object?>{},
          );
          expect(issue['path'], diagnostic.path);
          expect(issue['project_id'], 'a');
          expect(issue['message'], contains('ts/tsconfig.json'));
          expect(issue['message'], contains('ts/c/tsconfig.json'));
          expect(report.status, 'incomplete');
          final files = jsonObjects(
            jsonObject(report.payload['coverage'])['files'],
          );
          expect(files.first['analysis'], 'complete');
          expect(
            files.singleWhere(
              (row) => row['path'] == 'ts/shared.ts',
            )['assignment'],
            'failed',
          );
        },
      );
    }

    for (final change in [
      'remove config',
      'change membership',
      'required plugin',
      'missing source',
      'cycle',
    ]) {
      test(
        'retains explicit coverage and independent Dart evidence for $change',
        () async {
          var launches = 0;
          final report = await runZoned(
            () => Inspection(
              bindings: InspectionBindings([
                typescriptAdapterBinding(build),
                dartAdapterBinding,
              ]),
              startProcess:
                  (
                    executable,
                    arguments, {
                    required workingDirectory,
                    required environment,
                  }) {
                    if (p
                        .basename(executable)
                        .startsWith('archway-typescript')) {
                      launches++;
                    }
                    return Process.start(
                      executable,
                      arguments,
                      workingDirectory: workingDirectory,
                      environment: environment,
                      includeParentEnvironment: false,
                    );
                  },
            ).check(RepositorySelection(root.path)),
            zoneValues: {
              #archwayBeforeProjectInspection: (String project) {
                if (project != 'z') return;
                final config = File('${root.path}/ts/c/tsconfig.json');
                switch (change) {
                  case 'remove config':
                    config.deleteSync();
                  case 'change membership':
                    config.writeAsStringSync('{"files":["../uncovered.ts"]}');
                  case 'required plugin':
                    config.writeAsStringSync(
                      '{"compilerOptions":{"plugins":[{"name":"never-execute"}]},"files":["../shared.ts"]}',
                    );
                  case 'missing source':
                    config.writeAsStringSync('{"files":["../missing.ts"]}');
                  case 'cycle':
                    config.writeAsStringSync(
                      '{"files":[],"references":[{"path":"../tsconfig.json"}]}',
                    );
                }
              },
            },
          );
          expect(launches, 2);
          expect(report.status, 'incomplete');
          final files = jsonObjects(
            jsonObject(report.payload['coverage'])['files'],
          );
          expect(files.first['analysis'], 'complete');
          expect(
            files.singleWhere((r) => r['path'] == 'ts/shared.ts')['candidates'],
            hasLength(2),
          );
          expect(
            jsonObjects(report.payload['tool_errors']).map((r) => r['code']),
            contains('TYPESCRIPT_RECONSTRUCTION_FAILED'),
          );
          expect(
            jsonObjects(
              jsonObject(report.payload['input_identity'])['changed_inputs'],
            ),
            isNotEmpty,
          );
        },
      );
    }
    test('cancellation drains an issued host observation before detaching and replaying', () async {
      final started = Completer<void>();
      final release = Completer<void>();
      final cancelled = Completer<void>();
      final exited = Completer<void>();
      final physical = Zone.current;
      var launches = 0;
      final checking = IOOverrides.runZoned(
        () => Inspection(
          bindings: InspectionBindings([
            typescriptAdapterBinding(build),
            dartAdapterBinding,
          ]),
          cancelled: cancelled.future,
          startProcess:
              (
                executable,
                arguments, {
                required workingDirectory,
                required environment,
              }) async {
                launches++;
                final process = await Process.start(
                  executable,
                  arguments,
                  workingDirectory: workingDirectory,
                  environment: environment,
                  includeParentEnvironment: false,
                );
                unawaited(process.exitCode.then((_) => exited.complete()));
                return process;
              },
        ).check(RepositorySelection(root.path)),
        createFile: (path) => physical.run(() {
          final native = File(path);
          return path == p.join(root.path, 'ts', 'tsconfig.json')
              ? _DelayedCompilerFile(native, started, release.future)
              : native;
        }),
      );
      await started.future.timeout(const Duration(seconds: 10));
      cancelled.complete();
      await exited.future.timeout(const Duration(seconds: 5));
      final detachedEarly = await Future.any([
        checking.then((_) => true),
        Future<bool>.delayed(const Duration(milliseconds: 100), () => false),
      ]);
      release.complete();
      final report = await checking;
      expect(detachedEarly, false);
      expect(launches, 1);
      expect(report.status, 'incomplete');
      final originals = jsonObjects(
        jsonObject(report.payload['input_identity'])['inputs'],
      );
      expect(
        originals.where(
          (row) => jsonObject(row['location'])['path'] == 'ts/tsconfig.json',
        ),
        hasLength(1),
      );
      expect(jsonObject(report.payload['input_identity'])['rechecked'], true);
    });
  }, skip: buildPath == null ? 'Requires authenticated native build' : false);
}

// Delay only the actual native file open; route checks and the eventual read
// remain physical, so the pending observation cannot be supplied by this proxy.
final class _DelayedCompilerFile implements File {
  final File native;
  final Completer<void> started;
  final Future<void> release;
  _DelayedCompilerFile(this.native, this.started, this.release);
  @override
  String get path => native.path;
  @override
  Uri get uri => native.uri;
  @override
  String resolveSymbolicLinksSync() => native.resolveSymbolicLinksSync();
  @override
  Future<String> resolveSymbolicLinks() => native.resolveSymbolicLinks();
  @override
  FileStat statSync() => native.statSync();
  @override
  Future<FileStat> stat() => native.stat();
  @override
  Future<RandomAccessFile> open({FileMode mode = FileMode.read}) async {
    if (!started.isCompleted) started.complete();
    await release;
    return native.open(mode: mode);
  }

  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
