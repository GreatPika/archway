// Reconciled direct policy evidence also needs the real loader and disposable files.
// These direct owner seams keep the repeated-supplier fixture independent.
// ignore_for_file: number-of-imports

import 'package:archway/src/core/plan/project_format.dart';
import 'package:archway/src/adapters/dart/project_format.dart';
import 'package:archway/src/core/assessment/assessment.dart';
import 'package:archway/src/core/assessment/project_evidence.dart';
import 'package:archway/src/core/assessment/report.dart';
import 'package:archway/src/core/plan/plan.dart';
import 'package:archway/src/core/plan/reachability_rules.dart';
import 'package:archway/src/core/plan/policy_definition.dart';
import 'package:test/test.dart';

import 'dart:io';

import 'package:archway/src/policy_loading/policy_loader.dart';
import 'package:archway/src/inspection/inspection.dart';
import 'package:archway/src/inspection/inspection_adapter_binding.dart';
import 'package:archway/src/observations/observations.dart';

import '../support/json_values.dart';
import '../../contracts/assignment/assignment_reference.dart' as reference;

final _importRelation = DependencyRelation('import', participatesInGraph: true);
final _exportRelation = DependencyRelation('export', participatesInGraph: true);

// Keep the repeated-evidence permutations beside their literal expected facts
// and context assignments so both supplier orders exercise the same boundary.
// ignore: cyclomatic-complexity, halstead-volume, maximum-nesting-level, source-lines-of-code, maintainability-index
void main() {
  _pluralAssignments();
  _useKindAdmission();
  test(
    'repeated votes reject operands attributed to a different admitted cell',
    () {
      for (final reverse in [false, true]) {
        for (final injected in [false, true]) {
          final (originalPlan, original, suppliedCells) = _repeatFixture(
            format: dartProjectFormat,
          );
          final cells = reverse
              ? suppliedCells.reversed.toList()
              : suppliedCells;
          final other = SourceCell('lib/app/other.dart', 'other')
            ..coverage = WorkCoverage.complete;
          final paths = {'lib/app/main.dart', 'lib/app/other.dart'};
          final evidence = ProjectEvidence(
            ProjectRequest(
              original.request.selection,
              original.request.project,
              CanonicalCorpus.fromAdmitted(paths)
                  .sourceViews([dartProjectFormat])[dartProjectFormat]!,
              adapterLabel: 'Dart',
              repeatedEvidenceCode: 'DART_ANALYSIS_FAILED',
              contextDescriptorRecovery: 'Repair the context roots, options, package configuration and SDK so repeated admissions of this context agree, then rerun check.',
              contextMembershipRecovery: 'Repair analyzer inclusion, exclusion and source inventory so repeated admissions of this context agree, then rerun check.',
            ),
            [
              for (final cell in cells)
                ContextAdmission(cell.contextId, _descriptor(), [cell]),
              ContextAdmission('other', _descriptor(), [other]),
            ],
            [],
            [],
            discoveryComplete: true,
          );
          final plan = Plan.validated(
            PlanVocabulary(originalPlan.projectsById),
            ['lib/'],
            [],
            originalPlan.nodes,
            forbiddenReachability: [
              ReachabilityRule(
                'global',
                '/forbidden_reachability/global',
                ['lib/app/main.dart'],
                ['lib/core/global.unit'],
              ),
            ],
          );
          for (final cell in cells) {
            _append(evidence, cell, (fact: _siblingFact(), locus: 25));
            _append(evidence, cell, (
              fact: _fact(
                const DirectLocalTarget(
                  path: 'lib/core/global.unit',
                  canonicalFileUri: 'file:///fixed/lib/core/global.unit',
                  viaPath: null,
                ),
                span: (startLine: 5, startColumn: 1, endLine: 5, endColumn: 18),
                specifier: '../core/global.unit',
              ),
              locus: 60,
            ));
          }
          if (injected) {
            final misplaced = DirectDependencyFact(
              source: other.file,
              contextId: other.contextId,
              span: (startLine: 3, startColumn: 1, endLine: 3, endColumn: 31),
              branch: 0,
              kind: _importRelation,
              specifier: '../core/private.dart',
              typeOnly: false,
              target: const DirectNamedTarget(
                DirectNamedTargetKind.builtin,
                'dart:io',
                'dart:io',
              ),
            );
            expect(
              evidence.candidates(misplaced.source),
              contains(misplaced.contextId),
            );
            _append(evidence, cells[reverse ? 0 : 1], (
              fact: misplaced,
              locus: 25,
            ));
          }
          final originals = evidence.facts.toList();
          final result = assignEvidence(plan, paths.toList(), {
            'app': evidence,
          });
          result.projectEvidence(plan, {'app': evidence}, {});
          expect(result.facts, [
            _literalEdge(
              _literalLocalTarget(),
              line: 3,
              specifier: '../core/private.dart',
              end: 31,
            ),
            _literalEdge(
              {
                'kind': 'local',
                'path': 'lib/core/global.unit',
                'canonical_file_uri': 'file:///fixed/lib/core/global.unit',
                'via_path': null,
              },
              line: 5,
              specifier: '../core/global.unit',
            ),
          ], reason: 'injected=$injected reverse=$reverse');
          expect(result.violations, contains(equals(_deniedSibling())));
          final reachability = result.violations.where(
            (row) => row['code'] == 'REACHABILITY_FORBIDDEN',
          );
          expect(reachability.map((row) => row['rule_pointer']), [
            '/forbidden_reachability/global',
          ]);
          expect(jsonObjects(reachability.single['witness']).single, {
            'dependency': {
              'source': 'lib/app/main.dart',
              'target': 'lib/core/global.unit',
              'source_module_id': 'app',
              'target_module_id': 'core',
              'kind': 'import',
              'branch': 0,
            },
            'project_id': 'app',
            'context_id': cells.first.contextId,
            'source_range': {
              'path': 'lib/app/main.dart',
              'start': {'line': 5, 'column': 1},
              'end': {'line': 5, 'column': 18},
            },
          });
          expect(
            result.files.map(
              (row) => (row['path'], row['assignment'], row['analysis']),
            ),
            [
              (
                'lib/app/main.dart',
                'assigned',
                injected ? 'partial' : 'complete',
              ),
              ('lib/app/other.dart', 'assigned', 'complete'),
            ],
          );
          expect(
            result.projects.single['status'],
            injected ? 'partial' : 'complete',
          );
          expect(result.unknowns.map((row) => row['code']), [
            if (injected) 'DART_ANALYSIS_FAILED',
          ]);
          expect(evidence.facts, originals.map(same).toList());
          expect(evidence.unknowns, isEmpty);
        }
      }
    },
  );

  test(
    'fact admission rejects foreign pairs and preserves proved global targets',
    () {
      for (final (source, context, diagnosticPath) in [
        ('lib/foreign.unit', 'admitted', 'lib/foreign.unit'),
        ('lib/absent.dart', 'admitted', 'lib/absent.dart'),
        ('lib/app/main.dart', 'other', 'lib/app/main.dart'),
        ('../foreign.dart', 'admitted', null),
        (r'lib\foreign.dart', 'admitted', null),
      ]) {
        for (final reverse in [false, true]) {
          final (originalPlan, evidence, cells) = _repeatFixture(
            format: dartProjectFormat,
          );
          final plan = Plan.validated(
            PlanVocabulary(originalPlan.projectsById),
            ['lib/'],
            [],
            originalPlan.nodes,
            forbiddenReachability: [
              ReachabilityRule(
                'global',
                '/forbidden_reachability/global',
                ['lib/app/main.dart'],
                ['lib/core/global.unit'],
              ),
              ReachabilityRule(
                'injected',
                '/forbidden_reachability/injected',
                ['lib/'],
                ['lib/core/injected.dart'],
              ),
            ],
          );
          final foreign = DirectDependencyFact(
            source: source,
            contextId: context == 'admitted' ? cells.first.contextId : context,
            span: (startLine: 7, startColumn: 1, endLine: 7, endColumn: 18),
            branch: 0,
            kind: _importRelation,
            specifier: 'injected',
            typeOnly: false,
            target: const DirectLocalTarget(
              path: 'lib/core/injected.dart',
              canonicalFileUri: 'file:///fixed/lib/core/injected.dart',
              viaPath: null,
            ),
          );
          if (reverse) evidence.facts.add(foreign);
          for (final cell in cells) {
            _append(evidence, cell, (fact: _siblingFact(), locus: 25));
            _append(evidence, cell, (
              fact: _fact(
                const DirectLocalTarget(
                  path: 'lib/core/global.unit',
                  canonicalFileUri: 'file:///fixed/lib/core/global.unit',
                  viaPath: null,
                ),
                span: (startLine: 5, startColumn: 1, endLine: 5, endColumn: 18),
                specifier: '../core/global.unit',
              ),
              locus: 60,
            ));
          }
          if (!reverse) evidence.facts.add(foreign);
          final originals = evidence.facts.toList();
          final result = assignEvidence(
            plan,
            ['lib/app/main.dart'],
            {'app': evidence},
          );
          result.projectEvidence(plan, {'app': evidence}, {});
          expect(result.facts, [
            _literalEdge(
              _literalLocalTarget(),
              line: 3,
              specifier: '../core/private.dart',
              end: 31,
            ),
            _literalEdge(
              {
                'kind': 'local',
                'path': 'lib/core/global.unit',
                'canonical_file_uri': 'file:///fixed/lib/core/global.unit',
                'via_path': null,
              },
              line: 5,
              specifier: '../core/global.unit',
            ),
          ], reason: '$source/$context reverse=$reverse');
          expect(result.violations, contains(equals(_deniedSibling())));
          final reachability = result.violations.where(
            (row) => row['code'] == 'REACHABILITY_FORBIDDEN',
          );
          expect(reachability.map((row) => row['rule_pointer']), [
            '/forbidden_reachability/global',
          ]);
          expect(jsonObjects(reachability.single['witness']).single, {
            'dependency': {
              'source': 'lib/app/main.dart',
              'target': 'lib/core/global.unit',
              'source_module_id': 'app',
              'target_module_id': 'core',
              'kind': 'import',
              'branch': 0,
            },
            'project_id': 'app',
            'context_id': cells.first.contextId,
            'source_range': {
              'path': 'lib/app/main.dart',
              'start': {'line': 5, 'column': 1},
              'end': {'line': 5, 'column': 18},
            },
          });
          expect(result.files.single['assignment'], 'assigned');
          expect(
            result.files.single['analysis'],
            source == 'lib/app/main.dart' ? 'partial' : 'complete',
          );
          expect(result.projects.single['status'], 'partial');
          expect(result.unknowns.map((row) => row['code']), [
            'DART_ANALYSIS_FAILED',
          ]);
          expect(
            result.unknowns.single['path'],
            diagnosticPath,
            reason: '$source/$context reverse=$reverse',
          );
          expect(evidence.facts, originals.map(same).toList());
          expect(evidence.cells, cells.map(same).toList());
          expect(evidence.unknowns, isEmpty);
        }
      }
    },
  );

  test('returned sessions must belong to the actual issuing request', () async {
    final temporary = await Directory.systemTemp.createTemp('archway-issuer-');
    addTearDown(() => temporary.delete(recursive: true));
    final root = await temporary.resolveSymbolicLinks();
    await Directory('$root/lib/app').create(recursive: true);
    await File('$root/lib/app/main.dart').writeAsString('import "dart:io";');
    await File('$root/architecture.yaml').writeAsString('''
version: 4
projects: [{id: app, adapter: dart, package_roots: [./]}]
scope: [lib/]
exclude: []
subsystems: []
nodes: [{id: app, responsibility: App, owns: [lib/], public: [], allows: []}]
''');
    for (final identity in ['original', 'copy', 'foreign-project']) {
      await File('$root/admit.txt').writeAsString('admitted original');
      await File('$root/retire.txt').writeAsString('retired original');
      final admitted = await observeInput('$root/admit.txt', 'manifest', 'app');
      final retired = await observeInput('$root/retire.txt', 'manifest', 'app');
      final observations = [admitted];
      var acquired = 0;
      var retirements = 0;
      final binding = InspectionAdapterBinding(
        format: dartProjectFormat,
        adapterVersion: 'issuer-fixture',
        repeatedEvidenceCode: 'DART_ANALYSIS_FAILED',
        contextDescriptorRecovery: 'Repair the context roots, options, package configuration and SDK so repeated admissions of this context agree, then rerun check.',
        contextMembershipRecovery: 'Repair analyzer inclusion, exclusion and source inventory so repeated admissions of this context agree, then rerun check.',
        open: (runtime, selectedMainRoot) => InspectionAdapter(
          admit: (request) async {
            expect(request.expectedFiles, ['lib/app/main.dart']);
            final returnedRequest = identity == 'original'
                ? request
                : ProjectRequest(
                    request.selection,
                    identity == 'copy'
                        ? request.project
                        : PlanProject('foreign', dartProjectFormat, ['./'], 0),
                    CanonicalCorpus.fromAdmitted({'lib/app/main.dart'})
                        .sourceViews([dartProjectFormat])[dartProjectFormat]!,
                    adapterLabel: request.adapterLabel,
                    repeatedEvidenceCode: request.repeatedEvidenceCode,
                    contextDescriptorRecovery:
                        request.contextDescriptorRecovery,
                    contextMembershipRecovery:
                        request.contextMembershipRecovery,
                  );
            final fact = _fact(
              const DirectNamedTarget(
                DirectNamedTargetKind.builtin,
                'dart:io',
                'dart:io',
              ),
            );
            final evidence = ProjectEvidence(
              returnedRequest,
              [
                ContextAdmission(fact.contextId, _descriptor(), [
                  SourceCell(fact.source, fact.contextId)
                    ..coverage = WorkCoverage.complete,
                ]),
              ],
              observations,
              [
                {
                  'code': 'DART_ANALYSIS_FAILED',
                  'message': 'Original supplier error.',
                },
              ],
              discoveryComplete: true,
            )..facts.add(fact);
            return ProjectSession(
              evidence,
              acquire: () async {
                acquired++;
              },
              retire: () async {
                retirements++;
                observations.add(retired);
                if (identity != 'original') {
                  await File('$root/admit.txt').writeAsString('changed admit');
                  await File('$root/retire.txt')
                      .writeAsString('changed retire');
                }
              },
            );
          },
        ),
      );
      final report = await Inspection(bindings: InspectionBindings([binding]))
          .check(RepositorySelection(root));
      expect(report.payload['policy_valid'], true);
      final coverage = jsonObject(report.payload['coverage']);
      final file = jsonObjects(coverage['files']).single;
      final edges = jsonObjects(jsonObject(report.payload['facts'])['edges']);
      final original = identity == 'original';
      expect(
        {
          'candidates': file['candidates'],
          'assignment': file['assignment'],
          'discovery_complete': file['discovery_complete'],
          'edges': edges.length,
          'acquired': acquired,
          'retired': retirements,
        },
        {
          'candidates': [
            if (original)
              {
                'project_id': 'app',
                'context_id': 'dart:app:86599d4922183a854d817fda3ff6e3cc01e14b2449d41582d64018ac0f22318e',
              },
          ],
          'assignment': original ? 'assigned' : 'failed',
          'discovery_complete': original,
          'edges': original ? 1 : 0,
          'acquired': original ? 1 : 0,
          'retired': 1,
        },
        reason: identity,
      );
      expect(observations, [same(admitted), same(retired)]);
      final inputIdentity = jsonObject(report.payload['input_identity']);
      final inputPaths = jsonObjects(inputIdentity['inputs'])
          .map((row) => jsonObject(row['location'])['path']);
      expect(inputPaths, containsAll(['admit.txt', 'retire.txt']));
      expect(
        jsonObjects(inputIdentity['changed_inputs']),
        original
            ? isEmpty
            : unorderedEquals([
                {'kind': 'repository', 'path': 'admit.txt'},
                {'kind': 'repository', 'path': 'retire.txt'},
              ]),
      );
      expect(
        jsonObjects(report.payload['tool_errors']).map((row) => row['message']),
        contains('Original supplier error.'),
      );
    }
  });

  test(
    'cell admission retains valid repeats and quarantines foreign identities',
    () {
      final project = PlanProject('app', dartProjectFormat, ['./'], 0);
      final alternate = ProjectFormat(
        specifierComparison: SpecifierComparison.uriHead,
        adapterId: 'fixture',
        adapterLabel: 'Fixture',
        sourceExtensions: {'.unit'},
        mainManifestBasename: 'unit.meta',
        declarationSections: {'imports': true},
        nativeNames: NativeNameAlphabet(
          starters: 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ'
              .split(''),
          continuations: 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ'
              .split(''),
        ),
        packageNamespace: 'unit',
        additionalUseNamespaces: {},
      );
      final corpus = CanonicalCorpus.fromAdmitted({
        'lib/a.dart',
        'lib/b.dart',
        'lib/foreign.unit',
      });
      final request = ProjectRequest(
        const RepositorySelection('/not-read'),
        project,
        corpus.sourceViews([project.format, alternate])[project.format]!,
        adapterLabel: 'Dart',
        repeatedEvidenceCode: 'DART_ANALYSIS_FAILED',
        contextDescriptorRecovery: 'Repair the context roots, options, package configuration and SDK so repeated admissions of this context agree, then rerun check.',
        contextMembershipRecovery: 'Repair analyzer inclusion, exclusion and source inventory so repeated admissions of this context agree, then rerun check.',
      );
      expect(request.expectedFiles, ['lib/a.dart', 'lib/b.dart']);
      for (final reverse in [false, true]) {
        final first = SourceCell('lib/a.dart', 'first');
        final repeat = SourceCell('lib/a.dart', 'first');
        final second = SourceCell('lib/b.dart', 'second');
        final admissions = [
          ContextAdmission('first', _descriptor(), [
            first,
            SourceCell('lib/foreign.unit', 'first'),
            repeat,
            SourceCell('lib/absent.dart', 'first'),
            SourceCell('lib/b.dart', 'other'),
          ]),
          ContextAdmission('second', _descriptor(), [second]),
          ContextAdmission('', _descriptor(), [SourceCell('lib/b.dart', '')]),
        ];
        final evidence = ProjectEvidence(
          request,
          reverse ? admissions.reversed.toList() : admissions,
          [],
          [],
          discoveryComplete: true,
        );
        expect(
          {
            'a': evidence.candidates('lib/a.dart').toList(),
            'b': evidence.candidates('lib/b.dart').toList(),
            'foreign': evidence.candidates('lib/foreign.unit').toList(),
            'absent': evidence.candidates('lib/absent.dart').toList(),
            'discovery_complete': evidence.discoveryComplete,
          },
          {
            'a': ['first'],
            'b': ['second'],
            'foreign': <String>[],
            'absent': <String>[],
            'discovery_complete': false,
          },
          reason: 'reverse=$reverse',
        );
        expect(evidence.memberships('lib/a.dart'), [same(first), same(repeat)]);
        expect(evidence.memberships('lib/b.dart'), [same(second)]);
        expect(evidence.memberships('lib/foreign.unit'), isEmpty);
        expect(evidence.memberships('lib/absent.dart'), isEmpty);
        expect(
          evidence.cells,
          reverse
              ? [same(second), same(first), same(repeat)]
              : [same(first), same(repeat), same(second)],
        );
        expect(
          evidence.contexts.map((row) => row['context_id']),
          unorderedEquals(['first', 'second']),
        );
        expect(evidence.unknowns, isNotEmpty);
        expect(
          evidence.unknowns.map((row) => row['code']),
          everyElement('ANALYSIS_CONTEXT_DISCOVERY_FAILED'),
        );
        expect(evidence.toolErrors, isEmpty);
        expect(
          evidence.admission,
          reverse ? admissions.reversed.toList() : admissions,
        );
      }
    },
  );

  test('local admission preserves exact file intent for assigned paths', () {
    for (final (path, valid) in [
      ('lib/core/private.dart', true),
      (r'lib\core\private.dart', true),
      ('lib/core/private.dart/.', false),
      ('lib/core/private.dart/child/..', false),
      ('lib/core/private.dart/', false),
    ]) {
      final (plan, evidence, cells) = _repeatFixture(format: dartProjectFormat);
      for (final cell in cells) {
        _append(evidence, cell, (
          fact: _fact(
            DirectLocalTarget(
              path: path,
              viaPath: null,
              canonicalFileUri: 'file:///fixed/lib/core/private.dart',
            ),
          ),
          locus: 0,
        ));
      }
      final result = assignEvidence(
        plan,
        ['lib/app/main.dart', path],
        {'app': evidence},
      );
      void assess() => result.projectEvidence(plan, {'app': evidence}, {});
      if (!valid) {
        expect(assess, throwsFormatException, reason: path);
        continue;
      }
      assess();
      expect(
        result.violations.map((row) => (row['code'], row['rule_pointer'])),
        [('DEPENDENCY_NOT_ALLOWED', '/nodes/0/allows')],
        reason: path,
      );
    }
  });

  test(
    'direct entry uncertainty retains reconciled independent findings',
    () async {
      final root = await Directory.systemTemp.createTemp(
        'archway-direct-repeat-',
      );
      addTearDown(() => root.delete(recursive: true));
      for (final (source, targets, except, pending, matched) in [
        (
          'module: app',
          '{dependency: package:river, target_file: private.dart}',
          '',
          true,
          false,
        ),
        (
          'path: lib/other/',
          '{dependency: package:river, target_file: private.dart}',
          '',
          false,
          false,
        ),
        (
          'module: app',
          '{dependency: package:other, target_file: private.dart}',
          '',
          false,
          false,
        ),
        (
          'module: app',
          '{dependency: package:river, target_file: private.dart}, {dependency: package:river}',
          '',
          false,
          true,
        ),
        (
          'module: app',
          '{dependency: package:river, target_file: private.dart}',
          '    except_from: [{path: lib/app/./main.dart}]',
          false,
          false,
        ),
        (
          'module: app',
          '{dependency: package:river, target_file: private.dart}',
          '    except_from: [{path: lib/app/sibling.dart}]',
          true,
          false,
        ),
      ]) {
        await File('${root.path}/architecture.yaml').writeAsString('''
version: 4
projects: [{id: app, adapter: dart, package_roots: [./]}]
scope: [lib/]
exclude: []
subsystems: []
nodes: [{id: app, responsibility: App, owns: [lib/app/], public: [], allows: []}]
forbidden_dependencies:
  entry:
    from: [{$source}]
    to: [$targets]
$except
  known:
    from: [{module: app}]
    to: [{dependency: package:river}]
external_dependencies:
  modules:
    app: {deny: [package:river]}
''');
        final loaded = await loadPlan(
          RepositorySelection(root.path),
          formats: ProjectFormats([dartProjectFormat]),
        );
        expect(loaded.status, 'ok');
        final plan = loaded.plan;
        if (plan == null) return;
        final (_, evidence, cells) = _repeatFixture(format: dartProjectFormat);
        for (final (index, entry) in ['private.dart', 'other.dart'].indexed) {
          _append(evidence, cells[index], (
            fact: _fact(
              DirectNamedTarget(
                DirectNamedTargetKind.external,
                'package:river/public.dart',
                'package:river',
                entryFile: entry,
              ),
            ),
            locus: 0,
          ));
        }
        final result = assignEvidence(
          plan,
          ['lib/app/main.dart'],
          {'app': evidence},
        );
        result.projectEvidence(plan, {'app': evidence}, {});
        expect(
          result.violations.map((row) => [row['code'], row['rule_pointer']]),
          unorderedEquals([
            ['DEPENDENCY_FORBIDDEN', '/forbidden_dependencies/known'],
            if (matched)
              ['DEPENDENCY_FORBIDDEN', '/forbidden_dependencies/entry'],
            [
              'EXTERNAL_DEPENDENCY_NOT_ALLOWED',
              '/external_dependencies/modules/app/deny/0',
            ],
          ]),
        );
        expect(result.unknowns.map((row) => row['code']), [
          if (pending) 'EXTERNAL_DEPENDENCY_ANALYSIS_FAILED',
        ]);
        if (pending) {
          expect(
            result.unknowns.single['source_range'],
            _literalEdge({})['source_range'],
          );
        }
        expect(
          result.files.single['analysis'],
          pending ? 'partial' : 'complete',
        );
        expect(
          result.projects.single['status'],
          pending ? 'partial' : 'complete',
        );
      }
    },
  );
  test('repeated evidence retains distinct context rows and compatible facts', () {
    final project = PlanProject('app', dartProjectFormat, ['./'], 0);
    final plan = Plan.validated(
      PlanVocabulary({project.id: project}),
      ['lib/'],
      [],
      [
        PlanNode('app', 'App', ['lib/'], [], [], [], 0),
      ],
    );
    const ids = [
      'dart:app:0000000000000000000000000000000000000000000000000000000000000000',
      'dart:app:1111111111111111111111111111111111111111111111111111111111111111',
      'dart:app:2222222222222222222222222222222222222222222222222222222222222222',
    ];
    const files = ['lib/a.dart', 'lib/b.dart', 'lib/c.dart'];
    final corpus = CanonicalCorpus.fromAdmitted(files.toSet());
    final cells = [
      for (var index = 0; index < ids.length; index++)
        [
          for (var peer = 0; peer < 2; peer++)
            SourceCell(files[index], ids[index])
              ..coverage = WorkCoverage.complete,
        ],
    ];
    final evidence = ProjectEvidence(
      ProjectRequest(
        const RepositorySelection('/not-read'),
        project,
        corpus.sourceViews([project.format])[project.format]!,
        adapterLabel: 'Dart',
        repeatedEvidenceCode: 'DART_ANALYSIS_FAILED',
        contextDescriptorRecovery: 'Repair the context roots, options, package configuration and SDK so repeated admissions of this context agree, then rerun check.',
        contextMembershipRecovery: 'Repair analyzer inclusion, exclusion and source inventory so repeated admissions of this context agree, then rerun check.',
      ),
      [
        for (var index = 0; index < ids.length; index++)
          for (final cell in cells[index])
            ContextAdmission(ids[index], _descriptor(), [cell]),
      ],
      [],
      [],
      discoveryComplete: true,
    );
    for (var index = 0; index < ids.length; index++) {
      for (var peer = 0; peer < 2; peer++) {
        final fact = DirectDependencyFact(
          contextId: ids[index],
          source: files[index],
          span: (startLine: 1, startColumn: 1, endLine: 1, endColumn: 18),
          branch: 0,
          kind: _importRelation,
          specifier: 'dart:io',
          typeOnly: false,
          target: DirectNamedTarget(
            DirectNamedTargetKind.builtin,
            index < 2 && peer == 1 ? 'dart:async' : 'dart:io',
            'dart:io',
          ),
        );
        _append(evidence, cells[index][peer], (fact: fact, locus: 0));
      }
    }
    final result = assignEvidence(plan, files, {'app': evidence});
    result.projectEvidence(plan, {'app': evidence}, {});
    expect(evidence.unknowns, isEmpty);
    expect(evidence.toolErrors, isEmpty);
    expect(result.unknowns, [
      for (var index = 0; index < 2; index++)
        {
          'code': 'DART_ANALYSIS_FAILED',
          'severity': 'error',
          'message':
              'Dart context ${ids[index]} has inconsistent repeated evidence.',
          'project_id': 'app',
          'path': files[index],
          'source_range': null,
          'rule_pointer': null,
          'recovery_hints': [
            'Rerun check against stable source inputs and a consistent analysis context so repeated directive evidence agrees.',
          ],
        },
    ]);
    expect(result.facts, [
      {
        'project_id': 'app',
        'context_id': ids[2],
        'source': 'lib/c.dart',
        'source_range': {
          'path': 'lib/c.dart',
          'start': {'line': 1, 'column': 1},
          'end': {'line': 1, 'column': 18},
        },
        'kind': 'import',
        'specifier': 'dart:io',
        'type_only': false,
        'resolution': {'kind': 'builtin', 'identity': 'dart:io'},
      },
    ]);
    expect(
      result.files.map(
        (row) => (row['path'], row['assignment'], row['analysis']),
      ),
      [
        ('lib/a.dart', 'assigned', 'partial'),
        ('lib/b.dart', 'assigned', 'partial'),
        ('lib/c.dart', 'assigned', 'complete'),
      ],
    );
    expect(result.projects.single['status'], 'partial');
    expect(
      evidence.cells.map((cell) => cell.coverage),
      everyElement(WorkCoverage.complete),
    );
  });
  test(
    'initial assignment ignores missing or incomplete foreign discovery',
    () {
      final unitFormat = ProjectFormat(
        specifierComparison: SpecifierComparison.uriHead,
        adapterId: 'fixture',
        adapterLabel: 'Fixture',
        sourceExtensions: {'.unit'},
        mainManifestBasename: 'unit.meta',
        declarationSections: {'imports': true},
        nativeNames: NativeNameAlphabet(
          starters: 'aA'.split(''),
          continuations: 'aA'.split(''),
        ),
        packageNamespace: 'unit',
        additionalUseNamespaces: {},
      );
      final native = PlanProject('native', dartProjectFormat, ['./'], 0);
      final foreign = PlanProject('foreign', unitFormat, ['./'], 1);
      final corpus = CanonicalCorpus.fromAdmitted({
        'lib/a.dart',
        'lib/foreign.unit',
      });
      final views = corpus.sourceViews([dartProjectFormat, unitFormat]);
      for (final reverse in [false, true]) {
        final projects = reverse ? [foreign, native] : [native, foreign];
        final plan = Plan.validated(
          PlanVocabulary({for (final project in projects) project.id: project}),
          ['lib/'],
          [],
          [
            PlanNode('app', 'App', ['lib/'], [], [], [], 0),
          ],
        );
        expect(plan.eligibleProjects('lib/a.dart'), [same(native)]);
        expect(views[dartProjectFormat]!.files, ['lib/a.dart']);
        expect(views[unitFormat]!.files, ['lib/foreign.unit']);
        // Complete foreign discovery first validates the fixture and matchers.
        for (final state in ['complete', 'missing', 'incomplete']) {
          final nativeEvidence = ProjectEvidence(
            ProjectRequest(
              const RepositorySelection('/not-read'),
              native,
              views[dartProjectFormat]!,
              adapterLabel: 'Dart',
              repeatedEvidenceCode: 'DART_ANALYSIS_FAILED',
              contextDescriptorRecovery: 'Repair the context roots, options, package configuration and SDK so repeated admissions of this context agree, then rerun check.',
              contextMembershipRecovery: 'Repair analyzer inclusion, exclusion and source inventory so repeated admissions of this context agree, then rerun check.',
            ),
            [
              ContextAdmission('native-context', _descriptor(), [
                SourceCell('lib/a.dart', 'native-context'),
              ]),
            ],
            [],
            [],
            discoveryComplete: true,
          );
          final foreignEvidence = ProjectEvidence(
            ProjectRequest(
              const RepositorySelection('/not-read'),
              foreign,
              views[unitFormat]!,
              adapterLabel: 'Fixture',
              repeatedEvidenceCode: 'FIXTURE_FAILED',
              contextDescriptorRecovery:
                  'Repair the fixture context descriptor, then rerun check.',
              contextMembershipRecovery:
                  'Repair the fixture context membership, then rerun check.',
            ),
            [],
            [],
            [],
            discoveryComplete: state == 'complete',
          );
          expect(nativeEvidence.discoveryComplete, isTrue);
          expect(nativeEvidence.candidates('lib/a.dart'), ['native-context']);
          expect(foreignEvidence.candidates('lib/a.dart'), isEmpty);
          final evidence = <String, ProjectEvidence>{
            for (final project in projects)
              if (project.id == 'native')
                project.id: nativeEvidence
              else if (state != 'missing')
                project.id: foreignEvidence,
          };
          final assessment = assignEvidence(plan, ['lib/a.dart'], evidence);
          expect(assessment.files.single, {
            'path': 'lib/a.dart',
            'project_id': 'native',
            'context_id': 'native-context',
            'candidates': [
              {'project_id': 'native', 'context_id': 'native-context'},
            ],
            'assignment': 'assigned',
            'analysis': 'not_attempted',
            'discovery_complete': true,
            'unresolved_project_ids': <String>[],
          }, reason: 'foreign=$state reverse=$reverse');
          expect(
            reference.assign({
              'path': 'lib/a.dart',
              'projects': [
                {
                  'id': 'native',
                  'source_extensions': ['.dart'],
                },
                {
                  'id': 'foreign',
                  'source_extensions': ['.unit'],
                },
              ],
              'observations': [
                {
                  'project_id': 'native',
                  'discovery_complete': true,
                  'cells': [
                    {'source': 'lib/a.dart', 'context_id': 'native-context'},
                    {'source': 'lib/a.dart', 'context_id': 'native-context'},
                  ],
                },
                if (state != 'missing')
                  {
                    'project_id': 'foreign',
                    'discovery_complete': state == 'complete',
                    'cells': <Object?>[],
                  },
              ],
            }),
            {
              'assignment': 'assigned',
              'candidates': [
                {'project_id': 'native', 'context_id': 'native-context'},
              ],
              'unresolved_project_ids': <String>[],
            },
            reason: 'raw foreign=$state reverse=$reverse',
          );
        }
      }
    },
  );

  test('collection conflicts downgrade only eligible frozen assignments', () {
    final unitFormat = ProjectFormat(
      specifierComparison: SpecifierComparison.uriHead,
      adapterId: 'fixture',
      adapterLabel: 'Fixture',
      sourceExtensions: {'.unit'},
      mainManifestBasename: 'unit.meta',
      declarationSections: {'imports': true},
      nativeNames: NativeNameAlphabet(
        starters: 'aA'.split(''),
        continuations: 'aA'.split(''),
      ),
      packageNamespace: 'unit',
      additionalUseNamespaces: {},
    );
    final native = PlanProject('native', dartProjectFormat, ['./'], 0);
    final foreign = PlanProject('foreign', unitFormat, ['./'], 1);
    final corpus = CanonicalCorpus.fromAdmitted({
      'lib/a.dart',
      'lib/foreign.unit',
    });
    final views = corpus.sourceViews([dartProjectFormat, unitFormat]);
    for (final reverse in [false, true]) {
      final projects = reverse ? [foreign, native] : [native, foreign];
      final plan = Plan.validated(
        PlanVocabulary({for (final project in projects) project.id: project}),
        ['lib/'],
        [],
        [
          PlanNode('app', 'App', ['lib/'], [], [], [], 0),
        ],
      );
      for (final conflict in [false, true]) {
        final evidence = <String, ProjectEvidence>{
          for (final project in projects)
            project.id: ProjectEvidence(
              ProjectRequest(
                const RepositorySelection('/not-read'),
                project,
                views[project.format]!,
                adapterLabel: project.format.adapterLabel,
                repeatedEvidenceCode: 'FIXTURE_FAILED',
                contextDescriptorRecovery:
                    'Repair the fixture context descriptor, then rerun check.',
                contextMembershipRecovery:
                    'Repair the fixture context membership, then rerun check.',
              ),
              [
                ContextAdmission('shared-context', _descriptor(), [
                  SourceCell(
                    project.id == 'native' ? 'lib/a.dart' : 'lib/foreign.unit',
                    'shared-context',
                  )..coverage = WorkCoverage.complete,
                ]),
              ],
              [],
              [],
              discoveryComplete: true,
            ),
        };
        expect(evidence['native']!.request.expectedFiles, ['lib/a.dart']);
        expect(evidence['foreign']!.request.expectedFiles, [
          'lib/foreign.unit',
        ]);
        expect(
          evidence.values.map((item) => item.discoveryComplete),
          everyElement(isTrue),
        );
        final assessment = assignEvidence(plan, corpus.files, evidence);
        expect(assessment.files.map((row) => row['assignment']), [
          'assigned',
          'assigned',
        ]);
        final counts = assessment.projectEvidence(plan, evidence, {
          if (conflict) 'foreign',
        });
        expect(
          {
            'files': [
              for (final path in ['lib/a.dart', 'lib/foreign.unit'])
                assessment.files.singleWhere((row) => row['path'] == path),
            ],
            'analyzed_files': counts.analyzedFiles,
            'failed_assignments': counts.failedAssignmentsByProject,
            'projects': [
              for (final row in assessment.projects)
                (
                  row['project_id'],
                  row['status'],
                  row['files'],
                  row['analyzed_files'],
                ),
            ],
            'unknowns': [
              for (final row in assessment.unknowns) (row['code'], row['path']),
            ],
          },
          {
            'files': [
              {
                'path': 'lib/a.dart',
                'project_id': 'native',
                'context_id': 'shared-context',
                'candidates': [
                  {'project_id': 'native', 'context_id': 'shared-context'},
                ],
                'assignment': 'assigned',
                'analysis': 'complete',
                'discovery_complete': true,
                'unresolved_project_ids': <String>[],
              },
              {
                'path': 'lib/foreign.unit',
                'project_id': conflict ? null : 'foreign',
                'context_id': conflict ? null : 'shared-context',
                'candidates': [
                  {'project_id': 'foreign', 'context_id': 'shared-context'},
                ],
                'assignment': conflict ? 'failed' : 'assigned',
                'analysis': conflict ? 'partial' : 'complete',
                'discovery_complete': !conflict,
                'unresolved_project_ids': [if (conflict) 'foreign'],
              },
            ],
            'analyzed_files': 2,
            'failed_assignments': {if (conflict) 'foreign': 1},
            'projects': [
              ('foreign', conflict ? 'partial' : 'complete', 1, 1),
              ('native', 'complete', 1, 1),
            ],
            'unknowns': [
              if (conflict)
                ('ANALYSIS_CONTEXT_DISCOVERY_FAILED', 'lib/foreign.unit'),
            ],
          },
          reason: 'conflict=$conflict reverse=$reverse',
        );
      }
    }
  });

  test('assignment reasons retain every frozen pair and final failure precedence', () {
    const hash =
        '86599d4922183a854d817fda3ff6e3cc01e14b2449d41582d64018ac0f22318e';
    for (final count in [0, 1, 2]) {
      for (final gap in [false, true]) {
        for (final conflict in [false, true]) {
          final projects = [
            PlanProject('right', dartProjectFormat, ['./'], 1),
            PlanProject('left', dartProjectFormat, ['./'], 0),
          ];
          final plan = Plan.validated(
            PlanVocabulary({
              for (final project in projects) project.id: project,
            }),
            ['lib/'],
            [],
            [
              PlanNode('app', 'App', ['lib/'], [], [], [], 0),
            ],
          );
          final corpus = CanonicalCorpus.fromAdmitted({'lib/a.dart'});
          final results = <String, ProjectEvidence>{};
          for (final project in projects) {
            final positive = count == 2 || count == 1 && project.id == 'left';
            final id = 'dart:${project.id}:$hash';
            results[project.id] = ProjectEvidence(
              ProjectRequest(
                const RepositorySelection('/not-read'),
                project,
                corpus.sourceViews([project.format])[project.format]!,
                adapterLabel: 'Dart',
                repeatedEvidenceCode: 'DART_ANALYSIS_FAILED',
                contextDescriptorRecovery: 'Repair the context roots, options, package configuration and SDK so repeated admissions of this context agree, then rerun check.',
                contextMembershipRecovery: 'Repair analyzer inclusion, exclusion and source inventory so repeated admissions of this context agree, then rerun check.',
              ),
              [
                ContextAdmission(id, _descriptor(), [
                  if (positive)
                    SourceCell('lib/a.dart', id)
                      ..coverage = WorkCoverage.complete,
                ]),
              ],
              [],
              [],
              discoveryComplete: !gap || project.id == 'left',
            );
          }
          final assessment = assignEvidence(plan, corpus.files, results);
          final analyzed = assessment.projectEvidence(plan, results, {
            if (conflict) 'left',
          });
          final failed = gap || conflict;
          final assignment = failed
              ? 'failed'
              : count == 0
              ? 'missing'
              : count == 1
              ? 'assigned'
              : 'ambiguous';
          expect(assessment.files.single, {
            'path': 'lib/a.dart',
            'project_id': assignment == 'assigned' ? 'left' : null,
            'context_id': assignment == 'assigned' ? 'dart:left:$hash' : null,
            'candidates': [
              if (count > 0)
                {'project_id': 'left', 'context_id': 'dart:left:$hash'},
              if (count > 1)
                {'project_id': 'right', 'context_id': 'dart:right:$hash'},
            ],
            'assignment': assignment,
            'analysis': count == 0
                ? 'not_attempted'
                : assignment == 'assigned'
                ? 'complete'
                : 'partial',
            'discovery_complete': !failed,
            'unresolved_project_ids': [if (conflict) 'left', if (gap) 'right'],
          });
          expect(analyzed.analyzedFiles, count == 0 ? 0 : 1);
          expect(analyzed.failedAssignmentsByProject, {
            if (conflict) 'left': 1,
            if (gap) 'right': 1,
          });
          expect(assessment.unknowns, [
            if (assignment != 'assigned')
              {
                'code': failed
                    ? 'ANALYSIS_CONTEXT_DISCOVERY_FAILED'
                    : count == 0
                    ? 'ANALYSIS_CONTEXT_MISSING'
                    : 'ANALYSIS_CONTEXT_AMBIGUOUS',
                'severity': 'error',
                'message': failed
                    ? 'Source assignment is failed.'
                    : count == 0
                    ? 'Completed context discovery found no admitted project/context candidate for this source.'
                    : 'Source assignment is ambiguous. Admitted candidates: project "left", context "dart:left:$hash"; project "right", context "dart:right:$hash".',
                'rule_pointer': null,
                'source_range': null,
                'project_id': null,
                'path': 'lib/a.dart',
                'recovery_hints': failed
                    ? <String>[]
                    : count == 0
                    ? [
                        'Check the declared project roots and prepared analysis configuration for this source, then rerun check.',
                      ]
                    : [
                        'Make the declared project/context coverage unique for this source, then rerun check.',
                      ],
              },
          ]);
        }
      }
    }
    final emptyPlan = Plan.validated(
      PlanVocabulary({}),
      ['lib/'],
      [],
      [
        PlanNode('app', 'App', ['lib/'], [], [], [], 0),
      ],
    );
    final missing = assignEvidence(emptyPlan, ['lib/a.dart'], {});
    missing.projectEvidence(emptyPlan, {}, {});
    expect(missing.unknowns.single['recovery_hints'], [
      'Declare an analysis project covering this source, prepare its prerequisites outside check, then rerun check.',
    ]);
  });

  test(
    'equal logical descriptors keep sticky membership gaps and union positives',
    () {
      final project = PlanProject('app', dartProjectFormat, ['./'], 0);
      final plan = Plan.validated(
        PlanVocabulary({project.id: project}),
        ['lib/'],
        [],
        [
          PlanNode('app', 'test', ['lib/'], [], [], [], 0),
        ],
      );
      final corpus = CanonicalCorpus.fromAdmitted({'lib/a.dart', 'lib/b.dart'});
      for (final order in [
        [0, 1, 2],
        [1, 0, 2],
        [2, 0, 1],
      ]) {
        final atoms = [
          ContextAdmission(
            'dart:app:86599d4922183a854d817fda3ff6e3cc01e14b2449d41582d64018ac0f22318e',
            _descriptor(),
            [
              SourceCell(
                'lib/a.dart',
                'dart:app:86599d4922183a854d817fda3ff6e3cc01e14b2449d41582d64018ac0f22318e',
              ),
            ],
          ),
          ContextAdmission(
            'dart:app:86599d4922183a854d817fda3ff6e3cc01e14b2449d41582d64018ac0f22318e',
            _descriptor(),
            [
              SourceCell(
                'lib/b.dart',
                'dart:app:86599d4922183a854d817fda3ff6e3cc01e14b2449d41582d64018ac0f22318e',
              ),
            ],
          ),
          ContextAdmission(
            'dart:app:86599d4922183a854d817fda3ff6e3cc01e14b2449d41582d64018ac0f22318e',
            _descriptor(),
            [
              SourceCell(
                'lib/a.dart',
                'dart:app:86599d4922183a854d817fda3ff6e3cc01e14b2449d41582d64018ac0f22318e',
              ),
            ],
          ),
        ];
        final evidence = ProjectEvidence(
          ProjectRequest(
            const RepositorySelection('/not-read'),
            project,
            corpus.sourceViews([project.format])[project.format]!,
            adapterLabel: dartProjectFormat.adapterLabel,
            repeatedEvidenceCode: 'DART_ANALYSIS_FAILED',
            contextDescriptorRecovery: 'Repair the context roots, options, package configuration and SDK so repeated admissions of this context agree, then rerun check.',
            contextMembershipRecovery: 'Repair analyzer inclusion, exclusion and source inventory so repeated admissions of this context agree, then rerun check.',
          ),
          [for (final index in order) atoms[index]],
          [],
          [],
          discoveryComplete: true,
        );
        expect(evidence.discoveryComplete, false);
        expect(evidence.unknowns, [
          {
            'code': 'ANALYSIS_CONTEXT_DISCOVERY_FAILED',
            'message': 'Dart context dart:app:86599d4922183a854d817fda3ff6e3cc01e14b2449d41582d64018ac0f22318e has inconsistent admitted membership.',
            'recovery_hints': [
              'Repair analyzer inclusion, exclusion and source inventory so repeated admissions of this context agree, then rerun check.',
            ],
          },
        ]);
        expect(
          evidence.admission,
          orderedEquals([for (final index in order) atoms[index]]),
        );
        final assessment = assignEvidence(plan, corpus.files, {
          'app': evidence,
        });
        expect(assessment.unknowns, isEmpty);
        expect(assessment.violations, isEmpty);
        for (final row in assessment.files) {
          expect(row['candidates'], [
            {
              'project_id': 'app',
              'context_id': 'dart:app:86599d4922183a854d817fda3ff6e3cc01e14b2449d41582d64018ac0f22318e',
            },
          ]);
          expect(row['assignment'], 'failed');
          expect(row['unresolved_project_ids'], ['app']);
        }
        assessment.projectEvidence(plan, {'app': evidence}, {});
        expect(
          assessment.unknowns.map(
            (d) => [
              d['code'],
              d['message'],
              d['project_id'],
              d['path'],
              d['source_range'],
            ],
          ),
          [
            [
              'ANALYSIS_CONTEXT_DISCOVERY_FAILED',
              'Source assignment is failed.',
              null,
              'lib/a.dart',
              null,
            ],
            [
              'ANALYSIS_CONTEXT_DISCOVERY_FAILED',
              'Source assignment is failed.',
              null,
              'lib/b.dart',
              null,
            ],
          ],
        );
        expect(assessment.projects.single['status'], 'partial');
        expect(assessment.projects.single['files'], 2);
        expect(assessment.projects.single['analyzed_files'], 0);
        expect(evidence.toolErrors, isEmpty);
      }
    },
  );

  test('unrepresentable context IDs are quarantined without healing or hidden coverage', () {
    final project = PlanProject('app', dartProjectFormat, ['./'], 0);
    final plan = Plan.validated(
      PlanVocabulary({project.id: project}),
      ['lib/'],
      [],
      [
        PlanNode('app', 'test', ['lib/'], [], [], [], 0),
      ],
    );
    final changes = <Map<String, Object?>>[
      {'root': 'other'},
      {
        'included_paths': ['other'],
      },
      {
        'excluded_paths': ['other'],
      },
      {
        'options_paths': ['a.yaml', 'b.yaml'],
      },
      {'package_config_path': null},
      {'package_config_path': 'other/package_config.json'},
      {'sdk_version': '3.14.0'},
    ];
    for (final known in [
      <String>{},
      {'lib/a.dart', 'lib/b.dart'},
    ]) {
      final corpus = CanonicalCorpus.fromAdmitted(known);
      for (final change in changes) {
        final positives = [
          if (known.isNotEmpty)
            SourceCell(
              'lib/a.dart',
              'dart:app:86599d4922183a854d817fda3ff6e3cc01e14b2449d41582d64018ac0f22318e',
            ),
        ];
        final ids = [
          'dart:app:86599d4922183a854d817fda3ff6e3cc01e14b2449d41582d64018ac0f22318e',
          'dart:app:0000000000000000000000000000000000000000000000000000000000000000',
        ];
        final evidence = ProjectEvidence(
          ProjectRequest(
            const RepositorySelection('/not-read'),
            project,
            corpus.sourceViews([project.format])[project.format]!,
            adapterLabel: dartProjectFormat.adapterLabel,
            repeatedEvidenceCode: 'DART_ANALYSIS_FAILED',
            contextDescriptorRecovery: 'Repair the context roots, options, package configuration and SDK so repeated admissions of this context agree, then rerun check.',
            contextMembershipRecovery: 'Repair analyzer inclusion, exclusion and source inventory so repeated admissions of this context agree, then rerun check.',
          ),
          [
            for (final id in ids) ...[
              ContextAdmission(id, _descriptor(), [
                for (final cell in positives) SourceCell(cell.file, id),
              ]),
              ContextAdmission(id, _descriptor(), [
                if (known.isNotEmpty) SourceCell('lib/b.dart', id),
              ]),
              ContextAdmission(
                id,
                {..._descriptor(), ...change},
                [for (final cell in positives) SourceCell(cell.file, id)],
              ),
              ContextAdmission(id, _descriptor(), [
                for (final cell in positives) SourceCell(cell.file, id),
              ]),
            ],
          ],
          [],
          [],
          discoveryComplete: true,
        );
        expect(evidence.discoveryComplete, false);
        expect(evidence.contexts, isEmpty);
        expect(evidence.cells, isEmpty);
        expect(evidence.unknowns, [
          for (final id in ids.reversed)
            {
              'code': 'ANALYSIS_CONTEXT_DISCOVERY_FAILED',
              'message':
                  'Dart context $id has conflicting admitted descriptors.',
              'recovery_hints': [
                'Repair the context roots, options, package configuration and SDK so repeated admissions of this context agree, then rerun check.',
              ],
            },
        ]);
        expect(evidence.admission, hasLength(8));
        final assessment = assignEvidence(plan, corpus.files, {
          'app': evidence,
        });
        expect(assessment.unknowns, isEmpty);
        final rows = assessment.files.toList();
        expect(rows.map((row) => row['path']), unorderedEquals(known));
        expect(
          rows.every((row) => jsonObjects(row['candidates']).isEmpty),
          true,
        );
        assessment.projectEvidence(plan, {'app': evidence}, {});
        expect(assessment.projects.single['status'], 'partial');
        expect(assessment.projects.single['contexts'], isEmpty);
        expect(assessment.projects.single['files'], 0);
        expect(assessment.projects.single['analyzed_files'], 0);
        expect(assessment.facts, isEmpty);
        expect(evidence.toolErrors, isEmpty);
      }
    }
    final empty = CanonicalCorpus.fromAdmitted({});
    final equal = ProjectEvidence(
      ProjectRequest(
        const RepositorySelection('/not-read'),
        project,
        empty.sourceViews([project.format])[project.format]!,
        adapterLabel: dartProjectFormat.adapterLabel,
        repeatedEvidenceCode: 'DART_ANALYSIS_FAILED',
        contextDescriptorRecovery: 'Repair the context roots, options, package configuration and SDK so repeated admissions of this context agree, then rerun check.',
        contextMembershipRecovery: 'Repair analyzer inclusion, exclusion and source inventory so repeated admissions of this context agree, then rerun check.',
      ),
      [
        for (var i = 0; i < 3; i++)
          ContextAdmission(
            'dart:app:86599d4922183a854d817fda3ff6e3cc01e14b2449d41582d64018ac0f22318e',
            _descriptor(),
            [],
          ),
      ],
      [],
      [],
      discoveryComplete: true,
    );
    expect(equal.discoveryComplete, true);
    expect(equal.status, 'complete');
    expect(equal.contexts, hasLength(1));
    expect(equal.unknowns, isEmpty);
  });

  test(
    'repeated named file facets reconcile all actual positives before coverage',
    () {
      const key = 'package:river';
      const prefix = '/external_dependencies/modules/app';
      const targetPointer = '$prefix/entrypoints/package:river/targets';
      const literalPointer = '$prefix/entrypoints/package:river/specifiers';
      DirectNamedTarget named(String? file, {String key = key}) =>
          DirectNamedTarget(
            DirectNamedTargetKind.external,
            'package:river/public.dart',
            key,
            entryFile: file,
          );
      for (final (peers, disputed, baseConflict, compilerPartial)
          in <(List<DirectTarget?>, bool, bool, bool)>[
            (
              [named('private.dart'), named('private.dart')],
              false,
              false,
              false,
            ),
            ([named('private.dart'), named(null)], true, false, false),
            ([named(null), named('private.dart')], true, false, false),
            ([named('private.dart'), named('other.dart')], true, false, false),
            (
              [named('private.dart'), const DirectUnresolvedTarget()],
              false,
              false,
              true,
            ),
            ([named('private.dart'), null], false, false, true),
            (
              [
                named('private.dart'),
                named('private.dart', key: 'package:other'),
              ],
              false,
              true,
              false,
            ),
          ]) {
        for (final (allow, deny, literalDeny, expectedPointer)
            in <(List<String>?, List<String>, bool, String?)>[
              (
                ['public.dart'],
                ['private.dart'],
                false,
                '$targetPointer/deny/0',
              ),
              (
                ['public.dart'],
                ['private.dart'],
                true,
                '$targetPointer/deny/0',
              ),
              (<String>[], [], true, '$targetPointer/allow'),
              (<String>[], ['private.dart'], true, '$targetPointer/deny/0'),
              (null, [], true, '$literalPointer/deny/0'),
            ]) {
          final hasFileRule = allow?.isNotEmpty == true || deny.isNotEmpty;
          final fileUnknown =
              disputed &&
              hasFileRule &&
              allow?.isEmpty != true &&
              !baseConflict;
          final expected = baseConflict
              ? null
              : fileUnknown
              ? (literalDeny ? '$literalPointer/deny/0' : null)
              : disputed && allow?.isEmpty == true
              ? '$targetPointer/allow'
              : expectedPointer;
          final (plan, evidence, cells) = _repeatFixture(
            externalRules: {
              'app': DependencyUseRules(
                pointer: prefix,
                entrypoints: {
                  key: DependencyEntryRules(
                    targets: DependencyNameRules(
                      pointer: targetPointer,
                      allow: allow,
                      deny: deny,
                    ),
                    specifiers: literalDeny
                        ? DependencyNameRules(
                            pointer: literalPointer,
                            deny: ['shared'],
                          )
                        : null,
                  ),
                },
              ),
              // Another source's capture request must never make app depend on files.
              'core': DependencyUseRules(
                pointer: '/core',
                entrypoints: {
                  key: DependencyEntryRules(
                    targets: DependencyNameRules(
                      pointer: '/core/target',
                      deny: ['private.dart'],
                    ),
                  ),
                },
              ),
            },
            format: dartProjectFormat,
          );
          for (final (i, peer) in peers.indexed) {
            if (peer != null) {
              _append(evidence, cells[i], (fact: _fact(peer), locus: 0));
            }
            if (compilerPartial && i == 1) {
              cells[i].coverage = WorkCoverage.partial;
            }
            _append(evidence, cells[i], (fact: _siblingFact(), locus: 25));
          }
          if (compilerPartial) {
            evidence.unknowns.add({
              'code': 'UNRESOLVED_IMPORT',
              'message': 'Independent compiler uncertainty.',
              'path': 'lib/app/main.dart',
            });
          }
          final result = assignEvidence(
            plan,
            ['lib/app/main.dart'],
            {'app': evidence},
          );
          final count = result.projectEvidence(plan, {'app': evidence}, {});
          expect(count.analyzedFiles, 1);
          expect(
            result.facts.length,
            baseConflict ? 1 : 2,
            reason: '$peers $allow $deny',
          );
          if (!baseConflict) {
            expect(result.facts.first['resolution'], {
              'kind': 'external',
              'identity': 'package:river/public.dart',
            });
          }
          final namedFindings = result.violations.where(
            (v) => v['code'] == 'EXTERNAL_DEPENDENCY_NOT_ALLOWED',
          );
          expect(namedFindings.map((v) => v['rule_pointer']), [
            ?expected,
          ], reason: '$peers $allow $deny');
          expect(result.unknowns.map((v) => v['code']), [
            if (baseConflict) 'DART_ANALYSIS_FAILED',
            if (fileUnknown) 'EXTERNAL_DEPENDENCY_ANALYSIS_FAILED',
          ]);
          if (fileUnknown) {
            expect(result.unknowns.single['project_id'], 'app');
            expect(
              result.unknowns.single['source_range'],
              _literalEdge({})['source_range'],
            );
          }
          expect(
            result.files.single['analysis'],
            baseConflict || fileUnknown || compilerPartial
                ? 'partial'
                : 'complete',
          );
          expect(
            result.projects.single['status'],
            baseConflict || fileUnknown || compilerPartial
                ? 'partial'
                : 'complete',
          );
          expect(result.projects.single['files'], 1);
          expect(result.projects.single['analyzed_files'], 1);
          expect(evidence.unknowns.length, compilerPartial ? 1 : 0);
          expect(
            result.violations.where(
              (v) => v['code'] == 'DEPENDENCY_NOT_ALLOWED',
            ),
            hasLength(1),
          );
        }
      }
    },
  );

  test(
    'repeated disputed closing edge cannot erase an independent module cycle',
    () {
      for (final reverse in [false, true]) {
        final (originalPlan, original, cells) = _repeatFixture(
          format: dartProjectFormat,
        );
        final plan = Plan.validated(
          PlanVocabulary(originalPlan.projectsById),
          ['lib/'],
          [],
          [
            ...originalPlan.nodes,
            PlanNode('left', 'Left', ['lib/left/'], [], [], [], 2),
            PlanNode('right', 'Right', ['lib/right/'], [], [], [], 3),
          ],
          forbiddenReachability: [
            ReachabilityRule(
              'unsupported',
              '/forbidden_reachability/unsupported',
              ['lib/app/main.dart'],
              ['lib/core/private.dart'],
            ),
            ReachabilityRule(
              'independent',
              '/forbidden_reachability/independent',
              ['lib/left/a.dart'],
              ['lib/right/b.dart'],
            ),
          ],
        );
        final independentCells = [
          for (final path in [
            'lib/core/private.dart',
            'lib/left/a.dart',
            'lib/right/b.dart',
          ])
            SourceCell(path, 'independent')..coverage = WorkCoverage.complete,
        ];
        final paths = [
          'lib/app/main.dart',
          ...independentCells.map((cell) => cell.file),
        ];
        final evidence = ProjectEvidence(
          ProjectRequest(
            original.request.selection,
            original.request.project,
            CanonicalCorpus.fromAdmitted(paths.toSet()).sourceViews([
              original.request.project.format,
            ])[original.request.project.format]!,
            adapterLabel: 'Dart',
            repeatedEvidenceCode: 'DART_ANALYSIS_FAILED',
            contextDescriptorRecovery: 'Repair the context roots, options, package configuration and SDK so repeated admissions of this context agree, then rerun check.',
            contextMembershipRecovery: 'Repair analyzer inclusion, exclusion and source inventory so repeated admissions of this context agree, then rerun check.',
          ),
          [
            ...original.admission,
            ContextAdmission('independent', {
              'root': 'independent',
            }, independentCells),
          ],
          [],
          [],
          discoveryComplete: true,
        );
        final operands = [
          _fact(_localTarget()),
          _fact(
            const DirectLocalTarget(
              path: 'lib/core/other.dart',
              canonicalFileUri: 'file:///fixed/lib/core/other.dart',
              viaPath: null,
            ),
          ),
        ];
        _append(evidence, cells[0], (
          fact: operands[reverse ? 1 : 0],
          locus: 0,
        ));
        _append(evidence, cells[1], (
          fact: operands[reverse ? 0 : 1],
          locus: 0,
        ));
        for (final (source, target) in [
          ('lib/core/private.dart', 'lib/app/main.dart'),
          ('lib/left/a.dart', 'lib/right/b.dart'),
          ('lib/right/b.dart', 'lib/left/a.dart'),
        ]) {
          evidence.facts.add(
            DirectDependencyFact(
              contextId: 'independent',
              source: source,
              span: (startLine: 1, startColumn: 1, endLine: 1, endColumn: 17),
              branch: 0,
              kind: _importRelation,
              specifier: target,
              typeOnly: false,
              target: DirectLocalTarget(
                path: target,
                canonicalFileUri: 'file:///fixed/$target',
                viaPath: null,
              ),
            ),
          );
        }
        final result = assignEvidence(plan, paths, {'app': evidence});
        result.projectEvidence(plan, {'app': evidence}, {});
        expect(
          result.violations
              .where((row) => row['code'] == 'MODULE_DEPENDENCY_CYCLE')
              .map((row) => row['message']),
          [
            'Module dependency cycle: left → right → left. Edges: "lib/left/a.dart":1:1-1:17; "lib/right/b.dart":1:1-1:17.',
          ],
        );
        expect(
          result.violations.where(
            (row) => row['code'] == 'REACHABILITY_FORBIDDEN',
          ),
          [
            {
              'witness': [
                {
                  'dependency': {
                    'source': 'lib/left/a.dart',
                    'target': 'lib/right/b.dart',
                    'source_module_id': 'left',
                    'target_module_id': 'right',
                    'kind': 'import',
                    'branch': 0,
                  },
                  'project_id': 'app',
                  'context_id': 'independent',
                  'source_range': {
                    'path': 'lib/left/a.dart',
                    'start': {'line': 1, 'column': 1},
                    'end': {'line': 1, 'column': 17},
                  },
                },
              ],
              'code': 'REACHABILITY_FORBIDDEN',
              'severity': 'error',
              'message': 'Forbidden reachability rule "independent": "lib/left/a.dart" → "lib/right/b.dart". Edges: "lib/left/a.dart":1:1-1:17 (project "app", context "independent").',
              'rule_pointer': '/forbidden_reachability/independent',
              'path': 'lib/left/a.dart',
              'project_id': 'app',
              'source_range': {
                'path': 'lib/left/a.dart',
                'start': {'line': 1, 'column': 1},
                'end': {'line': 1, 'column': 17},
              },
              'recovery_hints': <String>[],
            },
          ],
        );
        expect(result.facts, hasLength(3));
        expect(
          result.facts.any((row) => row['source'] == 'lib/app/main.dart'),
          false,
        );
        expect(
          result.facts.any((row) => row['source'] == 'lib/core/private.dart'),
          true,
        );
        expect(result.unknowns, [_repeatUnknown()]);
        expect(result.projects.single['status'], 'partial');
        expect(evidence.facts, hasLength(5));
      }
    },
  );

  test('repeat endpoints withhold disputed originals and keep an independent policy fact', () {
    final endpoints = <(DirectTarget, DirectTarget)>[
      (
        const DirectNamedTarget(
          DirectNamedTargetKind.external,
          'same',
          'package:river',
        ),
        const DirectNamedTarget(
          DirectNamedTargetKind.external,
          'same',
          'package:harbor',
        ),
      ),
      (
        const DirectNamedTarget(
          DirectNamedTargetKind.builtin,
          'dart:io',
          'dart:io',
        ),
        const DirectNamedTarget(
          DirectNamedTargetKind.builtin,
          'dart:async',
          'dart:async',
        ),
      ),
      (
        const DirectNamedTarget(
          DirectNamedTargetKind.external,
          'pkg:a',
          'package:a',
        ),
        const DirectNamedTarget(
          DirectNamedTargetKind.external,
          'pkg:b',
          'package:b',
        ),
      ),
      (
        const DirectNamedTarget(
          DirectNamedTargetKind.external,
          'same',
          'package:same',
        ),
        const DirectNamedTarget(
          DirectNamedTargetKind.builtin,
          'same',
          'package:same',
        ),
      ),
      (
        const DirectLocalTarget(
          path: null,
          canonicalFileUri: 'file:///a.dart',
          viaPath: null,
        ),
        const DirectLocalTarget(
          path: null,
          canonicalFileUri: 'file:///b.dart',
          viaPath: null,
        ),
      ),
      (
        const DirectLocalTarget(
          path: null,
          canonicalFileUri: 'file:///a.dart',
          viaPath: null,
        ),
        const DirectLocalTarget(
          path: 'lib/core/private.dart',
          canonicalFileUri: 'file:///a.dart',
          viaPath: null,
        ),
      ),
    ];
    for (final (left, right) in endpoints) {
      for (final reverse in [false, true]) {
        final (plan, evidence, cells) = _repeatFixture(
          format: dartProjectFormat,
        );
        final first = _fact(left);
        final second = _fact(right);
        final sibling = _siblingFact();
        _append(evidence, cells[0], (fact: reverse ? second : first, locus: 0));
        _append(evidence, cells[1], (fact: reverse ? first : second, locus: 0));
        _append(evidence, cells[0], (fact: sibling, locus: 25));
        _append(evidence, cells[1], (fact: _siblingFact(), locus: 25));
        final result = assignEvidence(
          plan,
          ['lib/app/main.dart'],
          {'app': evidence},
        );
        result.projectEvidence(plan, {'app': evidence}, {});
        expect(result.facts, [
          _literalEdge(
            _literalLocalTarget(),
            line: 3,
            specifier: '../core/private.dart',
            end: 31,
          ),
        ]);
        expect(result.violations, [_deniedSibling()]);
        expect(result.unknowns, [_repeatUnknown()]);
        expect(result.files.single['analysis'], 'partial');
        expect(result.projects.single['status'], 'partial');
        expect(result.projects.single['analyzed_files'], 1);
        expect(evidence.cells.map((c) => c.coverage), [
          WorkCoverage.complete,
          WorkCoverage.complete,
        ]);
        expect(evidence.facts, hasLength(4));
        expect(evidence.unknowns, isEmpty);
        expect(evidence.toolErrors, isEmpty);
      }
    }
  });

  test(
    'repeat lexical disagreement includes actual unresolved positive shapes',
    () {
      for (final differing in [
        _fact(_localTarget(), kind: _exportRelation),
        _fact(_localTarget(), specifier: 'other'),
        _fact(
          _localTarget(),
          span: (startLine: 1, startColumn: 1, endLine: 1, endColumn: 19),
        ),
        _fact(const DirectUnresolvedTarget(), specifier: 'other'),
      ]) {
        final (plan, evidence, cells) = _repeatFixture(
          format: dartProjectFormat,
        );
        final original = _fact(_localTarget());
        final sibling = _siblingFact();
        _append(evidence, cells[0], (fact: original, locus: 0));
        _append(evidence, cells[1], (fact: differing, locus: 0));
        _append(evidence, cells[0], (fact: sibling, locus: 25));
        if (differing.target is DirectUnresolvedTarget) {
          cells[1].coverage = WorkCoverage.partial;
          evidence.unknowns.add({
            'code': 'UNRESOLVED_IMPORT',
            'message': 'Genuine unresolved operand.',
            'path': 'lib/app/main.dart',
          });
        }
        final result = assignEvidence(
          plan,
          ['lib/app/main.dart'],
          {'app': evidence},
        );
        result.projectEvidence(plan, {'app': evidence}, {});
        expect(result.facts, [
          _literalEdge(
            _literalLocalTarget(),
            line: 3,
            specifier: '../core/private.dart',
            end: 31,
          ),
        ]);
        expect(result.violations, [_deniedSibling()]);
        expect(result.unknowns, [_repeatUnknown()]);
        expect(
          evidence.unknowns,
          differing.target is DirectUnresolvedTarget
              ? [
                  {
                    'code': 'UNRESOLVED_IMPORT',
                    'message': 'Genuine unresolved operand.',
                    'path': 'lib/app/main.dart',
                  },
                ]
              : isEmpty,
        );
        expect(result.files.single['analysis'], 'partial');
        expect(result.projects.single['status'], 'partial');
      }
    },
  );

  test('compatible proof supersedes unresolved without an absence veto or disputed fallback', () {
    for (final reverse in [false, true]) {
      final (plan, evidence, cells) = _repeatFixture(format: dartProjectFormat);
      final proof = _fact(
        const DirectNamedTarget(
          DirectNamedTargetKind.builtin,
          'dart:io',
          'dart:io',
        ),
      );
      final unresolved = _fact(const DirectUnresolvedTarget());
      _append(evidence, cells[0], (
        fact: reverse ? proof : unresolved,
        locus: 0,
      ));
      _append(evidence, cells[1], (
        fact: reverse ? unresolved : proof,
        locus: 0,
      ));
      evidence.unknowns.add({
        'code': 'UNRESOLVED_IMPORT',
        'message': 'Original unresolved evidence.',
        'path': 'lib/app/main.dart',
      });
      cells[reverse ? 1 : 0].coverage = WorkCoverage.partial;
      final result = assignEvidence(
        plan,
        ['lib/app/main.dart'],
        {'app': evidence},
      );
      result.projectEvidence(plan, {'app': evidence}, {});
      expect(result.facts, [
        _literalEdge({'kind': 'builtin', 'identity': 'dart:io'}),
      ]);
      expect(result.violations, isEmpty);
      expect(result.unknowns, isEmpty);
      expect(evidence.unknowns, [
        {
          'code': 'UNRESOLVED_IMPORT',
          'message': 'Original unresolved evidence.',
          'path': 'lib/app/main.dart',
        },
      ]);
      expect(result.files.single['analysis'], 'partial');
    }
    final (plan, evidence, cells) = _repeatFixture(format: dartProjectFormat);
    for (final cell in cells) {
      cell.coverage = WorkCoverage.partial;
      _append(evidence, cell, (
        fact: _fact(const DirectUnresolvedTarget()),
        locus: 0,
      ));
    }
    evidence.unknowns.add({
      'code': 'UNRESOLVED_IMPORT',
      'message': 'Original unresolved evidence.',
      'path': 'lib/app/main.dart',
    });
    final result = assignEvidence(
      plan,
      ['lib/app/main.dart'],
      {'app': evidence},
    );
    result.projectEvidence(plan, {'app': evidence}, {});
    expect(result.facts, [
      _literalEdge({'kind': 'unresolved'}),
    ]);
    expect(result.files.single['analysis'], 'partial');
    expect(evidence.unknowns, [
      {
        'code': 'UNRESOLVED_IMPORT',
        'message': 'Original unresolved evidence.',
        'path': 'lib/app/main.dart',
      },
    ]);
    expect(result.unknowns, isEmpty);
  });

  test('fact order keeps the first full duplicate and distinct imports', () {
    final first = _literalEdge(_literalLocalTarget());
    final alias = _literalEdge(_literalLocalTarget('lib/alias/a.dart'));
    final typeOnly = {...first, 'type_only': true};
    final parallel = _literalEdge(_literalLocalTarget(), line: 2);
    final context = {...first, 'context_id': 'dart:other'};
    final reversed = _literalLocalTarget().entries.toList().reversed;
    final reordered = Map.fromEntries(
      {
        ...first,
        'resolution': Map.fromEntries(reversed),
      }.entries.toList().reversed,
    );
    final facts = [
      parallel,
      context,
      typeOnly,
      first,
      alias,
      reordered,
      parallel,
    ];
    finalizeInspectionFacts(facts);
    expect(facts, [
      same(alias),
      same(first),
      same(typeOnly),
      same(context),
      same(parallel),
    ]);
  });

  test('compact rows preserve wire order and the first tied duplicate', () {
    final first = InspectionFactRow('app', _fact(_localTarget()));
    final duplicate = _literalEdge(_literalLocalTarget());
    final later = InspectionFactRow(
      'app',
      _fact(
        _localTarget(),
        span: (startLine: 2, startColumn: 1, endLine: 2, endColumn: 18),
      ),
    );
    expect(first.keys, orderedEquals(duplicate.keys));
    expect(first, duplicate);
    final compactFirst = <Map<String, Object?>>[later, first, duplicate];
    finalizeInspectionFacts(compactFirst);
    expect(compactFirst, [same(first), same(later)]);

    final eagerFirst = <Map<String, Object?>>[later, duplicate, first];
    finalizeInspectionFacts(eagerFirst);
    expect(eagerFirst, [same(duplicate), same(later)]);
  });

  test('fact order groups interleaved sources by Unicode scalar order', () {
    Map<String, Object?> edge(String source, int line) {
      final fact = _literalEdge({'kind': 'unresolved'}, line: line);
      fact['source'] = source;
      jsonObject(fact['source_range'])['path'] = source;
      return fact;
    }

    final first = edge('lib/\uE000.dart', 1);
    final second = edge('lib/\uE000.dart', 2);
    final last = edge('lib/\u{10000}.dart', 1);
    final facts = [last, first, last, second];
    finalizeInspectionFacts(facts);
    expect(facts, [same(first), same(second), same(last)]);
  });

  test('complete repeated inventories compare attributed sets without vetoing real positives', () {
    const builtin = DirectNamedTarget(
      DirectNamedTargetKind.builtin,
      'dart:io',
      'dart:io',
    );
    for (final variant in [
      'left-empty',
      'right-empty',
      'locus',
      'ordinal',
      'alias',
      'equal',
      'identical-repeat',
      'empty',
    ]) {
      final (plan, evidence, cells) = _repeatFixture(format: dartProjectFormat);
      final left = variant == 'alias'
          ? _fact(_localTarget('lib/alias/a.dart'))
          : _fact(builtin);
      final right = variant == 'alias'
          ? _fact(_localTarget())
          : variant == 'locus'
          ? _fact(
              builtin,
              span: (startLine: 2, startColumn: 1, endLine: 2, endColumn: 18),
            )
          : _fact(builtin, branch: variant == 'ordinal' ? 1 : 0);
      if (variant != 'left-empty' && variant != 'empty') {
        _append(evidence, cells[0], (fact: left, locus: 0));
      }
      if (variant != 'right-empty' && variant != 'empty') {
        _append(evidence, cells[1], (
          fact: right,
          locus: variant == 'locus' ? 19 : 0,
        ));
      }
      if (variant == 'identical-repeat') {
        _append(evidence, cells[0], (fact: _fact(builtin), locus: 0));
      }
      final result = assignEvidence(
        plan,
        ['lib/app/main.dart'],
        {'app': evidence},
      );
      result.projectEvidence(plan, {'app': evidence}, {});
      final complete = ['equal', 'identical-repeat', 'empty'].contains(variant);
      expect(
        result.files.single['analysis'],
        complete ? 'complete' : 'partial',
        reason: variant,
      );
      expect(
        result.projects.single['status'],
        complete ? 'complete' : 'partial',
        reason: variant,
      );
      expect(
        result.unknowns,
        complete ? isEmpty : [_repeatUnknown()],
        reason: variant,
      );
      expect(evidence.cells.map((c) => c.coverage), [
        WorkCoverage.complete,
        WorkCoverage.complete,
      ]);
      expect(
        result.facts.length,
        variant == 'empty'
            ? 0
            : ['locus', 'ordinal', 'alias'].contains(variant)
            ? 2
            : 1,
        reason: variant,
      );
      finalizeInspectionFacts(result.facts);
      expect(
        result.facts,
        variant == 'empty'
            ? <Object?>[]
            : [
                if (variant != 'left-empty')
                  _literalEdge(
                    variant == 'alias'
                        ? _literalLocalTarget('lib/alias/a.dart')
                        : {'kind': 'builtin', 'identity': 'dart:io'},
                  ),
                if (['left-empty', 'locus', 'alias'].contains(variant))
                  _literalEdge(
                    variant == 'alias'
                        ? _literalLocalTarget()
                        : {'kind': 'builtin', 'identity': 'dart:io'},
                    line: variant == 'locus' ? 2 : 1,
                  ),
              ],
        reason: variant,
      );
      expect(evidence.unknowns, isEmpty);
      expect(evidence.toolErrors, isEmpty);
    }
  });
}

