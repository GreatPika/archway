// Typed binding composition requires its direct owning import beside native/test boundaries.
// ignore_for_file: number-of-imports

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:archway/src/adapters/dart/project_format.dart';
import 'package:archway/src/core/assessment/project_evidence.dart';
import 'package:archway/src/core/plan/policy_definition.dart';
import 'package:archway/src/core/plan/project_format.dart';
import 'package:archway/src/inspection/inspection.dart';
import 'package:archway/src/inspection/inspection_adapter_binding.dart';
import 'package:archway/src/observations/observations.dart'
    show canIsolateObservations;
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

// Each lifecycle case keeps setup, action and its literal ownership trace together.
// splitting this matrix would require shared mutable handles and mode plumbing.
// ignore: source-lines-of-code, halstead-volume, maximum-nesting-level, cyclomatic-complexity, maintainability-index
void main() {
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
