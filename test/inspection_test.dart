// Exercise Plan, frozen compiler-neutral evidence, assignment, and real
// CLI/Inspection reports directly while reusing prepared Dart fixtures.
// ignore_for_file: number-of-imports
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:archway/src/cli/cli.dart';
import 'package:archway/src/inspection/inspection.dart';
import 'package:archway/src/inspection/project_evidence.dart';
import 'package:archway/src/inspection/assessment.dart';
import 'package:archway/src/inspection/report.dart';
import 'package:archway/src/plan/plan.dart';
import 'package:archway/src/plan/policy_definition.dart';
import 'package:archway/src/plan/policy_loader.dart';
import 'package:test/test.dart';

import 'dart_inspection_test.dart' show dartFixture, dartPolicy, layeredPolicy;
import 'support/json_values.dart';

// Compiler-neutral repeated-evidence controls and real Inspection/CLI acquisition
// jointly protect public report projection. Literal frozen evidence catches
// assignment conflicts while physical cases retain policy, corpus and transport
// expectations at that same report boundary.
// Keep the actual operand/role cross-product in its one compiler-neutral owner.
// ignore: source-lines-of-code, halstead-volume, maintainability-index, cyclomatic-complexity, maximum-nesting-level
void main() {
  test('raw-conflicted manifest suppliers cannot poison eligible roles before coverage', () {
    final projects = [
      PlanProject('a', 'dart', ['./'], 0),
      PlanProject('b', 'dart', ['./'], 1),
    ];
    final plan = Plan.validated(
      projects,
      [],
      [],
      [
        PlanNode('app', 'App', [], [], [], [], 0),
        PlanNode('core', 'Core', [], [], [], [], 1),
      ],
      packageBindings: {
        'a': {
          'logical/': PackageDependencyBinding(
            'logical/',
            '/binding/a',
            {},
            owner: 'app',
            requiresRole: true,
          ),
        },
        'b': {
          'alias/': PackageDependencyBinding(
            'alias/',
            '/binding/b',
            {},
            owner: 'core',
          ),
        },
      },
    );
    final evidence = <String, ProjectEvidence>{
      for (final project in projects)
        project.id: ProjectEvidence(
          ProjectRequest(
            const RepositorySelection('/admitted'),
            project,
            CanonicalCorpus.fromAdmitted({}),
          ),
          [],
          [],
          [],
          discoveryComplete: true,
          declarations: {
            project.id == 'a' ? 'logical/' : 'alias/': PackageDeclarationRoot(
              {},
              mainManifest: (
                canonical: '/admitted/shared/pubspec.yaml',
                path: 'shared/pubspec.yaml',
              ),
            ),
          },
        ),
    };
    for (final conflict in [false, true]) {
      final assessment = assignEvidence(plan, [], evidence);
      assessment.projectEvidence(plan, evidence, {if (conflict) 'b'});
      expect(assessment.unknowns, hasLength(conflict ? 0 : 1));
      expect(
        assessment.projects.singleWhere(
          (row) => row['project_id'] == 'a',
        )['status'],
        conflict ? 'complete' : 'partial',
      );
      expect(
        assessment.projects.singleWhere(
          (row) => row['project_id'] == 'b',
        )['status'],
        conflict ? 'partial' : 'complete',
      );
    }
    final constraint = DependencyPathConstraint(
      '/binding/a/dependencies/constraints/core',
      {('b', 'alias/'): '/binding/a/dependencies/constraints/core/roots/0'},
      'lib/core/api.dart',
    );
    final pathPlan = Plan.validated(
      projects,
      ['lib/'],
      [],
      [
        PlanNode('app', 'App', ['lib/app/'], [], ['core'], [], 0),
        PlanNode(
          'core',
          'Core',
          ['lib/core/'],
          ['lib/core/api.dart'],
          [],
          [],
          1,
        ),
      ],
      packageBindings: {
        'a': {
          'logical/': PackageDependencyBinding('logical/', '/binding/a', {
            'dependencies': DependencyDeclarationRules(
              pointer: '/binding/a/dependencies',
              constraints: {'core': constraint},
            ),
          }, owner: 'app'),
        },
        'b': {
          'alias/': PackageDependencyBinding(
            'alias/',
            '/binding/b',
            {
              'dependencies': DependencyDeclarationRules(
                pointer: '/binding/b/dependencies',
                required: ['needed'],
              ),
            },
            owner: 'core',
            requiresRole: true,
          ),
        },
      },
    );
    for (final state in ['absent', 'failed', 'conflicted', 'eligible']) {
      final rows = <String, ProjectEvidence>{
        'a': ProjectEvidence(
          ProjectRequest(
            const RepositorySelection('/admitted'),
            projects[0],
            CanonicalCorpus.fromAdmitted({}),
          ),
          [],
          [],
          [],
          discoveryComplete: true,
          declarations: {
            'logical/': PackageDeclarationRoot(
              {
                'dependencies': PackageDeclarationCollection({
                  'core': [
                    PackageDependencyOccurrence(
                      'logical/pubspec.yaml',
                      detail: DeclarationPathDetail(
                        'entrypoint',
                        'valid',
                        targets: [('b', 'alias/')],
                        manifest: (
                          canonical: '/admitted/lib/app/pubspec.yaml',
                          path: 'lib/app/pubspec.yaml',
                        ),
                        entry: 'lib/core/api.dart',
                      ),
                    ),
                  ],
                }, mainNamesComplete: true),
              },
              mainManifest: (
                canonical: '/admitted/logical/pubspec.yaml',
                path: 'logical/pubspec.yaml',
              ),
            ),
          },
        ),
        if (state != 'absent')
          'b': ProjectEvidence(
            ProjectRequest(
              const RepositorySelection('/admitted'),
              projects[1],
              CanonicalCorpus.fromAdmitted({}),
            ),
            [],
            [],
            [],
            discoveryComplete: state != 'failed',
            declarations: {
              if (state != 'failed')
                'alias/': PackageDeclarationRoot(
                  {
                    'dependencies': PackageDeclarationCollection({
                      'needed': [
                        const PackageDependencyOccurrence('alias/pubspec.yaml'),
                      ],
                    }, mainNamesComplete: true),
                  },
                  mainManifest: (
                    canonical: '/admitted/lib/app/pubspec.yaml',
                    path: 'lib/app/pubspec.yaml',
                  ),
                ),
            },
          ),
      };
      final assessment = assignEvidence(pathPlan, [], rows);
      assessment.projectEvidence(pathPlan, rows, {
        if (state == 'conflicted') 'b',
      });
      expect(
        assessment.unknowns.map((row) => row['project_id']),
        unorderedEquals(['a', if (state == 'eligible') 'b']),
        reason: state,
      );
      expect(assessment.violations, isEmpty);
      expect(
        assessment.projects.singleWhere(
          (row) => row['project_id'] == 'a',
        )['status'],
        'partial',
      );
      expect(
        assessment.projects.singleWhere(
          (row) => row['project_id'] == 'b',
        )['status'],
        state == 'absent' || state == 'failed' ? 'failed' : 'partial',
        reason: state,
      );
    }
    for (final (entry, requiredSource, targetAdmitted, mismatch) in [
      ('lib/app/api.dart', false, true, true),
      ('lib/core/api.dart', false, true, false),
      ('lib/app/api.dart', true, true, true),
      ('lib/app/api.dart', false, false, false),
    ]) {
      final targetManifest = targetAdmitted
          ? 'pubspec.yaml'
          : 'lib/app/pubspec.yaml';
      final orderedPlan = Plan.validated(
        projects,
        ['lib/'],
        [],
        pathPlan.nodes,
        packageBindings: {
          'a': {
            'logical/': PackageDependencyBinding(
              'logical/',
              '/binding/a',
              {
                'dependencies': DependencyDeclarationRules(
                  pointer: '/binding/a/dependencies',
                  constraints: {'core': constraint},
                  required: requiredSource ? ['core'] : [],
                ),
              },
              owner: 'app',
              requiresRole: requiredSource,
            ),
          },
          'b': {
            'alias/': PackageDependencyBinding(
              'alias/',
              '/binding/b',
              {},
              owner: 'core',
            ),
          },
        },
      );
      final rows = {
        'a': ProjectEvidence(
          ProjectRequest(
            const RepositorySelection('/admitted'),
            projects[0],
            CanonicalCorpus.fromAdmitted({}),
          ),
          [],
          [],
          [],
          discoveryComplete: true,
          declarations: {
            'logical/': PackageDeclarationRoot(
              {
                'dependencies': PackageDeclarationCollection({
                  'core': [
                    PackageDependencyOccurrence(
                      'logical/pubspec.yaml',
                      detail: DeclarationPathDetail(
                        'entrypoint',
                        'valid',
                        targets: [('b', 'alias/')],
                        manifest: (
                          canonical: '/admitted/$targetManifest',
                          path: targetManifest,
                        ),
                        entry: entry,
                      ),
                    ),
                  ],
                }, mainNamesComplete: true),
              },
              mainManifest: (
                canonical: '/admitted/lib/core/source.yaml',
                path: 'lib/core/source.yaml',
              ),
            ),
          },
        ),
      };
      final assessment = assignEvidence(orderedPlan, [], rows);
      assessment.projectEvidence(orderedPlan, rows, {});
      expect(
        assessment.violations,
        hasLength(mismatch ? 1 : 0),
        reason: '$entry $requiredSource $targetAdmitted',
      );
      if (mismatch) {
        expect(
          assessment.violations.single['code'],
          'PACKAGE_DEPENDENCY_CONSTRAINT_VIOLATION',
        );
        expect(
          assessment.violations.single['rule_pointer'],
          '/binding/a/dependencies/constraints/core/entrypoint',
        );
      }
      expect(
        assessment.unknowns,
        hasLength(requiredSource || !mismatch ? 1 : 0),
      );
      if (assessment.unknowns.isNotEmpty) {
        expect(
          assessment.unknowns.single['rule_pointer'],
          requiredSource
              ? '/binding/a'
              : '/binding/a/dependencies/constraints/core/entrypoint',
        );
      }
      expect(
        assessment.projects.singleWhere(
          (row) => row['project_id'] == 'a',
        )['status'],
        mismatch && !requiredSource ? 'complete' : 'partial',
      );
    }
  });
  test(
    'equal logical descriptors keep sticky membership gaps and union positives',
    () {
      final project = PlanProject('app', 'dart', ['./'], 0);
      final plan = Plan.validated([project], ['lib/'], [], [
        PlanNode('app', 'test', ['lib/'], [], [], [], 0),
      ]);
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
            ['lib/b.dart'],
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
            ['lib/a.dart'],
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
            ['lib/b.dart'],
          ),
        ];
        final evidence = ProjectEvidence(
          ProjectRequest(
            const RepositorySelection('/not-read'),
            project,
            corpus,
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
    final project = PlanProject('app', 'dart', ['./'], 0);
    final plan = Plan.validated([project], ['lib/'], [], [
      PlanNode('app', 'test', ['lib/'], [], [], [], 0),
    ]);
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
        final evidence = ProjectEvidence(
          ProjectRequest(
            const RepositorySelection('/not-read'),
            project,
            corpus,
          ),
          [
            ContextAdmission(
              'dart:app:86599d4922183a854d817fda3ff6e3cc01e14b2449d41582d64018ac0f22318e',
              _descriptor(),
              positives,
              [if (known.isNotEmpty) 'lib/b.dart'],
            ),
            ContextAdmission(
              'dart:app:86599d4922183a854d817fda3ff6e3cc01e14b2449d41582d64018ac0f22318e',
              _descriptor(),
              [
                if (known.isNotEmpty)
                  SourceCell(
                    'lib/b.dart',
                    'dart:app:86599d4922183a854d817fda3ff6e3cc01e14b2449d41582d64018ac0f22318e',
                  ),
              ],
              [if (known.isNotEmpty) 'lib/a.dart'],
            ),
            ContextAdmission(
              'dart:app:86599d4922183a854d817fda3ff6e3cc01e14b2449d41582d64018ac0f22318e',
              {..._descriptor(), ...change},
              positives,
              [if (known.isNotEmpty) 'lib/b.dart'],
            ),
            ContextAdmission(
              'dart:app:86599d4922183a854d817fda3ff6e3cc01e14b2449d41582d64018ac0f22318e',
              _descriptor(),
              positives,
              [if (known.isNotEmpty) 'lib/b.dart'],
            ),
          ],
          [],
          [],
          discoveryComplete: true,
        );
        expect(evidence.discoveryComplete, false);
        expect(evidence.contexts, isEmpty);
        expect(evidence.cells, isEmpty);
        expect(evidence.unknowns, [
          {
            'code': 'ANALYSIS_CONTEXT_DISCOVERY_FAILED',
            'message': 'Dart context dart:app:86599d4922183a854d817fda3ff6e3cc01e14b2449d41582d64018ac0f22318e has conflicting admitted descriptors.',
          },
        ]);
        expect(evidence.admission, hasLength(4));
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
      ProjectRequest(const RepositorySelection('/not-read'), project, empty),
      [
        for (var i = 0; i < 3; i++)
          ContextAdmission(
            'dart:app:86599d4922183a854d817fda3ff6e3cc01e14b2449d41582d64018ac0f22318e',
            _descriptor(),
            [],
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
          );
          for (final (i, peer) in peers.indexed) {
            if (peer != null) {
              _append(evidence, cells[i], (
                fact: _fact(peer),
                locus: 0,
                ordinal: 0,
              ));
            }
            if (compilerPartial && i == 1) {
              cells[i].coverage = WorkCoverage.partial;
            }
            _append(evidence, cells[i], (
              fact: _siblingFact(),
              locus: 25,
              ordinal: 0,
            ));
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
          expect(count, 1);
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
        final (plan, evidence, cells) = _repeatFixture();
        final first = _fact(left);
        final second = _fact(right);
        final sibling = _siblingFact();
        _append(evidence, cells[0], (
          fact: reverse ? second : first,
          locus: 0,
          ordinal: 0,
        ));
        _append(evidence, cells[1], (
          fact: reverse ? first : second,
          locus: 0,
          ordinal: 0,
        ));
        _append(evidence, cells[0], (fact: sibling, locus: 25, ordinal: 0));
        _append(evidence, cells[1], (
          fact: _siblingFact(),
          locus: 25,
          ordinal: 0,
        ));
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
        _fact(_localTarget(), kind: DirectDirectiveKind.exportDirective),
        _fact(_localTarget(), specifier: 'other'),
        _fact(
          _localTarget(),
          span: (startLine: 1, startColumn: 1, endLine: 1, endColumn: 19),
        ),
        _fact(const DirectUnresolvedTarget(), specifier: 'other'),
      ]) {
        final (plan, evidence, cells) = _repeatFixture();
        final original = _fact(_localTarget());
        final sibling = _siblingFact();
        _append(evidence, cells[0], (fact: original, locus: 0, ordinal: 0));
        _append(evidence, cells[1], (fact: differing, locus: 0, ordinal: 0));
        _append(evidence, cells[0], (fact: sibling, locus: 25, ordinal: 0));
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
      final (plan, evidence, cells) = _repeatFixture();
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
        ordinal: 0,
      ));
      _append(evidence, cells[1], (
        fact: reverse ? unresolved : proof,
        locus: 0,
        ordinal: 0,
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
    final (plan, evidence, cells) = _repeatFixture();
    for (final cell in cells) {
      cell.coverage = WorkCoverage.partial;
      _append(evidence, cell, (
        fact: _fact(const DirectUnresolvedTarget()),
        locus: 0,
        ordinal: 0,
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
      final (plan, evidence, cells) = _repeatFixture();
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
          : _fact(builtin);
      if (variant != 'left-empty' && variant != 'empty') {
        _append(evidence, cells[0], (fact: left, locus: 0, ordinal: 0));
      }
      if (variant != 'right-empty' && variant != 'empty') {
        _append(evidence, cells[1], (
          fact: right,
          locus: variant == 'locus' ? 19 : 0,
          ordinal: variant == 'ordinal' ? 1 : 0,
        ));
      }
      if (variant == 'identical-repeat') {
        _append(evidence, cells[0], (
          fact: _fact(builtin),
          locus: 0,
          ordinal: 0,
        ));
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
      finalizeInspectionValues(result.facts, compareInspectionFacts);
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

  test('selected node occupancy distinguishes complete empty data and other owners', () async {
    final root = await Directory.systemTemp.createTemp('archway-occupancy-');
    addTearDown(() => root.delete(recursive: true));
    await Directory('${root.path}/lib/a').create(recursive: true);
    await File('${root.path}/lib/a/data.txt').writeAsString('data');
    await File('${root.path}/lib/b.dart').writeAsString('void main() {}');
    await File('${root.path}/architecture.yaml').writeAsString(
      jsonEncode({
        'version': 1,
        'projects': <Object?>[],
        'scope': ['lib/'],
        'exclude': <Object?>[],
        'nodes': [
          {
            'id': 'a',
            'responsibility': 'A',
            'owns': ['lib/a/'],
            'allows': <Object?>[],
            'public': <Object?>[],
          },
          {
            'id': 'b',
            'responsibility': 'B',
            'owns': ['lib/b.dart'],
            'allows': <Object?>[],
            'public': <Object?>[],
          },
          {
            'id': 'empty',
            'responsibility': 'Empty',
            'owns': ['lib/empty/'],
            'allows': <Object?>[],
            'public': <Object?>[],
          },
        ],
        'structure': {
          'occupancy': {
            'nodes': ['a', 'b', 'empty'],
          },
        },
      }),
    );
    final report = await Inspection().check(RepositorySelection(root.path));
    final structural = jsonObjects(report.payload['violations'])
        .where((d) => d['code'] == 'STRUCTURE_NODE_EMPTY')
        .toList();
    expect(structural.map((d) => d['rule_pointer']), [
      '/structure/occupancy/nodes/0',
      '/structure/occupancy/nodes/2',
    ]);
    for (final diagnostic in structural) {
      expect(diagnostic['path'], null);
      expect(diagnostic['project_id'], null);
      expect(diagnostic['source_range'], null);
    }
    expect(jsonObjects(report.payload['unknowns']).map((d) => d['code']), [
      'ANALYSIS_CONTEXT_MISSING',
    ]);
    expect(report.payload['observed'], {
      'files': 1,
      'analyzed_files': 0,
      'edges': 0,
    });
  });

  test('node occupancy retains completed negatives before a cancelled sibling domain', () async {
    final root = await Directory.systemTemp.createTemp(
      'archway-occupancy-cancel-',
    );
    addTearDown(() => root.delete(recursive: true));
    await Directory('${root.path}/lib/a').create(recursive: true);
    await Directory('${root.path}/lib/b').create();
    await File('${root.path}/architecture.yaml').writeAsString(
      jsonEncode({
        'version': 1,
        'projects': <Object?>[],
        'scope': ['lib/'],
        'exclude': <Object?>[],
        'nodes': [
          {
            'id': 'a',
            'responsibility': 'A',
            'owns': ['lib/a/'],
            'allows': <Object?>[],
            'public': <Object?>[],
          },
          {
            'id': 'b',
            'responsibility': 'B',
            'owns': ['lib/b/'],
            'allows': <Object?>[],
            'public': <Object?>[],
          },
        ],
        'structure': {
          'occupancy': {
            'nodes': ['a', 'b'],
          },
        },
      }),
    );
    final cancellation = Completer<void>();
    var delivered = false;
    final report = await runZoned(
      () =>
          Inspection(cancelled: cancellation.future)
              .check(RepositorySelection(root.path)),
      zoneValues: {
        #archwayBeforeObservationCanonical: (String path) {
          if (path == '${root.path}/lib/b' && !delivered) {
            delivered = true;
            cancellation.complete();
          }
        },
      },
    );
    expect(delivered, true);
    expect(report.status, 'incomplete');
    expect(
      jsonObjects(report.payload['violations'])
          .map((d) => (d['code'], d['rule_pointer'])),
      [('STRUCTURE_NODE_EMPTY', '/structure/occupancy/nodes/0')],
    );
    expect(
      jsonObjects(report.payload['unknowns'])
          .map((d) => (d['code'], d['rule_pointer'])),
      [('STRUCTURE_UNAVAILABLE', '/structure/occupancy/nodes/1')],
    );
    expect(jsonObjects(report.payload['tool_errors']).map((d) => d['code']), [
      'INSPECTION_CANCELLED',
    ]);
    expect(jsonObject(report.payload['input_identity'])['rechecked'], true);
  });

  test('invalid policy stops inspection before compiler discovery', () async {
    final root = await Directory.systemTemp.createTemp('archway-inspection-');
    addTearDown(() => root.delete(recursive: true));
    await File('${root.path}/architecture.yaml').writeAsString(
      'version: 2\nprojects: []\nscope: []\nexclude: []\nnodes: []\nsubsystems: [{id: loop, responsibility: Loop, parent: loop}]\n',
    );
    final report = await Inspection().check(RepositorySelection(root.path));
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
    expect(report.toolVersions, {'dart_adapter': null, 'dart_sdk': null});
  });
  test(
    'CLI check emits its complete report and status on stdout only',
    () async {
      final root = await Directory.systemTemp.createTemp('archway-check-cli-');
      addTearDown(() => root.delete(recursive: true));
      await File('${root.path}/architecture.yaml').writeAsString(
        'version: 1\nprojects: []\nscope: []\nexclude: []\nnodes: []\n',
      );
      final stdout = StringBuffer(), stderr = StringBuffer();
      final exit = await CLI().run([
        '--root',
        root.path,
        'check',
      ], CliStreams(stdout, stderr));
      expect(exit, 0);
      expect(stderr.toString(), '');
      expect(stdout.toString().split('\n'), hasLength(2));
      final output = jsonObject(jsonDecode(stdout.toString()));
      expect(output['command'], 'check');
      expect(output['status'], 'ok');
      expect(output['exit_code'], 0);
      expect(output['payload'], containsPair('analysis_complete', true));
      expect(
        jsonObjects(
          jsonObject(jsonObject(output['payload'])['input_identity'])['inputs'],
        ).single['kind'],
        'policy',
      );
    },
  );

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
      final report = await Inspection().check(RepositorySelection(root.path));
      expect(report.status, 'incomplete');
      expect(report.payload['observed'], {
        'files': 2,
        'analyzed_files': 2,
        'edges': 2,
      });
      expect(
        jsonObjects(report.payload['violations']).single['code'],
        'LAYER_DEPENDENCY_NOT_ALLOWED',
      );
      expect(
        jsonObjects(report.payload['violations']).single['rule_pointer'],
        '/subsystems/1/layers',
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

  test(
    'policy-excluded directory aliases do not create corpus failures',
    () async {
      final root = await dartFixture(
        policy: dartPolicy.replaceFirst(
          'exclude: []',
          'exclude: [lib/ignored/]',
        ),
      );
      await Link('${root.path}/lib/ignored').create('${root.path}/lib/core');
      final report = await Inspection().check(RepositorySelection(root.path));
      expect(report.status, 'negative');
      expect(report.payload['unknowns'], isEmpty);
      expect(report.payload['observed'], {
        'files': 2,
        'analyzed_files': 2,
        'edges': 1,
      });
    },
  );

  for (final (scope, exclude, ownership, selected) in [
    ('lib/', 'lib', 'unowned', true),
    ('lib/', 'lib/main.dart/', 'unowned', true),
    ('lib/main.dart/', '', 'outside_scope', false),
  ]) {
    test('corpus agrees with lexical selection for scope $scope exclude $exclude', () async {
      final root = await dartFixture(
        policy:
            'version: 1\nprojects: []\nscope: [$scope]\nexclude: [$exclude]\nnodes: []\n',
      );
      await Directory('${root.path}/lib').delete(recursive: true);
      await Directory('${root.path}/lib').create();
      await File('${root.path}/lib/main.dart').writeAsString('class Main {}');
      final selection = RepositorySelection(root.path);
      final loaded = await loadPlan(selection);
      final plan = loaded.plan ?? fail('Expected a loaded Plan.');
      expect(plan.owner('lib/main.dart').ownership, ownership);
      expect(
        plan.allowsPaths('lib/main.dart', 'lib/main.dart').decision,
        'undetermined',
      );
      expect(
        plan.allowsPaths('lib/main.dart', 'lib/main.dart').reason,
        'ownership_unknown',
      );
      final report = await Inspection().check(selection);
      expect(
        jsonObjects(jsonObject(report.payload['coverage'])['files'])
            .map((f) => f['path']),
        selected ? ['lib/main.dart'] : <String>[],
      );
      expect(report.payload['observed'], {
        'files': selected ? 1 : 0,
        'analyzed_files': 0,
        'edges': 0,
      });
      expect(report.status, selected ? 'incomplete' : 'ok');
      expect(
        jsonObjects(report.payload['violations']).map((d) => d['code']),
        selected ? ['SOURCE_UNOWNED'] : <String>[],
      );
      expect(
        jsonObjects(report.payload['unknowns']).map((d) => d['code']),
        selected ? ['ANALYSIS_CONTEXT_MISSING'] : <String>[],
      );
    });
  }

  test('a declared Dart project can prove its empty policy corpus', () async {
    final root = await dartFixture(
      policy: dartPolicy
          .replaceFirst('scope: [lib/]', 'scope: []')
          .replaceFirst('owns: [lib/app/]', 'owns: []')
          .replaceFirst('owns: [lib/core/]', 'owns: []'),
    );
    final report = await Inspection().check(RepositorySelection(root.path));
    expect(report.status, 'ok');
    expect(report.payload['observed'], {
      'files': 0,
      'analyzed_files': 0,
      'edges': 0,
    });
    final projects = jsonObjects(
      jsonObject(report.payload['coverage'])['projects'],
    );
    expect(projects, hasLength(1));
    expect(projects.single['project_id'], 'app');
    expect(projects.single['adapter'], 'dart');
    expect(projects.single['status'], 'complete');
    expect(projects.single['files'], 0);
    expect(projects.single['analyzed_files'], 0);
    expect(projects.single['contexts'], isNotEmpty);
  });

  test(
    'an exact-file scope operand does not become a directory prefix',
    () async {
      final root = await dartFixture(
        policy: 'version: 1\nprojects: [{id: app, adapter: dart, package_roots: [./]}]\nscope: [lib]\nexclude: []\nnodes: []\n',
      );
      final report = await Inspection().check(RepositorySelection(root.path));
      expect(report.payload['observed'], {
        'files': 0,
        'analyzed_files': 0,
        'edges': 0,
      });
    },
  );

  test(
    'an exact scope entry cannot hide a later directory-prefix entry',
    () async {
      final root = await dartFixture(
        policy: dartPolicy.replaceFirst('scope: [lib/]', 'scope: [lib, lib/]'),
      );
      final report = await Inspection().check(RepositorySelection(root.path));
      expect(report.payload['observed'], {
        'files': 2,
        'analyzed_files': 2,
        'edges': 1,
      });
    },
  );

  test('two compiler memberships remain ambiguous rather than choosing the first project', () async {
    final root = await dartFixture(
      policy: dartPolicy.replaceFirst(
        'scope:',
        '  - id: other\n    adapter: dart\n    package_roots: [./]\nscope:',
      ),
    );
    final report = await Inspection().check(RepositorySelection(root.path));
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

  test('empty projects and nodes cannot hide existing scoped code', () async {
    final root = await dartFixture(
      policy:
          'version: 1\nprojects: []\nscope: [lib/]\nexclude: []\nnodes: []\n',
    );
    final report = await Inspection().check(RepositorySelection(root.path));
    expect(report.status, 'incomplete');
    expect(report.payload['observed'], {
      'files': 2,
      'analyzed_files': 0,
      'edges': 0,
    });
    expect(jsonObjects(report.payload['violations']).map((d) => d['code']), [
      'SOURCE_UNOWNED',
      'SOURCE_UNOWNED',
    ]);
    expect(jsonObjects(report.payload['unknowns']).map((d) => d['code']), [
      'ANALYSIS_CONTEXT_MISSING',
      'ANALYSIS_CONTEXT_MISSING',
    ]);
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
      final report = await Inspection().check(RepositorySelection(root.path));
      expect(report.status, 'negative');
      expect(
        jsonObjects(report.payload['violations']).map((d) => d['code']).toSet(),
        {
          'SOURCE_UNOWNED',
          'LOCAL_TARGET_EXCLUDED',
          'LAYER_DEPENDENCY_NOT_ALLOWED',
        },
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
      final report = await Inspection().check(RepositorySelection(root.path));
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
      final denied = await Inspection().check(RepositorySelection(root.path));
      final violation = jsonObjects(denied.payload['violations']).single;
      expect(violation['code'], 'TARGET_NOT_PUBLIC');
      expect(violation['rule_pointer'], '/nodes/1/public');
      await File('${root.path}/architecture.yaml').writeAsString(
        privatePolicy.replaceFirst(
          'owns: [lib/core/]\n    allows: []\n    public: []',
          'owns: [lib/core/]\n    allows: []\n    public: [lib/core/private.dart]',
        ),
      );
      final allowed = await Inspection().check(RepositorySelection(root.path));
      expect(allowed.status, 'ok');
      expect(allowed.payload['violations'], isEmpty);
    },
  );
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
// ignore: halstead-volume
(Plan, ProjectEvidence, List<SourceCell>) _repeatFixture({
  Map<String, DependencyUseRules> externalRules = const {},
}) {
  final project = PlanProject('app', 'dart', ['./'], 0);
  final plan = Plan.validated([project], ['lib/'], [], [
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
  ], externalRules: externalRules);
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
      CanonicalCorpus.fromAdmitted({'lib/app/main.dart'}),
    ),
    [
      for (final cell in cells)
        ContextAdmission(
          'dart:app:86599d4922183a854d817fda3ff6e3cc01e14b2449d41582d64018ac0f22318e',
          _descriptor(),
          [cell],
          [],
        ),
    ],
    [],
    [],
    discoveryComplete: true,
  );
  return (plan, evidence, cells);
}

DirectDependencyFact _fact(
  DirectTarget target, {
  DirectSpan span = (startLine: 1, startColumn: 1, endLine: 1, endColumn: 18),
  String specifier = 'shared',
  DirectDirectiveKind kind = DirectDirectiveKind.importDirective,
}) => DirectDependencyFact(
  contextId: 'dart:app:86599d4922183a854d817fda3ff6e3cc01e14b2449d41582d64018ac0f22318e',
  source: 'lib/app/main.dart',
  span: span,
  kind: kind,
  specifier: specifier,
  typeOnly: false,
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
void _append(ProjectEvidence evidence, SourceCell cell, DartOperand operand) {
  evidence.facts.add(operand.fact);
  cell.recordOperand(operand.fact, operand.locus, operand.ordinal);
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
  'recovery_hints': <String>[],
};