Map<String, Object?> _descriptor() => {
  'excluded_paths': <String>[],
  'included_paths': ['./'],
  'options_paths': <String>[],
  'package_config_path': '.dart_tool/package_config.json',
  'root': './',
  'sdk_version': '3.13.3',
};

// One literal policy and two distinct cells with equal logical descriptors
// establish repeated-evidence admission independently of production rendering.
// The literal policy and distinct equal-descriptor cells establish repeated evidence independently of rendering.
// ignore: halstead-volume, source-lines-of-code
(Plan, ProjectEvidence, List<SourceCell>) _repeatFixture({
  required ProjectFormat format,
  Map<String, DependencyUseRules> externalRules = const {},
}) {
  final project = PlanProject('app', format, ['./'], 0);
  final plan = Plan.validated(
    PlanVocabulary({project.id: project}),
    ['lib/'],
    [],
    [
      PlanNode('app', 'app', ['lib/app/'], [], [], [], 0),
      PlanNode(
        'core',
        'core',
        ['lib/core/'],
        ['lib/core/private.dart'],
        [],
        [],
        1,
      ),
    ],
    externalRules: externalRules,
  );
  final cells = [
    for (var i = 0; i < 2; i++)
      SourceCell(
        'lib/app/main.dart',
        'dart:app:86599d4922183a854d817fda3ff6e3cc01e14b2449d41582d64018ac0f22318e',
      )..coverage = WorkCoverage.complete,
  ];
  final evidence = ProjectEvidence(
    ProjectRequest(
      const RepositorySelection('/not-read'),
      project,
      CanonicalCorpus.fromAdmitted({'lib/app/main.dart'})
          .sourceViews([project.format])[project.format]!,
      adapterLabel: dartProjectFormat.adapterLabel,
      repeatedEvidenceCode: 'DART_ANALYSIS_FAILED',
      contextDescriptorRecovery: 'Repair the context roots, options, package configuration and SDK so repeated admissions of this context agree, then rerun check.',
      contextMembershipRecovery: 'Repair analyzer inclusion, exclusion and source inventory so repeated admissions of this context agree, then rerun check.',
    ),
    [
      for (final cell in cells)
        ContextAdmission(
          'dart:app:86599d4922183a854d817fda3ff6e3cc01e14b2449d41582d64018ac0f22318e',
          _descriptor(),
          [cell],
        ),
    ],
    [],
    [],
    discoveryComplete: true,
  );
  return (plan, evidence, cells);
}

