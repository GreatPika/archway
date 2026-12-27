// Real Dart and TypeScript suppliers share the same Assessment/report boundary.
// ignore_for_file: number-of-imports

import 'dart:io';

import 'package:archway/src/adapters/typescript/compiler_build.dart';
import 'package:archway/src/adapters/typescript/typescript_adapter.dart';
import 'package:archway/src/runtime/runtime_process.dart';

import '../support/typescript/manifest_fixture.dart';

import 'package:archway/src/adapters/dart/project_format.dart';
import 'package:archway/src/core/assessment/assessment.dart';
import 'package:archway/src/core/assessment/project_evidence.dart';
import 'package:archway/src/core/plan/plan.dart';
import 'package:archway/src/core/plan/policy_definition.dart';
import 'package:test/test.dart';

// Keep the supplier-role matrix together so the eligible and raw-conflicted
// manifest cases share the same policy and expected coverage.
// ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code, maintainability-index
void main() {
  _typescriptDeclarations();
  test('manifest role refusals distinguish physical facets and preserve positive evidence', () {
    final project = PlanProject('a', dartProjectFormat, ['./'], 0);
    for (final (root, physical, reason) in <(String, String?, String?)>[
      ('logical/', null, 'portable physical manifest path is unavailable'),
      (
        'logical/',
        'unowned/pubspec.yaml',
        'physical manifest is outside inspection scope',
      ),
      (
        'logical/',
        'core/pubspec.yaml',
        'physical owner core disagrees with lexical owner app',
      ),
      (
        'alias/',
        'core/pubspec.yaml',
        'physical owner core disagrees with binding role app',
      ),
      ('logical/', 'logical/pubspec.yaml', null),
    ]) {
      final plan = Plan.validated(
        PlanVocabulary({project.id: project}),
        ['logical/', 'core/'],
        [],
        [
          PlanNode('app', 'App', ['logical/'], [], [], [], 0),
          PlanNode('core', 'Core', ['core/'], [], [], [], 1),
        ],
        packageBindings: {
          'a': {
            root: PackageDependencyBinding(
              root,
              '/binding/a',
              {
                'dependencies': DependencyDeclarationRules(
                  pointer: '/binding/a/dependencies',
                  deny: ['forbidden'],
                  required: ['present'],
                ),
              },
              owner: 'app',
              requiresRole: true,
            ),
          },
        },
      );
      final rows = {
        'a': ProjectEvidence(
          ProjectRequest(
            const RepositorySelection('/admitted'),
            project,
            CanonicalCorpus.fromAdmitted({})
                .sourceViews([project.format])[project.format]!,
            adapterLabel: dartProjectFormat.adapterLabel,
            repeatedEvidenceCode: 'DART_ANALYSIS_FAILED',
            contextDescriptorRecovery: 'Repair the context roots, options, package configuration and SDK so repeated admissions of this context agree, then rerun check.',
            contextMembershipRecovery: 'Repair analyzer inclusion, exclusion and source inventory so repeated admissions of this context agree, then rerun check.',
          ),
          [],
          [],
          [],
          discoveryComplete: true,
          declarations: {
            root: PackageDeclarationRoot(
              {
                'dependencies': PackageDeclarationCollection({
                  'present': [
                    PackageDependencyOccurrence('${root}pubspec.yaml'),
                  ],
                  'forbidden': [
                    PackageDependencyOccurrence('${root}pubspec.yaml'),
                  ],
                }, mainNamesComplete: true),
              },
              mainManifest: (
                canonical: '/admitted/${physical ?? 'native/pubspec.yaml'}',
                path: physical,
              ),
            ),
          },
        ),
      };
      final assessment = assignEvidence(plan, [], rows);
      assessment.projectEvidence(plan, rows, {});
      expect(
        assessment.unknowns,
        hasLength(reason == null ? 0 : 1),
        reason: '$root $physical',
      );
      if (reason != null) {
        final issue = assessment.unknowns.single;
        expect(issue['message'], contains(reason));
        expect(issue['path'], '${root}pubspec.yaml');
        expect(issue['project_id'], 'a');
        expect(issue['rule_pointer'], '/binding/a');
        expect(issue['source_range'], isNull);
        expect(issue['recovery_hints'], isNotEmpty);
        if (physical == null) {
          expect(
            issue['message'],
            contains('file:///admitted/native/pubspec.yaml'),
          );
        }
      }
      expect(assessment.violations.map((row) => row['code']), [
        'PACKAGE_DEPENDENCY_NOT_ALLOWED',
      ]);
      expect(
        assessment.projects.single['status'],
        reason == null ? 'complete' : 'partial',
      );
    }
  });

  test('raw-conflicted manifest suppliers cannot poison eligible roles before coverage', () {
    final projects = [
      PlanProject('a', dartProjectFormat, ['./'], 0),
      PlanProject('b', dartProjectFormat, ['./'], 1),
    ];
    final plan = Plan.validated(
      PlanVocabulary({for (final project in projects) project.id: project}),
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
            CanonicalCorpus.fromAdmitted({})
                .sourceViews([project.format])[project.format]!,
            adapterLabel: dartProjectFormat.adapterLabel,
            repeatedEvidenceCode: 'DART_ANALYSIS_FAILED',
            contextDescriptorRecovery: 'Repair the context roots, options, package configuration and SDK so repeated admissions of this context agree, then rerun check.',
            contextMembershipRecovery: 'Repair analyzer inclusion, exclusion and source inventory so repeated admissions of this context agree, then rerun check.',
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
      if (!conflict) {
        final issue = assessment.unknowns.single;
        expect(issue['project_id'], 'a');
        expect(issue['path'], 'logical/pubspec.yaml');
        expect(issue['rule_pointer'], '/binding/a');
        expect(issue['source_range'], isNull);
        expect(
          issue['message'],
          allOf(
            contains('shared/pubspec.yaml'),
            contains('competing roles'),
            contains('app'),
            contains('core'),
          ),
        );
        expect(issue['recovery_hints'], [
          'Align the registered roles for the same physical manifest shared/pubspec.yaml and rerun check.',
        ]);
      }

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
      PlanVocabulary({for (final project in projects) project.id: project}),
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
            CanonicalCorpus.fromAdmitted({})
                .sourceViews([projects[0].format])[projects[0].format]!,
            adapterLabel: dartProjectFormat.adapterLabel,
            repeatedEvidenceCode: 'DART_ANALYSIS_FAILED',
            contextDescriptorRecovery: 'Repair the context roots, options, package configuration and SDK so repeated admissions of this context agree, then rerun check.',
            contextMembershipRecovery: 'Repair analyzer inclusion, exclusion and source inventory so repeated admissions of this context agree, then rerun check.',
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
              CanonicalCorpus.fromAdmitted({})
                  .sourceViews([projects[1].format])[projects[1].format]!,
              adapterLabel: dartProjectFormat.adapterLabel,
              repeatedEvidenceCode: 'DART_ANALYSIS_FAILED',
              contextDescriptorRecovery: 'Repair the context roots, options, package configuration and SDK so repeated admissions of this context agree, then rerun check.',
              contextMembershipRecovery: 'Repair analyzer inclusion, exclusion and source inventory so repeated admissions of this context agree, then rerun check.',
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
      final dependent = assessment.unknowns.singleWhere(
        (row) => row['project_id'] == 'a',
      );
      expect(
        dependent['message'],
        allOf(
          contains('lib/app/pubspec.yaml'),
          contains('physical owner app disagrees with binding role core'),
        ),
      );
      expect(
        dependent['rule_pointer'],
        '/binding/a/dependencies/constraints/core/entrypoint',
      );
      expect(dependent['path'], 'logical/pubspec.yaml');
      expect(dependent['source_range'], isNull);
      expect(dependent['recovery_hints'], isNotEmpty);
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
        PlanVocabulary({for (final project in projects) project.id: project}),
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
            CanonicalCorpus.fromAdmitted({})
                .sourceViews([projects[0].format])[projects[0].format]!,
            adapterLabel: dartProjectFormat.adapterLabel,
            repeatedEvidenceCode: 'DART_ANALYSIS_FAILED',
            contextDescriptorRecovery: 'Repair the context roots, options, package configuration and SDK so repeated admissions of this context agree, then rerun check.',
            contextMembershipRecovery: 'Repair analyzer inclusion, exclusion and source inventory so repeated admissions of this context agree, then rerun check.',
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

// The two prepared manager cases keep all four independent section oracles
// beside their input mutation and the actual supplier-to-Assessment handoff.
// ignore: source-lines-of-code, halstead-volume, maintainability-index
void _typescriptDeclarations() {
  for (final manager in ['npm', 'pnpm']) {
    test(
      '$manager declaration-only assessment judges each section despite irrelevant lock failure',
      () async {
        final temporary = await Directory.systemTemp.createTemp(
          'archway-ts-role-',
        );
        final root = Directory(await temporary.resolveSymbolicLinks());
        addTearDown(() => temporary.delete(recursive: true));
        final fixture = TypeScriptManifestFixture(root);
        await fixture.workspace(
          manager,
          manifest: {
            if (manager == 'npm') 'overrides': {'required': '^1'},
            if (manager == 'pnpm')
              'pnpm': {
                'overrides': {'required': '^1'},
              },
          },
        );
        await fixture.write('packages/app/package.json', {
          'name': 'app',
          for (final section in [
            'dependencies',
            'devDependencies',
            'peerDependencies',
            'optionalDependencies',
          ])
            section: {'forbidden': '^1', 'unused': '^1', 'present': '^1'},
        });
        final request = fixture.request();
        final sections = [
          'dependencies',
          'dev_dependencies',
          'peer_dependencies',
          'optional_dependencies',
        ];
        final plan = Plan.validated(
          PlanVocabulary({'app': request.project}),
          ['packages/app/'],
          [],
          [
            PlanNode('app', 'App', ['packages/app/'], [], [], [], 0),
          ],
          packageBindings: {
            'app': {
              'packages/app/': PackageDependencyBinding(
                'packages/app/',
                '/binding',
                {
                  for (final section in sections)
                    section: DependencyDeclarationRules(
                      pointer: '/binding/$section',
                      allow: ['present', 'required'],
                      deny: ['forbidden'],
                      required: ['required'],
                    ),
                },
                owner: 'app',
                requiresRole: true,
              ),
            },
          },
        );
        Future<List<Map<String, Object?>>> assess() async {
          final adapter = typescriptAdapterBinding(
            const CompilerBuild.development(
              '/missing/archway-ts-helper',
              'missing',
              'darwin-arm64',
            ),
          ).open(RuntimeProcesses(null, null), root.path);
          final session = await adapter.admit(request);
          await session.retire();
          final evidence = {'app': session.evidence};
          final assessment = assignEvidence(plan, [], evidence);
          assessment.projectEvidence(plan, evidence, {});
          return assessment.violations;
        }

        final expected = {
          for (final section in sections) ...{
            'PACKAGE_DEPENDENCY_NOT_ALLOWED:/binding/$section/deny/0',
            'PACKAGE_DEPENDENCY_NOT_ALLOWED:/binding/$section/allow',
            'PACKAGE_DEPENDENCY_REQUIRED_MISSING:/binding/$section/required/0',
          },
        };
        final before = await assess();
        expect(
          before.map((v) => '${v['code']}:${v['rule_pointer']}').toSet(),
          expected,
        );
        expect(
          before.every((v) => v['path'] == 'packages/app/package.json'),
          true,
        );
        await File(
          '${root.path}/${manager == 'npm' ? 'package-lock.json' : 'pnpm-lock.yaml'}',
        ).delete();
        final after = await assess();
        expect(after, before);
      },
    );
  }
}
