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
import 'package:archway/src/inspection/placement.dart';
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
  test('pure placement facts separate qualified names owners and compiler candidates', () {
    final project = PlanProject('p', 'dart', ['./'], 0);
    final binding = PackageDependencyBinding('pkg/', '/bindings/0', {});
    final owners = [
      PlanNode('a', 'A', ['pkg/src/a/'], [], [], [], 0),
      PlanNode('b', 'B', ['pkg/src/b/'], [], [], [], 1),
    ];
    final route = StructuralRoute(
      '/routes/named',
      './',
      'parent',
      template: StructuralPathTemplate.parse('{package.name}'),
    );
    final group = FilePlacementGroup('/placements/0', binding, [
      for (final owner in owners)
        FilePlacementRule(
          '/placements/0/${owner.id}',
          owner,
          route,
          'src/',
          null,
        ),
    ]);
    final profile = PackageDiscoveryProfile(
      '/profiles/p',
      project,
      [binding],
      ['./'],
      [],
      {'src/': '/roots/0'},
      membership: PackageMembershipSelection(
        '/membership',
        sourceRoots: ['src/'],
        placements: [group],
      ),
    );
    final root = MembershipRootFact(
      profile,
      binding,
      'src/',
      const SourceRootFact(
        'pkg/src/',
        'directory',
        canonical: '/native/pkg/src',
      ),
      null,
      'pkg/src/',
      true,
    );
    final files = [
      for (final owner in owners)
        MembershipFileFact(
          profile,
          Ownership('pkg/src/${owner.id}/file.dart', 'owned', owner.id),
          [root],
          [],
          true,
        ),
    ];
    final compiler = ProjectEvidence(
      ProjectRequest(
        const RepositorySelection('/native'),
        project,
        CanonicalCorpus.fromAdmitted({
          for (final file in files) file.ownership.path,
        }),
      ),
      [
        ContextAdmission('compiler-only', {}, [
          SourceCell('pkg/src/a/file.dart', 'compiler-only'),
        ], []),
      ],
      [],
      [],
      discoveryComplete: true,
    );
    for (final (status, expected) in [
      ('valid', 'pkg/src/observed/'),
      ('unavailable', null),
      ('invalid', null),
    ]) {
      final package = PackageMembershipFact(
        profile,
        binding,
        [root],
        files,
        true,
        identity: PackageIdentityFact('/native/pkg', 'observed', status),
      );
      final result = joinFilePlacements([
        profile,
      ], PackageMembershipEvidence(files, [package]));
      expect(result.declarations.map((row) => row.effectiveAddress), [
        expected,
        expected,
      ]);
      expect(package.owners, {'a', 'b'});
      expect(package.hasCurrentOwner('a'), isTrue);
      expect(package.hasCurrentOwner('absent'), isFalse);
      expect(
        result.files.map(
          (fact) => identical(fact.file, files[result.files.indexOf(fact)]),
        ),
        everyElement(isTrue),
      );
      expect(compiler.candidates('pkg/src/a/file.dart'), ['compiler-only']);
      expect(compiler.candidates('pkg/src/b/file.dart'), isEmpty);
      final empty = joinFilePlacements(
        [profile],
        PackageMembershipEvidence([], [
          PackageMembershipFact(
            profile,
            binding,
            [root],
            [],
            true,
            identity: package.identity,
          ),
        ]),
      );
      expect(empty.files, isEmpty);
      expect(empty.declarations.map((row) => row.effectiveAddress), [
        expected,
        expected,
      ]);
    }
    expect(
      PackageMembershipFact(
        profile,
        binding,
        [root],
        [],
        false,
      ).hasCurrentOwner('a'),
      isNull,
    );
    final aliasBinding = PackageDependencyBinding('alias/', '/bindings/1', {});
    final aliasGroup = FilePlacementGroup('/placements/alias', aliasBinding, [
      FilePlacementRule(
        '/placements/alias/0',
        owners.first,
        route,
        'src/',
        null,
      ),
    ]);
    final aliasProfile = PackageDiscoveryProfile(
      '/profiles/alias',
      project,
      [aliasBinding],
      ['./'],
      [],
      {'src/': '/aliasroots/0'},
      membership: PackageMembershipSelection(
        '/aliasmembership',
        sourceRoots: ['src/'],
        placements: [aliasGroup],
      ),
    );
    final plan = Plan.validated(
      [project],
      ['./'],
      [],
      owners,
      structure: StructuralConfiguration(
        discovery: {'p': profile, 'alias': aliasProfile},
      ),
    );
    for (final (directory, main, count) in [
      ('/native/pkg', '/native/pkg/MAIN', 2),
      ('/native/other', '/native/other/MAIN', 0),
      ('/native/pkg', '/native/other/MAIN', 0),
    ]) {
      final relation = PackageMembershipEvidence([], [
        PackageMembershipFact(
          profile,
          binding,
          [root],
          [],
          true,
          identity: const PackageIdentityFact(
            '/native/pkg',
            'observed',
            'valid',
            canonicalManifest: '/native/pkg/MAIN',
          ),
        ),
        PackageMembershipFact(
          aliasProfile,
          aliasBinding,
          [],
          [],
          true,
          identity: PackageIdentityFact(
            directory,
            'observed',
            'valid',
            canonicalManifest: main,
          ),
        ),
      ]);
      final assessment = InspectionAssessment()..membership = relation;
      assessment.assessFilePlacements(plan);
      expect(
        assessment.violations
            .where((row) => row['code'] == 'STRUCTURE_PLACEMENT_COLLISION')
            .map((row) => (row['rule_pointer'], row['path'])),
        count == 2
            ? [
                ('/placements/0/a', 'pkg/src/observed/'),
                ('/placements/alias/0', 'alias/src/observed/'),
              ]
            : <(String, String)>[],
      );
    }
  });
  test(
    'finite placements render observed names and preserve independent findings',
    () async {
      final temporary = await Directory.systemTemp.createTemp(
        'archway-template-',
      );
      final root = Directory(await temporary.resolveSymbolicLinks());
      addTearDown(() => root.delete(recursive: true));
      for (final path in [
        'src/a_b/actual_name/a.dart',
        'src/a_b/actual_name/deeper/b.dart',
        'src/actual_name.dart',
        'src/elsewhere/c.dart',
      ]) {
        final file = File('${root.path}/container/$path');
        await file.parent.create(recursive: true);
        await file.writeAsString('class Source {}');
      }
      final manifest = File('${root.path}/container/pubspec.yaml');
      await manifest.writeAsString('name: actual_name');
      await File('${root.path}/architecture.yaml').writeAsString(
        jsonEncode({
          'version': 1,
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
              'routes': ['area', 'entry'],
            },
          ],
          'external_dependencies': {
            'packages': [
              {'project': 'app', 'root': 'container/'},
            ],
          },
          'structure': {
            'routes': {
              'area': {
                'template': '{zone}/{slot}/{package.name}/',
                'match': 'parent',
                'coordinates': {
                  'zone': {
                    'format': {
                      'first': ['a-z'],
                      'rest': ['a-z'],
                      'segments': {
                        'separator': '_',
                        'first': ['a-z'],
                        'rest': ['a-z'],
                      },
                    },
                    'forbidden': <Object?>[],
                  },
                  'slot': {
                    'format': {
                      'first': ['A-Z'],
                      'rest': ['A-Z'],
                    },
                    'forbidden': <Object?>[],
                  },
                },
                'shapes': {
                  'without': {
                    'required': ['zone'],
                    'optional': <Object?>[],
                    'absent': ['slot'],
                  },
                },
              },
              'entry': {'path': './', 'match': 'parent'},
            },
            'discovery': {
              'workspace': {
                'project': 'app',
                'bindings': ['container/'],
                'scope': ['./'],
                'exclude': <Object?>[],
                'source_roots': ['src/'],
                'membership': {
                  'placements': [
                    {
                      'root': 'container/',
                      'rows': [
                        {
                          'owner': 'a',
                          'route': 'area',
                          'source_root': 'src/',
                          'shape': 'without',
                          'coordinates': {'zone': 'a_b'},
                        },
                        {
                          'owner': 'a',
                          'route': 'entry',
                          'source_root': 'src/',
                          'special_template': '{package.name}.dart',
                        },
                      ],
                    },
                  ],
                },
              },
            },
          },
        }),
      );
      for (final name in ['actual_name', 'missing']) {
        if (name == 'missing') {
          await manifest.writeAsString('description: no name');
        }
        final report = await Inspection(
          startProcess:
              (
                command,
                arguments, {
                required workingDirectory,
                required environment,
              }) async =>
                  throw ProcessException(command, arguments, 'Unavailable SDK'),
        ).check(RepositorySelection(root.path));
        expect(report.payload['policy_valid'], isTrue);
        expect(
          jsonObjects(report.payload['violations'])
              .where(
                (row) =>
                    (row['code'] as String).startsWith('STRUCTURE_PLACEMENT'),
              )
              .map((row) => (row['path'], row['code'])),
          [
            (
              'container/src/a_b/actual_name/deeper/b.dart',
              'STRUCTURE_PLACEMENT_UNMAPPED',
            ),
            ('container/src/elsewhere/c.dart', 'STRUCTURE_PLACEMENT_UNMAPPED'),
          ],
          reason: name,
        );
        expect(
          jsonObjects(report.payload['unknowns'])
              .where((row) => row['code'] == 'STRUCTURE_PLACEMENT_UNAVAILABLE')
              .map(
                (row) => (
                  row['path'],
                  row['rule_pointer'],
                  row['project_id'],
                  row['source_range'],
                ),
              ),
          name == 'missing'
              ? [
                  (
                    'container/src/a_b/actual_name/a.dart',
                    '/structure/discovery/workspace/membership/placements/0/rows/0',
                    'app',
                    null,
                  ),
                  (
                    'container/src/actual_name.dart',
                    '/structure/discovery/workspace/membership/placements/0/rows/1',
                    'app',
                    null,
                  ),
                ]
              : const <(String, String, String, Null)>[],
        );
        expect(jsonObject(report.payload['observed'])['files'], 4);
      }
      await manifest.writeAsString('name: con');
      final nonportable = await Inspection(
        startProcess:
            (
              command,
              arguments, {
              required workingDirectory,
              required environment,
            }) async =>
                throw ProcessException(command, arguments, 'Unavailable SDK'),
      ).check(RepositorySelection(root.path));
      expect(nonportable.payload['policy_valid'], isTrue);
      expect(
        jsonObjects(nonportable.payload['violations'])
            .where((row) => row['code'] == 'STRUCTURE_PLACEMENT_INVALID')
            .map(
              (row) => (
                row['rule_pointer'],
                row['path'],
                row['project_id'],
                row['source_range'],
              ),
            ),
        [
          (
            '/structure/discovery/workspace/membership/placements/0/rows/0',
            'container/',
            'app',
            null,
          ),
          (
            '/structure/discovery/workspace/membership/placements/0/rows/1',
            'container/',
            'app',
            null,
          ),
        ],
      );
      expect(
        jsonObjects(nonportable.payload['violations'])
            .where((row) => row['code'] == 'STRUCTURE_PLACEMENT_UNMAPPED')
            .map(
              (row) => (
                row['path'],
                row['rule_pointer'],
                row['project_id'],
                row['source_range'],
              ),
            ),
        containsAll([
          (
            'container/src/a_b/actual_name/deeper/b.dart',
            '/structure/discovery/workspace/membership/placements/0',
            'app',
            null,
          ),
          (
            'container/src/elsewhere/c.dart',
            '/structure/discovery/workspace/membership/placements/0',
            'app',
            null,
          ),
        ]),
      );
      expect(
        jsonObjects(nonportable.payload['unknowns'])
            .where((row) => row['code'] == 'STRUCTURE_PLACEMENT_UNAVAILABLE'),
        isEmpty,
      );
      expect(jsonObject(nonportable.payload['observed'])['files'], 4);
      expect(
        jsonObject(nonportable.payload['input_identity'])['rechecked'],
        isTrue,
      );
      await manifest.writeAsString('description: no name');
      final precedenceFile = File('${root.path}/architecture.yaml');
      final originalPolicy = await precedenceFile.readAsString();
      final foreignPolicy = jsonDecode(originalPolicy) as Map;
      (foreignPolicy['nodes'] as List).add({
        'id': 'b',
        'responsibility': 'B',
        'owns': <String>[],
        'allows': <String>[],
        'public': <String>[],
        'routes': ['entry'],
      });
      final foreignDiscovery =
          (foreignPolicy['structure'] as Map)['discovery'] as Map;
      final foreignMembership =
          (foreignDiscovery['workspace'] as Map)['membership'] as Map;
      final foreignRows =
          ((foreignMembership['placements'] as List).single as Map)['rows']
              as List;
      foreignRows.add({
        'owner': 'b',
        'route': 'entry',
        'source_root': 'src/',
        'special_path': 'actual_name.dart',
      });
      await precedenceFile.writeAsString(jsonEncode(foreignPolicy));
      final foreignSpecial = await Inspection(
        startProcess:
            (
              command,
              arguments, {
              required workingDirectory,
              required environment,
            }) async =>
                throw ProcessException(command, arguments, 'Unavailable SDK'),
      ).check(RepositorySelection(root.path));
      expect(
        jsonObjects(foreignSpecial.payload['violations'])
            .where(
              (row) =>
                  row['path'] == 'container/src/actual_name.dart' &&
                  (row['code'] as String).startsWith('STRUCTURE_PLACEMENT'),
            )
            .map(
              (row) => (
                row['code'],
                row['path'],
                row['rule_pointer'],
                row['project_id'],
                row['source_range'],
              ),
            ),
        [
          (
            'STRUCTURE_PLACEMENT_UNMAPPED',
            'container/src/actual_name.dart',
            '/structure/discovery/workspace/membership/placements/0',
            'app',
            null,
          ),
        ],
      );
      ((foreignPolicy['structure'] as Map)['routes'] as Map)['wide'] = {
        'path': './',
        'match': 'subtree',
      };
      (((foreignPolicy['nodes'] as List).first as Map)['routes'] as List).add(
        'wide',
      );
      for (final normalCount in [0, 2]) {
        foreignRows.clear();
        foreignRows.add({
          'owner': 'b',
          'route': 'entry',
          'source_root': 'src/',
          'special_template': '{package.name}.dart',
        });
        if (normalCount == 2) {
          foreignRows.addAll([
            {'owner': 'a', 'route': 'entry', 'source_root': 'src/'},
            {'owner': 'a', 'route': 'wide'},
          ]);
        }
        await precedenceFile.writeAsString(jsonEncode(foreignPolicy));
        final pendingForeign = await Inspection(
          startProcess:
              (
                command,
                arguments, {
                required workingDirectory,
                required environment,
              }) async =>
                  throw ProcessException(command, arguments, 'Unavailable SDK'),
        ).check(RepositorySelection(root.path));
        expect(
          jsonObjects(pendingForeign.payload['violations'])
              .where(
                (row) =>
                    row['path'] == 'container/src/actual_name.dart' &&
                    (row['code'] as String).startsWith('STRUCTURE_PLACEMENT'),
              )
              .map(
                (row) => (
                  row['code'],
                  row['path'],
                  row['rule_pointer'],
                  row['project_id'],
                  row['source_range'],
                ),
              ),
          [
            (
              normalCount == 0
                  ? 'STRUCTURE_PLACEMENT_UNMAPPED'
                  : 'STRUCTURE_PLACEMENT_AMBIGUOUS',
              'container/src/actual_name.dart',
              '/structure/discovery/workspace/membership/placements/0',
              'app',
              null,
            ),
          ],
          reason: 'foreign pending special beside $normalCount normal matches',
        );
        expect(
          jsonObjects(pendingForeign.payload['unknowns']).where(
            (row) =>
                row['path'] == 'container/src/actual_name.dart' &&
                row['code'] == 'STRUCTURE_PLACEMENT_UNAVAILABLE',
          ),
          isEmpty,
        );
      }
      final precedencePolicy = jsonDecode(originalPolicy) as Map;
      ((precedencePolicy['structure'] as Map)['routes'] as Map)['wide'] = {
        'path': './',
        'match': 'subtree',
      };
      ((((precedencePolicy['nodes'] as List).single as Map)['routes']) as List)
          .add('wide');
      final precedenceDiscovery =
          (precedencePolicy['structure'] as Map)['discovery'] as Map;
      final precedenceMembership =
          (precedenceDiscovery['workspace'] as Map)['membership'] as Map;
      final precedenceRows =
          ((precedenceMembership['placements'] as List).single as Map)['rows']
              as List;
      precedenceRows.addAll([
        {'owner': 'a', 'route': 'entry', 'source_root': 'src/'},
        {'owner': 'a', 'route': 'wide'},
        {
          'owner': 'a',
          'route': 'entry',
          'source_root': 'src/',
          'special_path': 'a_b/actual_name/a.dart',
        },
      ]);
      await precedenceFile.writeAsString(jsonEncode(precedencePolicy));
      final precedence = await Inspection(
        startProcess:
            (
              command,
              arguments, {
              required workingDirectory,
              required environment,
            }) async =>
                throw ProcessException(command, arguments, 'Unavailable SDK'),
      ).check(RepositorySelection(root.path));
      expect(
        jsonObjects(precedence.payload['violations']).where(
          (row) => (row['code'] as String).startsWith('STRUCTURE_PLACEMENT'),
        ),
        isEmpty,
      );
      expect(
        jsonObjects(precedence.payload['unknowns'])
            .where((row) => row['code'] == 'STRUCTURE_PLACEMENT_UNAVAILABLE')
            .map((row) => row['path']),
        ['container/src/actual_name.dart'],
      );
      await precedenceFile.writeAsString(originalPolicy);
      final unicodePolicy = jsonDecode(originalPolicy) as Map;
      final unicodeRoutes =
          (unicodePolicy['structure'] as Map)['routes'] as Map;
      (unicodeRoutes['area'] as Map)['template'] =
          '{zone}/{slot}/{package.name}\u0301/';
      final unicodeDiscovery =
          (unicodePolicy['structure'] as Map)['discovery'] as Map;
      final unicodeMembership =
          (unicodeDiscovery['workspace'] as Map)['membership'] as Map;
      final unicodeRows =
          ((unicodeMembership['placements'] as List).single as Map)['rows']
              as List;
      (unicodeRows[1] as Map)['special_template'] =
          'préfix_{package.name}\u0301.dart';
      unicodeRows.add({
        'owner': 'a',
        'route': 'entry',
        'source_root': 'src/',
        'special_template': '{package.name}\u0308.dart',
      });
      (unicodePolicy['structure'] as Map)['required_files'] = [
        {
          'project': 'app',
          'root': 'container/',
          'template': 'src/{package.name}\u0308.dart',
        },
      ];
      final unicodePaths = [
        'container/src/a_b/á/a.dart',
        'container/src/préfix_á.dart',
        'container/src/ä.dart',
      ];
      for (final path in unicodePaths) {
        final file = File('${root.path}/$path');
        await file.parent.create(recursive: true);
        await file.writeAsString('class Composed {}');
      }
      await precedenceFile.writeAsString(jsonEncode(unicodePolicy));
      for (final name in ['a', 'missing']) {
        await manifest.writeAsString(
          name == 'a' ? 'name: a' : 'description: no name',
        );
        final composed = await Inspection(
          startProcess:
              (
                command,
                arguments, {
                required workingDirectory,
                required environment,
              }) async =>
                  throw ProcessException(command, arguments, 'Unavailable SDK'),
        ).check(RepositorySelection(root.path));
        expect(
          jsonObjects(composed.payload['violations']).where(
            (row) =>
                unicodePaths.contains(row['path']) &&
                    (row['code'] as String).startsWith('STRUCTURE_PLACEMENT') ||
                row['rule_pointer'] == '/structure/required_files/0',
          ),
          isEmpty,
        );
        expect(
          jsonObjects(composed.payload['unknowns'])
              .where(
                (row) =>
                    row['code'] == 'STRUCTURE_PLACEMENT_UNAVAILABLE' &&
                    unicodePaths.contains(row['path']),
              )
              .map((row) => row['path']),
          name == 'missing' ? unicodePaths : <String>[],
        );
        expect(
          jsonObjects(composed.payload['unknowns'])
              .where(
                (row) => row['rule_pointer'] == '/structure/required_files/0',
              )
              .map(
                (row) => (
                  row['code'],
                  row['path'],
                  row['project_id'],
                  row['source_range'],
                ),
              ),
          name == 'missing'
              ? [('STRUCTURE_UNAVAILABLE', 'container/', 'app', null)]
              : const <(String, String, String, Null)>[],
        );
        expect(jsonObject(composed.payload['observed'])['files'], 7);
      }
      for (final path in unicodePaths) {
        await File('${root.path}/$path').delete();
      }
      final repeatedPolicy = jsonDecode(originalPolicy) as Map;
      (((repeatedPolicy['structure'] as Map)['routes'] as Map)['area']
              as Map)['template'] =
          '{zone}/{slot}/{package.name}/{package.name}/';
      final repeatedPaths = [
        'container/src/a_b/foo/bar/unequal.dart',
        'container/src/a_b/foo/foo/equal.dart',
      ];
      for (final path in repeatedPaths) {
        final file = File('${root.path}/$path');
        await file.parent.create(recursive: true);
        await file.writeAsString('class Repeated {}');
      }
      await precedenceFile.writeAsString(jsonEncode(repeatedPolicy));
      final repeated = await Inspection(
        startProcess:
            (
              command,
              arguments, {
              required workingDirectory,
              required environment,
            }) async =>
                throw ProcessException(command, arguments, 'Unavailable SDK'),
      ).check(RepositorySelection(root.path));
      expect(
        jsonObjects(repeated.payload['violations'])
            .where(
              (row) =>
                  repeatedPaths.contains(row['path']) &&
                  (row['code'] as String).startsWith('STRUCTURE_PLACEMENT'),
            )
            .map((row) => (row['path'], row['code'])),
        [(repeatedPaths.first, 'STRUCTURE_PLACEMENT_UNMAPPED')],
      );
      expect(
        jsonObjects(repeated.payload['unknowns'])
            .where(
              (row) =>
                  repeatedPaths.contains(row['path']) &&
                  row['code'] == 'STRUCTURE_PLACEMENT_UNAVAILABLE',
            )
            .map((row) => row['path']),
        [repeatedPaths.last],
      );
      for (final path in repeatedPaths) {
        await File('${root.path}/$path').delete();
      }
      await precedenceFile.writeAsString(originalPolicy);
      await manifest.writeAsString('name: actual_name');
      final policyFile = File('${root.path}/architecture.yaml');
      final collisionPolicy =
          jsonDecode(await policyFile.readAsString()) as Map<String, Object?>;
      (((collisionPolicy['structure'] as Map)['routes']) as Map)['fixed'] = {
        'path': 'a_b/actual_name/',
        'match': 'parent',
      };
      ((((collisionPolicy['nodes'] as List).single as Map)['routes']) as List)
          .add('fixed');
      final discovery =
          (collisionPolicy['structure'] as Map)['discovery'] as Map;
      final membership = (discovery['workspace'] as Map)['membership'] as Map;
      final rows =
          ((membership['placements'] as List).single as Map)['rows'] as List;
      rows.add({'owner': 'a', 'route': 'fixed', 'source_root': 'src/'});
      await policyFile.writeAsString(jsonEncode(collisionPolicy));
      final collided = await Inspection(
        startProcess:
            (
              command,
              arguments, {
              required workingDirectory,
              required environment,
            }) async =>
                throw ProcessException(command, arguments, 'Unavailable SDK'),
      ).check(RepositorySelection(root.path));
      expect(collided.payload['policy_valid'], isTrue);
      expect(
        jsonObjects(collided.payload['violations'])
            .where((row) => row['code'] == 'STRUCTURE_PLACEMENT_COLLISION')
            .map(
              (row) => (
                row['rule_pointer'],
                row['path'],
                row['project_id'],
                row['source_range'],
              ),
            ),
        [
          (
            '/structure/discovery/workspace/membership/placements/0/rows/0',
            'container/src/a_b/actual_name/',
            'app',
            null,
          ),
          (
            '/structure/discovery/workspace/membership/placements/0/rows/2',
            'container/src/a_b/actual_name/',
            'app',
            null,
          ),
        ],
      );
    },
  );
  test(
    'literal placements join current files at package and source-root bases',
    () async {
      final temporary = await Directory.systemTemp.createTemp(
        'archway-placement-',
      );
      final root = Directory(await temporary.resolveSymbolicLinks());
      addTearDown(() => root.delete(recursive: true));
      for (final package in ['left', 'right']) {
        await Directory('${root.path}/$package/source/area/deeper')
            .create(recursive: true);
        await File('${root.path}/$package/pubspec.yaml')
            .writeAsString('name: $package');
        for (final path in ['a.dart', 'deeper/b.dart']) {
          await File('${root.path}/$package/source/area/$path')
              .writeAsString('class Source {}');
        }
      }
      final policy = <String, Object?>{
        'version': 1,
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
            'routes': ['package', 'source'],
          },
        ],
        'external_dependencies': {
          'packages': [
            for (final package in ['left/', 'right/'])
              {'project': 'app', 'root': package},
          ],
        },
        'structure': {
          'routes': {
            'package': {'path': 'source/area/', 'match': 'parent'},
            'source': {'path': 'area/', 'match': 'parent'},
          },
          'discovery': {
            'workspace': {
              'project': 'app',
              'bindings': ['left/', 'right/'],
              'scope': ['./'],
              'exclude': <Object?>[],
              'source_roots': ['source/'],
              'membership': {
                'placements': [
                  {
                    'root': 'left/',
                    'rows': [
                      {'owner': 'a', 'route': 'package'},
                    ],
                  },
                  {
                    'root': 'right/',
                    'rows': [
                      {
                        'owner': 'a',
                        'route': 'source',
                        'source_root': 'source/',
                      },
                    ],
                  },
                ],
              },
            },
          },
        },
      };
      await File('${root.path}/architecture.yaml')
          .writeAsString(jsonEncode(policy));
      final report = await Inspection(
        startProcess:
            (
              command,
              arguments, {
              required workingDirectory,
              required environment,
            }) async =>
                throw ProcessException(command, arguments, 'Unavailable SDK'),
      ).check(RepositorySelection(root.path));
      expect(report.payload['policy_valid'], isTrue);
      expect(
        jsonObjects(report.payload['violations'])
            .where((row) => row['code'] == 'STRUCTURE_PLACEMENT_UNMAPPED')
            .map(
              (row) => (
                row['path'],
                row['rule_pointer'],
                row['project_id'],
                row['source_range'],
              ),
            ),
        [
          (
            'left/source/area/deeper/b.dart',
            '/structure/discovery/workspace/membership/placements/0',
            'app',
            null,
          ),
          (
            'right/source/area/deeper/b.dart',
            '/structure/discovery/workspace/membership/placements/1',
            'app',
            null,
          ),
        ],
      );
      expect(jsonObject(report.payload['observed'])['files'], 4);
      final hidden = await Directory.systemTemp.createTemp(
        'archway-placement-hidden-',
      );
      addTearDown(() => hidden.delete(recursive: true));
      await File('${hidden.path}/hidden.dart').writeAsString('class Hidden {}');
      await Directory('${root.path}/right/source').delete(recursive: true);
      await Link('${root.path}/right/source').create(hidden.path);
      final refused = await Inspection(
        startProcess:
            (
              command,
              arguments, {
              required workingDirectory,
              required environment,
            }) async =>
                throw ProcessException(command, arguments, 'Unavailable SDK'),
      ).check(RepositorySelection(root.path));
      expect(
        jsonObjects(refused.payload['violations'])
            .where((row) => row['code'] == 'STRUCTURE_PLACEMENT_UNMAPPED')
            .map(
              (row) => (
                row['path'],
                row['rule_pointer'],
                row['project_id'],
                row['source_range'],
              ),
            ),
        [
          (
            'left/source/area/deeper/b.dart',
            '/structure/discovery/workspace/membership/placements/0',
            'app',
            null,
          ),
        ],
      );
      expect(
        jsonObjects(refused.payload['violations']).any(
          (row) =>
              row['code'] == 'STRUCTURE_SOURCE_ROOT_INVALID' &&
              row['path'] == 'right/source/',
        ),
        isTrue,
      );
      expect(
        jsonObjects(refused.payload['unknowns']).any(
          (row) =>
              row['code'] == 'STRUCTURE_UNAVAILABLE' &&
              (row['path'] as String? ?? '').startsWith('right/'),
        ),
        isTrue,
      );
      expect(jsonObject(refused.payload['observed'])['files'], 2);
    },
  );
  test(
    'selected canonical placements require their own unique current sources',
    () async {
      final temporary = await Directory.systemTemp.createTemp(
        'archway-placement-occupancy-',
      );
      final root = Directory(await temporary.resolveSymbolicLinks());
      addTearDown(() => root.delete(recursive: true));
      const pointer =
          '/structure/discovery/workspace/membership/placements/0/rows';
      const addresses = [
        'pkg/src/left/',
        'pkg/src/right/',
        'pkg/src/left/facade_actual.dart',
        null,
      ];
      for (final (state, paths, empty, unknown)
          in <(String, List<String>, List<int>, List<int>)>[
            ('empty', [], [0, 1, 2], []),
            ('left', ['left/a.dart'], [1, 2], []),
            ('right', ['right/a.dart'], [0, 2], []),
            ('deeper', ['right/deeper/a.dart'], [0, 1, 2], []),
            ('facade', ['left/facade_actual.dart'], [0, 1], []),
            (
              'full',
              ['left/a.dart', 'right/a.dart', 'left/facade_actual.dart'],
              [],
              [],
            ),
            ('gap', ['left/facade_actual.dart'], [0], [1]),
            ('root', [], [], [0, 1, 2]),
            ('membership', ['left/a.dart'], [1, 2], [0]),
            (
              'competing',
              ['left/a.dart', 'right/a.dart', 'left/facade_actual.dart'],
              [],
              [0, 1],
            ),
            (
              'pending',
              ['left/a.dart', 'right/a.dart', 'left/facade_actual.dart'],
              [],
              [2, 3],
            ),
          ]) {
        final source = Directory('${root.path}/pkg/src');
        if (await FileSystemEntity.type(source.path, followLinks: false) ==
            FileSystemEntityType.link) {
          await Link(source.path).delete();
        } else if (await source.exists()) {
          await source.delete(recursive: true);
        }
        await Directory('${source.path}/left').create(recursive: true);
        await Directory('${source.path}/right').create();
        for (final path in paths) {
          final file = File('${source.path}/$path');
          await file.parent.create(recursive: true);
          await file.writeAsString('class Source {}');
        }
        if (state == 'gap') {
          await Directory('${source.path}/right').delete();
          await Link('${source.path}/right').create('../missing');
        }
        if (state == 'root') {
          await source.delete(recursive: true);
          await Link(source.path).create('missing');
        }
        await File('${root.path}/pkg/pubspec.yaml').writeAsString(
          state == 'pending' ? 'description: no native name' : 'name: actual',
        );
        await File('${root.path}/architecture.yaml').writeAsString(
          jsonEncode({
            'version': 1,
            'projects': [
              {
                'id': 'p',
                'adapter': 'dart',
                'package_roots': ['./'],
              },
            ],
            'scope': ['./'],
            'exclude': <Object?>[],
            'nodes': [
              {
                'id': 'app',
                'responsibility': 'App',
                'owns': ['pkg/src/'],
                'allows': <Object?>[],
                'public': <Object?>[],
                'routes': ['left', 'right', 'entry', 'cover'],
              },
            ],
            'external_dependencies': {
              'packages': [
                {'project': 'p', 'root': 'pkg/'},
              ],
            },
            'structure': {
              'occupancy': {
                'nodes': ['app'],
                'owns': ['app'],
              },
              'routes': {
                'left': {'path': 'left/', 'match': 'parent'},
                'right': {'path': 'right/', 'match': 'parent'},
                'entry': {'path': './', 'match': 'parent'},
                'cover': {'path': 'src/', 'match': 'subtree'},
              },
              'discovery': {
                'workspace': {
                  'project': 'p',
                  'bindings': ['pkg/'],
                  'scope': ['./'],
                  'exclude': <Object?>[],
                  'source_roots': [
                    'src/',
                    if (state == 'membership') 'src/left/',
                  ],
                  'membership': {
                    'placements': [
                      {
                        'root': 'pkg/',
                        'rows': [
                          {
                            'owner': 'app',
                            'route': 'left',
                            'source_root': 'src/',
                            'occupied': true,
                          },
                          {
                            'owner': 'app',
                            'route': 'right',
                            'source_root': 'src/',
                            'occupied': true,
                          },
                          {
                            'owner': 'app',
                            'route': 'left',
                            'source_root': 'src/',
                            'special_path': 'facade_actual.dart',
                            'occupied': true,
                          },
                          if (state == 'competing')
                            {'owner': 'app', 'route': 'cover'},
                          if (state == 'pending')
                            {
                              'owner': 'app',
                              'route': 'left',
                              'source_root': 'src/',
                              'special_template': 'facade_{package.name}.dart',
                              'occupied': true,
                            },
                        ],
                      },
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
        ).check(RepositorySelection(root.path));
        expect(report.payload['policy_valid'], true, reason: state);
        final empties = jsonObjects(report.payload['violations'])
            .where((row) => row['code'] == 'STRUCTURE_PLACEMENT_EMPTY');
        final unavailable = jsonObjects(report.payload['unknowns']).where(
          (row) =>
              row['code'] == 'STRUCTURE_UNAVAILABLE' &&
              (row['rule_pointer'] as String? ?? '').startsWith(pointer),
        );
        expect(
          empties.map((row) => (row['path'], row['rule_pointer'])),
          unorderedEquals([
            for (final index in empty) (addresses[index], '$pointer/$index'),
          ]),
          reason: state,
        );
        expect(
          unavailable.map((row) => (row['path'], row['rule_pointer'])),
          unorderedEquals([
            for (final index in unknown) (addresses[index], '$pointer/$index'),
          ]),
          reason: state,
        );
        for (final row in [...empties, ...unavailable]) {
          expect(row['project_id'], 'p');
          expect(row['source_range'], null);
        }
        expect(jsonObject(report.payload['observed']), {
          'files': paths.length,
          'analyzed_files': 0,
          'edges': 0,
        }, reason: state);
        if (state == 'deeper') {
          expect(
            jsonObjects(report.payload['violations'])
                .where((row) => row['code'] == 'STRUCTURE_PLACEMENT_UNMAPPED')
                .map((row) => row['path']),
            ['pkg/src/right/deeper/a.dart'],
          );
        }
      }
    },
  );
  test(
    'normal and exact special placements retain literal cardinality',
    () async {
      final temporary = await Directory.systemTemp.createTemp(
        'archway-special-placement-',
      );
      final root = Directory(await temporary.resolveSymbolicLinks());
      addTearDown(() => root.delete(recursive: true));
      await Directory('${root.path}/pkg/source/deeper').create(recursive: true);
      await File('${root.path}/pkg/pubspec.yaml').writeAsString('name: pkg');
      for (final path in [
        'ordinary.dart',
        'facade.dart',
        'deeper/child.dart',
      ]) {
        await File('${root.path}/pkg/source/$path')
            .writeAsString('class Source {}');
      }
      const pointer = '/structure/discovery/workspace/membership/placements/0';
      for (final scenario in [
        'valid',
        'zero',
        'two-normal',
        'two-special-owners',
        'wrong-special-owner',
        'subtree',
        'empty',
        'unowned',
        'wrong-normal-owner',
        'shared-normal-owner',
        'removed',
        'nonregular',
      ]) {
        final facade = File('${root.path}/pkg/source/facade.dart');
        if (scenario == 'removed' || scenario == 'nonregular') {
          await facade.delete();
        }
        if (scenario == 'nonregular') await Directory(facade.path).create();
        final rows = <Map<String, Object?>>[
          if (scenario != 'empty' && scenario != 'zero')
            {
              'owner': 'a',
              'route': scenario == 'subtree' ? 'tree' : 'entry',
              'source_root': 'source/',
            },
          if (scenario == 'two-normal') {'owner': 'a', 'route': 'wide'},
          if (scenario == 'shared-normal-owner')
            {'owner': 'b', 'route': 'entry', 'source_root': 'source/'},
          if (scenario != 'empty')
            {
              'owner': scenario == 'wrong-special-owner' ? 'b' : 'a',
              'route': 'entry',
              'source_root': 'source/',
              'special_path': 'facade.dart',
            },
          if (scenario == 'two-special-owners')
            {
              'owner': scenario == 'two-special-owners' ? 'b' : 'a',
              'route': 'entry',
              'source_root': 'source/',
              'special_path': 'facade.dart',
            },
        ];
        await File('${root.path}/architecture.yaml').writeAsString(
          jsonEncode({
            'version': 1,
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
              for (final owner in ['a', 'b'])
                {
                  'id': owner,
                  'responsibility': owner,
                  'owns':
                      [
                        'unowned',
                        'wrong-normal-owner',
                        'shared-normal-owner',
                      ].contains(scenario)
                      ? owner == 'a'
                            ? ['pkg/source/facade.dart', 'pkg/source/deeper/']
                            : scenario == 'unowned'
                            ? <Object?>[]
                            : ['pkg/source/ordinary.dart']
                      : owner == 'a'
                      ? ['pkg/source/']
                      : <Object?>[],
                  'public': <Object?>[],
                  'allows': <Object?>[],
                  'routes': ['entry', 'tree', 'wide'],
                },
            ],
            'external_dependencies': {
              'packages': [
                {'project': 'app', 'root': 'pkg/'},
              ],
            },
            'structure': {
              'routes': {
                'entry': {'path': './', 'match': 'parent'},
                'tree': {'path': './', 'match': 'subtree'},
                'wide': {'path': './', 'match': 'subtree'},
              },
              'discovery': {
                'workspace': {
                  'project': 'app',
                  'bindings': ['pkg/'],
                  'scope': ['./'],
                  'exclude': <Object?>[],
                  'source_roots': ['source/'],
                  'membership': {
                    'placements': [
                      {'root': 'pkg/', 'rows': rows},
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
        ).check(RepositorySelection(root.path));
        expect(report.payload['policy_valid'], isTrue, reason: scenario);
        final expected = <(String, String)>[
          if (scenario != 'subtree' && scenario != 'two-normal')
            ('pkg/source/deeper/child.dart', 'STRUCTURE_PLACEMENT_UNMAPPED'),
          if (scenario == 'zero' || scenario == 'empty')
            ('pkg/source/ordinary.dart', 'STRUCTURE_PLACEMENT_UNMAPPED'),
          if (scenario == 'two-normal')
            ('pkg/source/ordinary.dart', 'STRUCTURE_PLACEMENT_AMBIGUOUS'),
          if (scenario == 'unowned')
            ('pkg/source/ordinary.dart', 'STRUCTURE_PLACEMENT_UNOWNED'),
          if (scenario == 'wrong-normal-owner')
            ('pkg/source/ordinary.dart', 'STRUCTURE_PLACEMENT_UNMAPPED'),
          if (scenario == 'two-special-owners')
            ('pkg/source/facade.dart', 'STRUCTURE_PLACEMENT_AMBIGUOUS'),
          if (scenario == 'wrong-special-owner' || scenario == 'empty')
            ('pkg/source/facade.dart', 'STRUCTURE_PLACEMENT_UNMAPPED'),
        ]..sort((a, b) => a.$1.compareTo(b.$1));
        expect(
          jsonObjects(report.payload['violations'])
              .where(
                (row) =>
                    (row['code'] as String).startsWith('STRUCTURE_PLACEMENT'),
              )
              .map(
                (row) => (
                  row['path'],
                  row['code'],
                  row['rule_pointer'],
                  row['project_id'],
                  row['source_range'],
                ),
              ),
          [for (final row in expected) (row.$1, row.$2, pointer, 'app', null)],
          reason: scenario,
        );
        expect(
          jsonObject(report.payload['observed'])['files'],
          ['removed', 'nonregular'].contains(scenario) ? 2 : 3,
          reason: scenario,
        );
        final loaded = await loadPlan(RepositorySelection(root.path));
        final plan =
            loaded.plan ?? fail('Expected configured placement policy.');
        final planned = plan.owner('pkg/source/facade.dart');
        expect(
          (planned.ownership, planned.ownerId),
          ('owned', 'a'),
          reason: scenario,
        );
        if (scenario == 'nonregular') await Directory(facade.path).delete();
        if (scenario == 'removed' || scenario == 'nonregular') {
          await facade.writeAsString('class Source {}');
        }
      }
    },
  );
  test('required exact files retain acquired refused routes through delivered cancellation', () async {
    for (final cancel in [false, true]) {
      final temporary = await Directory.systemTemp.createTemp(
        'archway-required-refusal-',
      );
      final root = Directory(await temporary.resolveSymbolicLinks());
      addTearDown(() => root.delete(recursive: true));
      await Directory('${root.path}/pkg').create();
      await File('${root.path}/pkg/blocked')
          .writeAsString('regular extensionless prefix');
      await File('${root.path}/pkg/pubspec.yaml').writeAsString('name: actual');
      await File('${root.path}/architecture.yaml').writeAsString(
        jsonEncode({
          'version': 1,
          'projects': [
            {
              'id': 'app',
              'adapter': 'dart',
              'package_roots': ['./'],
            },
          ],
          'scope': <Object?>[],
          'exclude': <Object?>[],
          'nodes': <Object?>[],
          'external_dependencies': {
            'packages': [
              {'project': 'app', 'root': 'pkg/'},
            ],
          },
          'structure': {
            'discovery': {
              'current': {
                'project': 'app',
                'bindings': ['pkg/'],
                'scope': ['pkg/'],
                'exclude': <Object?>[],
                'source_roots': ['blocked/child/'],
              },
            },
            'required_files': [
              {'project': 'app', 'root': 'pkg/', 'path': 'blocked/child'},
            ],
          },
        }),
      );
      final cancellation = Completer<void>();
      final report = await Inspection(
        cancelled: cancellation.future,
        startProcess:
            (
              command,
              arguments, {
              required workingDirectory,
              required environment,
            }) async {
              if (cancel && !cancellation.isCompleted) {
                cancellation.complete();
                await Future<void>.delayed(Duration.zero);
              }
              throw ProcessException(command, arguments, 'Unavailable SDK');
            },
      ).check(RepositorySelection(root.path));
      expect(report.diagnostics, isEmpty);
      const pointer = '/structure/required_files/0';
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
        [('STRUCTURE_REQUIRED_MISSING', 'pkg/blocked/child', 'app', null)],
        reason: 'cancel=$cancel',
      );
      expect(
        jsonObjects(report.payload['unknowns'])
            .where((row) => row['rule_pointer'] == pointer),
        isEmpty,
        reason: 'cancel=$cancel',
      );
      expect(jsonObject(report.payload['input_identity'])['rechecked'], isTrue);
      expect(jsonObject(report.payload['observed'])['files'], 0);
      expect(
        jsonObjects(report.payload['tool_errors'])
            .any((row) => row['code'] == 'INSPECTION_CANCELLED'),
        cancel,
      );
    }
  });
  test('configured forbidden paths assess finite predicates before compiler admission', () async {
    for (final (token, suffix, comparison) in [
      ('blocked', '.dart', 'exact'),
      ('sealed', '.g.dart', 'unicode_lowercase'),
    ]) {
      final temporary = await Directory.systemTemp.createTemp('archway-paths-');
      final root = Directory(await temporary.resolveSymbolicLinks());
      addTearDown(() => root.delete(recursive: true));
      final planted = [
        'P/$token/plain$suffix',
        'P/denied/plain$suffix',
        'P/${token}_plain$suffix',
        'P/other/name_$token$suffix',
        'P/other/$token/plain$suffix',
        'P/$token/exempt$suffix',
        'P/$token/exempt_extra$suffix',
        'P/$token/plain.txt',
        if (suffix == '.g.dart') 'P/denied/not_generated.dart',
        'foreign/$token/plain$suffix',
      ];
      for (final path in planted) {
        await File('${root.path}/$path').create(recursive: true);
      }
      await Directory('${root.path}/outside').create();
      await Link('${root.path}/P/$token/hidden').create('../../outside');
      final folded = comparison == 'unicode_lowercase';
      final configuredToken = folded ? token.toUpperCase() : token;
      final configuredSuffix = folded ? suffix.toUpperCase() : suffix;
      final container = folded ? 'p/' : 'P/';
      final rows = [
        {
          'select': [
            {
              'kind': 'source',
              'owner': 'a',
              'path': {
                'prefix': container,
                'immediate_tokens': [configuredToken, 'denied'],
                'suffix': configuredSuffix,
              },
            },
          ],
          'exempt': [
            folded
                ? 'P/$token/exempt$suffix'.toUpperCase()
                : 'P/$token/exempt$suffix',
            'P/$token/never-used$suffix',
          ],
        },
        {
          'select': [
            {
              'path': {
                'prefix': container,
                'filename_prefix': '${configuredToken}_',
                'suffix': configuredSuffix,
              },
            },
          ],
        },
        {
          'select': [
            {
              'path': {
                'prefix': '${container}other/',
                'basename_contains': configuredToken,
                'suffix': configuredSuffix,
              },
            },
          ],
        },
        {
          'select': [
            {
              'path': {'exact': 'foreign/$token/plain$suffix'},
              'owner': 'a',
            },
          ],
        },
      ];
      await File('${root.path}/architecture.yaml').writeAsString(
        jsonEncode({
          'version': 1,
          'projects': <Object?>[],
          'scope': ['P/', 'foreign/'],
          'exclude': <Object?>[],
          'nodes': [
            {
              'id': 'a',
              'responsibility': 'A',
              'owns': ['P/'],
              'public': <Object?>[],
              'allows': <Object?>[],
            },
            {
              'id': 'b',
              'responsibility': 'B',
              'owns': ['foreign/'],
              'public': <Object?>[],
              'allows': <Object?>[],
            },
          ],
          'structure': {
            'forbidden_paths': [
              for (final row in rows) {...row, 'comparison': comparison},
            ],
          },
        }),
      );
      final report = await Inspection().check(RepositorySelection(root.path));
      expect(report.diagnostics, isEmpty);
      expect(
        jsonObjects(report.payload['violations'])
            .where((row) => row['code'] == 'STRUCTURE_PATH_FORBIDDEN')
            .map(
              (row) => (
                row['rule_pointer'],
                row['path'],
                row['project_id'],
                row['source_range'],
              ),
            )
            .toSet(),
        {
          ('/structure/forbidden_paths/0', 'P/$token/plain$suffix', null, null),
          ('/structure/forbidden_paths/0', 'P/denied/plain$suffix', null, null),
          (
            '/structure/forbidden_paths/0',
            'P/$token/exempt_extra$suffix',
            null,
            null,
          ),
          (
            '/structure/forbidden_paths/1',
            'P/${token}_plain$suffix',
            null,
            null,
          ),
          (
            '/structure/forbidden_paths/2',
            'P/other/name_$token$suffix',
            null,
            null,
          ),
        },
      );
      expect(
        jsonObjects(report.payload['unknowns'])
            .where((row) => row['code'] == 'STRUCTURE_UNAVAILABLE')
            .map((row) => row['rule_pointer'])
            .toSet(),
        contains('/structure/forbidden_paths/0'),
      );
      expect(report.status, 'incomplete');
      expect(
        jsonObject(report.payload['observed'])['files'],
        suffix == '.g.dart' ? 9 : 8,
      );
      if (suffix == '.g.dart') {
        expect(
          jsonObjects(jsonObject(report.payload['coverage'])['files'])
              .map((row) => row['path']),
          contains('P/denied/not_generated.dart'),
        );
      }
    }
    final temporary = await Directory.systemTemp.createTemp(
      'archway-path-domain-',
    );
    final root = Directory(await temporary.resolveSymbolicLinks());
    addTearDown(() => root.delete(recursive: true));
    await File('${root.path}/bad/blocked.dart').create(recursive: true);
    await Directory('${root.path}/outside').create();
    await Link('${root.path}/src').create('outside');
    final boundedPolicy = <String, Object?>{
      'version': 1,
      'projects': <Object?>[],
      'scope': ['bad/', 'src/'],
      'exclude': <Object?>[],
      'nodes': [
        {
          'id': 'a',
          'responsibility': 'A',
          'owns': ['bad/', 'src/'],
          'public': <Object?>[],
          'allows': <Object?>[],
        },
      ],
      'structure': <String, Object?>{
        'forbidden_paths': <Object?>[
          {
            'select': [
              {
                'kind': 'source',
                'path': {'exact': 'bad/blocked.dart'},
              },
            ],
          },
          {
            'comparison': 'unicode_lowercase',
            'select': [
              {
                'kind': 'source',
                'path': {'exact': 'SRC/a.dart'},
              },
            ],
            'exempt': ['src/A.dart'],
          },
          {
            'select': [
              {
                'kind': 'source',
                'path': {'exact': 'src/a.dart', 'filename_prefix': 'other_'},
              },
            ],
          },
          {
            'select': [
              {
                'kind': 'source',
                'path': {'exact': 'src/exempt.dart'},
              },
              {
                'kind': 'source',
                'path': {'exact': 'src/a.dart'},
              },
            ],
            'exempt': ['src/exempt.dart'],
          },
        ],
      },
    };
    final policyFile = File('${root.path}/architecture.yaml');
    await policyFile.writeAsString(jsonEncode(boundedPolicy));
    final exempt = await Inspection().check(RepositorySelection(root.path));
    expect(exempt.diagnostics, isEmpty);
    expect(
      jsonObjects(exempt.payload['violations'])
          .where((row) => row['code'] == 'STRUCTURE_PATH_FORBIDDEN')
          .map(
            (row) => (
              row['rule_pointer'],
              row['path'],
              row['project_id'],
              row['source_range'],
            ),
          ),
      [('/structure/forbidden_paths/0', 'bad/blocked.dart', null, null)],
    );
    expect(
      jsonObjects(exempt.payload['unknowns'])
          .where(
            (row) =>
                (row['rule_pointer'] as String?)?.startsWith(
                  '/structure/forbidden_paths/',
                ) ??
                false,
          )
          .map(
            (row) => (
              row['code'],
              row['rule_pointer'],
              row['path'],
              row['project_id'],
              row['source_range'],
            ),
          ),
      [
        (
          'STRUCTURE_UNAVAILABLE',
          '/structure/forbidden_paths/3',
          'src/',
          null,
          null,
        ),
      ],
    );
    expect(jsonObject(exempt.payload['observed'])['files'], 1);
    boundedPolicy['scope'] = ['bad/', 'src/a.dart'];
    ((boundedPolicy['structure'] as Map)['forbidden_paths'] as List).add({
      'select': [
        {
          'kind': 'source',
          'path': {'exact': 'src/b.dart'},
        },
      ],
    });
    await policyFile.writeAsString(jsonEncode(boundedPolicy));
    final bounded = await Inspection().check(RepositorySelection(root.path));
    expect(bounded.diagnostics, isEmpty);
    expect(
      jsonObjects(bounded.payload['violations'])
          .where((row) => row['code'] == 'STRUCTURE_PATH_FORBIDDEN')
          .map(
            (row) => (
              row['rule_pointer'],
              row['path'],
              row['project_id'],
              row['source_range'],
            ),
          ),
      [('/structure/forbidden_paths/0', 'bad/blocked.dart', null, null)],
    );
    expect(
      jsonObjects(bounded.payload['unknowns'])
          .where(
            (row) =>
                (row['rule_pointer'] as String?)?.startsWith(
                  '/structure/forbidden_paths/',
                ) ??
                false,
          )
          .map(
            (row) => (
              row['code'],
              row['rule_pointer'],
              row['path'],
              row['project_id'],
              row['source_range'],
            ),
          ),
      [
        (
          'STRUCTURE_UNAVAILABLE',
          '/structure/forbidden_paths/3',
          'src/a.dart',
          null,
          null,
        ),
      ],
    );
    expect(jsonObject(bounded.payload['observed'])['files'], 1);
    await File('${root.path}/pubspec.yaml').writeAsString('name: domain');
    boundedPolicy['projects'] = [
      {
        'id': 'app',
        'adapter': 'dart',
        'package_roots': ['./'],
      },
    ];
    boundedPolicy['external_dependencies'] = {
      'packages': [
        {'project': 'app', 'root': './'},
      ],
    };
    final structure = boundedPolicy['structure'] as Map;
    final membership = <String, Object?>{};
    structure['discovery'] = {
      'workspace': {
        'project': 'app',
        'bindings': ['./'],
        'scope': ['./'],
        'exclude': <Object?>[],
        'source_roots': ['src/'],
        'membership': membership,
      },
    };
    (structure['forbidden_paths'] as List).addAll([
      {
        'profile': 'workspace',
        'select': [
          {
            'kind': 'source',
            'path': {'exact': 'src/a.dart'},
          },
        ],
      },
      {
        'profile': 'workspace',
        'select': [
          {
            'kind': 'source',
            'path': {'exact': 'src/b.dart'},
          },
        ],
      },
    ]);
    for (final selection in ['full', 'selected', 'aligned', 'endpoint']) {
      if (selection != 'full') {
        membership['scope'] = [selection == 'endpoint' ? 'src' : 'src/a.dart'];
      }
      membership.remove('exclude');
      if (selection == 'aligned') membership['exclude'] = ['src/a.dart'];
      await policyFile.writeAsString(jsonEncode(boundedPolicy));
      final profiled = await Inspection(
        startProcess:
            (
              command,
              arguments, {
              required workingDirectory,
              required environment,
            }) async =>
                throw ProcessException(command, arguments, 'Unavailable SDK'),
      ).check(RepositorySelection(root.path));
      expect(profiled.diagnostics, isEmpty);
      expect(
        jsonObjects(profiled.payload['unknowns'])
            .where(
              (row) =>
                  (row['rule_pointer'] as String?)?.startsWith(
                    '/structure/forbidden_paths/',
                  ) ??
                  false,
            )
            .map(
              (row) => (
                row['code'],
                row['rule_pointer'],
                row['path'],
                row['project_id'],
                row['source_range'],
              ),
            )
            .toSet(),
        {
          (
            'STRUCTURE_UNAVAILABLE',
            '/structure/forbidden_paths/3',
            'src/a.dart',
            null,
            null,
          ),
          if (!['aligned', 'endpoint'].contains(selection))
            (
              'STRUCTURE_UNAVAILABLE',
              '/structure/forbidden_paths/5',
              'src/a.dart',
              'app',
              null,
            ),
        },
        reason: selection,
      );
      expect(
        jsonObjects(profiled.payload['violations'])
            .where((row) => row['code'] == 'STRUCTURE_PATH_FORBIDDEN')
            .map(
              (row) => (
                row['rule_pointer'],
                row['path'],
                row['project_id'],
                row['source_range'],
              ),
            ),
        [('/structure/forbidden_paths/0', 'bad/blocked.dart', null, null)],
      );
      expect(jsonObject(profiled.payload['observed'])['files'], 1);
    }

    structure.remove('discovery');
    boundedPolicy['projects'] = <Object?>[];
    boundedPolicy.remove('external_dependencies');
    boundedPolicy['nodes'] = [
      (boundedPolicy['nodes'] as List).first,
      {
        'id': 'b',
        'responsibility': 'B',
        'owns': ['SRC/'],
        'public': <Object?>[],
        'allows': <Object?>[],
      },
    ];
    final ownerRules = structure['forbidden_paths'] as List;
    ownerRules.removeRange(5, ownerRules.length);
    ownerRules.addAll([
      {
        'select': [
          {
            'kind': 'source',
            'owner': 'b',
            'path': {'exact': 'src/a.dart'},
          },
        ],
      },
      {
        'select': [
          {
            'kind': 'source',
            'owner': 'a',
            'path': {'exact': 'src/a.dart'},
          },
        ],
      },
    ]);
    await policyFile.writeAsString(jsonEncode(boundedPolicy));
    final owned = await Inspection().check(RepositorySelection(root.path));
    expect(owned.diagnostics, isEmpty);
    expect(
      jsonObjects(owned.payload['unknowns'])
          .where(
            (row) =>
                (row['rule_pointer'] as String?)?.startsWith(
                  '/structure/forbidden_paths/',
                ) ??
                false,
          )
          .map(
            (row) => (
              row['code'],
              row['rule_pointer'],
              row['path'],
              row['project_id'],
              row['source_range'],
            ),
          )
          .toSet(),
      {
        for (final row in [3, 6])
          (
            'STRUCTURE_UNAVAILABLE',
            '/structure/forbidden_paths/$row',
            'src/a.dart',
            null,
            null,
          ),
      },
    );
    boundedPolicy['scope'] = ['bad/', 'SRC/'];
    boundedPolicy['exclude'] = ['src/a.dart'];
    ownerRules.addAll([
      for (final owner in ['b', 'a'])
        {
          'comparison': 'unicode_lowercase',
          'select': [
            {
              'kind': 'source',
              'owner': owner,
              'path': {'exact': 'src/a.dart'},
            },
          ],
        },
    ]);
    final foldedReports = <Report>[];
    for (final selected in ['SRC/', 'SRC/a.dart']) {
      boundedPolicy['scope'] = ['bad/', selected];
      await policyFile.writeAsString(jsonEncode(boundedPolicy));
      final foldedOwner = await Inspection().check(
        RepositorySelection(root.path),
      );
      expect(foldedOwner.diagnostics, isEmpty);
      expect(
        jsonObjects(foldedOwner.payload['unknowns'])
            .where(
              (row) =>
                  (row['rule_pointer'] as String?)?.startsWith(
                    '/structure/forbidden_paths/',
                  ) ??
                  false,
            )
            .map(
              (row) => (
                row['code'],
                row['rule_pointer'],
                row['path'],
                row['project_id'],
                row['source_range'],
              ),
            )
            .toSet(),
        {
          (
            'STRUCTURE_UNAVAILABLE',
            '/structure/forbidden_paths/7',
            selected,
            null,
            null,
          ),
          if (selected == 'SRC/')
            (
              'STRUCTURE_UNAVAILABLE',
              '/structure/forbidden_paths/8',
              selected,
              null,
              null,
            ),
        },
      );
      foldedReports.add(foldedOwner);
    }
    for (final report in [owned, ...foldedReports]) {
      expect(
        jsonObjects(report.payload['violations'])
            .where((row) => row['code'] == 'STRUCTURE_PATH_FORBIDDEN')
            .map(
              (row) => (
                row['rule_pointer'],
                row['path'],
                row['project_id'],
                row['source_range'],
              ),
            ),
        [('/structure/forbidden_paths/0', 'bad/blocked.dart', null, null)],
      );
      expect(jsonObject(report.payload['observed'])['files'], 1);
    }

    await Link('${root.path}/src').delete();
    await Directory('${root.path}/src').create();
    await File('${root.path}/src/a.dart').create();
    await File('${root.path}/src/live.dart').create();
    await Link('${root.path}/src/hidden').create('../outside');
    boundedPolicy['scope'] = ['bad/', 'src/'];
    boundedPolicy['exclude'] = ['src/a.dart', 'src/hidden/', 'pubspec.yaml'];
    boundedPolicy['projects'] = [
      {
        'id': 'app',
        'adapter': 'dart',
        'package_roots': ['./'],
      },
    ];
    boundedPolicy['external_dependencies'] = {
      'packages': [
        {'project': 'app', 'root': './'},
      ],
    };
    structure['discovery'] = {
      'workspace': {
        'project': 'app',
        'bindings': ['./'],
        'scope': ['./'],
        'exclude': <Object?>[],
        'source_roots': ['src/'],
        'membership': <String, Object?>{},
      },
    };
    structure['forbidden_paths'] = <Object?>[
      {
        'select': [
          {
            'kind': 'source',
            'path': {'exact': 'bad/blocked.dart'},
          },
        ],
      },
      {
        'select': [
          {
            'kind': 'source',
            'path': {'exact': 'src/a.dart'},
          },
        ],
      },
      {
        'profile': 'workspace',
        'select': [
          {
            'kind': 'source',
            'path': {'prefix': 'src/hidden/'},
          },
        ],
      },
      {
        'select': [
          {
            'kind': 'source',
            'path': {'exact': 'src/uncertain/a.dart'},
          },
        ],
      },
      {
        'select': [
          {
            'path': {'exact': 'pubspec.yaml'},
          },
        ],
      },
    ];
    for (final state in [
      'complete',
      'child-gap',
      'ancestor-gap',
      'exact-exclude',
      'membership-exact',
      'membership-prefix',
    ]) {
      if (state == 'child-gap') {
        await Link('${root.path}/src/uncertain').create('../outside');
      }
      if (state == 'ancestor-gap') {
        await Directory('${root.path}/src').delete(recursive: true);
        await Link('${root.path}/src').create('outside');
      }
      if (state == 'exact-exclude') boundedPolicy['exclude'] = ['src'];
      final membershipExcluded = state.startsWith('membership-');
      if (membershipExcluded) {
        boundedPolicy['exclude'] = ['pubspec.yaml'];
        ((structure['discovery'] as Map)['workspace'] as Map)['membership'] = {
          'exclude': [
            state == 'membership-exact' ? 'src/a.dart' : 'src/hidden/',
          ],
        };
        final rules = structure['forbidden_paths'] as List;
        for (final index in [1, 3]) {
          rules[index] = <String, Object?>{
            ...jsonObject(rules[index]),
            'profile': 'workspace',
          };
        }
      }
      await policyFile.writeAsString(jsonEncode(boundedPolicy));
      final excluded = await Inspection(
        startProcess:
            (
              command,
              arguments, {
              required workingDirectory,
              required environment,
            }) async =>
                throw ProcessException(command, arguments, 'Unavailable SDK'),
      ).check(RepositorySelection(root.path));
      expect(excluded.diagnostics, isEmpty);
      expect(
        jsonObjects(excluded.payload['unknowns'])
            .where(
              (row) =>
                  (row['rule_pointer'] as String?)?.startsWith(
                    '/structure/forbidden_paths/',
                  ) ??
                  false,
            )
            .map(
              (row) => (
                row['code'],
                row['rule_pointer'],
                row['path'],
                row['project_id'],
                row['source_range'],
              ),
            )
            .toSet(),
        {
          if (['exact-exclude', 'membership-prefix'].contains(state))
            (
              'STRUCTURE_UNAVAILABLE',
              '/structure/forbidden_paths/1',
              'src/',
              membershipExcluded ? 'app' : null,
              null,
            ),
          if (['exact-exclude', 'membership-exact'].contains(state))
            (
              'STRUCTURE_UNAVAILABLE',
              '/structure/forbidden_paths/2',
              'src/',
              'app',
              null,
            ),
          if (state != 'complete')
            (
              'STRUCTURE_UNAVAILABLE',
              '/structure/forbidden_paths/3',
              ['ancestor-gap', 'exact-exclude'].contains(state) ||
                      membershipExcluded
                  ? 'src/'
                  : 'src/uncertain/',
              membershipExcluded ? 'app' : null,
              null,
            ),
        },
        reason: 'ordinary exclusions, state=$state',
      );
      expect(
        jsonObjects(excluded.payload['violations'])
            .where((row) => row['code'] == 'STRUCTURE_PATH_FORBIDDEN')
            .map(
              (row) => (
                row['rule_pointer'],
                row['path'],
                row['project_id'],
                row['source_range'],
              ),
            ),
        [
          ('/structure/forbidden_paths/0', 'bad/blocked.dart', null, null),
          ('/structure/forbidden_paths/4', 'pubspec.yaml', 'app', null),
        ],
      );
      expect(
        jsonObject(excluded.payload['observed'])['files'],
        ['ancestor-gap', 'exact-exclude'].contains(state) || membershipExcluded
            ? 1
            : 2,
      );
    }
    // The available original root supplies native name truth even when a
    // selected descendant cannot be traversed. A mismatched name is false.
    await File('${root.path}/lib/visible.dart').create(recursive: true);
    await Link('${root.path}/lib/hidden').create('../outside');
    boundedPolicy['scope'] = ['bad/', 'lib/'];
    boundedPolicy['exclude'] = <Object?>[];
    (((boundedPolicy['nodes'] as List).first as Map)['owns'] as List).add(
      'lib/',
    );
    structure['discovery'] = {
      'workspace': {
        'project': 'app',
        'bindings': ['./'],
        'scope': ['./'],
        'exclude': <Object?>[],
        'source_roots': ['lib/'],
        'membership': <String, Object?>{},
      },
    };
    structure['forbidden_paths'] = [
      {
        'select': [
          {
            'kind': 'source',
            'path': {'exact': 'bad/blocked.dart'},
          },
        ],
      },
      for (final name in ['actual', 'other'])
        {
          'profile': 'workspace',
          'select': [
            {
              'kind': 'source',
              'root': './',
              'package_name': name,
              'path': {'prefix': 'lib/hidden/'},
            },
          ],
        },
    ];
    for (final (document, refusedRoot) in [
      ('name: actual\n', false),
      ('[invalid, MAIN]', false),
      ('name: actual\n', true),
    ]) {
      if (refusedRoot) {
        await Directory('${root.path}/lib').delete(recursive: true);
        await Link('${root.path}/lib').create('outside');
      }
      await File('${root.path}/pubspec.yaml').writeAsString(document);
      await policyFile.writeAsString(jsonEncode(boundedPolicy));
      final namedGap = await Inspection(
        startProcess:
            (
              command,
              arguments, {
              required workingDirectory,
              required environment,
            }) async =>
                throw ProcessException(command, arguments, 'Unavailable SDK'),
      ).check(RepositorySelection(root.path));
      expect(namedGap.diagnostics, isEmpty);
      expect(
        jsonObjects(namedGap.payload['unknowns'])
            .where(
              (row) =>
                  (row['rule_pointer'] as String?)?.startsWith(
                    '/structure/forbidden_paths/',
                  ) ??
                  false,
            )
            .map(
              (row) => (
                row['code'],
                row['rule_pointer'],
                row['path'],
                row['project_id'],
                row['source_range'],
              ),
            )
            .toSet(),
        {
          if (document.startsWith('name:'))
            (
              'STRUCTURE_UNAVAILABLE',
              '/structure/forbidden_paths/1',
              refusedRoot ? 'lib/' : 'lib/hidden/',
              'app',
              null,
            ),
        },
        reason: document,
      );
      expect(
        jsonObjects(namedGap.payload['violations'])
            .where((row) => row['code'] == 'STRUCTURE_PATH_FORBIDDEN')
            .map(
              (row) => (
                row['rule_pointer'],
                row['path'],
                row['project_id'],
                row['source_range'],
              ),
            ),
        [('/structure/forbidden_paths/0', 'bad/blocked.dart', null, null)],
      );
      expect(
        jsonObjects(namedGap.payload['unknowns']).any(
          (row) =>
              row['code'] == 'STRUCTURE_UNAVAILABLE' &&
              !(row['rule_pointer'] as String).startsWith(
                '/structure/forbidden_paths/',
              ),
        ),
        isTrue,
      );
      expect(
        jsonObject(namedGap.payload['observed'])['files'],
        refusedRoot ? 1 : 2,
      );
      expect(
        jsonObject(namedGap.payload['input_identity'])['rechecked'],
        isTrue,
      );
    }
  });
  test('retired path bans include actual unowned source and selected or discovered MAIN', () async {
    final temporary = await Directory.systemTemp.createTemp('archway-retired-');
    final root = Directory(await temporary.resolveSymbolicLinks());
    addTearDown(() => root.delete(recursive: true));
    for (final path in [
      'retired/free.dart',
      'replacement/free.dart',
      'retired_extra/free.dart',
      'retired/selected/pubspec.yaml',
      'retired/discovered/pubspec.yaml',
      'replacement/pubspec.yaml',
      'retired_extra/pubspec.yaml',
    ]) {
      await File('${root.path}/$path').create(recursive: true);
      await File('${root.path}/$path').writeAsString(
        path.endsWith('.yaml') ? '[invalid, MAIN]' : 'class Free {}',
      );
    }
    await File('${root.path}/retired/discovered/pubspec.yaml')
        .writeAsString('name: actual_name');
    await Directory('${root.path}/outside').create();
    await Link('${root.path}/retired/hidden').create('../outside');
    await File('${root.path}/architecture.yaml').writeAsString(
      jsonEncode({
        'version': 1,
        'projects': [
          {
            'id': 'app',
            'adapter': 'dart',
            'package_roots': ['./'],
          },
        ],
        'scope': ['retired/', 'replacement/', 'retired_extra/'],
        'exclude': <Object?>[],
        'nodes': <Object?>[],
        'external_dependencies': {
          'packages': [
            {'project': 'app', 'root': 'retired/selected/'},
          ],
        },
        'structure': {
          'discovery': {
            'workspace': {
              'project': 'app',
              'bindings': ['retired/selected/'],
              'scope': ['retired/', 'replacement/', 'retired_extra/'],
              'exclude': <Object?>[],
              'source_roots': ['lib/'],
            },
          },
          'forbidden_paths': [
            {
              'select': [
                {
                  'path': {'prefix': 'retired/'},
                },
              ],
            },
            {
              'profile': 'workspace',
              'select': [
                {
                  'kind': 'main',
                  'path': {'prefix': 'retired/'},
                },
              ],
            },
            {
              'profile': 'workspace',
              'select': [
                {
                  'kind': 'main',
                  'package_name': 'actual_name',
                  'path': {'prefix': 'retired/'},
                },
              ],
            },
          ],
        },
      }),
    );
    final report = await Inspection(
      startProcess: (
        command,
        arguments, {
        required workingDirectory,
        required environment,
      }) async => throw ProcessException(command, arguments, 'Unavailable SDK'),
    ).check(RepositorySelection(root.path));
    expect(report.diagnostics, isEmpty);
    expect(
      jsonObjects(report.payload['violations'])
          .where((row) => row['code'] == 'STRUCTURE_PATH_FORBIDDEN')
          .map(
            (row) => (
              row['rule_pointer'],
              row['path'],
              row['project_id'],
              row['source_range'],
            ),
          )
          .toSet(),
      {
        ('/structure/forbidden_paths/0', 'retired/free.dart', null, null),
        (
          '/structure/forbidden_paths/2',
          'retired/discovered/pubspec.yaml',
          'app',
          null,
        ),
        for (final index in [0, 1])
          for (final name in ['selected', 'discovered'])
            (
              '/structure/forbidden_paths/$index',
              'retired/$name/pubspec.yaml',
              'app',
              null,
            ),
      },
    );
    expect(
      jsonObjects(report.payload['unknowns'])
          .where((row) => row['code'] == 'STRUCTURE_UNAVAILABLE')
          .map((row) => row['rule_pointer'])
          .toSet(),
      containsAll([
        '/structure/forbidden_paths/0',
        '/structure/forbidden_paths/1',
      ]),
    );
    expect(report.status, 'incomplete');
    expect(jsonObject(report.payload['observed'])['files'], 3);

    // A second actual project read observes new MAIN kinds after the first
    // retained their bytes. Old invalid/nonmatching names are no longer facts.
    final policyFile = File('${root.path}/architecture.yaml');
    final conflictedPolicy = jsonObject(
      jsonDecode(await policyFile.readAsString()),
    );
    (conflictedPolicy['projects'] as List).add({
      'id': 'z',
      'adapter': 'dart',
      'package_roots': ['./'],
    });
    ((conflictedPolicy['external_dependencies'] as Map)['packages'] as List)
        .addAll([
          {
            'project': 'z',
            'root': 'retired/selected/',
            'dependencies': {'allow': <Object?>[]},
          },
          {
            'project': 'z',
            'root': 'retired/discovered/',
            'dependencies': {'allow': <Object?>[]},
          },
        ]);
    final structure = conflictedPolicy['structure'] as Map;
    ((structure['discovery'] as Map)['workspace'] as Map)['membership'] =
        <String, Object?>{};
    final bans = structure['forbidden_paths'] as List;
    (((bans[2] as Map)['select'] as List).single as Map)['package_name'] =
        'different';
    bans.add({
      'profile': 'workspace',
      'select': [
        {
          'kind': 'source',
          'package_name': 'any_name',
          'path': {'prefix': 'retired/'},
        },
      ],
    });
    final source = File('${root.path}/retired/selected/lib/a.dart');
    await source.create(recursive: true);
    await source.writeAsString('class A {}');
    await policyFile.writeAsString(jsonEncode(conflictedPolicy));
    final conflicted = await runZoned(
      () => Inspection(
        startProcess:
            (
              command,
              arguments, {
              required workingDirectory,
              required environment,
            }) async =>
                throw ProcessException(command, arguments, 'Unavailable SDK'),
      ).check(RepositorySelection(root.path)),
      zoneValues: {
        #archwayBeforeProjectInspection: (String project) {
          if (project != 'z') return;
          for (final name in ['selected', 'discovered']) {
            final main = File('${root.path}/retired/$name/pubspec.yaml');
            main.deleteSync();
            Directory(main.path).createSync();
          }
        },
      },
    );
    expect(conflicted.diagnostics, isEmpty);
    expect(
      jsonObjects(conflicted.payload['unknowns'])
          .where((row) => row['code'] == 'STRUCTURE_UNAVAILABLE')
          .map(
            (row) => (
              row['rule_pointer'],
              row['path'],
              row['project_id'],
              row['source_range'],
            ),
          ),
      containsAll([
        (
          '/structure/forbidden_paths/2',
          'retired/discovered/pubspec.yaml',
          'app',
          null,
        ),
        (
          '/structure/forbidden_paths/3',
          'retired/selected/lib/a.dart',
          'app',
          null,
        ),
      ]),
    );
    expect(
      jsonObjects(conflicted.payload['violations'])
          .where((row) => row['code'] == 'STRUCTURE_PATH_FORBIDDEN')
          .map((row) => (row['rule_pointer'], row['path']))
          .toSet(),
      {
        ('/structure/forbidden_paths/0', 'retired/free.dart'),
        ('/structure/forbidden_paths/0', 'retired/selected/lib/a.dart'),
      },
    );
    expect(
      jsonObjects(
        jsonObject(conflicted.payload['input_identity'])['changed_inputs'],
      ).map((row) => row['path']),
      containsAll([
        'retired/selected/pubspec.yaml',
        'retired/discovered/pubspec.yaml',
      ]),
    );
    expect(conflicted.status, 'incomplete');
    // A declaration path target selects its MAIN before SDK admission, without
    // discovery or a native declaration rule on the registered target binding.
    final targetTemporary = await Directory.systemTemp.createTemp(
      'archway-target-main-',
    );
    final targetRoot = Directory(await targetTemporary.resolveSymbolicLinks());
    addTearDown(() => targetRoot.delete(recursive: true));
    for (final path in ['selected/lib/a.dart', 'retired/target/lib/core.api']) {
      await File('${targetRoot.path}/$path').create(recursive: true);
    }
    await File('${targetRoot.path}/selected/pubspec.yaml').writeAsString(
      'name: selected\ndependencies: {core: {path: ../retired/target}}\n',
    );
    await File('${targetRoot.path}/retired/target/pubspec.yaml')
        .writeAsString('name: core\n');
    await File('${targetRoot.path}/architecture.yaml').writeAsString(
      jsonEncode({
        'version': 1,
        'projects': [
          {
            'id': 'app',
            'adapter': 'dart',
            'package_roots': ['./'],
          },
        ],
        'scope': ['selected/lib/'],
        'exclude': <Object?>[],
        'nodes': [
          {
            'id': 'a',
            'responsibility': 'A',
            'owns': ['selected/lib/'],
            'public': <Object?>[],
            'allows': <Object?>[],
          },
        ],
        'external_dependencies': {
          'packages': [
            {
              'project': 'app',
              'root': 'selected/',
              'owner': 'a',
              'dependencies': {
                'constraints': {
                  'core': {
                    'source': 'path',
                    'roots': [
                      {'project': 'app', 'root': 'retired/target/'},
                    ],
                    'entrypoint': 'lib/core.api',
                  },
                },
              },
            },
            {'project': 'app', 'root': 'retired/target/', 'owner': 'a'},
          ],
        },
        'structure': {
          'forbidden_paths': [
            {
              'select': [
                {
                  'kind': 'main',
                  'path': {'prefix': 'retired/'},
                },
              ],
            },
          ],
        },
      }),
    );
    final targetSelected = await Inspection(
      startProcess: (
        command,
        arguments, {
        required workingDirectory,
        required environment,
      }) async => throw ProcessException(command, arguments, 'Unavailable SDK'),
    ).check(RepositorySelection(targetRoot.path));
    expect(targetSelected.diagnostics, isEmpty);
    expect(
      jsonObjects(targetSelected.payload['violations'])
          .where((row) => row['code'] == 'STRUCTURE_PATH_FORBIDDEN')
          .map(
            (row) => (
              row['rule_pointer'],
              row['path'],
              row['project_id'],
              row['source_range'],
            ),
          ),
      [
        (
          '/structure/forbidden_paths/0',
          'retired/target/pubspec.yaml',
          'app',
          null,
        ),
      ],
    );
    expect(jsonObject(targetSelected.payload['observed'])['files'], 1);
    expect(
      jsonObject(targetSelected.payload['input_identity'])['rechecked'],
      isTrue,
    );
    // Ordinary context and later package resolution select actual MAINs even
    // with no declaration/discovery configuration. Other metadata is not MAIN.
    for (final scenario in ['ordinary', 'malformed', 'extraction']) {
      final ordinary = await dartFixture(
        main: scenario == 'extraction'
            ? "import 'package:dep/api.dart';\nclass Main extends Api {}"
            : 'class Main {}',
      );
      final ordinaryManifest = File('${ordinary.path}/pubspec.yaml');
      if (scenario == 'malformed') {
        await ordinaryManifest.writeAsString('[not, a, mapping]');
      }
      await File('${ordinary.path}/pubspec_overrides.yaml')
          .writeAsString('dependency_overrides: {}');
      if (scenario == 'extraction') {
        await ordinaryManifest.writeAsString(
          'name: fixture\nenvironment:\n  sdk: ">=3.13.0 <4.0.0"\ndependencies:\n  dep:\n    path: dependency\n',
        );
        await Directory('${ordinary.path}/dependency/lib')
            .create(recursive: true);
        await File(
          '${ordinary.path}/dependency/pubspec.yaml',
        ).writeAsString('name: dep\nenvironment:\n  sdk: ">=3.13.0 <4.0.0"\n');
        await File('${ordinary.path}/dependency/lib/api.dart')
            .writeAsString('class Api {}');
        await File('${ordinary.path}/pubspec.lock').writeAsString(
          'packages:\n  dep:\n    dependency: direct main\n    description:\n      path: dependency\n      relative: true\n    source: path\n    version: "0.0.0"\n',
        );
        final config = File('${ordinary.path}/.dart_tool/package_config.json');
        final mapping = jsonObject(jsonDecode(await config.readAsString()));
        (mapping['packages'] as List).add({
          'name': 'dep',
          'rootUri': '../dependency/',
          'packageUri': 'lib/',
          'languageVersion': '3.13',
        });
        await config.writeAsString(jsonEncode(mapping));
      }
      await File('${ordinary.path}/architecture.yaml').writeAsString(
        jsonEncode({
          'version': 1,
          'projects': [
            {
              'id': 'app',
              'adapter': 'dart',
              'package_roots': ['./'],
            },
          ],
          'scope': ['lib/'],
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
          'structure': {
            'forbidden_paths': [
              {
                'select': [
                  {'kind': 'main'},
                ],
              },
            ],
          },
        }),
      );
      final selected = await Inspection().check(
        RepositorySelection(ordinary.path),
      );
      expect(selected.diagnostics, isEmpty);
      expect(
        jsonObjects(selected.payload['violations'])
            .where((row) => row['code'] == 'STRUCTURE_PATH_FORBIDDEN')
            .map(
              (row) => (
                row['rule_pointer'],
                row['path'],
                row['project_id'],
                row['source_range'],
              ),
            )
            .toSet(),
        {
          ('/structure/forbidden_paths/0', 'pubspec.yaml', 'app', null),
          if (scenario == 'extraction')
            (
              '/structure/forbidden_paths/0',
              'dependency/pubspec.yaml',
              'app',
              null,
            ),
        },
        reason: scenario,
      );
      expect(jsonObject(selected.payload['observed'])['files'], 2);
      expect(
        jsonObject(selected.payload['input_identity'])['rechecked'],
        isTrue,
      );
      expect(
        selected.status,
        scenario == 'malformed' ? 'incomplete' : 'negative',
        reason: scenario,
      );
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
      'version': 1,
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
          if (scenario == 'name-duplicate') {
            ((configured['external_dependencies'] as Map)['packages'] as List)
                .add({'project': 'app', 'root': 'extra/'});
            (profile['bindings'] as List).add('extra/');
          }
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
        case 'unavailable':
          forbidden['exempt'] = <Object?>[];
          await Directory('${root.path}/outside').create();
          await Link('${root.path}/lib/zone/service/one/hidden')
              .create('../../../../outside');
      }
      await File('${root.path}/architecture.yaml')
          .writeAsString(jsonEncode(configured));
      final report = await Inspection().check(RepositorySelection(root.path));
      expect(
        report.diagnostics,
        isEmpty,
        reason: '$scenario ${report.diagnostics}',
      );
      final negatives = jsonObjects(report.payload['violations']);
      final unavailable = jsonObjects(report.payload['unknowns']);
      if (code == null) {
        expect(negatives, isEmpty);
        expect(unavailable, isEmpty);
        expect(report.status, 'ok');
        expect(jsonObject(report.payload['observed'])['files'], 9);
      } else {
        expect(
          negatives.map(
            (row) => (
              row['code'],
              row['rule_pointer'],
              row['path'],
              row['project_id'],
              row['source_range'],
            ),
          ),
          contains((code, pointer, path, project, null)),
          reason: '$scenario $negatives',
        );
      }
      if (scenario == 'unknown-OR') {
        expect(
          unavailable.map(
            (row) => (
              row['code'],
              row['rule_pointer'],
              row['path'],
              row['project_id'],
              row['source_range'],
            ),
          ),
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
        expect(report.status, 'incomplete');
      }
      if (scenario == 'unavailable') {
        expect(report.status, 'incomplete');
        expect(
          unavailable.any((row) => row['code'] == 'STRUCTURE_UNAVAILABLE'),
          isTrue,
        );
      }
      if (scenario == 'root-kind') await File('${root.path}/top').delete();
    }
  });
  test(
    'required exact files assert kind owner and exact public independently',
    () async {
      final temporary = await Directory.systemTemp.createTemp(
        'archway-required-',
      );
      final root = Directory(await temporary.resolveSymbolicLinks());
      addTearDown(() => root.delete(recursive: true));
      await Directory('${root.path}/pkg/lib/directory').create(recursive: true);
      await File('${root.path}/pkg/pubspec.yaml').writeAsString('name: exact');
      for (final name in [
        'ENTRY',
        'PRIVATE',
        'FOREIGN',
        'PRESENT',
        'blocked',
      ]) {
        await File('${root.path}/pkg/$name').writeAsString('ordinary bytes');
      }
      await File('${root.path}/pkg/lib/api.dart').writeAsString('class Api {}');
      await Link('${root.path}/pkg/LINK').create('ENTRY');
      final rows = <Map<String, Object?>>[
        {'path': 'ENTRY', 'owner': 'a', 'public': true},
        {'path': 'MISSING'},
        {'path': 'lib/directory'},
        {'path': 'LINK'},
        {'path': 'FOREIGN', 'owner': 'a'},
        {'path': 'PRIVATE', 'owner': 'a', 'public': true},
        {'path': 'PRESENT'},
        {'path': 'blocked/child'},
        {'path': 'MISSING'},
        {
          'path': 'lib/api.dart',
          'owner': 'a',
          'in_corpus': true,
          'public': true,
        },
      ];
      await File('${root.path}/architecture.yaml').writeAsString(
        jsonEncode({
          'version': 1,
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
              'owns': [
                'pkg/ENTRY',
                'pkg/PRIVATE',
                'pkg/PRIVATE.extra',
                'pkg/lib/',
              ],
              'public': ['pkg/ENTRY', 'pkg/PRIVATE.extra', 'pkg/lib/api.dart'],
              'allows': <Object?>[],
            },
            {
              'id': 'b',
              'responsibility': 'B',
              'owns': ['pkg/FOREIGN'],
              'public': <Object?>[],
              'allows': <Object?>[],
            },
          ],
          'external_dependencies': {
            'packages': [
              {'project': 'app', 'root': 'pkg/'},
            ],
          },
          'structure': {
            'required_files': [
              for (final row in rows)
                {'project': 'app', 'root': 'pkg/', ...row},
            ],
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
      ).check(RepositorySelection(root.path));
      expect(report.diagnostics, isEmpty);
      expect(
        jsonObjects(report.payload['violations'])
            .where(
              (row) => (row['code'] as String).startsWith('STRUCTURE_REQUIRED'),
            )
            .map(
              (row) => (
                row['code'],
                row['rule_pointer'],
                row['path'],
                row['project_id'],
                row['source_range'],
              ),
            ),
        [
          for (final (index, code, path) in [
            (1, 'MISSING', 'MISSING'),
            (2, 'KIND', 'lib/directory'),
            (3, 'KIND', 'LINK'),
            (4, 'OWNER', 'FOREIGN'),
            (5, 'PUBLIC', 'PRIVATE'),
            (7, 'MISSING', 'blocked/child'),
            (8, 'MISSING', 'MISSING'),
          ])
            (
              'STRUCTURE_REQUIRED_$code',
              '/structure/required_files/$index',
              'pkg/$path',
              'app',
              null,
            ),
        ]..sort((a, b) => a.$3.compareTo(b.$3)),
      );
      expect(jsonObject(report.payload['observed'])['files'], 1);
    },
  );
  test(
    'conditional exact facades consume only fixed current source membership',
    () async {
      for (final scenario in [
        'positive',
        'missing',
        'other-name',
        'empty',
        'unfinished',
        'scope-hidden',
        'probe-only',
      ]) {
        final temporary = await Directory.systemTemp.createTemp(
          'archway-facade-',
        );
        final root = Directory(await temporary.resolveSymbolicLinks());
        addTearDown(() => root.delete(recursive: true));
        await Directory('${root.path}/pkg/src').create(recursive: true);
        await Directory('${root.path}/pkg/lib').create();
        await File('${root.path}/pkg/pubspec.yaml')
            .writeAsString('name: facade');
        if (!['empty', 'unfinished', 'probe-only'].contains(scenario)) {
          await File('${root.path}/pkg/src/a.dart').writeAsString('class A {}');
        }
        await File('${root.path}/pkg/src/b.dart').writeAsString('class B {}');
        if (['positive', 'scope-hidden', 'probe-only'].contains(scenario)) {
          await File('${root.path}/pkg/lib/facade.dart')
              .writeAsString('class Facade {}');
        }
        if (scenario == 'other-name') {
          await File('${root.path}/pkg/lib/another.dart')
              .writeAsString('class Other {}');
        }
        await File('${root.path}/architecture.yaml').writeAsString(
          jsonEncode({
            'version': 1,
            'projects': [
              {
                'id': 'app',
                'adapter': 'dart',
                'package_roots': ['./'],
              },
            ],
            'scope': scenario == 'unfinished'
                ? ['pkg/src/b.dart']
                : [
                    'pkg/src/',
                    if (!['scope-hidden', 'probe-only'].contains(scenario))
                      'pkg/lib/',
                  ],
            'exclude': <Object?>[],
            'nodes': [
              {
                'id': 'a',
                'responsibility': 'A',
                'owns': ['pkg/src/a.dart'],
                'public': <Object?>[],
                'allows': <Object?>[],
              },
              {
                'id': 'b',
                'responsibility': 'B',
                'owns': ['pkg/src/b.dart', 'pkg/lib/'],
                'public': <Object?>[],
                'allows': <Object?>[],
              },
            ],
            'external_dependencies': {
              'packages': [
                {'project': 'app', 'root': 'pkg/', 'owner': 'b'},
              ],
            },
            'structure': {
              'discovery': {
                'current': {
                  'project': 'app',
                  'bindings': ['pkg/'],
                  'scope': ['pkg/'],
                  'exclude': <Object?>[],
                  'source_roots': ['src/'],
                  'membership': <String, Object?>{},
                },
              },
              'required_files': [
                {
                  'project': 'app',
                  'root': 'pkg/',
                  'path': 'lib/facade.dart',
                  'in_corpus': true,
                  'when': {
                    'has_current_owned_source': {
                      'profile': 'current',
                      'owner': 'a',
                    },
                  },
                },
              ],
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
        ).check(RepositorySelection(root.path));
        expect(report.diagnostics, isEmpty, reason: scenario);
        const pointer = '/structure/required_files/0';
        final negative = ['missing', 'other-name'].contains(scenario);
        final unknown = ['unfinished', 'scope-hidden'].contains(scenario);
        for (final (field, expected) in [
          ('violations', negative ? 'STRUCTURE_REQUIRED_MISSING' : null),
          ('unknowns', unknown ? 'STRUCTURE_UNAVAILABLE' : null),
        ]) {
          expect(
            jsonObjects(report.payload[field])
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
              if (expected != null)
                (expected, 'pkg/lib/facade.dart', 'app', null),
            ],
            reason: scenario,
          );
        }
        expect(
          jsonObject(report.payload['observed'])['files'],
          switch (scenario) {
            'positive' || 'other-name' => 3,
            'missing' || 'scope-hidden' => 2,
            _ => 1,
          },
          reason: scenario,
        );
      }
    },
  );
  test(
    'required exact templates consume actual native names without discovery',
    () async {
      for (final scenario in [
        'missing',
        'present',
        'invalid-render',
        'invalid-name',
        'missing-name',
      ]) {
        final temporary = await Directory.systemTemp.createTemp(
          'archway-required-name-',
        );
        final root = Directory(await temporary.resolveSymbolicLinks());
        addTearDown(() => root.delete(recursive: true));
        await Directory('${root.path}/pkg').create();
        final name = scenario == 'invalid-render' ? 'con' : 'native_name';
        await File('${root.path}/pkg/pubspec.yaml').writeAsString(
          scenario == 'missing-name'
              ? 'description: no name'
              : scenario == 'invalid-name'
              ? 'name: invalid-name'
              : 'name: $name',
        );
        if (scenario == 'present') {
          await File('${root.path}/pkg/native_name').writeAsString('entry');
        }
        await File('${root.path}/architecture.yaml').writeAsString(
          jsonEncode({
            'version': 1,
            'projects': [
              {
                'id': 'app',
                'adapter': 'dart',
                'package_roots': ['./'],
              },
            ],
            'scope': <Object?>[],
            'exclude': <Object?>[],
            'nodes': <Object?>[],
            'external_dependencies': {
              'packages': [
                {'project': 'app', 'root': 'pkg/'},
              ],
            },
            'structure': {
              'required_files': [
                {
                  'project': 'app',
                  'root': 'pkg/',
                  'template': '{package.name}',
                },
              ],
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
        ).check(RepositorySelection(root.path));
        expect(report.diagnostics, isEmpty, reason: scenario);
        const pointer = '/structure/required_files/0';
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
            if (scenario == 'missing')
              ('STRUCTURE_REQUIRED_MISSING', 'pkg/native_name', 'app', null),
            if (scenario == 'invalid-render')
              ('STRUCTURE_REQUIRED_INVALID', 'pkg/', 'app', null),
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
            if (['invalid-name', 'missing-name'].contains(scenario))
              ('STRUCTURE_UNAVAILABLE', 'pkg/', 'app', null),
          ],
          reason: scenario,
        );
        expect(jsonObject(report.payload['observed'])['files'], 0);
      }
    },
  );
  test(
    'required probes requalify raw MAIN conflicts and replay later originals',
    () async {
      for (final name in ['actual', 'con']) {
        final temporary = await Directory.systemTemp.createTemp(
          'archway-required-conflict-',
        );
        final root = Directory(await temporary.resolveSymbolicLinks());
        addTearDown(() => root.delete(recursive: true));
        await Directory('${root.path}/pkg/src').create(recursive: true);
        await File('${root.path}/pkg/src/a.dart').writeAsString('class A {}');
        final main = File('${root.path}/pkg/pubspec.yaml');
        await main.writeAsString('name: $name');
        await File('${root.path}/architecture.yaml').writeAsString(
          jsonEncode({
            'version': 1,
            'projects': [
              {
                'id': 'app',
                'adapter': 'dart',
                'package_roots': ['./'],
              },
            ],
            'scope': <Object?>[],
            'exclude': <Object?>[],
            'nodes': [
              {
                'id': 'a',
                'responsibility': 'A',
                'owns': ['pkg/src/'],
                'public': <Object?>[],
                'allows': <Object?>[],
              },
            ],
            'external_dependencies': {
              'packages': [
                {'project': 'app', 'root': 'pkg/'},
              ],
            },
            'structure': {
              'required_files': [
                {'project': 'app', 'root': 'pkg/', 'path': 'pubspec.yaml'},
                {
                  'project': 'app',
                  'root': 'pkg/',
                  'template': '{package.name}',
                },
                {'project': 'app', 'root': 'pkg/', 'path': 'independent'},
                {'project': 'app', 'root': 'pkg/', 'path': 'later'},
              ],
            },
          }),
        );
        var replaced = false;
        final report = await runZoned(
          () => Inspection(
            startProcess:
                (
                  command,
                  arguments, {
                  required workingDirectory,
                  required environment,
                }) async {
                  if (!replaced) {
                    replaced = true;
                    await main.delete();
                    await Directory(main.path).create();
                  }
                  throw ProcessException(command, arguments, 'Unavailable SDK');
                },
          ).check(RepositorySelection(root.path)),
          zoneValues: {
            #archwayBeforeInputRecheck: () {
              Directory(main.path).deleteSync();
              Link(main.path).createSync('unavailable-target');
              File('${root.path}/pkg/later')
                  .writeAsStringSync('appeared after absence');
            },
          },
        );
        expect(report.diagnostics, isEmpty);
        expect(
          jsonObjects(report.payload['violations'])
              .where(
                (row) =>
                    (row['rule_pointer'] as String?)?.startsWith(
                      '/structure/required_files/',
                    ) ??
                    false,
              )
              .map(
                (row) => (
                  row['code'],
                  row['path'],
                  row['rule_pointer'],
                  row['project_id'],
                  row['source_range'],
                ),
              ),
          [
            (
              'STRUCTURE_REQUIRED_MISSING',
              'pkg/independent',
              '/structure/required_files/2',
              'app',
              null,
            ),
            (
              'STRUCTURE_REQUIRED_MISSING',
              'pkg/later',
              '/structure/required_files/3',
              'app',
              null,
            ),
          ],
        );
        expect(
          jsonObjects(report.payload['unknowns'])
              .where(
                (row) =>
                    (row['rule_pointer'] as String?)?.startsWith(
                      '/structure/required_files/',
                    ) ??
                    false,
              )
              .map(
                (row) => (
                  row['code'],
                  row['path'],
                  row['rule_pointer'],
                  row['project_id'],
                  row['source_range'],
                ),
              ),
          [
            (
              'STRUCTURE_UNAVAILABLE',
              name == 'con' ? 'pkg/' : 'pkg/actual',
              '/structure/required_files/1',
              'app',
              null,
            ),
            (
              'STRUCTURE_UNAVAILABLE',
              'pkg/pubspec.yaml',
              '/structure/required_files/0',
              'app',
              null,
            ),
          ],
        );
        expect(
          jsonObjects(
            jsonObject(report.payload['input_identity'])['changed_inputs'],
          ).map((row) => row['path']),
          containsAll(['pkg/pubspec.yaml', 'pkg/later']),
        );
        expect(
          jsonObject(report.payload['input_identity'])['rechecked'],
          isFalse,
        );
      }
    },
  );
  test('required current corpus distinguishes completed non-source and unavailable facade evidence', () async {
    for (final scenario in [
      'non-source',
      'hidden',
      'missing-hidden',
      if (!Platform.isWindows) 'unreadable',
    ]) {
      final temporary = await Directory.systemTemp.createTemp(
        'archway-required-corpus-',
      );
      final root = Directory(await temporary.resolveSymbolicLinks());
      addTearDown(() => root.delete(recursive: true));
      await Directory('${root.path}/pkg/src').create(recursive: true);
      await Directory('${root.path}/pkg/lib').create();
      await File('${root.path}/pkg/pubspec.yaml').writeAsString('name: actual');
      await File('${root.path}/pkg/src/a.dart').writeAsString('class A {}');
      final relative = scenario == 'non-source'
          ? 'lib/ENTRY'
          : 'lib/facade.dart';
      final target = File('${root.path}/pkg/$relative');
      if (scenario != 'missing-hidden') {
        await target.writeAsString('class Facade {}');
      }
      if (scenario == 'unreadable') {
        expect(
          (await Process.run('/bin/chmod', ['000', target.path])).exitCode,
          0,
        );
        addTearDown(() => Process.runSync('/bin/chmod', ['600', target.path]));
        try {
          target.readAsBytesSync();
          markTestSkipped('Host identity can read a mode-000 file.');
          return;
        } on FileSystemException {
          // The concrete source read must be unavailable on this host.
        }
      }
      await File('${root.path}/architecture.yaml').writeAsString(
        jsonEncode({
          'version': 1,
          'projects': [
            {
              'id': 'app',
              'adapter': 'dart',
              'package_roots': ['./'],
            },
          ],
          'scope': [
            'pkg/src/',
            if (['non-source', 'unreadable'].contains(scenario)) 'pkg/lib/',
          ],
          'exclude': <Object?>[],
          'nodes': [
            {
              'id': 'a',
              'responsibility': 'A',
              'owns': ['pkg/'],
              'public': <Object?>[],
              'allows': <Object?>[],
            },
          ],
          'external_dependencies': {
            'packages': [
              {'project': 'app', 'root': 'pkg/'},
            ],
          },
          'structure': {
            'discovery': {
              'current': {
                'project': 'app',
                'bindings': ['pkg/'],
                'scope': ['pkg/src/'],
                'exclude': <Object?>[],
                'source_roots': ['src/'],
                'membership': <String, Object?>{},
              },
            },
            'required_files': [
              {
                'project': 'app',
                'root': 'pkg/',
                'path': relative,
                'in_corpus': true,
                'when': {
                  'has_current_owned_source': {
                    'profile': 'current',
                    'owner': 'a',
                  },
                },
              },
            ],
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
      ).check(RepositorySelection(root.path));
      expect(report.diagnostics, isEmpty, reason: scenario);
      const pointer = '/structure/required_files/0';
      for (final (field, code) in [
        (
          'violations',
          switch (scenario) {
            'non-source' => 'STRUCTURE_REQUIRED_CORPUS',
            'missing-hidden' => 'STRUCTURE_REQUIRED_MISSING',
            _ => null,
          },
        ),
        (
          'unknowns',
          ['hidden', 'unreadable'].contains(scenario)
              ? 'STRUCTURE_UNAVAILABLE'
              : null,
        ),
      ]) {
        expect(
          jsonObjects(report.payload[field])
              .where((row) => row['rule_pointer'] == pointer)
              .map(
                (row) => (
                  row['code'],
                  row['path'],
                  row['project_id'],
                  row['source_range'],
                ),
              ),
          [if (code != null) (code, 'pkg/$relative', 'app', null)],
          reason: scenario,
        );
      }
      expect(
        jsonObject(report.payload['observed'])['files'],
        1,
        reason: scenario,
      );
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
          'version': 1,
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
          'version': 1,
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
          if (['a+b', 'a', 'positive-gap'].contains(scenario))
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
        final scope = scenario == 'unfinished'
            ? ['current/lib/b.dart', 'other/lib/']
            : scenario == 'positive-gap'
            ? ['current/lib/a.dart', 'other/lib/']
            : ['./'];
        await File('${root.path}/architecture.yaml').writeAsString(
          jsonEncode({
            'version': 1,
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
                  'source_roots': ['lib/'],
                  'membership': {
                    'contains_owners': [
                      {'root': 'current/', 'owner': 'a'},
                    ],
                    if (scenario == 'aligned')
                      'exclude': ['current/lib/hidden/'],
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
        ).check(RepositorySelection(root.path));
        expect(report.diagnostics, isEmpty, reason: scenario);
        final negative = ['b', 'empty', 'moved', 'aligned'].contains(scenario);
        final unknown = ['unfinished', 'excluded'].contains(scenario);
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
      }
    },
  );
  test(
    'membership preserves every actual overlapping root and the current corpus',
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
            'version': 1,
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
      // These independent compact facts exercise pure assessment only; native
      // admission is established by the real trees above, not by this fixture.
      for (final scenario in [
        'unfinished',
        'unproved',
        'partition',
        'source-conflict',
        'known-ambiguity',
      ]) {
        final partition = scenario == 'partition';
        final outer = PlanProject('outer', 'dart', ['./'], 0);
        final inner = partition
            ? PlanProject('inner', 'dart', ['inner/'], 1)
            : outer;
        final bindings = [
          PackageDependencyBinding(
            './',
            '/external_dependencies/packages/0',
            {},
          ),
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
            : {'outer': profile('outer', outer, bindings)};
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
          partition ? [outer, inner] : [outer],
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
              corpus,
            ),
            [
              ContextAdmission(
                project.id,
                {'root': './'},
                [SourceCell('inner/lib/a.dart', project.id)],
                [],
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
          scenario == 'source-conflict' ? ['inner/lib/a.dart'] : [],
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
        expect(assessment.files.toList(), before, reason: scenario);
        expect(corpus.files, ['inner/lib/a.dart']);
      }
    },
  );
  test(
    'expected MAIN proof preserves explicit unsupported source warning',
    () async {
      final temporary = await Directory.systemTemp.createTemp(
        'archway-source-warning-',
      );
      final root = Directory(await temporary.resolveSymbolicLinks());
      addTearDown(() => root.delete(recursive: true));
      await Directory('${root.path}/lib').create();
      await File('${root.path}/pubspec.yaml').writeAsString('name: actual');
      for (final structural in [false, true]) {
        await File('${root.path}/architecture.yaml').writeAsString(
          jsonEncode({
            'version': 1,
            'projects': [
              {
                'id': 'app',
                'adapter': 'dart',
                'package_roots': ['./'],
              },
            ],
            'scope': ['pubspec.yaml'],
            'exclude': <Object?>[],
            'nodes': <Object?>[],
            if (structural)
              'external_dependencies': {
                'packages': [
                  {'project': 'app', 'root': './'},
                ],
              },
            if (structural)
              'structure': {
                'discovery': {
                  'workspace': {
                    'project': 'app',
                    'bindings': ['./'],
                    'scope': <Object?>[],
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
        ).check(RepositorySelection(root.path));
        expect(
          jsonObjects(report.payload['warnings']).map(
            (row) => (
              row['code'],
              row['severity'],
              row['path'],
              row['project_id'],
              row['source_range'],
            ),
          ),
          [('UNSUPPORTED_SCOPE_FILE', 'warning', 'pubspec.yaml', null, null)],
          reason: 'structural=$structural',
        );
        expect(report.payload['observed'], {
          'files': 0,
          'analyzed_files': 0,
          'edges': 0,
        });
        expect(jsonObject(report.payload['input_identity'])['rechecked'], true);
      }
    },
  );
  test(
    'structural special roots preserve pending source failure and independent root findings',
    () async {
      final temporary = await Directory.systemTemp.createTemp(
        'archway-pending-special-',
      );
      final root = Directory(await temporary.resolveSymbolicLinks());
      addTearDown(() => root.delete(recursive: true));
      await File('${root.path}/pubspec.yaml').writeAsString('name: actual');
      expect((await Process.run('mkfifo', ['${root.path}/pipe'])).exitCode, 0);
      for (final structural in [false, true]) {
        await File('${root.path}/architecture.yaml').writeAsString(
          jsonEncode({
            'version': 1,
            'projects': [
              {
                'id': 'app',
                'adapter': 'dart',
                'package_roots': ['./'],
              },
            ],
            'scope': ['pipe/child.dart'],
            'exclude': <Object?>[],
            'nodes': <Object?>[],
            if (structural)
              'external_dependencies': {
                'packages': [
                  {'project': 'app', 'root': './'},
                ],
              },
            if (structural)
              'structure': {
                'discovery': {
                  'workspace': {
                    'project': 'app',
                    'bindings': ['./'],
                    'scope': <Object?>[],
                    'exclude': <Object?>[],
                    'source_roots': ['pipe/root/'],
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
        ).check(RepositorySelection(root.path));
        expect(
          jsonObjects(report.payload['unknowns'])
              .where((row) => row['code'] == 'CORPUS_ENUMERATION_FAILED')
              .map(
                (row) => (row['path'], row['project_id'], row['source_range']),
              ),
          [('pipe/child.dart', null, null)],
          reason: 'structural=$structural',
        );
        expect(
          jsonObjects(report.payload['violations'])
              .where((row) => row['code'] == 'STRUCTURE_SOURCE_ROOT_INVALID')
              .map(
                (row) => (
                  row['path'],
                  row['project_id'],
                  row['rule_pointer'],
                  row['source_range'],
                ),
              ),
          [
            if (structural)
              (
                'pipe',
                'app',
                '/structure/discovery/workspace/source_roots/0',
                null,
              ),
          ],
        );
        expect((report.payload['observed'] as Map)['files'], 0);
        expect(jsonObject(report.payload['input_identity'])['rechecked'], true);
      }
    },
    skip: !(Platform.isLinux || Platform.isMacOS)
        ? 'Requires a supported native FIFO fixture.'
        : false,
  );
  test('source failures retain original admission scopes and actual descendant paths', () async {
    final temporary = await Directory.systemTemp.createTemp(
      'archway-source-boundaries-',
    );
    final root = Directory(await temporary.resolveSymbolicLinks());
    addTearDown(() => root.delete(recursive: true));
    await Link('${root.path}/linked').create('missing');
    await Directory('${root.path}/container').create();
    await Link('${root.path}/container/linked').create('missing');
    for (final (scope, paths) in [
      (['linked/'], ['linked/']),
      (['linked/nested.dart'], ['linked/nested.dart']),
      (['linked/', 'linked/nested.dart'], ['linked/', 'linked/nested.dart']),
      (['container/'], ['container/linked']),
      (['./'], ['container/linked', 'linked']),
    ]) {
      await File('${root.path}/architecture.yaml').writeAsString(
        jsonEncode({
          'version': 1,
          'projects': <Object?>[],
          'scope': scope,
          'exclude': <Object?>[],
          'nodes': <Object?>[],
        }),
      );
      final report = await Inspection().check(RepositorySelection(root.path));
      expect(
        jsonObjects(report.payload['unknowns']).map(
          (row) => (
            row['code'],
            row['path'],
            row['project_id'],
            row['source_range'],
          ),
        ),
        [for (final path in paths) ('SOURCE_SYMLINK', path, null, null)],
        reason: '$scope',
      );
      expect((report.payload['observed'] as Map)['files'], 0);
      expect(jsonObject(report.payload['input_identity'])['rechecked'], true);
    }
  });
  test('declined native spelling cannot certify logical absence and preserves sibling negatives', () async {
    final temporary = await Directory.systemTemp.createTemp(
      'archway-discovery-spelling-',
    );
    final root = Directory(await temporary.resolveSymbolicLinks());
    addTearDown(() => root.delete(recursive: true));
    const raw = 'cafe\u0301';
    await Directory('${root.path}/$raw/lib').create(recursive: true);
    await File('${root.path}/$raw/pubspec.yaml').writeAsString('name: actual');
    await File('${root.path}/$raw/lib/a.dart').writeAsString('class Actual {}');
    await Directory('${root.path}/empty').create();
    if (!root.listSync().any((entry) => entry.path.endsWith('/$raw'))) {
      markTestSkipped(
        'Host does not expose the planted decomposed native spelling.',
      );
      return;
    }
    await File('${root.path}/architecture.yaml').writeAsString(
      jsonEncode({
        'version': 1,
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
          for (final id in ['app', 'empty'])
            {
              'id': id,
              'responsibility': id,
              'owns': [id == 'app' ? 'café/lib/' : 'empty/'],
              'public': <Object?>[],
              'allows': <Object?>[],
            },
        ],
        'external_dependencies': {
          'packages': [
            {'project': 'app', 'root': 'café/'},
          ],
        },
        'structure': {
          'occupancy': {
            'nodes': ['app', 'empty'],
          },
          'discovery': {
            'workspace': {
              'project': 'app',
              'bindings': ['café/'],
              'scope': ['./'],
              'exclude': <Object?>[],
              'source_roots': ['lib/'],
            },
          },
        },
      }),
    );
    final report = await Inspection(
      startProcess: (
        command,
        arguments, {
        required workingDirectory,
        required environment,
      }) async => throw ProcessException(command, arguments, 'Unavailable SDK'),
    ).check(RepositorySelection(root.path));
    expect(
      jsonObjects(report.payload['violations'])
          .map((row) => (row['code'], row['rule_pointer'])),
      [('STRUCTURE_NODE_EMPTY', '/structure/occupancy/nodes/1')],
    );
    expect(
      jsonObjects(report.payload['unknowns'])
          .where((row) => row['code'] == 'STRUCTURE_UNAVAILABLE')
          .map((row) => row['rule_pointer']),
      containsAll([
        '/structure/occupancy/nodes/0',
        '/structure/discovery/workspace',
      ]),
    );
    expect((report.payload['observed'] as Map)['files'], 0);
    expect(
      jsonObjects(jsonObject(report.payload['input_identity'])['inputs'])
          .where((row) => row['kind'] == 'source'),
      isEmpty,
    );
  });
  test('completed discovery child retains missing package before an unfinished sibling', () async {
    final temporary = await Directory.systemTemp.createTemp(
      'archway-discovery-completion-',
    );
    final root = Directory(await temporary.resolveSymbolicLinks());
    addTearDown(() => root.delete(recursive: true));
    await Directory('${root.path}/a/lib').create(recursive: true);
    await Link('${root.path}/z').create('hidden');
    await File('${root.path}/architecture.yaml').writeAsString(
      jsonEncode({
        'version': 1,
        'projects': [
          {
            'id': 'app',
            'adapter': 'dart',
            'package_roots': ['./'],
          },
        ],
        'scope': <Object?>[],
        'exclude': <Object?>[],
        'nodes': <Object?>[],
        'external_dependencies': {
          'packages': [
            {'project': 'app', 'root': 'a/'},
          ],
        },
        'structure': {
          'discovery': {
            'workspace': {
              'project': 'app',
              'bindings': ['a/'],
              'scope': ['./'],
              'exclude': ['hidden/'],
              'source_roots': ['lib/'],
            },
          },
        },
      }),
    );
    final report = await Inspection(
      startProcess: (
        command,
        arguments, {
        required workingDirectory,
        required environment,
      }) async => throw ProcessException(command, arguments, 'Unavailable SDK'),
    ).check(RepositorySelection(root.path));
    expect(
      jsonObjects(report.payload['violations'])
          .map((row) => (row['code'], row['path'])),
      [('STRUCTURE_PACKAGE_MISSING', 'a/')],
    );
    expect(
      jsonObjects(report.payload['unknowns'])
          .where((row) => row['code'] == 'STRUCTURE_UNAVAILABLE')
          .map(
            (row) => (
              row['path'],
              row['rule_pointer'],
              row['project_id'],
              row['source_range'],
            ),
          ),
      [
        ('a/', '/structure/discovery/workspace', 'app', null),
        ('a/pubspec.yaml', '/structure/discovery/workspace', 'app', null),
        ('z', '/structure/discovery/workspace', 'app', null),
      ],
    );
  });
  test('unrelated source content conflicts retain independently observed unexpected packages', () async {
    final root = await dartFixture(
      policy:
          '$dartPolicy\nstructure:\n  discovery:\n    workspace:\n      project: app\n      bindings: []\n      scope: [./]\n      exclude: []\n      source_roots: [lib/]\n',
    );
    final report = await runZoned(
      () => Inspection().check(RepositorySelection(root.path)),
      zoneValues: {
        #archwayBeforeProjectInspection: (String project) {
          File('${root.path}/lib/app/main.dart')
              .writeAsStringSync('void main() {}\n');
        },
      },
    );
    expect(report.status, 'incomplete');
    expect(
      jsonObjects(report.payload['violations'])
          .where((row) => row['code'] == 'STRUCTURE_PACKAGE_UNEXPECTED')
          .map(
            (row) => (
              row['path'],
              row['project_id'],
              row['rule_pointer'],
              row['source_range'],
            ),
          ),
      [('./', 'app', '/structure/discovery/workspace', null)],
    );
    expect(
      jsonObjects(
        jsonObject(report.payload['input_identity'])['changed_inputs'],
      ),
      contains(containsPair('path', 'lib/app/main.dart')),
    );
  });
  test('expected endpoint proofs outside discovery never repair its set or hide links', () async {
    final temporary = await Directory.systemTemp.createTemp(
      'archway-expected-bounds-',
    );
    final root = Directory(await temporary.resolveSymbolicLinks());
    addTearDown(() => root.delete(recursive: true));
    await Directory('${root.path}/search').create();
    await Directory('${root.path}/package').create();
    await File('${root.path}/package/pubspec.yaml')
        .writeAsString('name: package');
    await Link('${root.path}/package/lib').create('../hidden');
    await File('${root.path}/architecture.yaml').writeAsString(
      jsonEncode({
        'version': 1,
        'projects': [
          {
            'id': 'app',
            'adapter': 'dart',
            'package_roots': ['./'],
          },
        ],
        'scope': <Object?>[],
        'exclude': <Object?>[],
        'nodes': <Object?>[],
        'external_dependencies': {
          'packages': [
            {'project': 'app', 'root': 'package/'},
          ],
        },
        'structure': {
          'discovery': {
            'workspace': {
              'project': 'app',
              'bindings': ['package/'],
              'scope': ['search/'],
              'exclude': <Object?>[],
              'source_roots': ['lib/'],
            },
          },
        },
      }),
    );
    final report = await Inspection(
      startProcess: (
        command,
        arguments, {
        required workingDirectory,
        required environment,
      }) async => throw ProcessException(command, arguments, 'Unavailable SDK'),
    ).check(RepositorySelection(root.path));
    expect(
      jsonObjects(report.payload['violations'])
          .map((row) => (row['code'], row['path'])),
      [
        ('STRUCTURE_PACKAGE_MISSING', 'package/'),
        ('STRUCTURE_SOURCE_ROOT_INVALID', 'package/lib/'),
      ],
    );
    expect(
      jsonObjects(report.payload['unknowns'])
          .where((row) => row['code'] == 'STRUCTURE_UNAVAILABLE')
          .map(
            (row) => (
              row['path'],
              row['project_id'],
              row['rule_pointer'],
              row['source_range'],
            ),
          ),
      [
        (
          'package/lib/',
          'app',
          '/structure/discovery/workspace/source_roots/0',
          null,
        ),
      ],
    );
    expect((report.payload['observed'] as Map)['files'], 0);
  });
  test(
    'discovery distinguishes excluded empty bounds from unfinished relevant search',
    () async {
      final temporary = await Directory.systemTemp.createTemp(
        'archway-discovery-bounds-',
      );
      final root = Directory(await temporary.resolveSymbolicLinks());
      addTearDown(() => root.delete(recursive: true));
      await Directory('${root.path}/b/lib').create(recursive: true);
      await File('${root.path}/b/pubspec.yaml').writeAsString('name: b');
      final denied = await Directory('${root.path}/denied').create();
      addTearDown(() => Process.runSync('/bin/chmod', ['700', denied.path]));
      expect(
        (await Process.run('/bin/chmod', ['000', denied.path])).exitCode,
        0,
      );
      try {
        denied.listSync();
        markTestSkipped('Host identity can enumerate a mode-000 directory.');
        return;
      } on FileSystemException {
        /* Actual unreadable directory is required. */
      }
      for (final (scope, exclude, bindings, missing, extra, unknown) in [
        (['./'], ['denied/'], ['a/'], true, true, false),
        (['./'], <String>[], ['denied/a/'], false, true, true),
        (['denied/'], ['denied/'], ['a/'], true, false, false),
        (['./'], ['denied/'], ['b/'], false, false, false),
      ]) {
        await File('${root.path}/architecture.yaml').writeAsString(
          jsonEncode({
            'version': 1,
            'projects': [
              {
                'id': 'app',
                'adapter': 'dart',
                'package_roots': ['./'],
              },
            ],
            'scope': <Object?>[],
            'exclude': <Object?>[],
            'nodes': <Object?>[],
            'external_dependencies': {
              'packages': [
                {'project': 'app', 'root': 'a/'},
                {'project': 'app', 'root': 'b/'},
                {'project': 'app', 'root': 'denied/a/'},
              ],
            },
            'structure': {
              'discovery': {
                'workspace': {
                  'project': 'app',
                  'bindings': bindings,
                  'scope': scope,
                  'exclude': exclude,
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
        ).check(RepositorySelection(root.path));
        final violations = jsonObjects(report.payload['violations'])
            .where((row) => row['code'] != 'STRUCTURE_SOURCE_ROOT_INVALID');
        expect(violations.map((row) => (row['code'], row['path'])), [
          if (missing) ('STRUCTURE_PACKAGE_MISSING', 'a/'),
          if (extra) ('STRUCTURE_PACKAGE_UNEXPECTED', 'b/'),
        ], reason: '$scope $exclude $bindings');
        final unavailable = jsonObjects(report.payload['unknowns']).where(
          (row) =>
              row['code'] == 'STRUCTURE_UNAVAILABLE' &&
              row['rule_pointer'] == '/structure/discovery/workspace',
        );
        expect(
          unavailable.map(
            (row) => (
              row['path'],
              row['project_id'],
              row['rule_pointer'],
              row['source_range'],
            ),
          ),
          [
            if (missing) ...[
              ('a/', 'app', '/structure/discovery/workspace', null),
              ('a/pubspec.yaml', 'app', '/structure/discovery/workspace', null),
            ],
            // Discovery and native root identity fail independently here.
            if (unknown)
              ('denied/a/', 'app', '/structure/discovery/workspace', null),
            if (unknown)
              ('denied/a/', 'app', '/structure/discovery/workspace', null),
            if (unknown)
              (
                'denied/a/pubspec.yaml',
                'app',
                '/structure/discovery/workspace',
                null,
              ),
          ],
        );
      }
    },
    skip: Platform.isWindows
        ? 'Requires POSIX unreadable native directories.'
        : false,
  );
  test('cancelled discovery retains independent negatives and starts no later visit', () async {
    final temporary = await Directory.systemTemp.createTemp(
      'archway-discovery-cancel-',
    );
    final root = Directory(await temporary.resolveSymbolicLinks());
    addTearDown(() => root.delete(recursive: true));
    for (final package in ['a', 'b', 'c']) {
      await Directory('${root.path}/$package').create();
      await File('${root.path}/$package/pubspec.yaml')
          .writeAsString('name: $package');
      await File('${root.path}/$package/lib').writeAsString('wrong root kind');
    }
    await File('${root.path}/architecture.yaml').writeAsString(
      jsonEncode({
        'version': 1,
        'projects': [
          {
            'id': 'app',
            'adapter': 'dart',
            'package_roots': ['./'],
          },
        ],
        'scope': <Object?>[],
        'exclude': <Object?>[],
        'nodes': <Object?>[],
        'structure': {
          'discovery': {
            'workspace': {
              'project': 'app',
              'bindings': <Object?>[],
              'scope': ['./'],
              'exclude': <Object?>[],
              'source_roots': ['lib/'],
            },
          },
        },
      }),
    );
    final cancellation = Completer<void>();
    var replay = false;
    final visits = <String>[];
    final report = await runZoned(
      () =>
          Inspection(cancelled: cancellation.future)
              .check(RepositorySelection(root.path)),
      zoneValues: {
        #archwayBeforeObservationCanonical: (String path) {
          if (replay) return;
          visits.add(path);
          if (path == '${root.path}/b') cancellation.complete();
        },
        #archwayBeforeInputRecheck: () => replay = true,
      },
    );
    expect(report.status, 'incomplete');
    expect(
      jsonObjects(report.payload['violations'])
          .map((row) => (row['code'], row['path'])),
      [
        ('STRUCTURE_PACKAGE_UNEXPECTED', 'a/'),
        ('STRUCTURE_SOURCE_ROOT_INVALID', 'a/lib/'),
      ],
    );
    expect(
      jsonObjects(report.payload['unknowns'])
          .where((row) => row['code'] == 'STRUCTURE_UNAVAILABLE')
          .map(
            (row) => (
              row['path'],
              row['rule_pointer'],
              row['project_id'],
              row['source_range'],
            ),
          ),
      [
        ('./', '/structure/discovery/workspace', 'app', null),
        ('a/', '/structure/discovery/workspace', 'app', null),
        ('a/pubspec.yaml', '/structure/discovery/workspace', 'app', null),
      ],
    );
    expect(visits, isNot(contains('${root.path}/c')));
    expect(jsonObject(report.payload['input_identity'])['rechecked'], true);
  });
  test('discovery keeps candidate and required-root kinds independent of child order', () async {
    for (final name in ['aaa', 'zzz']) {
      for (final kind in [
        'directory',
        'file',
        'absent',
        'link',
        'prefix-file',
        if (Platform.isLinux || Platform.isMacOS) 'pipe',
      ]) {
        final temporary = await Directory.systemTemp.createTemp(
          'archway-root-kind-',
        );
        final root = Directory(await temporary.resolveSymbolicLinks());
        addTearDown(() => root.delete(recursive: true));
        await Directory('${root.path}/package').create();
        await File('${root.path}/package/pubspec.yaml')
            .writeAsString('name: package');
        final native = '${root.path}/package/$name';
        if (kind == 'directory') await Directory(native).create();
        if (kind == 'file' || kind == 'prefix-file') {
          await File(native).writeAsString('data');
        }
        if (kind == 'link') await Link(native).create('../hidden-target');
        if (kind == 'pipe') {
          expect((await Process.run('mkfifo', [native])).exitCode, 0);
        }
        final sourceRoot = kind == 'prefix-file' ? '$name/code/' : '$name/';
        await File('${root.path}/architecture.yaml').writeAsString(
          jsonEncode({
            'version': 1,
            'projects': [
              {
                'id': 'app',
                'adapter': 'dart',
                'package_roots': ['./'],
              },
            ],
            'scope': <Object?>[],
            'exclude': <Object?>[],
            'nodes': <Object?>[],
            'external_dependencies': {
              'packages': [
                {'project': 'app', 'root': 'package/'},
              ],
            },
            'structure': {
              'discovery': {
                'workspace': {
                  'project': 'app',
                  'bindings': ['package/'],
                  'scope': ['./'],
                  'exclude': <Object?>[],
                  'source_roots': [sourceRoot],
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
        ).check(RepositorySelection(root.path));
        final rows = jsonObjects(report.payload['violations']);
        expect(
          rows
              .where((row) => row['code'] == 'STRUCTURE_SOURCE_ROOT_INVALID')
              .map(
                (row) => (
                  row['path'],
                  row['rule_pointer'],
                  row['project_id'],
                  row['source_range'],
                ),
              ),
          kind == 'directory'
              ? <Object?>[]
              : [
                  (
                    'package/$name${kind == 'prefix-file' ? '' : '/'}',
                    '/structure/discovery/workspace/source_roots/0',
                    'app',
                    null,
                  ),
                ],
          reason: '$name $kind',
        );
        expect(
          rows
              .where((row) => row['code'] == 'STRUCTURE_PACKAGE_MISSING')
              .map((row) => row['path']),
          kind == 'absent' || kind == 'prefix-file'
              ? ['package/']
              : <Object?>[],
          reason: '$name $kind',
        );
        expect(
          jsonObjects(report.payload['unknowns'])
              .where((row) => row['code'] == 'STRUCTURE_UNAVAILABLE'),
          kind == 'link' ? isNotEmpty : isEmpty,
          reason: '$name $kind',
        );
      }
    }
  });
  test('bounded discovery compares exact native package sets independently of SDK failure', () async {
    final temporary = await Directory.systemTemp.createTemp(
      'archway-discovery-',
    );
    final root = Directory(await temporary.resolveSymbolicLinks());
    addTearDown(() => root.delete(recursive: true));
    for (final path in ['packages', 'packages/b', 'vendor/hidden']) {
      await Directory('${root.path}/$path/lib').create(recursive: true);
      await File('${root.path}/$path/pubspec.yaml')
          .writeAsString('name: ${path.replaceAll('/', '_')}');
    }
    final policy = <String, Object?>{
      'version': 1,
      'projects': [
        {
          'id': 'app',
          'adapter': 'dart',
          'package_roots': ['./'],
        },
      ],
      'scope': <Object?>[],
      'exclude': <Object?>[],
      'nodes': <Object?>[],
      'external_dependencies': {
        'packages': [
          {'project': 'app', 'root': 'packages/'},
          {'project': 'app', 'root': 'packages/a/'},
        ],
      },
      'structure': {
        'discovery': {
          'workspace': {
            'project': 'app',
            'bindings': ['packages/', 'packages/a/'],
            'scope': ['./'],
            'exclude': ['vendor/'],
            'source_roots': ['lib/'],
          },
        },
      },
    };
    await File('${root.path}/architecture.yaml')
        .writeAsString(jsonEncode(policy));
    final report = await Inspection(
      startProcess: (
        command,
        arguments, {
        required workingDirectory,
        required environment,
      }) async => throw ProcessException(command, arguments, 'Unavailable SDK'),
    ).check(RepositorySelection(root.path));
    final rows = jsonObjects(report.payload['violations']);
    expect(rows.map((row) => (row['code'], row['path'])), [
      ('STRUCTURE_SOURCE_ROOT_INVALID', 'packages/a'),
      ('STRUCTURE_PACKAGE_MISSING', 'packages/a/'),
      ('STRUCTURE_PACKAGE_UNEXPECTED', 'packages/b/'),
    ]);
    for (final row in rows) {
      expect(
        row['rule_pointer'],
        row['code'] == 'STRUCTURE_SOURCE_ROOT_INVALID'
            ? '/structure/discovery/workspace/source_roots/0'
            : '/structure/discovery/workspace',
      );
      expect(row['project_id'], 'app');
      expect(row['source_range'], isNull);
    }
    expect(report.payload['observed'], {
      'files': 0,
      'analyzed_files': 0,
      'edges': 0,
    });
    expect(jsonObject(report.payload['input_identity'])['rechecked'], true);
  });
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

  test('original owns occupancy retains duplicates and only dependent absence is unknown', () async {
    final root = await Directory.systemTemp.createTemp(
      'archway-original-owns-',
    );
    addTearDown(() => root.delete(recursive: true));
    await Directory('${root.path}/a/b').create(recursive: true);
    await File('${root.path}/a/x.dart').writeAsString('class X {}');
    final occupancy = <String, Object?>{
      'owns': ['app', 'app'],
    };
    final policy = {
      'version': 1,
      'projects': <Object?>[],
      'scope': ['a/'],
      'exclude': <Object?>[],
      'nodes': [
        {
          'id': 'app',
          'responsibility': 'App',
          'owns': ['a/', 'a/b/', 'a/b/', 'a/exact.dart'],
          'public': <Object?>[],
          'allows': <Object?>[],
        },
      ],
      'structure': {'occupancy': occupancy},
    };
    await File('${root.path}/architecture.yaml')
        .writeAsString(jsonEncode(policy));
    for (final state in [
      'owns-only',
      'empty',
      'nested',
      'full',
      'unavailable',
    ]) {
      if (state == 'empty') {
        occupancy['nodes'] = ['app'];
        await File('${root.path}/architecture.yaml')
            .writeAsString(jsonEncode(policy));
      }
      if (state == 'nested') {
        await File('${root.path}/a/b/y.dart').writeAsString('class Y {}');
      }
      if (state == 'full') {
        await File('${root.path}/a/exact.dart').writeAsString('class Exact {}');
      }
      if (state == 'unavailable') {
        await Directory('${root.path}/a/b').delete(recursive: true);
        await Link('${root.path}/a/b').create('../missing');
      }
      final report = await Inspection().check(RepositorySelection(root.path));
      final empty = jsonObjects(report.payload['violations'])
          .where((row) => (row['code'] as String).startsWith('STRUCTURE_'));
      expect(
        empty.map((row) => (row['code'], row['path'], row['rule_pointer'])),
        [
          if (state == 'owns-only' || state == 'empty') ...[
            ('STRUCTURE_OWNS_EMPTY', 'a/b/', '/nodes/0/owns/1'),
            ('STRUCTURE_OWNS_EMPTY', 'a/b/', '/nodes/0/owns/2'),
          ],
          if (state == 'owns-only' || state == 'empty' || state == 'nested')
            ('STRUCTURE_OWNS_EMPTY', 'a/exact.dart', '/nodes/0/owns/3'),
        ],
        reason: state,
      );
      final unavailable = jsonObjects(report.payload['unknowns'])
          .where((row) => row['code'] == 'STRUCTURE_UNAVAILABLE');
      expect(unavailable.map((row) => (row['path'], row['rule_pointer'])), [
        if (state == 'unavailable') ...[
          ('a/b/', '/nodes/0/owns/1'),
          ('a/b/', '/nodes/0/owns/2'),
        ],
      ], reason: state);
      for (final row in [...empty, ...unavailable]) {
        expect(row['project_id'], null);
        expect(row['source_range'], null);
      }
      expect(
        (report.payload['observed'] as Map)['files'],
        {
          'owns-only': 1,
          'empty': 1,
          'nested': 2,
          'full': 3,
          'unavailable': 2,
        }[state],
      );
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