// Independent lexical and resolved inputs stay explicit at this prepared-evidence fixture boundary.
// ignore: number-of-parameters
DirectDependencyFact _fact(
  DirectTarget target, {
  DirectSpan span = (startLine: 1, startColumn: 1, endLine: 1, endColumn: 18),
  String specifier = 'shared',
  DependencyRelation? kind,
  int branch = 0,
  bool typeOnly = false,
}) => DirectDependencyFact(
  contextId: 'dart:app:86599d4922183a854d817fda3ff6e3cc01e14b2449d41582d64018ac0f22318e',
  source: 'lib/app/main.dart',
  span: span,
  kind: kind ?? _importRelation,
  branch: branch,
  specifier: specifier,
  typeOnly: typeOnly,
  target: target,
);

DirectDependencyFact _siblingFact() => _fact(
  _localTarget(),
  span: (startLine: 3, startColumn: 1, endLine: 3, endColumn: 31),
  specifier: '../core/private.dart',
);

Map<String, Object?> _literalEdge(
  Map<String, Object?> target, {
  int line = 1,
  String specifier = 'shared',
  int end = 18,
}) => {
  'project_id': 'app',
  'context_id': 'dart:app:86599d4922183a854d817fda3ff6e3cc01e14b2449d41582d64018ac0f22318e',
  'source': 'lib/app/main.dart',
  'source_range': {
    'path': 'lib/app/main.dart',
    'start': {'line': line, 'column': 1},
    'end': {'line': line, 'column': end},
  },
  'kind': 'import',
  'specifier': specifier,
  'type_only': false,
  'resolution': target,
};
void _append(
  ProjectEvidence evidence,
  SourceCell cell,
  DirectiveOperand operand,
) {
  CellRecorder(evidence, cell).record(operand.fact, operand.locus);
}

