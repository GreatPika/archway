import 'package:archway/src/inspection/dart_project_format.dart';
import 'package:archway/src/inspection/assessment.dart';
import 'package:archway/src/inspection/project_evidence.dart';
import 'package:archway/src/plan/plan.dart';
import 'package:archway/src/plan/policy_definition.dart';
import 'package:test/test.dart';

// Keep the supplier-role matrix together so the eligible and raw-conflicted
// manifest cases share the same policy and expected coverage.
// ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code, maintainability-index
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
      format: dartProjectFormat,
    );
    final evidence = <String, ProjectEvidence>{
      for (final project in projects)
        project.id: ProjectEvidence(
          ProjectRequest(
            const RepositorySelection('/admitted'),
            project,
            CanonicalCorpus.fromAdmitted({}),
            adapterLabel: dartProjectFormat.adapterLabel,
            repeatedEvidenceCode: 'DART_ANALYSIS_FAILED',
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
      format: dartProjectFormat,
    );
    for (final state in ['absent', 'failed', 'conflicted', 'eligible']) {
      final rows = <String, ProjectEvidence>{
        'a': ProjectEvidence(
          ProjectRequest(
            const RepositorySelection('/admitted'),
            projects[0],
            CanonicalCorpus.fromAdmitted({}),
            adapterLabel: dartProjectFormat.adapterLabel,
            repeatedEvidenceCode: 'DART_ANALYSIS_FAILED',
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
              adapterLabel: dartProjectFormat.adapterLabel,
              repeatedEvidenceCode: 'DART_ANALYSIS_FAILED',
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
        format: dartProjectFormat,
      );
      final rows = {
        'a': ProjectEvidence(
          ProjectRequest(
            const RepositorySelection('/admitted'),
            projects[0],
            CanonicalCorpus.fromAdmitted({}),
            adapterLabel: dartProjectFormat.adapterLabel,
            repeatedEvidenceCode: 'DART_ANALYSIS_FAILED',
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
}
