import 'package:archway/src/inspection/inspection_adapter_binding.dart';
import 'package:archway/src/core/plan/project_format.dart';
// Explicit composition and direct owning seams require these imports; a barrel would obscure dependency direction.
// ignore_for_file: number-of-imports

import 'package:archway/src/adapters/dart/project_format.dart';
import 'package:archway/src/adapters/dart/dart_adapter.dart';

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:archway/src/core/assessment/assessment.dart';
import 'package:archway/src/core/assessment/input_observation.dart';
import 'package:archway/src/inspection/inspection.dart';
import 'package:archway/src/core/assessment/project_evidence.dart';
import 'package:archway/src/core/assessment/required_files.dart';
import 'package:archway/src/core/plan/plan.dart';
import 'package:archway/src/core/plan/policy_definition.dart';
import 'package:test/test.dart';

import '../support/json_values.dart';

// Declaration and root attribution cases retain current source evidence.
// This mixed profile experiment keeps fixed input variants and complete
// assessment stages together with their global controls.
// The registration contributes nesting. A function reference would hide
// assertions from the enabled test rule.
// ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code, maintainability-index, maximum-nesting-level
void main() {
  test('profile structure requires local source and manifest witnesses', () {
    final alternate = ProjectFormat(
      specifierComparison: SpecifierComparison.uriHead,
      adapterId: 'fixture',
      adapterLabel: 'Fixture',
      sourceExtensions: {'.unit'},
      mainManifestBasename: 'unit.meta',
      declarationSections: {'imports': true},
      nativeNames: NativeNameAlphabet(
        starters: 'sSaAmMeE'.split(''),
        continuations: 'sSaAmMeE'.split(''),
      ),
      packageNamespace: 'unit',
      additionalUseNamespaces: {},
    );
    final projects = [
      PlanProject('dart', dartProjectFormat, ['./'], 1),
      PlanProject('fixture', alternate, ['./'], 0),
    ];
    final bindings = {
      for (final project in projects)
        project.id: PackageDependencyBinding(
          'pkg/',
          '/bindings/${project.id}',
          {
            project.id == 'dart'
                ? 'dependencies'
                : 'imports': DependencyDeclarationRules(
              pointer: '/bindings/${project.id}/declarations',
              required: ['same'],
            ),
          },
          owner: '${project.id}_main',
          requiresRole: true,
        ),
    };
    final shared = PlanNode(
      'shared',
      'Shared sources',
      ['pkg/src/'],
      [],
      [],
      [],
      0,
      null,
      [],
      const [
        OriginalOwnsOccurrence('pkg/src/', '/nodes/0/owns/0'),
        OriginalOwnsOccurrence('pkg/src/a.dart', '/nodes/0/owns/1'),
        OriginalOwnsOccurrence('pkg/src/a.unit', '/nodes/0/owns/2'),
        OriginalOwnsOccurrence('pkg/src/a.dart', '/nodes/0/owns/3'),
      ],
    );
    final profiles = {
      for (final project in projects)
        project.id: PackageDiscoveryProfile(
          '/profiles/${project.id}',
          project,
          [bindings[project.id]!],
          ['./'],
          [],
          {'src/': '/profiles/${project.id}/source_roots/0'},
          membership: PackageMembershipSelection(
            '/profiles/${project.id}/membership',
            sourceRoots: ['src/'],
            placements: [
              FilePlacementGroup(
                '/profiles/${project.id}/placement',
                bindings[project.id]!,
                [
                  FilePlacementRule(
                    '/profiles/${project.id}/placement/static',
                    shared,
                    StructuralRoute('/routes/static', './', 'parent'),
                    'src/',
                    null,
                  ),
                  FilePlacementRule(
                    '/profiles/${project.id}/placement/named',
                    shared,
                    StructuralRoute(
                      '/routes/named',
                      './',
                      'parent',
                      template: StructuralPathTemplate.parse('{package.name}'),
                    ),
                    null,
                    null,
                  ),
                ],
              ),
            ],
            containsOwners: [
              ContainsOwnerObligation(
                bindings[project.id]!,
                'shared',
                '/profiles/${project.id}/contains/0',
              ),
            ],
          ),
        ),
    };
    final vocabulary = PlanVocabulary({
      for (final project in projects) project.id: project,
    });
    final plan = Plan.validated(
      vocabulary,
      ['./'],
      [],
      [
        shared,
        for (final project in projects)
          PlanNode(
            '${project.id}_main',
            'Own manifest',
            ['pkg/${project.format.mainManifestBasename}'],
            [],
            [],
            [],
            project.policyIndex + 1,
          ),
      ],
      packageBindings: {
        for (final project in projects)
          project.id: {'pkg/': bindings[project.id]!},
      },
      structure: StructuralConfiguration(
        discovery: profiles,
        occupiedNodes: {'shared': '/structure/occupied_nodes/0'},
        occupiedOwns: ['shared'],
        requiredFiles: [
          for (final project in projects)
            RequiredFileObligation(
              '/required/${project.id}',
              project,
              bindings[project.id]!,
              path: 'src/a.unit',
              inCorpus: true,
            ),
        ],
      ),
    );
    for (final pendingName in [false, true]) {
      for (final removeDart in [true, false]) {
        final corpus = CanonicalCorpus.fromAdmitted(
          {if (!removeDart) 'pkg/src/a.dart', 'pkg/src/a.unit'},
          completedScopes: ['./'],
          packageSearches: {
            for (final project in projects)
              project.id: PackageSearchEvidence(
                {
                  'pkg/': DiscoveredPackage(
                    true,
                    {
                      'src/': const SourceRootFact(
                        'pkg/src/',
                        'directory',
                        canonical: '/native/pkg/src',
                        endpoint: true,
                        inSearch: true,
                      ),
                    },
                    mainInSearch: true,
                    mainPath: 'pkg/${project.format.mainManifestBasename}',
                  ),
                },
                ['./'],
                [],
              ),
          },
        );
        final views = corpus.sourceViews(
          projects.map((project) => project.format),
        );
        final evidence = {
          for (final project in projects)
            project.id: ProjectEvidence(
              ProjectRequest(
                const RepositorySelection('/native'),
                project,
                views[project.format]!,
                adapterLabel: project.format.adapterLabel,
                repeatedEvidenceCode: 'FIXTURE_FAILED',
                contextDescriptorRecovery:
                    'Repair the fixture context descriptor, then rerun check.',
                contextMembershipRecovery:
                    'Repair the fixture context membership, then rerun check.',
              ),
              [],
              [],
              [],
              discoveryComplete: true,
              declarations: {
                'pkg/': PackageDeclarationRoot(
                  {},
                  canonicalDirectory: '/native/pkg',
                  mainManifest: (
                    canonical:
                        '/native/pkg/${project.format.mainManifestBasename}',
                    path: 'pkg/${project.format.mainManifestBasename}',
                  ),
                  mainPath: 'pkg/${project.format.mainManifestBasename}',
                  mainFact: PackageMainFact(
                    'valid',
                    pendingName ? null : 'same',
                    pendingName ? 'unavailable' : 'valid',
                  ),
                ),
              },
            ),
        };
        final assessment = assignEvidence(plan, corpus.files, evidence);
        assessment.assessPackageMembership(plan, corpus, evidence, {}, []);
        expect(
          assessment.membership?.files.map(
            (file) => (file.profile.project.id, file.ownership.path),
          ),
          [
            if (!removeDart) ('dart', 'pkg/src/a.dart'),
            ('fixture', 'pkg/src/a.unit'),
          ],
        );
        expect(
          assessment.membership?.packages.map(
            (package) => (
              package.profile.project.id,
              package.owners.join(','),
              package.complete,
            ),
          ),
          [
            ('dart', removeDart ? '' : 'shared', true),
            ('fixture', 'shared', true),
          ],
        );
        expect(
          assessment.violations.map(
            (row) => (
              row['code'],
              row['path'],
              row['rule_pointer'],
              row['project_id'],
            ),
          ),
          [
            if (removeDart)
              (
                'STRUCTURE_OWNER_MISSING',
                'pkg/',
                '/profiles/dart/contains/0',
                'dart',
              ),
          ],
        );
        expect(assessment.unknowns, isEmpty);
        expect(plan.owner('pkg/src/a.unit').ownerId, 'shared');
        for (final (
              excludedPath,
              dartComplete,
              fixtureComplete,
              missingDartCode,
            )
            in [
              ('pkg/src/foreign.unit', true, false, 'STRUCTURE_OWNER_MISSING'),
              ('pkg/src/foreign.dart', false, true, 'STRUCTURE_UNAVAILABLE'),
              ('pkg/src/hidden/', false, false, 'STRUCTURE_UNAVAILABLE'),
            ]) {
          final selectedPlan = Plan.validated(
            vocabulary,
            plan.scope,
            [excludedPath],
            plan.nodes,
            structure: plan.structure,
            packageBindings: {
              for (final project in projects)
                project.id: {'pkg/': bindings[project.id]!},
            },
          );
          final selected = assignEvidence(selectedPlan, corpus.files, evidence);
          selected.assessPackageMembership(
            selectedPlan,
            corpus,
            evidence,
            {},
            [],
          );
          expect(
            selected.membership?.packages.map(
              (package) => (
                package.profile.project.id,
                package.complete,
                package.hasCurrentOwner('absent'),
                package.hasCurrentOwner('shared'),
              ),
            ),
            [
              (
                'dart',
                dartComplete,
                dartComplete ? false : null,
                removeDart ? (dartComplete ? false : null) : true,
              ),
              (
                'fixture',
                fixtureComplete,
                fixtureComplete ? false : null,
                true,
              ),
            ],
            reason: excludedPath,
          );
          expect(
            selected.violations.map(
              (row) => (
                row['code'],
                row['path'],
                row['rule_pointer'],
                row['project_id'],
              ),
            ),
            [
              if (removeDart && missingDartCode == 'STRUCTURE_OWNER_MISSING')
                (
                  'STRUCTURE_OWNER_MISSING',
                  'pkg/',
                  '/profiles/dart/contains/0',
                  'dart',
                ),
            ],
            reason: excludedPath,
          );
          expect(
            selected.unknowns.map(
              (row) => (
                row['code'],
                row['path'],
                row['rule_pointer'],
                row['project_id'],
              ),
            ),
            [
              if (removeDart && missingDartCode == 'STRUCTURE_UNAVAILABLE')
                (
                  'STRUCTURE_UNAVAILABLE',
                  'pkg/',
                  '/profiles/dart/contains/0',
                  'dart',
                ),
            ],
            reason: excludedPath,
          );
        }

        assessment.assessFilePlacements(plan);
        expect(
          assessment.placements.map(
            (fact) => (
              fact.file.profile.project.id,
              fact.file.ownership.path,
              fact.unique,
              fact.nameDependency?.original.pointer,
            ),
          ),
          [
            if (!removeDart)
              (
                'dart',
                'pkg/src/a.dart',
                !pendingName,
                pendingName ? '/profiles/dart/placement/named' : null,
              ),
            ('fixture', 'pkg/src/a.unit', true, null),
          ],
        );
        expect(
          assessment.unknowns.map(
            (row) => (
              row['code'],
              row['path'],
              row['rule_pointer'],
              row['project_id'],
            ),
          ),
          [
            if (pendingName && !removeDart)
              (
                'STRUCTURE_PLACEMENT_UNAVAILABLE',
                'pkg/src/a.dart',
                '/profiles/dart/placement/named',
                'dart',
              ),
          ],
        );
        for (final inventoryComplete in [false, true]) {
          final requiredCorpus = inventoryComplete
              ? corpus
              : CanonicalCorpus.fromAdmitted(
                  corpus.files.toSet(),
                  sourceGaps: ['pkg/src/'],
                  packageSearches: corpus.packageSearches,
                );
          final required = assignEvidence(plan, requiredCorpus.files, evidence);
          required.assessRequiredFiles(
            plan,
            prepareRequiredFiles(plan, evidence, {}, assessment.membership, []),
            {
              'pkg/src/a.unit': NativeKindWitness(
                '/native/pkg/src/a.unit',
                'file',
                'file:///native/pkg/src/a.unit',
                '/native/pkg/src/a.unit',
                '/native',
                [],
              ),
            },
            [],
            requiredCorpus,
            {},
          );
          expect(required.unknowns, isEmpty);
          expect(
            required.violations.map(
              (row) => (
                row['code'],
                row['path'],
                row['rule_pointer'],
                row['project_id'],
              ),
            ),
            [
              (
                'STRUCTURE_REQUIRED_CORPUS',
                'pkg/src/a.unit',
                '/required/dart',
                'dart',
              ),
            ],
          );
        }
        final occupancy = assignEvidence(plan, corpus.files, evidence);
        occupancy.assessPackageMembership(plan, corpus, evidence, {}, []);
        occupancy.assessFilePlacements(plan);
        final priorViolations = occupancy.violations.length;
        final priorUnknowns = occupancy.unknowns.length;
        occupancy.assessOccupancy(plan, corpus, []);
        expect(occupancy.unknowns.skip(priorUnknowns), isEmpty);
        expect(
          occupancy.violations
              .skip(priorViolations)
              .map((row) => (row['code'], row['path'], row['rule_pointer'])),
          [
            if (removeDart) ...[
              ('STRUCTURE_OWNS_EMPTY', 'pkg/src/a.dart', '/nodes/0/owns/1'),
              ('STRUCTURE_OWNS_EMPTY', 'pkg/src/a.dart', '/nodes/0/owns/3'),
            ],
          ],
        );
        if (!pendingName) {
          for (final swapManifests in [false, true]) {
            final supplied = {
              for (final project in projects)
                project.id: ProjectEvidence(
                  ProjectRequest(
                    const RepositorySelection('/native'),
                    project,
                    views[project.format]!,
                    adapterLabel: project.format.adapterLabel,
                    repeatedEvidenceCode: 'FIXTURE_FAILED',
                    contextDescriptorRecovery: 'Repair the fixture context descriptor, then rerun check.',
                    contextMembershipRecovery: 'Repair the fixture context membership, then rerun check.',
                  ),
                  [],
                  [],
                  [],
                  discoveryComplete: true,
                  declarations: {
                    'pkg/': PackageDeclarationRoot(
                      {
                        project.id == 'dart'
                            ? 'dependencies'
                            : 'imports': PackageDeclarationCollection(
                          {},
                          mainNamesComplete: true,
                        ),
                      },
                      canonicalDirectory: '/native/pkg',
                      mainManifest: (
                        canonical:
                            '/native/pkg/${swapManifests ? (project.id == 'dart' ? 'unit.meta' : 'pubspec.yaml') : project.format.mainManifestBasename}',
                        path:
                            'pkg/${swapManifests ? (project.id == 'dart' ? 'unit.meta' : 'pubspec.yaml') : project.format.mainManifestBasename}',
                      ),
                      mainFact: const PackageMainFact('valid', 'same', 'valid'),
                    ),
                  },
                ),
            };
            final roles = assignEvidence(plan, corpus.files, supplied);
            roles.projectEvidence(plan, supplied, {});
            expect(
              roles.violations.map(
                (row) => (
                  row['code'],
                  row['path'],
                  row['rule_pointer'],
                  row['project_id'],
                ),
              ),
              [
                (
                  'PACKAGE_DEPENDENCY_REQUIRED_MISSING',
                  'pkg/pubspec.yaml',
                  '/bindings/dart/declarations/required/0',
                  'dart',
                ),
                (
                  'PACKAGE_DEPENDENCY_REQUIRED_MISSING',
                  'pkg/unit.meta',
                  '/bindings/fixture/declarations/required/0',
                  'fixture',
                ),
              ],
            );
            expect(
              roles.unknowns
                  .where(
                    (row) =>
                        row['code'] == 'PACKAGE_DEPENDENCY_ANALYSIS_FAILED',
                  )
                  .map(
                    (row) => (
                      row['code'],
                      row['path'],
                      row['rule_pointer'],
                      row['project_id'],
                    ),
                  ),
              [
                if (swapManifests) ...[
                  (
                    'PACKAGE_DEPENDENCY_ANALYSIS_FAILED',
                    'pkg/pubspec.yaml',
                    '/bindings/dart',
                    'dart',
                  ),
                  (
                    'PACKAGE_DEPENDENCY_ANALYSIS_FAILED',
                    'pkg/unit.meta',
                    '/bindings/fixture',
                    'fixture',
                  ),
                ],
              ],
            );
          }
        }
        for (final absentMain in ['none', 'dart', 'fixture']) {
          final observed = CanonicalCorpus.fromAdmitted(
            corpus.files.toSet(),
            completedScopes: ['./'],
            packageSearches: {
              for (final project in projects)
                project.id: PackageSearchEvidence(
                  {
                    'pkg/': DiscoveredPackage(
                      project.id != absentMain,
                      corpus
                          .packageSearches[project.id]!
                          .packages['pkg/']!
                          .sourceRoots,
                      mainInSearch: true,
                      mainPath: project.id == absentMain
                          ? null
                          : 'pkg/${project.format.mainManifestBasename}',
                    ),
                  },
                  ['./'],
                  [],
                ),
            },
          );
          final discovery = assignEvidence(plan, observed.files, evidence);
          discovery.assessPackageDiscovery(plan, observed, []);
          expect(
            discovery.violations.map(
              (row) => (
                row['code'],
                row['path'],
                row['rule_pointer'],
                row['project_id'],
              ),
            ),
            [
              if (absentMain == 'dart')
                ('STRUCTURE_PACKAGE_MISSING', 'pkg/', '/profiles/dart', 'dart'),
              if (absentMain == 'fixture')
                (
                  'STRUCTURE_PACKAGE_MISSING',
                  'pkg/',
                  '/profiles/fixture',
                  'fixture',
                ),
            ],
          );
          expect(discovery.unknowns, isEmpty);
          if (!pendingName && absentMain != 'none') {
            final mains = assignEvidence(plan, observed.files, evidence);
            mains.assessPackageMains(plan, observed, {
              for (final entry in evidence.entries)
                if (entry.key != absentMain) entry.key: entry.value,
            }, []);
            expect(mains.violations, isEmpty);
            expect(
              mains.unknowns.map(
                (row) => (
                  row['code'],
                  row['path'],
                  row['rule_pointer'],
                  row['project_id'],
                ),
              ),
              [
                if (absentMain == 'dart') ...[
                  ('STRUCTURE_UNAVAILABLE', 'pkg/', '/profiles/dart', 'dart'),
                  (
                    'STRUCTURE_UNAVAILABLE',
                    'pkg/pubspec.yaml',
                    '/profiles/dart',
                    'dart',
                  ),
                ],
                if (absentMain == 'fixture') ...[
                  (
                    'STRUCTURE_UNAVAILABLE',
                    'pkg/',
                    '/profiles/fixture',
                    'fixture',
                  ),
                  (
                    'STRUCTURE_UNAVAILABLE',
                    'pkg/unit.meta',
                    '/profiles/fixture',
                    'fixture',
                  ),
                ],
              ],
            );
          }
        }
      }
    }
  });

  test('conditional MAIN declarations require actual current owner sources', () async {
    for (final scenario in [
      'conflict',
      'missing',
      'dependencies',
      'dev_dependencies',
      'dependency_overrides',
      'other-root',
      'wrong-owner',
      'empty',
      'unfinished',
      'positive-gap',
      'nonmap',
      'invalid-document',
      'companion',
      'companion-wrong-owner',
    ]) {
      final temporary = await Directory.systemTemp.createTemp(
        'archway-presence-',
      );
      final root = Directory(await temporary.resolveSymbolicLinks());
      addTearDown(() => root.delete(recursive: true));
      for (final package in ['current', 'other']) {
        await Directory('${root.path}/$package/lib').create(recursive: true);
        await File('${root.path}/$package/pubspec.yaml')
            .writeAsString('name: $package');
      }
      final owner =
          [
            'wrong-owner',
            'companion-wrong-owner',
            'unfinished',
          ].contains(scenario)
          ? 'b'
          : 'a';
      if (scenario != 'empty') {
        await File('${root.path}/current/lib/$owner.dart')
            .writeAsString('class Source {}');
      }
      if (scenario == 'other-root') {
        await File('${root.path}/other/pubspec.yaml')
            .writeAsString('name: other\ndependencies: {needed: any}');
      }
      final main = File('${root.path}/current/pubspec.yaml');
      if ([
        'dependencies',
        'dev_dependencies',
        'dependency_overrides',
      ].contains(scenario)) {
        await main.writeAsString('name: current\n$scenario: {needed: any}');
      }
      if (scenario == 'wrong-owner') {
        await main.writeAsString('name: current\ndependencies: {needed: any}');
      }
      if (scenario == 'positive-gap') {
        await main.writeAsString(
          'name: current\ndev_dependencies: {needed: any}',
        );
      }
      if (scenario == 'nonmap') {
        await main.writeAsString('name: current\ndependencies: [needed]');
      }
      if (scenario == 'invalid-document') await main.writeAsString('broken: [');
      if (scenario.startsWith('companion')) {
        await File('${root.path}/current/pubspec_overrides.yaml')
            .writeAsString('dependency_overrides: {needed: any}');
      }
      await File('${root.path}/architecture.yaml').writeAsString(
        jsonEncode({
          'version': 4,
          'subsystems': <Object?>[],
          'projects': [
            if (scenario == 'conflict')
              {
                'id': 'next',
                'adapter': 'dart',
                'package_roots': ['./'],
              },
            {
              'id': 'app',
              'adapter': 'dart',
              'package_roots': ['./'],
            },
          ],
          'scope': ['unfinished', 'positive-gap'].contains(scenario)
              ? ['current/lib/$owner.dart', 'other/']
              : ['./'],
          'exclude': <Object?>[],
          'nodes': [
            for (final id in ['a', 'b'])
              {
                'id': id,
                'responsibility': id,
                'owns': ['current/lib/$id.dart', 'other/lib/$id.dart'],
                'public': <Object?>[],
                'allows': <Object?>[],
              },
          ],
          'external_dependencies': {
            'packages': [
              if (scenario == 'conflict')
                {
                  'project': 'next',
                  'root': 'current/',
                  'dependencies': {
                    'deny': ['unrelated'],
                  },
                },
              {
                'project': 'app',
                'root': 'current/',
                'owner': 'b',
                if (scenario.startsWith('companion'))
                  'dependency_overrides': {
                    'deny': ['blocked'],
                  },
              },
              {'project': 'app', 'root': 'other/'},
            ],
          },
          'structure': {
            'discovery': {
              'workspace': {
                'project': 'app',
                'bindings': ['current/', 'other/'],
                'scope': ['./'],
                'exclude': <Object?>[],
                'source_roots': ['lib/'],
                'membership': {
                  'declaration_presence': [
                    {
                      'root': 'current/',
                      'owner': 'a',
                      'main_required': ['needed', 'needed'],
                    },
                  ],
                },
              },
            },
          },
        }),
      );
      final report = await runZoned(
        () => Inspection(
          startProcess:
              (
                command,
                arguments, {
                required workingDirectory,
                required environment,
              }) async =>
                  throw ProcessException(command, arguments, 'Unavailable SDK'),
          bindings: InspectionBindings([dartAdapterBinding]),
        ).check(RepositorySelection(root.path)),
        zoneValues: {
          #archwayBeforeProjectInspection: (String id) {
            if (scenario == 'conflict' && id == 'next') {
              main.writeAsStringSync('name: changed');
            }
          },
        },
      );
      expect(report.diagnostics, isEmpty, reason: scenario);
      const pointer =
          '/structure/discovery/workspace/membership/declaration_presence/0/main_required/0';
      final wrong = ['wrong-owner', 'companion-wrong-owner'].contains(scenario);
      final missing = [
        'missing',
        'other-root',
        'nonmap',
        'companion',
      ].contains(scenario);
      expect(
        jsonObjects(report.payload['violations'])
            .where((row) => row['rule_pointer'] == pointer)
            .map(
              (row) => (
                row['code'],
                row['path'],
                row['project_id'],
                row['source_range'],
              ),
            ),
        [
          if (missing)
            (
              'PACKAGE_DEPENDENCY_REQUIRED_MISSING',
              'current/pubspec.yaml',
              'app',
              null,
            ),
          if (wrong)
            (
              'STRUCTURE_DECLARATION_WRONG_OWNER',
              scenario == 'companion-wrong-owner'
                  ? 'current/pubspec_overrides.yaml'
                  : 'current/pubspec.yaml',
              'app',
              null,
            ),
        ],
        reason: scenario,
      );
      expect(
        jsonObjects(report.payload['unknowns'])
            .where((row) => row['rule_pointer'] == pointer)
            .map(
              (row) => (
                row['code'],
                row['path'],
                row['project_id'],
                row['source_range'],
              ),
            ),
        [
          if (['unfinished', 'invalid-document', 'conflict'].contains(scenario))
            ('STRUCTURE_UNAVAILABLE', 'current/pubspec.yaml', 'app', null),
        ],
        reason: scenario,
      );
      if (['unfinished', 'invalid-document', 'conflict'].contains(scenario)) {
        final finding = jsonObjects(report.payload['unknowns'])
            .singleWhere((row) => row['rule_pointer'] == pointer);
        expect(
          finding['message'],
          contains(
            scenario == 'invalid-document'
                ? 'MAIN document current/pubspec.yaml is invalid'
                : 'Owner condition a in current/ is unproved',
          ),
        );
        if (scenario == 'invalid-document') {
          expect(finding['recovery_hints'], [
            'Restore the MAIN document and finish its selected dependency-name scans, then rerun check.',
          ]);
        } else {
          expect(finding['recovery_hints'], isNotEmpty);
        }
      }
      expect(report.status, 'incomplete');
    }
  });

  test('optional singular attribution applies non-role only after member and empty checks', () async {
    for (final scenario in [
      'default',
      'a',
      'a+b',
      'empty',
      'unowned',
      'exempt',
      'exempt-empty',
      'exempt-unowned',
      'unfinished',
      'exempt-b',
    ]) {
      final temporary = await Directory.systemTemp.createTemp(
        'archway-singular-',
      );
      final root = Directory(await temporary.resolveSymbolicLinks());
      addTearDown(() => root.delete(recursive: true));
      await Directory('${root.path}/lib').create();
      await File('${root.path}/pubspec.yaml').writeAsString('name: actual');
      final names = switch (scenario) {
        'empty' || 'exempt-empty' => <String>[],
        'unowned' || 'exempt-unowned' => ['unowned'],
        'a' || 'unfinished' => ['a'],
        'exempt-b' => ['b'],
        _ => ['a', 'b'],
      };
      for (final name in names) {
        await File('${root.path}/lib/$name.dart')
            .writeAsString('class Source {}');
      }
      await File('${root.path}/architecture.yaml').writeAsString(
        jsonEncode({
          'version': 4,
          'subsystems': <Object?>[],
          'projects': [
            {
              'id': 'app',
              'adapter': 'dart',
              'package_roots': ['./'],
            },
          ],
          'scope': scenario == 'unfinished' ? ['lib/a.dart'] : ['./'],
          'exclude': <Object?>[],
          'nodes': [
            for (final owner in ['a', 'b'])
              {
                'id': owner,
                'responsibility': owner,
                'owns': ['lib/$owner.dart'],
                'public': <Object?>[],
                'allows': <Object?>[],
              },
          ],
          'external_dependencies': {
            'packages': [
              {'project': 'app', 'root': './'},
            ],
          },
          'structure': {
            'discovery': {
              'workspace': {
                'project': 'app',
                'bindings': ['./'],
                'scope': ['./'],
                'exclude': <Object?>[],
                'source_roots': ['lib/'],
                'membership': {
                  'singular': scenario != 'default',
                  if (scenario.startsWith('exempt') || scenario == 'unfinished')
                    'non_role': ['./'],
                  if (scenario == 'exempt-b')
                    'contains_owners': [
                      {'root': './', 'owner': 'a'},
                    ],
                },
              },
            },
          },
        }),
      );
      final report = await Inspection(
        startProcess:
            (
              command,
              arguments, {
              required workingDirectory,
              required environment,
            }) async =>
                throw ProcessException(command, arguments, 'Unavailable SDK'),
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(report.diagnostics, isEmpty, reason: scenario);
      const pointer = '/structure/discovery/workspace/membership/singular';
      final code = switch (scenario) {
        'a+b' => 'STRUCTURE_ATTRIBUTION_AMBIGUOUS',
        'empty' || 'exempt-empty' => 'STRUCTURE_ATTRIBUTION_UNMAPPED',
        'unowned' || 'exempt-unowned' => 'STRUCTURE_ATTRIBUTION_OWNER_INVALID',
        _ => null,
      };
      expect(
        jsonObjects(report.payload['violations'])
            .where((row) => row['rule_pointer'] == pointer)
            .map(
              (row) => (
                row['code'],
                row['path'],
                row['project_id'],
                row['source_range'],
              ),
            ),
        code == null ? <Object?>[] : [(code, './', 'app', null)],
        reason: scenario,
      );
      expect(
        jsonObjects(report.payload['unknowns'])
            .where((row) => row['rule_pointer'] == pointer)
            .map((row) => (row['code'], row['path'])),
        scenario == 'unfinished'
            ? [('STRUCTURE_UNAVAILABLE', './')]
            : <Object?>[],
        reason: scenario,
      );
      if (scenario == 'exempt-b') {
        expect(
          jsonObjects(report.payload['violations'])
              .map((row) => (row['code'], row['rule_pointer'])),
          contains((
            'STRUCTURE_OWNER_MISSING',
            '/structure/discovery/workspace/membership/contains_owners/0',
          )),
        );
      }
    }
  });

  test(
    'contains-owner uses only unique current sources in the selected package',
    () async {
      for (final scenario in [
        'a+b',
        'a',
        'b',
        'empty',
        'moved',
        'unfinished',
        'positive-gap',
        'excluded',
        'aligned',
        'terminal-file',
        'unselected-root',
        'empty-selection',
        'masked-file-with-physical-gap',
      ]) {
        final temporary = await Directory.systemTemp.createTemp(
          'archway-contains-',
        );
        final root = Directory(await temporary.resolveSymbolicLinks());
        addTearDown(() => root.delete(recursive: true));
        for (final package in ['current', 'other']) {
          await Directory('${root.path}/$package/lib').create(recursive: true);
          await File('${root.path}/$package/pubspec.yaml')
              .writeAsString('name: $package');
        }
        for (final path in [
          if (['a+b', 'a', 'positive-gap', 'terminal-file'].contains(scenario))
            'current/lib/a.dart',
          if ([
            'a+b',
            'b',
            'moved',
            'unfinished',
            'excluded',
            'aligned',
          ].contains(scenario))
            'current/lib/b.dart',
          if (scenario == 'moved') 'other/lib/a.dart',
        ]) {
          await File('${root.path}/$path').writeAsString('class Source {}');
        }
        if (scenario == 'masked-file-with-physical-gap') {
          await Link('${root.path}/current/lib/hidden.dart').create('missing');
        }
        final scope = scenario == 'unfinished'
            ? ['current/lib/b.dart', 'other/lib/']
            : scenario == 'positive-gap'
            ? ['current/lib/a.dart', 'other/lib/']
            : ['./'];
        await File('${root.path}/architecture.yaml').writeAsString(
          jsonEncode({
            'version': 4,
            'subsystems': <Object?>[],
            'projects': [
              {
                'id': 'app',
                'adapter': 'dart',
                'package_roots': ['./'],
              },
            ],
            'scope': scope,
            'exclude': ['excluded', 'aligned'].contains(scenario)
                ? ['current/lib/hidden/']
                : <Object?>[],
            'nodes': [
              for (final owner in ['a', 'b'])
                {
                  'id': owner,
                  'responsibility': owner,
                  'owns': ['current/lib/$owner.dart', 'other/lib/$owner.dart'],
                  'public': <Object?>[],
                  'allows': <Object?>[],
                },
            ],
            'external_dependencies': {
              'packages': [
                for (final package in ['current/', 'other/'])
                  {
                    'project': 'app',
                    'root': package,
                    if (package == 'current/') 'owner': 'a',
                  },
              ],
            },
            'structure': {
              'discovery': {
                'workspace': {
                  'project': 'app',
                  'bindings': ['current/', 'other/'],
                  'scope': ['./'],
                  'exclude': <Object?>[],
                  'source_roots': [
                    'lib/',
                    if (scenario == 'terminal-file') 'lib/a.dart/',
                    if ([
                      'unselected-root',
                      'empty-selection',
                    ].contains(scenario))
                      'missing/',
                  ],
                  'membership': {
                    if (scenario == 'terminal-file')
                      'scope': ['current/lib/a.dart'],
                    if (scenario == 'unselected-root')
                      'scope': ['current/lib/'],
                    if (scenario == 'empty-selection') 'scope': <String>[],
                    if (scenario == 'masked-file-with-physical-gap')
                      'scope': ['current/lib/hidden.dart/'],
                    'contains_owners': [
                      {'root': 'current/', 'owner': 'a'},
                    ],
                    if (scenario == 'aligned')
                      'exclude': ['current/lib/hidden/'],
                    if (scenario == 'masked-file-with-physical-gap')
                      'exclude': ['current/lib/hidden.dart'],
                  },
                },
              },
            },
          }),
        );
        final report = await Inspection(
          startProcess:
              (
                command,
                arguments, {
                required workingDirectory,
                required environment,
              }) async =>
                  throw ProcessException(command, arguments, 'Unavailable SDK'),
          bindings: InspectionBindings([dartAdapterBinding]),
        ).check(RepositorySelection(root.path));
        expect(report.diagnostics, isEmpty, reason: scenario);
        final negative = [
          'b',
          'empty',
          'moved',
          'aligned',
          'unselected-root',
          'empty-selection',
        ].contains(scenario);
        final unknown = [
          'unfinished',
          'excluded',
          'masked-file-with-physical-gap',
        ].contains(scenario);
        const pointer =
            '/structure/discovery/workspace/membership/contains_owners/0';
        expect(
          jsonObjects(report.payload['violations'])
              .where((row) => row['rule_pointer'] == pointer)
              .map(
                (row) => (
                  row['code'],
                  row['path'],
                  row['project_id'],
                  row['source_range'],
                ),
              ),
          negative
              ? [('STRUCTURE_OWNER_MISSING', 'current/', 'app', null)]
              : <Object?>[],
          reason: scenario,
        );
        expect(
          jsonObjects(report.payload['unknowns'])
              .where((row) => row['rule_pointer'] == pointer)
              .map((row) => (row['code'], row['path'], row['source_range'])),
          unknown ? [('STRUCTURE_UNAVAILABLE', 'current/', null)] : <Object?>[],
          reason: scenario,
        );
        if (unknown) {
          final finding = jsonObjects(report.payload['unknowns'])
              .singleWhere((row) => row['rule_pointer'] == pointer);
          expect(finding['project_id'], 'app');
          expect(
            finding['message'],
            contains(switch (scenario) {
              'excluded' => 'Policy exclusion current/lib/hidden/',
              'masked-file-with-physical-gap' => 'current/lib/hidden.dart',
              _ => 'Source inventory for current/lib/ is unfinished',
            }),
            reason: scenario,
          );
          expect(finding['message'], isNot(contains('package.name')));
          expect(finding['recovery_hints'], isNotEmpty, reason: scenario);
        }
      }
    },
  );

  test(
    'native package membership reports nested ambiguity and preserves coverage',
    () async {
      for (final nested in [false, true]) {
        final temporary = await Directory.systemTemp.createTemp(
          'archway-membership-',
        );
        final root = Directory(await temporary.resolveSymbolicLinks());
        addTearDown(() => root.delete(recursive: true));
        final roots = nested ? ['./', 'inner/'] : ['left/', 'right/'];
        for (final package in roots) {
          final prefix = package == './' ? '' : package;
          await Directory('${root.path}/${prefix}lib').create(recursive: true);
          await File('${root.path}/${prefix}pubspec.yaml').writeAsString(
            'name: ${prefix.isEmpty ? 'outer' : prefix.replaceAll('/', '')}',
          );
          await File('${root.path}/${prefix}lib/a.dart')
              .writeAsString('class A {}');
        }
        await File('${root.path}/architecture.yaml').writeAsString(
          jsonEncode({
            'version': 4,
            'subsystems': <Object?>[],
            'projects': [
              {
                'id': 'app',
                'adapter': 'dart',
                'package_roots': ['./'],
              },
            ],
            'scope': ['./'],
            'exclude': <Object?>[],
            'nodes': [
              {
                'id': 'a',
                'responsibility': 'A',
                'owns': ['./'],
                'public': <Object?>[],
                'allows': <Object?>[],
              },
            ],
            'external_dependencies': {
              'packages': [
                for (final package in roots)
                  {'project': 'app', 'root': package},
              ],
            },
            'structure': {
              'discovery': {
                'workspace': {
                  'project': 'app',
                  'bindings': roots,
                  'scope': ['./'],
                  'exclude': <Object?>[],
                  'source_roots': ['./'],
                  'membership': <String, Object?>{},
                },
              },
            },
          }),
        );
        final report = await Inspection(
          startProcess:
              (
                command,
                arguments, {
                required workingDirectory,
                required environment,
              }) async =>
                  throw ProcessException(command, arguments, 'Unavailable SDK'),
          bindings: InspectionBindings([dartAdapterBinding]),
        ).check(RepositorySelection(root.path));
        expect(
          jsonObjects(report.payload['violations'])
              .where((row) => row['code'] == 'STRUCTURE_MEMBERSHIP_AMBIGUOUS')
              .map(
                (row) => (
                  row['path'],
                  row['rule_pointer'],
                  row['project_id'],
                  row['source_range'],
                ),
              ),
          nested
              ? [
                  (
                    'inner/lib/a.dart',
                    '/structure/discovery/workspace/membership',
                    'app',
                    null,
                  ),
                ]
              : <Object?>[],
          reason: 'nested=$nested',
        );
        expect(jsonObject(report.payload['observed'])['files'], 2);
        expect(
          jsonObjects(jsonObject(report.payload['coverage'])['files'])
              .map((row) => row['path']),
          nested
              ? ['inner/lib/a.dart', 'lib/a.dart']
              : ['left/lib/a.dart', 'right/lib/a.dart'],
        );
        expect(
          jsonObjects(jsonObject(report.payload['coverage'])['files'])
              .every((row) => jsonObjects(row['candidates']).isEmpty),
          isTrue,
        );
      }
    },
  );

  test('discovery explains only the selected unfinished search and source-root proof', () {
    for (final scenario in [
      'search-gap',
      'source-conflict',
      'root-link',
      'root-missing',
    ]) {
      const pointer = '/structure/discovery/workspace';
      final project = PlanProject('app', dartProjectFormat, ['./'], 0);
      final bindings = [
        for (final name in ['wanted', 'good'])
          PackageDependencyBinding(
            '$name/',
            '/external_dependencies/packages/$name',
            {},
          ),
      ];
      final profile = PackageDiscoveryProfile(
        pointer,
        project,
        bindings,
        ['./'],
        [],
        {'lib/': '$pointer/source_roots/0'},
      );
      final plan = Plan.validated(
        PlanVocabulary({project.id: project}),
        ['./'],
        [],
        [
          PlanNode('a', 'A', ['./'], [], [], [], 0),
        ],
        structure: StructuralConfiguration(discovery: {'workspace': profile}),
      );
      final corpus = CanonicalCorpus.fromAdmitted(
        {'good/lib/a.dart'},
        completedScopes: ['./'],
        packageSearches: {
          'workspace': PackageSearchEvidence(
            {
              for (final name in ['wanted', 'good'])
                '$name/': DiscoveredPackage(
                  true,
                  {
                    if (name == 'good' || scenario != 'root-missing')
                      'lib/': SourceRootFact(
                        '$name/lib/',
                        name == 'wanted' && scenario == 'root-link'
                            ? 'symlink'
                            : 'directory',
                        canonical: '/native/$name/lib',
                        inSearch: true,
                      ),
                  },
                  mainInSearch: true,
                  mainPath: '$name/pubspec.yaml',
                ),
            },
            ['./'],
            [if (scenario == 'search-gap') 'wanted/hidden/'],
            refusals: {
              if (scenario == 'search-gap')
                'wanted/hidden/': const InputRefusal(
                  'list directory',
                  'wanted/hidden',
                  'permission denied',
                  'Restore wanted directory access.',
                ),
              'unrelated/': const InputRefusal(
                'list directory',
                'unrelated',
                'permission denied',
                'Restore unrelated access.',
              ),
            },
          ),
        },
      );
      final assessment = assignEvidence(plan, corpus.files, {});
      assessment.assessPackageDiscovery(plan, corpus, [
        if (scenario == 'source-conflict') 'wanted/lib',
      ]);
      final expected = switch (scenario) {
        'search-gap' => [
          (
            'wanted/hidden',
            pointer,
            'Cannot list directory wanted/hidden: permission denied',
          ),
        ],
        'source-conflict' => [
          (
            'wanted/lib/',
            '$pointer/source_roots/0',
            'Conflicting observations of source root wanted/lib/',
          ),
          (
            'wanted/',
            pointer,
            'Conflicting observations leave package discovery for wanted/ unproved',
          ),
        ],
        'root-link' => [
          (
            'wanted/lib/',
            '$pointer/source_roots/0',
            'Source root wanted/lib/ is a symbolic link',
          ),
        ],
        _ => [
          (
            'wanted/lib/',
            '$pointer/source_roots/0',
            'Source-root endpoint wanted/lib/ was not observed',
          ),
        ],
      };
      expect(
        assessment.unknowns.map((row) => (row['path'], row['rule_pointer'])),
        expected.map((row) => (row.$1, row.$2)),
        reason: scenario,
      );
      for (final (index, row) in assessment.unknowns.indexed) {
        expect(row['code'], 'STRUCTURE_UNAVAILABLE');
        expect(row['project_id'], 'app');
        expect(row['source_range'], isNull);
        expect(row['message'], contains(expected[index].$3), reason: scenario);
        expect(row['message'], isNot(contains('unrelated')), reason: scenario);
        expect(row['recovery_hints'], isNotEmpty, reason: scenario);
      }
      expect(assessment.violations.map((row) => (row['code'], row['path'])), [
        if (scenario == 'root-link')
          ('STRUCTURE_SOURCE_ROOT_INVALID', 'wanted/lib/'),
        if (scenario == 'root-missing')
          ('STRUCTURE_PACKAGE_MISSING', 'wanted/'),
      ], reason: scenario);
      expect(corpus.files, ['good/lib/a.dart']);
      expect(assessment.files.single['path'], 'good/lib/a.dart');
    }
  });

  test('discovery retains independent search coverage when an expected root is unresolved', () async {
    final temporary = await Directory.systemTemp.createTemp(
      'archway-search-coverage-',
    );
    final root = Directory(await temporary.resolveSymbolicLinks());
    addTearDown(() => root.delete(recursive: true));
    for (final directory in ['west', 'east', 'good/lib', 'missing', 'target']) {
      await Directory('${root.path}/$directory').create(recursive: true);
    }
    for (final directory in ['west', 'east']) {
      await Link('${root.path}/$directory/hidden').create('../target');
    }
    await Link('${root.path}/independent.dart').create('good/lib/a.dart');
    await File('${root.path}/good/lib/a.dart').writeAsString('class A {}');
    await File('${root.path}/good/pubspec.yaml').writeAsString('name: good');
    const pointer = '/structure/discovery/workspace';
    for (final expectedWest in [false, true]) {
      final bindings = ['good/', 'missing/', if (expectedWest) 'west/'];
      await File('${root.path}/architecture.yaml').writeAsString(
        jsonEncode({
          'version': 4,
          'subsystems': <Object?>[],
          'projects': [
            {
              'id': 'app',
              'adapter': 'dart',
              'package_roots': ['./'],
            },
          ],
          'scope': ['good/lib/', 'independent.dart'],
          'exclude': <Object?>[],
          'nodes': [
            {
              'id': 'a',
              'responsibility': 'A',
              'owns': ['./'],
              'public': <Object?>[],
              'allows': <Object?>[],
            },
          ],
          'external_dependencies': {
            'packages': [
              for (final binding in bindings)
                {'project': 'app', 'root': binding},
            ],
          },
          'structure': {
            'discovery': {
              'workspace': {
                'project': 'app',
                'bindings': bindings,
                'scope': ['west/', 'east/', 'good/', 'missing/'],
                'exclude': <Object?>[],
                'source_roots': ['lib/'],
              },
            },
          },
        }),
      );
      final report = await Inspection(
        startProcess:
            (
              command,
              arguments, {
              required workingDirectory,
              required environment,
            }) async =>
                throw ProcessException(command, arguments, 'Unavailable SDK'),
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(report.diagnostics, isEmpty);
      final unknowns = jsonObjects(report.payload['unknowns']);
      final discovery = unknowns
          .where(
            (row) =>
                row['rule_pointer'] == pointer &&
                (row['message']! as String).startsWith(
                  'Package discovery for ',
                ),
          )
          .toList();
      expect(discovery.map((row) => row['path']), [
        'east/hidden',
        if (expectedWest) 'west/',
      ], reason: 'expected west: $expectedWest');
      final summary = discovery.first;
      expect(summary['code'], 'STRUCTURE_UNAVAILABLE');
      expect(summary['project_id'], 'app');
      expect(summary['source_range'], isNull);
      expect(
        summary['message'],
        'Package discovery for east/ is unfinished.'
        '${expectedWest ? '' : ' Package discovery for west/ is unfinished.'}',
      );
      expect(summary['recovery_hints'], [
        'Restore complete stable package search in east/, then rerun check.',
        if (!expectedWest)
          'Restore complete stable package search in west/, then rerun check.',
      ]);
      if (expectedWest) {
        expect(
          discovery.last['message'],
          'Package discovery for west/ is unfinished.',
        );
        expect(discovery.last['recovery_hints'], [
          'Restore complete stable package search for west/, then rerun check.',
        ]);
      }
      expect(
        jsonObjects(report.payload['violations'])
            .where((row) => row['rule_pointer'] == pointer)
            .map((row) => (row['code'], row['path'])),
        [('STRUCTURE_PACKAGE_MISSING', 'missing/')],
      );
      expect(
        unknowns.map((row) => (row['code'], row['path'])),
        contains(('SOURCE_SYMLINK', 'independent.dart')),
      );
      expect(
        jsonObjects((report.payload['coverage']! as Map)['files'])
            .map((row) => row['path']),
        ['good/lib/a.dart'],
      );
      expect(report.status, 'incomplete');
    }
  });

  for (final expectedObserved in [true, false]) {
    test(
      expectedObserved
          ? 'discovery retains independent refusals across unfinished profile scopes'
          : 'discovery retains independent refusals alongside an unfinished expected package',
      () {
        const pointer = '/structure/discovery/workspace';
        final project = PlanProject('app', dartProjectFormat, ['./'], 0);
        final profile = PackageDiscoveryProfile(
          pointer,
          project,
          [
            PackageDependencyBinding(
              'west/good/',
              '/external_dependencies/packages/0',
              {},
            ),
          ],
          ['west/', 'west/nested/', 'east/', 'bare/', 'complete/'],
          [],
          {'lib/': '$pointer/source_roots/0'},
        );
        final plan = Plan.validated(
          PlanVocabulary({project.id: project}),
          ['./'],
          [],
          [
            PlanNode('a', 'A', ['./'], [], [], [], 0),
          ],
          structure: StructuralConfiguration(discovery: {'workspace': profile}),
        );
        final corpus = CanonicalCorpus.fromAdmitted(
          {'west/good/lib/a.dart'},
          completedScopes: ['./'],
          packageSearches: {
            'workspace': PackageSearchEvidence(
              {
                'west/good/': DiscoveredPackage(
                  expectedObserved,
                  {
                    'lib/': const SourceRootFact(
                      'west/good/lib/',
                      'directory',
                      canonical: '/native/west/good/lib',
                      inSearch: true,
                    ),
                  },
                  mainInSearch: true,
                  mainPath: 'west/good/pubspec.yaml',
                ),
              },
              ['./'],
              [
                'west/nested/denied/',
                'east/denied/',
                'bare/unfinished/',
                'outside/denied/',
                if (!expectedObserved) 'west/good/hidden/',
              ],
              refusals: {
                if (!expectedObserved)
                  'west/good/hidden/': const InputRefusal(
                    'list directory',
                    'west/good/hidden',
                    'permission denied',
                    'Restore expected package access.',
                  ),
                'east/denied/': const InputRefusal(
                  'resolve directory',
                  'east/denied',
                  'symbolic link loop',
                  'Repair the east link loop.',
                ),
                'outside/denied/': const InputRefusal(
                  'list directory',
                  'outside/denied',
                  'permission denied',
                  'Restore outside access.',
                ),
                'west/nested/denied/': const InputRefusal(
                  'list directory',
                  'west/nested/denied',
                  'permission denied',
                  'Restore west directory access.',
                ),
                'complete/stale/': const InputRefusal(
                  'list directory',
                  'complete/stale',
                  'permission denied',
                  'Restore stale access.',
                ),
              },
            ),
          },
        );
        final assessment = assignEvidence(plan, corpus.files, {});
        final files = jsonEncode(assessment.files.toList());
        assessment.assessPackageDiscovery(plan, corpus, []);

        expect(assessment.unknowns, hasLength(expectedObserved ? 1 : 2));
        final diagnostic = assessment.unknowns.first;
        expect(diagnostic['code'], 'STRUCTURE_UNAVAILABLE');
        expect(diagnostic['path'], 'west/nested/denied');
        expect(diagnostic['project_id'], 'app');
        expect(diagnostic['rule_pointer'], pointer);
        expect(diagnostic['source_range'], isNull);
        expect(
          diagnostic['message'],
          'Package discovery for west/ is unfinished. '
          'Package discovery for west/nested/ is unfinished. '
          'Package discovery for east/ is unfinished. '
          'Package discovery for bare/ is unfinished. '
          'Cannot resolve directory east/denied: symbolic link loop. '
          'Cannot list directory west/nested/denied: permission denied.',
        );
        expect(diagnostic['recovery_hints'], [
          'Repair the east link loop.',
          'Restore west directory access.',
          'Restore complete stable package search in bare/, then rerun check.',
        ]);
        if (!expectedObserved) {
          final expectedPackage = assessment.unknowns.last;
          expect(expectedPackage['code'], 'STRUCTURE_UNAVAILABLE');
          expect(expectedPackage['path'], 'west/good/');
          expect(expectedPackage['project_id'], 'app');
          expect(expectedPackage['rule_pointer'], pointer);
          expect(expectedPackage['source_range'], isNull);
          expect(
            expectedPackage['message'],
            'Package discovery for west/good/ is unfinished. '
            'Cannot list directory west/good/hidden: permission denied.',
          );
          expect(expectedPackage['recovery_hints'], [
            'Restore expected package access.',
          ]);
        }
        expect(assessment.violations, isEmpty);
        expect(corpus.files, ['west/good/lib/a.dart']);
        expect(jsonEncode(assessment.files.toList()), files);
      },
    );
  }

  test('discovery retains distinct native refusals in one normalized domain', () {
    for (final expectedObserved in [true, false]) {
      const pointer = '/structure/discovery/workspace';
      final project = PlanProject('app', dartProjectFormat, ['./'], 0);
      final profile = PackageDiscoveryProfile(
        pointer,
        project,
        [
          PackageDependencyBinding(
            'café/',
            '/external_dependencies/packages/0',
            {},
          ),
        ],
        ['./'],
        [],
        {'lib/': '$pointer/source_roots/0'},
      );
      final plan = Plan.validated(
        PlanVocabulary({project.id: project}),
        ['./'],
        [],
        [
          PlanNode('a', 'A', ['./'], [], [], [], 0),
        ],
        structure: StructuralConfiguration(discovery: {'workspace': profile}),
      );
      final corpus = CanonicalCorpus.fromAdmitted(
        {'peer/a.dart'},
        completedScopes: ['./'],
        packageSearches: {
          'workspace': PackageSearchEvidence(
            {
              if (expectedObserved)
                'café/': DiscoveredPackage(
                  true,
                  {
                    'lib/': const SourceRootFact(
                      'café/lib/',
                      'directory',
                      canonical: '/native/café/lib',
                      inSearch: true,
                    ),
                  },
                  mainInSearch: true,
                  mainPath: 'café/pubspec.yaml',
                ),
            },
            ['./'],
            ['café/'],
            // Finite supplied evidence preserves two native spellings even on
            // filesystems that cannot represent both entries simultaneously.
            refusals: const {
              'cafe\u0341': InputRefusal(
                'validate physical spelling',
                'file:///native/cafe%CD%81',
                'the physical spelling is not representable',
                'Rename cafe\\u0341 to a portable NFC spelling, then rerun check.',
              ),
              'cafe\u0301': InputRefusal(
                'validate physical spelling',
                'file:///native/cafe%CC%81',
                'the physical spelling is not representable',
                'Rename cafe\\u0301 to a portable NFC spelling, then rerun check.',
              ),
              'cafe\u0301/': InputRefusal(
                'validate physical spelling',
                'file:///native/cafe%CC%81',
                'the physical spelling is not representable',
                'Rename cafe\\u0301 to a portable NFC spelling, then rerun check.',
              ),
            },
          ),
        },
      );
      final assessment = assignEvidence(plan, corpus.files, {});
      final files = jsonEncode(assessment.files.toList());
      assessment.assessPackageDiscovery(plan, corpus, []);
      final diagnostic = assessment.unknowns.single;
      expect(diagnostic['code'], 'STRUCTURE_UNAVAILABLE');
      expect(diagnostic['path'], expectedObserved ? 'café' : 'café/');
      expect(diagnostic['project_id'], 'app');
      expect(diagnostic['rule_pointer'], pointer);
      expect(diagnostic['source_range'], isNull);
      expect(
        diagnostic['message'],
        'Package discovery for ${expectedObserved ? './' : 'café/'} is unfinished. '
        'Cannot validate physical spelling file:///native/cafe%CC%81: '
        'the physical spelling is not representable. '
        'Cannot validate physical spelling file:///native/cafe%CD%81: '
        'the physical spelling is not representable.',
      );
      expect(diagnostic['recovery_hints'], [
        'Rename cafe\\u0301 to a portable NFC spelling, then rerun check.',
        'Rename cafe\\u0341 to a portable NFC spelling, then rerun check.',
      ]);
      expect(assessment.violations, isEmpty);
      expect(corpus.files, ['peer/a.dart']);
      expect(jsonEncode(assessment.files.toList()), files);
    }
  });

  test('pure package membership preserves the corpus and assignments across evidence scenarios', () {
    for (final scenario in [
      'unfinished',
      'unproved',
      'partition',
      'source-conflict',
      'known-ambiguity',
      'native-main-conflict',
    ]) {
      final partition = scenario == 'partition';
      final outer = PlanProject('outer', dartProjectFormat, ['./'], 0);
      final inner = partition
          ? PlanProject('inner', dartProjectFormat, ['inner/'], 1)
          : outer;
      final bindings = [
        PackageDependencyBinding('./', '/external_dependencies/packages/0', {}),
        PackageDependencyBinding(
          'inner/',
          '/external_dependencies/packages/1',
          {},
        ),
        if (scenario == 'known-ambiguity')
          PackageDependencyBinding(
            'inner/lib/',
            '/external_dependencies/packages/2',
            {},
          ),
      ];
      PackageDiscoveryProfile profile(
        String id,
        PlanProject project,
        List<PackageDependencyBinding> selected,
      ) => PackageDiscoveryProfile(
        '/structure/discovery/$id',
        project,
        selected,
        ['./'],
        [],
        {'./': '/structure/discovery/$id/source_roots/0'},
        membership: PackageMembershipSelection(
          '/structure/discovery/$id/membership',
          sourceRoots: ['./'],
        ),
      );
      final profiles = partition
          ? {
              'outer': profile('outer', outer, [bindings[0]]),
              'inner': profile('inner', inner, [bindings[1]]),
            }
          : {
              'outer': profile(
                'outer',
                outer,
                scenario == 'native-main-conflict'
                    ? [bindings.first]
                    : bindings,
              ),
            };
      DiscoveredPackage package(String path, String? canonical) =>
          DiscoveredPackage(true, {
            './': SourceRootFact(
              path,
              'directory',
              canonical: canonical,
              endpoint: canonical != null,
              inSearch: true,
            ),
          }, mainInSearch: true);
      final corpus = CanonicalCorpus.fromAdmitted(
        {'inner/lib/a.dart'},
        completedScopes: ['./'],
        packageSearches: {
          for (final entry in profiles.entries)
            entry.key: PackageSearchEvidence(
              {
                for (final binding in entry.value.bindings)
                  binding.root: package(
                    binding.root,
                    binding.root == './'
                        ? (scenario == 'unproved' ? null : '/native')
                        : (binding.root == 'inner/' &&
                                  (partition ||
                                      scenario == 'source-conflict' ||
                                      scenario == 'known-ambiguity')
                              ? '/native/inner'
                              : null),
                  ),
              },
              ['./'],
              [],
            ),
        },
      );
      final plan = Plan.validated(
        PlanVocabulary({
          for (final project in partition ? [outer, inner] : [outer])
            project.id: project,
        }),
        ['./'],
        [],
        [
          PlanNode('a', 'A', ['./'], [], [], [], 0),
        ],
        structure: StructuralConfiguration(discovery: profiles),
      );
      final evidence = <String, ProjectEvidence>{};
      for (final project in plan.projects) {
        evidence[project.id] = ProjectEvidence(
          ProjectRequest(
            const RepositorySelection('/native'),
            project,
            corpus.sourceViews([project.format])[project.format]!,
            adapterLabel: dartProjectFormat.adapterLabel,
            repeatedEvidenceCode: 'DART_ANALYSIS_FAILED',
            contextDescriptorRecovery: 'Repair the context roots, options, package configuration and SDK so repeated admissions of this context agree, then rerun check.',
            contextMembershipRecovery: 'Repair analyzer inclusion, exclusion and source inventory so repeated admissions of this context agree, then rerun check.',
          ),
          [
            ContextAdmission(
              project.id,
              {'root': './'},
              [SourceCell('inner/lib/a.dart', project.id)],
            ),
          ],
          [],
          [],
          discoveryComplete: true,
          declarations: {
            for (final binding in bindings)
              binding.root: PackageDeclarationRoot(
                {},
                canonicalDirectory: binding.root == './'
                    ? '/native'
                    : '/native/inner',
                mainManifest: (
                  canonical: binding.root == './'
                      ? '/native/pubspec.yaml'
                      : '/native/inner/pubspec.yaml',
                  path: null,
                ),
                mainPath: scenario == 'native-main-conflict' ? 'MAIN' : null,
                mainFact: const PackageMainFact('valid', 'actual', 'valid'),
              ),
          },
        );
      }
      final assessment = assignEvidence(plan, corpus.files, evidence);
      final before = assessment.files.toList();
      assessment.assessPackageMembership(
        plan,
        corpus,
        evidence,
        {},
        switch (scenario) {
          'source-conflict' => ['inner/lib/a.dart'],
          'native-main-conflict' => ['MAIN'],
          _ => [],
        },
      );
      expect(
        assessment.violations.map(
          (row) => (
            row['code'],
            row['path'],
            row['rule_pointer'],
            row['project_id'],
            row['source_range'],
          ),
        ),
        scenario == 'known-ambiguity'
            ? [
                (
                  'STRUCTURE_MEMBERSHIP_AMBIGUOUS',
                  'inner/lib/a.dart',
                  '/structure/discovery/outer/membership',
                  'outer',
                  null,
                ),
              ]
            : <Object?>[],
        reason: scenario,
      );
      expect(
        assessment.unknowns.map(
          (row) => (
            row['code'],
            row['path'],
            row['rule_pointer'],
            row['project_id'],
            row['source_range'],
          ),
        ),
        partition || scenario == 'known-ambiguity'
            ? <Object?>[]
            : [
                (
                  'STRUCTURE_UNAVAILABLE',
                  'inner/lib/a.dart',
                  '/structure/discovery/outer/membership',
                  'outer',
                  null,
                ),
              ],
        reason: scenario,
      );
      if (!partition && scenario != 'known-ambiguity') {
        final unknown = assessment.unknowns.single;
        expect(
          unknown['message'],
          contains(switch (scenario) {
            'source-conflict' =>
              'Conflicting observations of source inner/lib/a.dart',
            'native-main-conflict' => 'Conflicting observations of MAIN MAIN',
            'unproved' => 'Source-root endpoint ./ is unproved',
            _ => 'Source-root endpoint inner/ is unproved',
          }),
          reason: scenario,
        );
        expect(unknown['recovery_hints'], isNotEmpty, reason: scenario);
      }
      if (scenario == 'native-main-conflict') {
        assessment.assessPackageMains(plan, corpus, evidence, ['MAIN']);
        final mainUnknowns = assessment.unknowns
            .where((row) => row['rule_pointer'] == '/structure/discovery/outer')
            .toList();
        expect(
          mainUnknowns.map(
            (row) => (row['code'], row['path'], row['project_id']),
          ),
          [
            ('STRUCTURE_UNAVAILABLE', './', 'outer'),
            ('STRUCTURE_UNAVAILABLE', 'MAIN', 'outer'),
          ],
        );
        for (final row in mainUnknowns) {
          expect(
            row['message'],
            contains('Conflicting observations of MAIN MAIN'),
          );
          expect(row['recovery_hints'], isNotEmpty);
        }
      }
      expect(assessment.files.toList(), before, reason: scenario);
      expect(corpus.files, ['inner/lib/a.dart']);
    }
  });
}