DirectLocalTarget _localTarget([String? alias]) => DirectLocalTarget(
  path: 'lib/core/private.dart',
  canonicalFileUri: 'file:///fixed/lib/core/private.dart',
  viaPath: alias,
);

Map<String, Object?> _literalLocalTarget([String? alias]) => {
  'kind': 'local',
  'path': 'lib/core/private.dart',
  'canonical_file_uri': 'file:///fixed/lib/core/private.dart',
  'via_path': alias,
};
// Independent literal fixture: "import  'shared';\n      \nimport '../core/private.dart';".
// The long directive starts at original offset 25, line 3, column 1; its
// 30 UTF-16 code units include the semicolon, so its exclusive column is 31.
Map<String, Object?> _deniedSibling() => {
  'dependency': {
    'source': 'lib/app/main.dart',
    'target': 'lib/core/private.dart',
    'source_module_id': 'app',
    'target_module_id': 'core',
    'kind': 'import',
    'branch': 0,
  },
  'code': 'DEPENDENCY_NOT_ALLOWED',
  'severity': 'error',
  'message': 'Local dependency violates the declared boundary.',
  'rule_pointer': '/nodes/0/allows',
  'project_id': 'app',
  'path': 'lib/app/main.dart',
  'source_range': {
    'path': 'lib/app/main.dart',
    'start': {'line': 3, 'column': 1},
    'end': {'line': 3, 'column': 31},
  },
  'recovery_hints': <String>[],
};
Map<String, Object?> _repeatUnknown() => {
  'code': 'DART_ANALYSIS_FAILED',
  'severity': 'error',
  'message': 'Dart context dart:app:86599d4922183a854d817fda3ff6e3cc01e14b2449d41582d64018ac0f22318e has inconsistent repeated evidence.',
  'rule_pointer': null,
  'project_id': 'app',
  'path': 'lib/app/main.dart',
  'source_range': null,
  'recovery_hints': [
    'Rerun check against stable source inputs and a consistent analysis context so repeated directive evidence agrees.',
  ],
};

