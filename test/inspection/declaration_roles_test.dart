// Real Dart and TypeScript suppliers share the same Assessment/report boundary.
// ignore_for_file: number-of-imports

import 'dart:io';
import 'dart:convert';
import 'dart:async';

import 'package:archway/src/adapters/typescript/compiler_build.dart';
import 'package:archway/src/adapters/typescript/typescript_adapter.dart';
import 'package:archway/src/runtime/runtime_process.dart';
import 'package:archway/src/inspection/inspection.dart';
import 'package:archway/src/inspection/inspection_adapter_binding.dart';

import '../support/typescript/manifest_fixture.dart';
import '../support/json_values.dart';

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
  _typescriptPathConstraints();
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

// Source declarations select physical roots. Policy candidates can only judge
// that selection; these no-use controls retain a separate valid sibling.
// The same admitted declaration matrix varies one source/role/entry facet at a
// time. Its explicit fixtures keep the unaffected sibling independent.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maximum-nesting-level, maintainability-index
void _typescriptPathConstraints() {
  final buildPath = Platform.environment['ARCHWAY_TYPESCRIPT_BUILD'];
  for (final uses in [false, if (buildPath != null) true]) {
    for (final manager in ['npm', 'pnpm']) {
      for (final mutation in [
        'valid-file',
        'valid-link',
        'valid-workspace',
        if (manager == 'npm') 'foreign-workspace-link',
        if (manager == 'pnpm') 'peer-workspace',
        'file-alias',
        if (manager == 'pnpm') ...[
          'workspace-alias',
          'workspace-alias-wrong-name',
        ],
        'override-path',
        'registry',
        'git',
        'wrong-root',
        'invalid-name',
        'missing-entry',
        'entry-escape',
        'wrong-role',
        'missing-workspace-link',
        'replay-entry',
      ]) {
        test(
          '$manager declaration path constraint ${uses ? 'with actual uses' : 'without source cells'}: $mutation',
          () async {
            final temporary = await Directory.systemTemp.createTemp(
              'archway-ts-path-declaration-',
            );
            final root = Directory(await temporary.resolveSymbolicLinks());
            addTearDown(() => temporary.delete(recursive: true));
            final fixture = TypeScriptManifestFixture(root);
            final alias = mutation.contains('alias');
            final logical = alias
                ? 'local_alias'
                : (mutation == 'registry' || mutation == 'git')
                ? 'external'
                : 'core';
            final workspace = mutation.contains('workspace');
            final peer = mutation == 'peer-workspace';
            final value = mutation == 'git'
                ? 'git+https://example.invalid/core.git#${'a' * 40}'
                : mutation == 'registry'
                ? '^1'
                : workspace
                ? (manager == 'npm'
                      ? '^1'
                      : alias
                      ? 'workspace:core@*'
                      : 'workspace:*')
                : mutation == 'valid-link'
                ? 'link:../core'
                : mutation == 'wrong-root' || mutation == 'override-path'
                ? 'file:../wrong'
                : 'file:../core';
            await fixture.workspace(
              manager,
              manifest: {
                if (mutation == 'override-path' && manager == 'npm')
                  'overrides': {logical: 'file:packages/core'},
                if (mutation == 'override-path' && manager == 'pnpm')
                  'pnpm': {
                    'overrides': {logical: 'file:packages/core'},
                  },
              },
            );
            await fixture.write('packages/app/package.json', {
              'name': 'app',
              'dependencies': {
                if (!peer) logical: value,
                'kept': 'file:../kept',
              },
              if (peer) 'peerDependencies': {logical: value},
            });
            for (final member in ['core', 'kept', 'wrong']) {
              await fixture.write('packages/$member/package.json', {
                'name': member == 'core' && mutation == 'invalid-name'
                    ? '_invalid'
                    : member == 'core' &&
                          mutation == 'workspace-alias-wrong-name'
                    ? 'other'
                    : member,
                'version': '1.2.3',
                if (uses) 'types': 'index.d.ts',
              });
              if (uses) {
                await fixture.write(
                  'packages/$member/index.d.ts',
                  'export {};',
                );
              }
              await fixture.write('packages/$member/api.json', {
                'package': member,
              });
            }
            if (manager == 'npm') {
              await fixture.write('package-lock.json', {
                'lockfileVersion': 3,
                'packages': {
                  '': {'name': 'workspace'},
                  'packages/app': {
                    'name': 'app',
                    'dependencies': {logical: value, 'kept': 'file:../kept'},
                  },
                  for (final member in ['core', 'kept', 'wrong'])
                    'packages/$member': {'name': member, 'version': '1.2.3'},
                  if (mutation != 'missing-workspace-link' &&
                      mutation != 'registry' &&
                      mutation != 'git')
                    (mutation == 'foreign-workspace-link'
                        ? 'packages/other/node_modules/$logical'
                        : 'node_modules/$logical'): {
                      'resolved': 'packages/core',
                      'link': true,
                    },
                  'node_modules/kept': {
                    'resolved': 'packages/kept',
                    'link': true,
                  },
                },
              });
            } else {
              await fixture.write('pnpm-lock.yaml', {
                'lockfileVersion': '9.0',
                'importers': {
                  '.': <String, Object?>{},
                  'packages/app': {
                    'dependencies': {
                      logical: {
                        'specifier': value,
                        'version':
                            (mutation == 'missing-workspace-link' ||
                                mutation == 'registry')
                            ? '1.2.3'
                            : 'link:../core',
                      },
                      'kept': {
                        'specifier': 'file:../kept',
                        'version': 'link:../kept',
                      },
                    },
                  },
                  for (final member in ['core', 'kept', 'wrong'])
                    'packages/$member': <String, Object?>{},
                },
                'packages': <String, Object?>{},
                'snapshots': <String, Object?>{},
              });
            }
            for (final (name, member) in [
              (logical, 'core'),
              ('kept', 'kept'),
            ]) {
              final link = Link('${root.path}/node_modules/$name');
              await link.parent.create(recursive: true);
              await link.create('../packages/$member');
            }
            if (mutation == 'foreign-workspace-link') {
              await Link('${root.path}/node_modules/$logical').delete();
              final foreign = Link(
                '${root.path}/packages/other/node_modules/$logical',
              );
              await foreign.parent.create(recursive: true);
              await foreign.create('../../core');
            }
            if (mutation == 'missing-entry') {
              await File('${root.path}/packages/core/api.json').delete();
            }
            if (mutation == 'entry-escape') {
              await File('${root.path}/packages/core/api.json').delete();
              await Link('${root.path}/packages/core/api.json')
                  .create('../kept/api.json');
            }
            if (mutation == 'wrong-role') {
              await Link('${root.path}/alias').create('packages/core');
            }
            if (mutation == 'replay-entry') {
              await fixture.write('packages/core/entry-a.json', {'same': true});
              await fixture.write('packages/core/entry-b.json', {'same': true});
              await File('${root.path}/packages/core/api.json').delete();
              await Link('${root.path}/packages/core/api.json')
                  .create('entry-a.json');
            }
            // JSON is metadata, so the native configuration is valid while the
            // independent TypeScript source inventory and all source cells are empty.
            await fixture.write('tsconfig.json', {
              'compilerOptions': {
                'noLib': true,
                'module': 'nodenext',
                'resolveJsonModule': true,
              },
              'files': uses
                  ? [
                      'packages/app/main.ts',
                      for (final member in ['core', 'kept', 'wrong'])
                        'packages/$member/index.d.ts',
                    ]
                  : ['packages/kept/api.json'],
            });
            if (uses) {
              await fixture.write(
                'packages/app/main.ts',
                'import "$logical"; import "kept";',
              );
            }
            final constraint = <String, Object?>{
              'source': 'path',
              'roots': [
                {
                  'project': 'ts',
                  'root': mutation == 'wrong-role'
                      ? 'alias/'
                      : 'packages/core/',
                },
              ],
              'entrypoint': 'api.json',
            };
            await fixture.write('architecture.yaml', {
              'version': 4,
              'projects': [
                {
                  'id': 'ts',
                  'adapter': 'typescript',
                  'package_roots': [
                    'packages/app/',
                    'packages/core/',
                    'packages/kept/',
                    'packages/wrong/',
                    if (mutation == 'wrong-role') 'alias/',
                  ],
                  'tsconfig': 'tsconfig.json',
                },
              ],
              'scope': ['packages/'],
              'exclude': [
                if (mutation == 'foreign-workspace-link')
                  'packages/other/node_modules/',
              ],
              'subsystems': <Object?>[],
              'nodes': [
                {
                  'id': 'app',
                  'responsibility': 'Consumer',
                  'owns': ['packages/app/'],
                  'allows': ['core', 'kept'],
                  'public': 'all',
                },
                {
                  'id': 'core',
                  'responsibility': 'Local dependency',
                  'owns': ['packages/core/'],
                  'allows': <String>[],
                  'public': [
                    'packages/core/api.json',
                    if (mutation == 'replay-entry') ...[
                      'packages/core/entry-a.json',
                      'packages/core/entry-b.json',
                    ],
                    if (uses) 'packages/core/index.d.ts',
                  ],
                },
                {
                  'id': 'kept',
                  'responsibility': 'Independent sibling',
                  'owns': ['packages/kept/'],
                  'allows': <String>[],
                  'public': [
                    'packages/kept/api.json',
                    if (uses) 'packages/kept/index.d.ts',
                  ],
                },
                {
                  'id': 'other',
                  'responsibility': 'Other role',
                  'owns': [
                    'packages/wrong/',
                    if (mutation == 'wrong-role') 'alias/',
                  ],
                  'allows': <String>[],
                  'public': 'all',
                },
              ],
              'external_dependencies': {
                'packages': [
                  {
                    'project': 'ts',
                    'root': 'packages/app/',
                    'owner': 'app',
                    'dependencies': {
                      'constraints': {
                        if (!peer) logical: constraint,
                        'kept': {
                          'source': 'path',
                          'roots': [
                            {'project': 'ts', 'root': 'packages/kept/'},
                          ],
                          'entrypoint': 'api.json',
                        },
                      },
                    },
                    if (peer)
                      'peer_dependencies': {
                        'constraints': {logical: constraint},
                      },
                  },
                  {'project': 'ts', 'root': 'packages/core/', 'owner': 'core'},
                  {'project': 'ts', 'root': 'packages/kept/', 'owner': 'kept'},
                  {
                    'project': 'ts',
                    'root': 'packages/wrong/',
                    'owner': 'other',
                  },
                  if (mutation == 'wrong-role')
                    {'project': 'ts', 'root': 'alias/', 'owner': 'other'},
                ],
              },
            });
            final build = buildPath == null
                ? const CompilerBuild.development(
                    '/missing/archway-ts-helper',
                    'missing',
                    'darwin-arm64',
                  )
                : CompilerBuild.development(
                    buildPath,
                    jsonObject(
                          jsonDecode(
                            await File('$buildPath/build.json').readAsString(),
                          ),
                        )['sha256']
                        as String,
                    jsonObject(
                          jsonDecode(
                            await File('$buildPath/build.json').readAsString(),
                          ),
                        )['target']
                        as String,
                  );
            final report = await runZoned(
              () => Inspection(
                bindings: InspectionBindings([typescriptAdapterBinding(build)]),
              ).check(RepositorySelection(root.path)),
              zoneValues: {
                if (mutation == 'replay-entry')
                  #archwayBeforeInputRecheck: () async {
                    final link = Link('${root.path}/packages/core/api.json');
                    await link.delete();
                    await link.create('entry-b.json');
                  },
              },
            );
            expect(report.diagnostics, isEmpty);
            expect(
              jsonObject(report.payload['observed'])['files'],
              uses ? 4 : 0,
            );
            final section = peer ? 'peer_dependencies' : 'dependencies';
            final prefix =
                '/external_dependencies/packages/0/$section/constraints';
            final found =
                [
                      ...jsonObjects(report.payload['violations']),
                      ...jsonObjects(report.payload['unknowns']),
                    ]
                    .where(
                      (issue) =>
                          issue['rule_pointer'] is String &&
                          (issue['rule_pointer'] as String).startsWith(prefix),
                    )
                    .map((issue) => (issue['code'], issue['rule_pointer']))
                    .toSet();
            final stage = switch (mutation) {
              'registry' || 'git' => '/source',
              'wrong-root' => '/roots',
              'invalid-name' || 'workspace-alias-wrong-name' => '',
              'missing-entry' ||
              'entry-escape' ||
              'wrong-role' => '/entrypoint',
              'missing-workspace-link' || 'foreign-workspace-link' => '/source',
              _ => null,
            };
            expect(
              found,
              stage == null
                  ? <(Object?, Object?)>{}
                  : {
                      (
                        mutation == 'wrong-role' ||
                                mutation == 'missing-workspace-link' ||
                                mutation == 'foreign-workspace-link'
                            ? 'PACKAGE_DEPENDENCY_ANALYSIS_FAILED'
                            : 'PACKAGE_DEPENDENCY_CONSTRAINT_VIOLATION',
                        '$prefix/$logical$stage',
                      ),
                    },
            );
            if (!uses) {
              expect(
                jsonObjects(jsonObject(report.payload['facts'])['edges']),
                isEmpty,
              );
            } else {
              final edges = jsonObjects(
                jsonObject(report.payload['facts'])['edges'],
              );
              expect(edges, hasLength(2), reason: jsonEncode(report.payload));
              expect(
                jsonObject(edges.last['resolution'])['path'],
                'packages/kept/index.d.ts',
              );
            }
            final identity = jsonObject(report.payload['input_identity']);
            expect(identity['rechecked'], true);
            if (mutation == 'replay-entry') {
              expect(report.payload['analysis_complete'], false);
              expect(
                jsonObjects(identity['changed_inputs']),
                contains(
                  equals({
                    'kind': 'repository',
                    'path': 'packages/core/api.json',
                  }),
                ),
              );
            }
            if (stage == null &&
                mutation != 'replay-entry' &&
                buildPath != null) {
              expect(report.status, 'ok', reason: report.payload.toString());
            }
          },
        );
      }
    }
  }
}
