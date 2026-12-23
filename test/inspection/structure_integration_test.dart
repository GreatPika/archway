import 'package:archway/src/inspection/inspection_adapter_binding.dart';
// Native Inspection and finite Assessment proofs require their explicit boundary types; a barrel would obscure the separate proof claims.
// ignore_for_file: number-of-imports

import 'package:archway/src/adapters/dart/dart_adapter.dart';

import 'dart:convert';
import 'dart:io';

import 'package:archway/src/inspection/inspection.dart';
import 'package:archway/src/core/assessment/assessment.dart';
import 'package:archway/src/adapters/dart/project_format.dart';
import 'package:archway/src/core/assessment/input_observation.dart';
import 'package:archway/src/core/assessment/project_evidence.dart';
import 'package:archway/src/core/assessment/report.dart';
import 'package:archway/src/core/plan/plan.dart';
import 'package:archway/src/core/plan/policy_definition.dart';
import 'package:test/test.dart';

import '../support/dart_fixture.dart' show dartFixture;
import '../support/json_values.dart';

// Exercise all configured structural families against one real tree and
// inspect the combined report after each policy or filesystem mutation.
// ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code, maintainability-index
void main() {
  test('selected nonportable MAINs retain distinct safe resources', () {
    for (final canonical in [true, false]) {
      final project = PlanProject('app', dartProjectFormat, ['./'], 0);
      final plan = Plan.validated(
        PlanVocabulary({project.id: project}),
        ['peer/'],
        [],
        [
          PlanNode('peer', 'Peer', ['peer/'], [], [], [], 0),
        ],
        structure: StructuralConfiguration(
          forbiddenPaths: [
            ForbiddenPathRule('/structure/forbidden_paths/0', null, [
              ForbiddenPathSelection(
                kind: 'main',
                path: ForbiddenPathPredicate(prefix: './'),
              ),
            ]),
            ForbiddenPathRule('/structure/forbidden_paths/1', null, [
              ForbiddenPathSelection(
                kind: 'main',
                packageName: 'wanted',
                path: ForbiddenPathPredicate(exact: 'normal/pubspec.yaml'),
              ),
            ]),
            ForbiddenPathRule('/structure/forbidden_paths/2', null, [
              ForbiddenPathSelection(
                kind: 'source',
                path: ForbiddenPathPredicate(exact: 'peer/a.dart'),
              ),
            ]),
          ],
        ),
      );
      final corpus = CanonicalCorpus.fromAdmitted(
        {'peer/a.dart'},
        completedScopes: ['peer/'],
      );
      final selected = [
        for (final name in ['one', 'two'])
          SelectedPackageMain(
            'retired/$name\nname/pubspec.yaml',
            'retired/$name\nname/',
            InputObservation(
              '/native/source/../route-$name/../pubspec.yaml',
              'file',
              'file:///native/source/../route-$name/../pubspec.yaml',
              canonical
                  ? 'file:///native/retired/$name%0Aname/pubspec.yaml'
                  : null,
              name,
              'package main',
              'app',
            ),
            publicPath: null,
          ),
      ];
      final originals = [
        ...selected,
        selected.first,
        SelectedPackageMain(
          'normal/pubspec.yaml',
          'normal/',
          InputObservation(
            '/native/normal/pubspec.yaml',
            'file',
            'file:///native/normal/pubspec.yaml',
            'file:///native/normal/pubspec.yaml',
            'normal',
            'package main',
            'app',
          ),
          publicPath: 'normal/pubspec.yaml',
        ),
      ];
      final evidence = ProjectEvidence(
        ProjectRequest(
          const RepositorySelection('/native'),
          project,
          corpus.sourceViews([project.format])[project.format]!,
          adapterLabel: dartProjectFormat.adapterLabel,
          repeatedEvidenceCode: 'DART_ANALYSIS_FAILED',
          contextDescriptorRecovery: 'Repair the context roots, options, package configuration and SDK so repeated admissions of this context agree, then rerun check.',
          contextMembershipRecovery: 'Repair analyzer inclusion, exclusion and source inventory so repeated admissions of this context agree, then rerun check.',
        ),
        [],
        [],
        [],
        discoveryComplete: true,
        selectedMains: originals,
      );
      final assessment = assignEvidence(plan, corpus.files, {'app': evidence});
      assessment.assessPackageMembership(
        plan,
        corpus,
        {'app': evidence},
        {},
        [],
      );
      assessment.assessFilePlacements(plan);
      assessment.assessForbiddenPaths(
        plan,
        corpus,
        (paths: [], originalChanged: (_) => false),
        {'app': evidence},
      );
      finalizeInspectionValues(
        assessment.unknowns,
        compareInspectionDiagnostics,
      );
      final unavailable = assessment.unknowns
          .where((row) => row['rule_pointer'] == '/structure/forbidden_paths/0')
          .toList();
      expect(unavailable.map(_findingKey), [
        (
          'STRUCTURE_UNAVAILABLE',
          '/structure/forbidden_paths/0',
          null,
          'app',
          null,
        ),
        (
          'STRUCTURE_UNAVAILABLE',
          '/structure/forbidden_paths/0',
          null,
          'app',
          null,
        ),
      ], reason: 'canonical=$canonical');
      for (final name in ['one', 'two']) {
        final uri = canonical
            ? 'file:///native/retired/$name%0Aname/pubspec.yaml'
            : 'file:///native/source/../route-$name/../pubspec.yaml';
        final row = unavailable.singleWhere(
          (row) => (row['message'] as String).contains(uri),
        );
        expect(row['recovery_hints'], isNotEmpty);
        for (final text in [row['message'], ...row['recovery_hints'] as List]) {
          expect(text, contains(uri));
          expect(text, isNot(contains('\n')));
          expect(text, isNot(contains('\r')));
        }
      }
      expect(
        assessment.unknowns
            .where(
              (row) => row['rule_pointer'] == '/structure/forbidden_paths/1',
            )
            .map(_findingKey),
        [
          (
            'STRUCTURE_UNAVAILABLE',
            '/structure/forbidden_paths/1',
            'normal/pubspec.yaml',
            'app',
            null,
          ),
        ],
      );
      final normal = assessment.unknowns.singleWhere(
        (row) => row['rule_pointer'] == '/structure/forbidden_paths/1',
      );
      expect(normal['message'], contains('normal/pubspec.yaml'));
      expect(
        assessment.violations.map(_findingKey),
        unorderedEquals([
          (
            'STRUCTURE_PATH_FORBIDDEN',
            '/structure/forbidden_paths/0',
            'normal/pubspec.yaml',
            'app',
            null,
          ),
          (
            'STRUCTURE_PATH_FORBIDDEN',
            '/structure/forbidden_paths/2',
            'peer/a.dart',
            null,
            null,
          ),
        ]),
      );
      expect(evidence.selectedMains.map((row) => row.path), [
        'retired/one\nname/pubspec.yaml',
        'retired/two\nname/pubspec.yaml',
        'retired/one\nname/pubspec.yaml',
        'normal/pubspec.yaml',
      ]);
      expect(corpus.files, ['peer/a.dart']);
    }
  });

  test('forbidden MAIN gaps retain the first exact logical native refusal', () {
    for (final typedDirectory in [false, true]) {
      final project = PlanProject('app', dartProjectFormat, ['./'], 0);
      final profile = PackageDiscoveryProfile(
        '/structure/discovery/workspace',
        project,
        [
          PackageDependencyBinding(
            'café/',
            '/external_dependencies/packages/0',
            {},
          ),
        ],
        ['café/'],
        [],
        {'lib/': '/structure/discovery/workspace/source_roots/0'},
      );
      final plan = Plan.validated(
        PlanVocabulary({project.id: project}),
        ['peer/'],
        [],
        [
          PlanNode('peer', 'Peer', ['peer/'], [], [], [], 0),
        ],
        structure: StructuralConfiguration(
          discovery: {'workspace': profile},
          forbiddenPaths: [
            ForbiddenPathRule('/structure/forbidden_paths/0', profile, [
              ForbiddenPathSelection(
                kind: 'main',
                path: ForbiddenPathPredicate(exact: 'café/pubspec.yaml'),
              ),
            ]),
          ],
        ),
      );
      final corpus = CanonicalCorpus.fromAdmitted(
        {'peer/a.dart'},
        completedScopes: ['peer/'],
        packageSearches: {
          'workspace': PackageSearchEvidence(
            {},
            [],
            [typedDirectory ? 'café/' : 'café'],
            refusals: const {
              'cafe\u0341/': InputRefusal(
                'list directory',
                'file:///native/cafe%CD%81',
                'permission denied',
                'Restore access to cafe\\u0341.',
              ),
              'cafe\u0341': InputRefusal(
                'validate physical spelling',
                'file:///native/cafe%CD%81',
                'the physical spelling is not representable',
                'Rename cafe\\u0341 to a portable NFC spelling.',
              ),
              'cafe\u0301/': InputRefusal(
                'list directory',
                'file:///native/cafe%CC%81',
                'permission denied',
                'Restore access to cafe\\u0301.',
              ),
              'cafe\u0301': InputRefusal(
                'validate physical spelling',
                'file:///native/cafe%CC%81',
                'the physical spelling is not representable',
                'Rename cafe\\u0301 to a portable NFC spelling.',
              ),
            },
          ),
        },
      );
      final assessment = assignEvidence(plan, corpus.files, {});
      final files = jsonEncode(assessment.files.toList());
      assessment.assessPackageMembership(plan, corpus, {}, {}, []);
      assessment.assessFilePlacements(plan);
      assessment.assessForbiddenPaths(plan, corpus, (
        paths: <String>[],
        originalChanged: (_) => false,
      ), {});
      final row = assessment.unknowns.single;
      expect(row['code'], 'STRUCTURE_UNAVAILABLE');
      expect(row['rule_pointer'], '/structure/forbidden_paths/0');
      expect(row['path'], 'café/');
      expect(row['project_id'], 'app');
      expect(row['source_range'], isNull);
      expect(
        row['message'],
        'Configured current path assertion at /structure/forbidden_paths/0. '
        'MAIN search at café/ is unfinished. '
        '${typedDirectory ? 'Cannot list directory file:///native/cafe%CC%81: permission denied.' : 'Cannot validate physical spelling file:///native/cafe%CC%81: the physical spelling is not representable.'}',
      );
      expect(row['recovery_hints'], [
        typedDirectory
            ? 'Restore access to cafe\\u0301.'
            : 'Rename cafe\\u0301 to a portable NFC spelling.',
      ]);
      expect(assessment.violations, isEmpty);
      expect(corpus.files, ['peer/a.dart']);
      expect(jsonEncode(assessment.files.toList()), files);
    }
  });

  test('finite structural proofs retain exact source and MAIN causes with decisive peers', () {
    for (final scenario in [
      'unsafe-gap',
      'same-domain',
      'main-projects',
      'source-refused',
      'main-unavailable',
      'main-conflict',
      'cancelled',
    ]) {
      final project = PlanProject('app', dartProjectFormat, ['./'], 0);
      final binding = PackageDependencyBinding(
        'pkg/',
        '/external_dependencies/packages/0',
        {},
      );
      final profile = PackageDiscoveryProfile(
        '/structure/discovery/workspace',
        project,
        [binding],
        ['pkg/'],
        [],
        {'lib/': '/structure/discovery/workspace/source_roots/0'},
      );
      final next = PlanProject('next', dartProjectFormat, ['./'], 1);
      final profiles = {
        'workspace': profile,
        if (scenario == 'main-projects')
          'next': PackageDiscoveryProfile(
            '/structure/discovery/next',
            next,
            [binding],
            ['pkg/'],
            [],
            {'lib/': '/structure/discovery/next/source_roots/0'},
          ),
      };
      final plan = Plan.validated(
        PlanVocabulary({
          for (final project in [
            project,
            if (scenario == 'main-projects') next,
          ])
            project.id: project,
        }),
        scenario == 'same-domain'
            ? ['lib/a.dart', 'lib/b.dart', 'peer/']
            : ['lib/', 'peer/'],
        [],
        [
          PlanNode(
            'a',
            'A',
            scenario == 'unsafe-gap' ? ['peer/'] : ['lib/', 'peer/'],
            [],
            [],
            [],
            0,
          ),
          if (scenario == 'unsafe-gap')
            PlanNode('b', 'B', ['lib/'], [], [], [], 1),
        ],
        structure: StructuralConfiguration(
          discovery: profiles,
          occupiedNodes: {
            if (scenario == 'unsafe-gap') 'b': '/structure/occupancy/nodes/0',
          },
          forbiddenPaths: [
            ForbiddenPathRule('/structure/forbidden_paths/0', null, [
              ForbiddenPathSelection(
                kind: 'source',
                path: ForbiddenPathPredicate(prefix: 'lib/'),
              ),
            ]),
            ForbiddenPathRule('/structure/forbidden_paths/1', profile, [
              ForbiddenPathSelection(
                kind: 'main',
                packageName: 'wanted',
                path: ForbiddenPathPredicate(exact: 'pkg/pubspec.yaml'),
              ),
            ]),
            ForbiddenPathRule('/structure/forbidden_paths/2', null, [
              ForbiddenPathSelection(
                kind: 'main',
                path: ForbiddenPathPredicate(exact: 'pkg/pubspec.yaml'),
              ),
            ]),
            ForbiddenPathRule('/structure/forbidden_paths/3', null, [
              ForbiddenPathSelection(
                kind: 'source',
                path: ForbiddenPathPredicate(exact: 'peer/a.dart'),
              ),
            ]),
          ],
        ),
      );
      final corpus = CanonicalCorpus.fromAdmitted(
        {'peer/a.dart'},
        completedScopes: ['peer/'],
        sourceGaps: [
          if (scenario == 'source-refused') 'lib/refused',
          if (scenario == 'unsafe-gap') ...[
            'lib/bad\n.dart',
            'lib/other\n.dart',
          ],
          if (scenario == 'same-domain') 'lib/',
        ],
        sourceRefusals: {
          if (scenario == 'unsafe-gap')
            for (final name in ['bad', 'other'])
              'lib/$name\n.dart': InputRefusal(
                'validate physical spelling',
                'file:///native/lib/$name%0A.dart',
                'nonportable physical spelling',
                'Use a portable filename and run check again.',
              ),
          if (scenario == 'same-domain')
            'lib/': const InputRefusal(
              'list directory',
              'lib',
              'permission denied',
              'Restore lib access.',
            ),
          if (scenario == 'source-refused')
            'lib/refused': const InputRefusal(
              'list directory',
              'file:///native/lib/refused',
              'permission denied',
              'Restore source directory access.',
            ),
        },
        traversalCancelled: scenario == 'cancelled',
        packageSearches: {
          for (final id in profiles.keys)
            id: PackageSearchEvidence(
              {
                if (scenario != 'cancelled')
                  'pkg/': DiscoveredPackage(
                    true,
                    {
                      'lib/': const SourceRootFact(
                        'pkg/lib/',
                        'directory',
                        canonical: '/native/pkg/lib',
                        inSearch: true,
                      ),
                    },
                    mainInSearch: true,
                    mainPath: 'pkg/pubspec.yaml',
                  ),
              },
              scenario == 'cancelled' ? [] : ['pkg/'],
              [if (scenario == 'unsafe-gap') 'pkg/bad\n/'],
              refusals: {
                if (scenario == 'unsafe-gap')
                  'pkg/bad\n/': const InputRefusal(
                    'validate physical spelling',
                    'file:///native/pkg/bad%0A',
                    'nonportable physical spelling',
                    'Use a portable directory name and run check again.',
                  ),
              },
            ),
        },
      );
      if (scenario == 'unsafe-gap') {
        for (final refusal in [
          ...corpus.sourceRefusals.values,
          ...corpus.packageSearches['workspace']!.refusals.values,
        ]) {
          expect(refusal.message, isNot(contains('\n')));
          expect(refusal.message, contains('%0A'));
        }
      }
      final assessment = assignEvidence(plan, corpus.files, {});
      if (scenario == 'unsafe-gap') {
        assessment.assessPackageDiscovery(plan, corpus, []);
      }
      assessment.assessPackageMembership(plan, corpus, {}, {}, []);
      assessment.assessFilePlacements(plan);
      final conflicts = [
        if (['main-conflict', 'main-projects'].contains(scenario))
          'pkg/pubspec.yaml',
        if (scenario == 'same-domain') 'lib/a.dart',
      ];
      assessment.assessOccupancy(plan, corpus, conflicts);
      assessment.assessForbiddenPaths(plan, corpus, (
        paths: conflicts,
        originalChanged: (_) => false,
      ), {});
      finalizeInspectionValues(
        assessment.unknowns,
        compareInspectionDiagnostics,
      );
      final expected = switch (scenario) {
        'unsafe-gap' => [
          (1, 'pkg/pubspec.yaml', 'app'),
          (0, null, null),
          (0, null, null),
        ],
        'same-domain' => [
          (1, 'pkg/pubspec.yaml', 'app'),
          (0, 'lib/a.dart', null),
          (0, 'lib/b.dart', null),
        ],
        'main-projects' => [
          (1, 'pkg/pubspec.yaml', 'app'),
          (2, 'pkg/pubspec.yaml', 'app'),
          (1, 'pkg/pubspec.yaml/', 'app'),
          (2, 'pkg/pubspec.yaml/', 'app'),
          (2, 'pkg/pubspec.yaml', 'next'),
          (2, 'pkg/pubspec.yaml/', 'next'),
        ],
        'cancelled' => [
          (0, 'lib/', null),
          (1, 'pkg/', 'app'),
          (2, 'pkg/', 'app'),
        ],
        'main-conflict' => [
          (1, 'pkg/pubspec.yaml', 'app'),
          (2, 'pkg/pubspec.yaml', 'app'),
          (1, 'pkg/pubspec.yaml/', 'app'),
          (2, 'pkg/pubspec.yaml/', 'app'),
        ],
        'source-refused' => [
          (1, 'pkg/pubspec.yaml', 'app'),
          (0, 'lib/refused/', null),
        ],
        _ => [(1, 'pkg/pubspec.yaml', 'app')],
      };
      expect(
        assessment.unknowns
            .where(
              (row) => (row['rule_pointer'] as String).startsWith(
                '/structure/forbidden_paths/',
              ),
            )
            .map(_findingKey),
        unorderedEquals([
          for (final (index, path, project) in expected)
            (
              'STRUCTURE_UNAVAILABLE',
              '/structure/forbidden_paths/$index',
              path,
              project,
              null,
            ),
        ]),
        reason: scenario,
      );
      expect(
        assessment.violations.map(_findingKey),
        unorderedEquals([
          (
            'STRUCTURE_PATH_FORBIDDEN',
            '/structure/forbidden_paths/3',
            'peer/a.dart',
            null,
            null,
          ),
          if (![
            'main-conflict',
            'main-projects',
            'cancelled',
          ].contains(scenario))
            (
              'STRUCTURE_PATH_FORBIDDEN',
              '/structure/forbidden_paths/2',
              'pkg/pubspec.yaml',
              'app',
              null,
            ),
        ]),
        reason: scenario,
      );
      for (final row in assessment.unknowns) {
        expect(row['recovery_hints'], isNotEmpty, reason: scenario);
        expect(
          row['message'],
          contains(switch (scenario) {
            'main-conflict' || 'main-projects' => 'Conflicting observations',
            'unsafe-gap' when row['project_id'] == null =>
              'file:///native/lib/',
            'unsafe-gap'
                when row['rule_pointer'] == '/structure/discovery/workspace' =>
              'file:///native/pkg/bad%0A',
            'same-domain' when row['project_id'] == null =>
              'Cannot list directory lib: permission denied',
            'cancelled' => 'Cancelled traversal',
            'source-refused' when row['project_id'] == null => 'Cannot list directory file:///native/lib/refused: permission denied',
            _ => 'package.name',
          }),
          reason: scenario,
        );
      }
      expect(conflicts, [
        if (['main-conflict', 'main-projects'].contains(scenario))
          'pkg/pubspec.yaml',
        if (scenario == 'same-domain') 'lib/a.dart',
      ]);
      if (scenario == 'unsafe-gap') {
        final discovery = assessment.unknowns.singleWhere(
          (row) => row['rule_pointer'] == '/structure/discovery/workspace',
        );
        expect(_findingKey(discovery), (
          'STRUCTURE_UNAVAILABLE',
          '/structure/discovery/workspace',
          null,
          'app',
          null,
        ));
        expect(discovery['message'], isNot(contains('\n')));
        expect(discovery['recovery_hints'], [
          'Use a portable directory name and run check again.',
        ]);
        expect(corpus.sourceGaps, ['lib/bad\n.dart', 'lib/other\n.dart']);
        expect(corpus.packageSearches['workspace']!.gaps, ['pkg/bad\n/']);
        final rows = assessment.unknowns
            .where((row) => row['project_id'] == null)
            .toList();
        expect(rows.length, 3);
        expect(
          rows
              .where(
                (row) => row['rule_pointer'] == '/structure/occupancy/nodes/0',
              )
              .map(_findingKey),
          [
            (
              'STRUCTURE_UNAVAILABLE',
              '/structure/occupancy/nodes/0',
              null,
              null,
              null,
            ),
          ],
        );
        for (final row in rows) {
          expect(row['path'], isNull);
          expect(row['source_range'], isNull);
          expect(row['message'], isNot(contains('\n')));
          expect(row['message'], isNot(contains('\r')));
          expect(row['message'], isNot(contains('lib/bad.dart')));
          expect(row['recovery_hints'], [
            'Use a portable filename and run check again.',
          ]);
        }
        final forbidden = rows
            .where(
              (row) => row['rule_pointer'] == '/structure/forbidden_paths/0',
            )
            .toList();
        expect(
          forbidden.any(
            (row) => (row['message'] as String).contains(
              'file:///native/lib/bad%0A.dart',
            ),
          ),
          isTrue,
        );
        expect(
          forbidden.any(
            (row) => (row['message'] as String).contains(
              'file:///native/lib/other%0A.dart',
            ),
          ),
          isTrue,
        );
      }
      expect(corpus.files, ['peer/a.dart']);
      expect(assessment.files.single['path'], 'peer/a.dart');
    }
  });

  test('complete configured structure executes every selected family on a real tree', () async {
    final root = await dartFixture(main: 'class Replaced {}');
    await Directory('${root.path}/lib').delete(recursive: true);
    const current = [
      'lib/zone/service/one/a.dart',
      'lib/zone/service/two/b.dart',
      'lib/zone/optional/service/solo/c.dart',
      'lib/tree/deep/tail.dart',
      'lib/fixture/native.dart',
      'lib/generated/generated.dart',
      'lib/entry.dart',
      'lib/fixture.dart',
      'top/plain.dart',
    ];
    for (final path in current) {
      await File('${root.path}/$path').create(recursive: true);
      await File('${root.path}/$path').writeAsString('class Source {}');
    }
    final manifest = File('${root.path}/pubspec.yaml');
    await manifest.writeAsString(
      'name: fixture\nenvironment:\n  sdk: ">=3.13.0 <4.0.0"\ndependencies:\n  marker: any\n',
    );
    const groupPointer =
        '/structure/discovery/workspace/membership/placements/0';
    final coordinate = {
      'format': {
        'first': ['a-z'],
        'rest': ['a-z'],
      },
      'forbidden': ['reserved'],
    };
    final policy = <String, Object?>{
      'version': 4,
      'subsystems': <Object?>[],
      'projects': [
        {
          'id': 'app',
          'adapter': 'dart',
          'package_roots': ['./'],
        },
      ],
      'scope': ['lib/', 'top/'],
      'exclude': ['lib/excluded/'],
      'nodes': [
        {
          'id': 'a',
          'responsibility': 'A',
          'owns': [
            'lib/zone/service/one/',
            'lib/zone/optional/',
            'lib/tree/',
            'lib/fixture/',
            'lib/generated/',
            'lib/entry.dart',
            'lib/fixture.dart',
            'top/',
          ],
          'public': ['lib/fixture.dart'],
          'allows': <Object?>[],
          'routes': ['area', 'tree', 'native', 'generated', 'entry', 'top'],
        },
        {
          'id': 'b',
          'responsibility': 'B',
          'owns': ['lib/zone/service/two/'],
          'public': <Object?>[],
          'allows': <Object?>[],
          'routes': ['area'],
        },
      ],
      'external_dependencies': {
        'packages': [
          {'project': 'app', 'root': './'},
        ],
      },
      'structure': {
        'occupancy': {
          'nodes': ['a', 'b'],
          'owns': ['a', 'b'],
        },
        'routes': {
          'area': {
            'template': '{zone}/{optional}/{role}/{leaf}/',
            'match': 'parent',
            'coordinates': {
              'zone': coordinate,
              'optional': coordinate,
              'role': coordinate,
              'leaf': coordinate,
            },
            'leaf': 'leaf',
            'shapes': {
              'normal': {
                'required': ['zone', 'role'],
                'optional': ['optional', 'leaf'],
                'absent': <Object?>[],
              },
            },
            'allowed_tuples': [
              {'zone': 'zone', 'role': 'service', 'leaf': 'one'},
              {'zone': 'zone', 'role': 'service', 'leaf': 'two'},
              {
                'zone': 'zone',
                'optional': 'optional',
                'role': 'service',
                'leaf': 'solo',
              },
            ],
          },
          'tree': {'path': 'tree/', 'match': 'subtree'},
          'native': {
            'template': '{package.name}/',
            'match': 'parent',
            'coordinates': <String, Object?>{},
            'shapes': {
              'empty': {
                'required': <Object?>[],
                'optional': <Object?>[],
                'absent': <Object?>[],
              },
            },
          },
          'generated': {'path': 'generated/', 'match': 'parent'},
          'entry': {'path': './', 'match': 'parent'},
          'top': {'path': 'top/', 'match': 'parent'},
        },
        'discovery': {
          'workspace': {
            'project': 'app',
            'bindings': ['./'],
            'scope': ['./'],
            'exclude': ['.dart_tool/'],
            'source_roots': ['lib/', 'top/'],
            'name_format': {
              'first': ['a-z'],
              'rest': ['a-z', '_'],
            },
            'forbidden_names': ['reserved'],
            'membership': {
              'singular': true,
              'non_role': ['./'],
              'exclude': ['lib/excluded/'],
              'contains_owners': [
                {'root': './', 'owner': 'a'},
                {'root': './', 'owner': 'b'},
              ],
              'declaration_presence': [
                {
                  'root': './',
                  'owner': 'a',
                  'main_required': ['marker'],
                },
              ],
              'placements': [
                {
                  'root': './',
                  'rows': [
                    {
                      'owner': 'a',
                      'route': 'area',
                      'source_root': 'lib/',
                      'shape': 'normal',
                      'coordinates': {
                        'zone': 'zone',
                        'role': 'service',
                        'leaf': 'one',
                      },
                      'occupied': true,
                    },
                    {
                      'owner': 'b',
                      'route': 'area',
                      'source_root': 'lib/',
                      'shape': 'normal',
                      'coordinates': {
                        'zone': 'zone',
                        'role': 'service',
                        'leaf': 'two',
                      },
                      'occupied': true,
                    },
                    {
                      'owner': 'a',
                      'route': 'area',
                      'source_root': 'lib/',
                      'shape': 'normal',
                      'coordinates': {
                        'zone': 'zone',
                        'optional': 'optional',
                        'role': 'service',
                        'leaf': 'solo',
                      },
                      'occupied': true,
                    },
                    {
                      'owner': 'a',
                      'route': 'tree',
                      'source_root': 'lib/',
                      'occupied': true,
                    },
                    {
                      'owner': 'a',
                      'route': 'native',
                      'source_root': 'lib/',
                      'shape': 'empty',
                      'coordinates': <String, Object?>{},
                      'occupied': true,
                    },
                    {
                      'owner': 'a',
                      'route': 'generated',
                      'source_root': 'lib/',
                      'occupied': true,
                    },
                    {'owner': 'a', 'route': 'top', 'occupied': true},
                    {
                      'owner': 'a',
                      'route': 'entry',
                      'source_root': 'lib/',
                      'special_path': 'entry.dart',
                    },
                    {
                      'owner': 'a',
                      'route': 'entry',
                      'source_root': 'lib/',
                      'special_template': '{package.name}.dart',
                    },
                  ],
                  'leaf_exceptions': [
                    {
                      'owner': 'a',
                      'route': 'area',
                      'source_root': 'lib/',
                      'shape': 'normal',
                      'coordinates': {
                        'zone': 'zone',
                        'optional': 'optional',
                        'role': 'service',
                        'leaf': 'solo',
                      },
                    },
                  ],
                },
              ],
            },
          },
        },
        'required_files': [
          {
            'project': 'app',
            'root': './',
            'template': 'lib/{package.name}.dart',
            'owner': 'a',
            'public': true,
            'in_corpus': true,
            'when': {
              'has_current_owned_source': {
                'profile': 'workspace',
                'owner': 'a',
              },
            },
          },
        ],
        'forbidden_paths': [
          {
            'profile': 'workspace',
            'select': [
              {
                'kind': 'source',
                'owner': 'a',
                'root': './',
                'package_name': 'fixture',
                'route': 'area',
                'placement': '$groupPointer/rows/0',
                'path': {'exact': 'lib/zone/service/one/a.dart'},
              },
            ],
            'exempt': ['lib/zone/service/one/a.dart'],
          },
          {
            'select': [
              {
                'path': {'prefix': 'retired/'},
              },
            ],
          },
          {
            'select': [
              {
                'kind': 'source',
                'path': {
                  'prefix': 'lib/',
                  'immediate_tokens': ['blocked', 'denied'],
                  'suffix': '.dart',
                },
              },
            ],
          },
        ],
      },
    };
    final baseline = jsonEncode(policy);
    for (final (scenario, code, pointer, path, project)
        in <(String, String?, String?, String?, String?)>[
          ('occupancy-gap', null, null, null, null),
          ('required-condition-gap', null, null, null, null),
          ('required-source-gap', null, null, null, null),
          ('forbidden-main-gap', null, null, null, null),
          ('positive', null, null, null, null),
          (
            'qualified',
            'STRUCTURE_PATH_FORBIDDEN',
            '/structure/forbidden_paths/0',
            'lib/zone/service/one/a.dart',
            'app',
          ),
          (
            'extra-package',
            'STRUCTURE_PACKAGE_UNEXPECTED',
            '/structure/discovery/workspace',
            'extra/',
            'app',
          ),
          (
            'missing-package',
            'STRUCTURE_PACKAGE_MISSING',
            '/structure/discovery/workspace',
            './',
            'app',
          ),
          (
            'root-kind',
            'STRUCTURE_SOURCE_ROOT_INVALID',
            '/structure/discovery/workspace/source_roots/1',
            'top/',
            'app',
          ),
          (
            'document',
            'STRUCTURE_PACKAGE_DOCUMENT_INVALID',
            '/structure/discovery/workspace',
            'pubspec.yaml',
            'app',
          ),
          (
            'native-name',
            'STRUCTURE_PACKAGE_NAME_INVALID',
            '/structure/discovery/workspace',
            'pubspec.yaml',
            'app',
          ),
          (
            'name-format',
            'STRUCTURE_PACKAGE_NAME_FORMAT',
            '/structure/discovery/workspace/name_format',
            'pubspec.yaml',
            'app',
          ),
          (
            'name-forbidden',
            'STRUCTURE_PACKAGE_NAME_FORBIDDEN',
            '/structure/discovery/workspace/forbidden_names/0',
            'pubspec.yaml',
            'app',
          ),
          (
            'name-duplicate',
            'STRUCTURE_PACKAGE_NAME_DUPLICATE',
            '/structure/discovery/workspace',
            'extra/pubspec.yaml',
            'app',
          ),
          (
            'identity-duplicate',
            'STRUCTURE_PACKAGE_IDENTITY_DUPLICATE',
            '/structure/discovery/workspace',
            'extra/',
            'app',
          ),
          ('extra-source', 'SOURCE_UNOWNED', null, 'lib/unowned.dart', null),
          (
            'membership',
            'STRUCTURE_MEMBERSHIP_UNMAPPED',
            '/structure/discovery/workspace/membership',
            'stray.dart',
            'app',
          ),
          (
            'singular',
            'STRUCTURE_ATTRIBUTION_AMBIGUOUS',
            '/structure/discovery/workspace/membership/singular',
            './',
            'app',
          ),
          (
            'contains',
            'STRUCTURE_OWNER_MISSING',
            '/structure/discovery/workspace/membership/contains_owners/1',
            './',
            'app',
          ),
          (
            'declaration',
            'PACKAGE_DEPENDENCY_REQUIRED_MISSING',
            '/structure/discovery/workspace/membership/declaration_presence/0/main_required/0',
            'pubspec.yaml',
            'app',
          ),
          (
            'leaf-split',
            'STRUCTURE_OWNER_LEAF_INVALID',
            '$groupPointer/rows/1',
            null,
            null,
          ),
          (
            'shared-leaf-exception',
            'STRUCTURE_LEAF_EXCEPTION_UNUSED',
            '$groupPointer/leaf_exceptions/1',
            null,
            null,
          ),
          (
            'placement',
            'STRUCTURE_PLACEMENT_UNMAPPED',
            groupPointer,
            'lib/tree/deep/tail.dart',
            'app',
          ),
          (
            'placement-owner',
            'STRUCTURE_PLACEMENT_UNMAPPED',
            groupPointer,
            'lib/zone/service/one/a.dart',
            'app',
          ),
          (
            'placement-occupancy',
            'STRUCTURE_PLACEMENT_EMPTY',
            '$groupPointer/rows/5',
            'lib/generated/',
            'app',
          ),
          (
            'node-occupancy',
            'STRUCTURE_NODE_EMPTY',
            '/structure/occupancy/nodes/1',
            null,
            null,
          ),
          (
            'original-owns',
            'STRUCTURE_OWNS_EMPTY',
            '/nodes/0/owns/8',
            'lib/zone/service/one/future.dart',
            null,
          ),
          (
            'facade',
            'STRUCTURE_REQUIRED_MISSING',
            '/structure/required_files/0',
            'lib/fixture.dart',
            'app',
          ),
          (
            'facade-public',
            'STRUCTURE_REQUIRED_PUBLIC',
            '/structure/required_files/0',
            'lib/fixture.dart',
            'app',
          ),
          (
            'path',
            'STRUCTURE_PATH_FORBIDDEN',
            '/structure/forbidden_paths/2',
            'lib/blocked/plain.dart',
            null,
          ),
          (
            'unknown-OR',
            'STRUCTURE_PATH_FORBIDDEN',
            '/structure/forbidden_paths/0',
            'lib/fixture/native.dart',
            'app',
          ),
          (
            'unavailable',
            'STRUCTURE_PATH_FORBIDDEN',
            '/structure/forbidden_paths/0',
            'lib/zone/service/one/a.dart',
            'app',
          ),
        ]) {
      for (final directory in ['lib', 'top', 'extra']) {
        final dir = Directory('${root.path}/$directory');
        if (await dir.exists()) await dir.delete(recursive: true);
      }
      final stray = File('${root.path}/stray.dart');
      if (await stray.exists()) await stray.delete();
      for (final source in current) {
        await File('${root.path}/$source').create(recursive: true);
        await File('${root.path}/$source').writeAsString('class Source {}');
      }
      await manifest.writeAsString(
        'name: fixture\nenvironment:\n  sdk: ">=3.13.0 <4.0.0"\ndependencies:\n  marker: any\n',
      );
      final configured = jsonObject(jsonDecode(baseline));
      final structure = configured['structure'] as Map;
      final profile = (structure['discovery'] as Map)['workspace'] as Map;
      final member = profile['membership'] as Map;
      final nodes = configured['nodes'] as List;
      final forbidden = (structure['forbidden_paths'] as List).first as Map;
      switch (scenario) {
        case 'qualified':
          forbidden['exempt'] = <Object?>[];
        case 'extra-package' || 'name-duplicate':
          await Directory('${root.path}/extra/lib').create(recursive: true);
          await Directory('${root.path}/extra/top').create();
          await File('${root.path}/extra/pubspec.yaml')
              .writeAsString('name: fixture');
        case 'identity-duplicate':
          await Link('${root.path}/extra').create(root.path);
        case 'missing-package':
          await manifest.delete();
        case 'root-kind':
          await Directory('${root.path}/top').delete(recursive: true);
          await File('${root.path}/top').writeAsString('ordinary file');
        case 'document':
          await manifest.writeAsString('[not, a, map]');
        case 'native-name':
          await manifest.writeAsString('name: 42');
        case 'name-format':
          profile['name_format'] = {
            'first': ['A-Z'],
            'rest': ['A-Z'],
          };
        case 'name-forbidden':
          profile['forbidden_names'] = ['fixture'];
        case 'extra-source':
          await File('${root.path}/lib/unowned.dart')
              .writeAsString('class Unowned {}');
        case 'membership':
          member['scope'] = ['./'];
          (configured['scope'] as List).add('stray.dart');
          ((nodes.first as Map)['owns'] as List).add('stray.dart');
          await stray.writeAsString('class Stray {}');
        case 'singular':
          member['non_role'] = <Object?>[];
        case 'contains' || 'node-occupancy':
          await File('${root.path}/lib/zone/service/two/b.dart').delete();
        case 'declaration':
          await manifest.writeAsString(
            'name: fixture\nenvironment:\n  sdk: ">=3.13.0 <4.0.0"',
          );
        case 'leaf-split':
          final routes = structure['routes'] as Map;
          final area = routes['area'] as Map;
          (area['allowed_tuples'] as List).add({
            'zone': 'zone',
            'role': 'service',
          });
          final placement = (member['placements'] as List).single as Map;
          final rows = placement['rows'] as List;
          ((rows[1] as Map)['coordinates'] as Map).remove('leaf');
        case 'shared-leaf-exception':
          final placement = (member['placements'] as List).single as Map;
          (placement['leaf_exceptions'] as List).add({
            'owner': 'a',
            'route': 'area',
            'source_root': 'lib/',
            'shape': 'normal',
            'coordinates': {'zone': 'zone', 'role': 'service', 'leaf': 'one'},
          });
        case 'placement':
          ((structure['routes'] as Map)['tree'] as Map)['match'] = 'parent';
        case 'placement-owner':
          ((nodes.first as Map)['owns'] as List).remove(
            'lib/zone/service/one/',
          );
          ((nodes.last as Map)['owns'] as List).add('lib/zone/service/one/');
        case 'placement-occupancy':
          await File('${root.path}/lib/generated/generated.dart').delete();
        case 'original-owns':
          ((nodes.first as Map)['owns'] as List).add(
            'lib/zone/service/one/future.dart',
          );
        case 'facade':
          await File('${root.path}/lib/fixture.dart').delete();
        case 'facade-public':
          (nodes.first as Map)['public'] = <Object?>[];
        case 'path':
          await File('${root.path}/lib/blocked/plain.dart')
              .create(recursive: true);
        case 'unknown-OR':
          await manifest.writeAsString('[invalid, document]');
          final bans = structure['forbidden_paths'] as List;
          const nativePath = {'exact': 'lib/fixture/native.dart'};
          bans[0] = {
            'profile': 'workspace',
            'select': [
              {
                'kind': 'source',
                'route': 'native',
                'placement': '$groupPointer/rows/4',
                'path': nativePath,
              },
              {'kind': 'source', 'path': nativePath},
            ],
          };
          bans.add({
            'profile': 'workspace',
            'select': [
              {
                'kind': 'source',
                'owner': 'b',
                'route': 'native',
                'path': nativePath,
              },
            ],
          });
          bans.add({
            'profile': 'workspace',
            'select': [
              {'kind': 'source', 'route': 'native', 'path': nativePath},
            ],
          });
          bans.add({
            'profile': 'workspace',
            'select': [
              {
                'kind': 'main',
                'package_name': 'fixture',
                'path': {'exact': 'pubspec.yaml'},
              },
            ],
          });
        case 'forbidden-main-gap':
          await Directory('${root.path}/outside').create();
          await Link('${root.path}/retired').create('outside');
          (structure['forbidden_paths'] as List).add({
            'profile': 'workspace',
            'select': [
              {
                'kind': 'main',
                'path': {'prefix': 'retired/'},
              },
            ],
          });
        case 'required-condition-gap' || 'required-source-gap':
          configured['scope'] = ['lib/zone/service/two/b.dart'];
          (nodes.first as Map)['public'] = <Object?>[];
          ((structure['required_files'] as List).first as Map)['public'] =
              false;
          if (scenario == 'required-source-gap') {
            ((structure['required_files'] as List).first as Map).remove('when');
          }
        case 'occupancy-gap':
          await File('${root.path}/lib/zone/service/two/b.dart').delete();
          await Directory('${root.path}/outside').create();
          await Link('${root.path}/lib/zone/service/two/hidden.dart')
              .create('../../../../outside');
          (structure['forbidden_paths'] as List).add({
            'profile': 'workspace',
            'select': [
              {
                'kind': 'source',
                'path': {'prefix': 'lib/zone/service/two/'},
              },
            ],
          });
        case 'unavailable':
          forbidden['exempt'] = <Object?>[];
          await Directory('${root.path}/outside').create();
          await Link('${root.path}/lib/zone/service/one/hidden')
              .create('../../../../outside');
      }
      if (scenario == 'name-duplicate' || scenario == 'identity-duplicate') {
        ((configured['external_dependencies'] as Map)['packages'] as List).add({
          'project': 'app',
          'root': 'extra/',
        });
        (profile['bindings'] as List).add('extra/');
      }
      await File('${root.path}/architecture.yaml')
          .writeAsString(jsonEncode(configured));
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      if (scenario == 'leaf-split' || scenario == 'shared-leaf-exception') {
        expect(report.diagnostics.map(_findingKey), [
          (code, pointer, path, project, null),
        ], reason: '$scenario ${report.diagnostics}');
        expect(report.status, 'invalid_policy', reason: scenario);
        continue;
      }
      expect(
        report.diagnostics,
        isEmpty,
        reason: '$scenario ${report.diagnostics}',
      );
      final negatives = jsonObjects(report.payload['violations']);
      final unavailable = jsonObjects(report.payload['unknowns']);
      if (scenario == 'forbidden-main-gap') {
        expect(negatives, isEmpty);
        final finding = unavailable.singleWhere(
          (row) => row['rule_pointer'] == '/structure/forbidden_paths/3',
        );
        expect(_findingKey(finding), (
          'STRUCTURE_UNAVAILABLE',
          '/structure/forbidden_paths/3',
          'retired/',
          'app',
          null,
        ));
        expect(
          finding['message'],
          contains('MAIN search at retired/ is unfinished'),
        );
        expect(finding['message'], isNot(contains('package.name')));
        expect(finding['recovery_hints'], isNotEmpty);
        expect(
          unavailable.any(
            (row) => row['rule_pointer'] == '/structure/required_files/0',
          ),
          isFalse,
        );
        expect(report.status, 'incomplete');
      } else if (scenario.startsWith('required-')) {
        final finding = unavailable.singleWhere(
          (row) => row['rule_pointer'] == '/structure/required_files/0',
        );
        expect(_findingKey(finding), (
          'STRUCTURE_UNAVAILABLE',
          '/structure/required_files/0',
          'lib/fixture.dart',
          'app',
          null,
        ));
        expect(
          finding['message'],
          contains(
            scenario == 'required-condition-gap'
                ? 'Owner condition a in ./ is unproved'
                : 'Source inventory for lib/fixture.dart is unfinished',
          ),
        );
        expect(
          finding['recovery_hints'],
          scenario == 'required-condition-gap'
              ? [
                  'Include and finish observing the selected source domain lib/, then rerun check.',
                ]
              : [
                  'Restore complete selected source inventory for lib/fixture.dart, then rerun check.',
                ],
          reason: scenario,
        );
        expect(
          negatives
              .where(
                (row) => row['rule_pointer'] == '/structure/required_files/0',
              )
              .map((row) => row['code']),
          scenario == 'required-source-gap'
              ? ['STRUCTURE_REQUIRED_OWNER']
              : <Object?>[],
        );
        expect(
          unavailable.any(
            (row) => row['rule_pointer'] == '/structure/occupancy/nodes/1',
          ),
          isFalse,
        );
        expect(report.status, 'incomplete');
      } else if (scenario == 'occupancy-gap') {
        expect(negatives, isEmpty);
        for (final expected in [
          ('/structure/occupancy/nodes/1', null),
          ('/nodes/1/owns/0', 'lib/zone/service/two/'),
          ('$groupPointer/rows/1', 'lib/zone/service/two/'),
          ('/structure/forbidden_paths/3', 'lib/zone/service/two/hidden.dart/'),
        ]) {
          final finding = unavailable.singleWhere(
            (row) =>
                row['rule_pointer'] == expected.$1 &&
                row['path'] == expected.$2,
          );
          expect(finding['code'], 'STRUCTURE_UNAVAILABLE');
          expect(
            finding['message'],
            contains('lib/zone/service/two/hidden.dart'),
          );
          expect(finding['recovery_hints'], isNotEmpty);
        }
        expect(
          unavailable.any(
            (row) => row['rule_pointer'] == '/structure/required_files/0',
          ),
          isFalse,
        );
        expect(
          unavailable.any(
            (row) => row['rule_pointer'] == '/structure/occupancy/nodes/0',
          ),
          isFalse,
        );
        expect(report.status, 'incomplete');
      } else if (code == null) {
        expect(negatives, isEmpty);
        expect(unavailable, isEmpty);
        expect(report.status, 'ok');
        expect(jsonObject(report.payload['observed'])['files'], 9);
      } else {
        expect(
          negatives.map(_findingKey),
          contains((code, pointer, path, project, null)),
          reason: '$scenario $negatives',
        );
      }
      if (scenario == 'unknown-OR') {
        for (final expected in [
          ('/structure/forbidden_paths/4', 'lib/fixture/native.dart'),
          ('$groupPointer/rows/4', 'lib/fixture/native.dart'),
          ('/structure/required_files/0', './'),
          ('$groupPointer/rows/4', null),
        ]) {
          final finding = unavailable.firstWhere(
            (row) =>
                row['rule_pointer'] == expected.$1 &&
                row['path'] == expected.$2,
          );
          expect(finding['project_id'], 'app');
          expect(finding['message'], contains('package.name'));
          expect(finding['message'], contains('pubspec.yaml'));
          expect(finding['message'], contains('invalid'));
          expect(finding['recovery_hints'], isNotEmpty);
        }
        expect(
          unavailable.map(_findingKey),
          contains((
            'STRUCTURE_UNAVAILABLE',
            '/structure/forbidden_paths/4',
            'lib/fixture/native.dart',
            'app',
            null,
          )),
        );
        expect(
          [
            ...negatives,
            ...unavailable,
          ].any((row) => row['rule_pointer'] == '/structure/forbidden_paths/3'),
          isFalse,
        );
        expect(
          unavailable.any(
            (row) => row['rule_pointer'] == '/structure/forbidden_paths/5',
          ),
          isFalse,
        );
        expect(
          negatives.any(
            (row) => row['rule_pointer'] == '/structure/forbidden_paths/5',
          ),
          isFalse,
        );
        expect(report.status, 'incomplete');
      }
      if (scenario == 'unavailable') {
        expect(report.status, 'incomplete');
        expect(
          unavailable.any((row) => row['code'] == 'STRUCTURE_UNAVAILABLE'),
          isTrue,
        );
      }
      if (scenario == 'forbidden-main-gap') {
        await Link('${root.path}/retired').delete();
        await Directory('${root.path}/outside').delete();
      }
      if (scenario == 'occupancy-gap') {
        await Directory('${root.path}/outside').delete();
      }
      if (scenario == 'root-kind') await File('${root.path}/top').delete();
      if (scenario == 'identity-duplicate') {
        await Link('${root.path}/extra').delete();
      }
    }
  });
}

(Object?, Object?, Object?, Object?, Object?) _findingKey(
  Map<String, Object?> row,
) => (
  row['code'],
  row['rule_pointer'],
  row['path'],
  row['project_id'],
  row['source_range'],
);