// Each permutation shares a plan, both discovery states and the complete
// ordered wire expectation. Splitting the table would obscure failed precedence.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index
void _pluralAssignments() {
  final format = ProjectFormat(
    adapterId: 'fixture',
    adapterLabel: 'Fixture',
    sourceExtensions: {'.dart'},
    mainManifestBasename: 'fixture.json',
    declarationSections: {},
    nativeNames: dartProjectFormat.nativeNames,
    packageNamespace: 'unit',
    additionalUseNamespaces: {},
    specifierComparison: SpecifierComparison.literal,
    allowsMultipleContextsPerSource: true,
  );
  for (final reverse in [true, false]) {
    test('assignment preserves every opted-in context, reverse=$reverse', () {
      for (final state in ['default', 'cross', 'failed', 'opted']) {
        final selected = state == 'default' ? dartProjectFormat : format;
        final (base, original, _) = _repeatFixture(format: selected);
        const path = 'lib/app/main.dart';
        final ids = reverse ? ['z', 'a'] : ['a', 'z'];
        final projects = {
          ...base.projectsById,
          if (state == 'cross')
            'other': PlanProject('other', selected, ['./'], 1),
        };
        final plan = Plan.validated(
          PlanVocabulary(projects),
          ['lib/'],
          [],
          base.nodes,
        );
        final evidence = {
          for (final project in projects.values)
            project.id: ProjectEvidence(
              ProjectRequest(
                original.request.selection,
                project,
                CanonicalCorpus.fromAdmitted({path})
                    .sourceViews([selected])[selected]!,
                adapterLabel: 'Fixture',
                repeatedEvidenceCode: 'FAILED',
                contextDescriptorRecovery: 'Retry',
                contextMembershipRecovery: 'Retry',
              ),
              [
                for (final id in ids)
                  ContextAdmission(id, _descriptor(), [SourceCell(path, id)]),
              ],
              [],
              [],
              discoveryComplete: state != 'failed',
            ),
        };
        final row = assignEvidence(plan, [path], evidence).files.single;
        expect(row['candidates'], [
          for (final key in projects.keys)
            for (final id in ['a', 'z']) {'project_id': key, 'context_id': id},
        ]);
        expect(row['context_id'], isNull);
        expect(row['assignment'], switch (state) {
          'opted' => 'assigned',
          'failed' => 'failed',
          _ => 'ambiguous',
        }, reason: state);
        expect(row['project_id'], state == 'opted' ? 'app' : null);
      }
    });
  }
}

// Keep unsupported and supported facts beside their full publication and coverage expectations.
// ignore: source-lines-of-code, halstead-volume
void _useKindAdmission() {
  final typed = ProjectFormat(
    adapterId: 'fixture',
    adapterLabel: 'Fixture',
    sourceExtensions: {'.dart'},
    mainManifestBasename: 'fixture.json',
    declarationSections: {},
    nativeNames: dartProjectFormat.nativeNames,
    packageNamespace: 'package',
    additionalUseNamespaces: {},
    specifierComparison: SpecifierComparison.literal,
    supportsTypeOnly: true,
  );
  for (final (format, typeOnly, expected, partial) in [
    (typed, true, ['types', 'types'], true),
    (typed, false, ['runtime', 'runtime'], false),
    (dartProjectFormat, false, ['runtime', 'runtime'], false),
    (dartProjectFormat, true, <String>[], true),
  ]) {
    test(
      'v5 ${format.adapterId} qualifies type_only=$typeOnly before judgment',
      () async {
        final plan = await _kindPlan(format);
        final evidence = _kindEvidence(format, typeOnly);
        final result = assignEvidence(
          plan,
          ['lib/app/main.dart'],
          {'app': evidence},
        );
        result.projectEvidence(plan, {'app': evidence}, {});
        expect(
          [
            result.violations.map(
              (v) => (
                v['rule_pointer'],
                jsonObject(jsonObject(v['source_range'])['start'])['line'],
              ),
            ),
            result.facts.map((f) => f['type_only']),
            result.files.single['analysis'],
            result.unknowns.map((u) => u['code']).toSet(),
          ],
          [
            [
              for (final (index, rule) in expected.indexed)
                ('/forbidden_dependencies/$rule', index + 1),
            ],
            [for (final _ in expected) typeOnly],
            partial ? 'partial' : 'complete',
            <String>{
              if (partial)
                if (expected.isEmpty)
                  'DART_ANALYSIS_FAILED'
                else
                  'EXTERNAL_DEPENDENCY_ANALYSIS_FAILED',
            },
          ],
        );
      },
    );
  }
}

Future<Plan> _kindPlan(ProjectFormat format) async {
  final root = await Directory.systemTemp.createTemp('archway-kind-');
  addTearDown(() => root.delete(recursive: true));
  await File('${root.path}/architecture.yaml').writeAsString('''
version: 5
projects: [{id: app, adapter: ${format.adapterId}, package_roots: [./]}]
scope: [lib/]
exclude: []
subsystems: []
nodes: [{id: app, responsibility: App, owns: [lib/], public: [], allows: []}]
forbidden_dependencies:
  types: {from: [{module: app}], to: [{module: app}, {dependency: package:river}], type_only: true}
  runtime: {from: [{module: app}], to: [{module: app}, {dependency: package:river}], type_only: false}
  pending: {from: [{module: app}], to: [{dependency: package:river, target_file: hidden}], type_only: true}
''');
  return (await loadPlan(
        RepositorySelection(root.path),
        formats: ProjectFormats([format]),
        allowV5: true,
      )).plan ??
      fail('Expected a valid v5 policy.');
}

ProjectEvidence _kindEvidence(ProjectFormat format, bool typeOnly) {
  final (_, evidence, cells) = _repeatFixture(format: format);
  for (final cell in cells) {
    _append(evidence, cell, (
      fact: _fact(_localTarget(), typeOnly: typeOnly),
      locus: 0,
    ));
    _append(evidence, cell, (
      fact: _fact(
        const DirectNamedTarget(
          DirectNamedTargetKind.external,
          'river',
          'package:river',
        ),
        typeOnly: typeOnly,
        span: (startLine: 2, startColumn: 1, endLine: 2, endColumn: 10),
      ),
      locus: 20,
    ));
  }
  return evidence;
}
