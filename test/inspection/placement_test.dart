import 'package:archway/src/inspection/inspection_adapter_binding.dart';
import 'package:archway/src/core/plan/project_format.dart';
import 'package:archway/src/adapters/dart/dart_adapter.dart';
import 'package:archway/src/adapters/typescript/project_format.dart';

// Pure evidence and real-tree placement tests exercise Plan routes,
// Assessment facts, and Inspection reports through their direct APIs.
// ignore_for_file: number-of-imports
import 'dart:convert';
import 'dart:io';

import 'package:archway/src/core/assessment/assessment.dart';
import 'package:archway/src/inspection/inspection.dart';
import 'package:archway/src/core/assessment/membership.dart';
import 'package:archway/src/core/assessment/placement.dart';
import 'package:archway/src/core/assessment/project_evidence.dart';
import 'package:archway/src/core/plan/plan.dart';
import 'package:archway/src/core/plan/policy_definition.dart';
import 'package:archway/src/policy_loading/policy_loader.dart';
import 'package:archway/src/adapters/dart/project_format.dart';
import 'package:test/test.dart';

import '../support/json_values.dart';

// Keep the pure placement joins with real-tree route and cardinality cases.
// The evolving policy and file fixtures expose independent placement findings.
// ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code, maintainability-index
void main() {
  for (final (template, path, possible) in [
    ('{package.name}/{package.name}/', '0.head/0.head/file.ts', true),
    (
      '{package.name}/{package.name}/',
      '@0.scope/-pkg.name/@0.scope/-pkg.name/file.ts',
      true,
    ),
    ('{package.name}/{package.name}/', '@A.A/A.A/@A.A/A.A/file.ts', true),
    ('{package.name}/{package.name}/', '@A.A/A.A/@A.A/other/file.ts', false),
    ('{package.name}/', '@scope/file.ts', false),
  ]) {
    test('detached TypeScript placement $template at $path', () {
      final result = _typescriptPlacement(template, path);
      expect(
        result.files.single.possibleMatches.map((row) => row.original.pointer),
        possible ? ['/placements/0'] : <String>[],
      );
    });
  }
  test('folded TypeScript placement retains the same repeated scoped name', () {
    final result = _typescriptPlacement(
      '{package.name}/{package.name}/',
      '@0.scope/-pkg.name/@0.scope/-pkg.name/file.ts',
    );
    final index = PendingFilePlacementIndex(typescriptProjectFormat);
    index.add(result.declarations.single);
    final predicate = ForbiddenPathPredicate(
      exact: 'pkg/src/@0.scope/-pkg.name/@0.scope/-pkg.name/file.ts',
    );
    expect(
      index
          .possible('pkg/src/', predicate, lowercase: true)
          .map((possibility) => possibility.row.pointer)
          .toSet(),
      {'/placements/0'},
    );
  });
  test('TypeScript pending special names may contain the source extension', () {
    final result = _typescriptPlacement(
      '',
      'entry.a.ts',
      special: 'entry.{package.name}',
    );
    final index = PendingFilePlacementIndex(typescriptProjectFormat);
    index.add(result.declarations.single);
    expect(
      index
          .possible('pkg/src/entry.a.ts', null)
          .map((possibility) => possibility.row.pointer),
      ['/placements/0'],
    );
    expect(index.possible('pkg/src/entry.a.txt', null), isEmpty);
  });
  test('TypeScript pending special domain preserves exact source suffixes', () {
    final result = _typescriptPlacement(
      '',
      'entry.a.ts',
      special: 'entry.{package.name}',
    );
    final index = PendingFilePlacementIndex(typescriptProjectFormat);
    index.add(result.declarations.single);
    final domain = index.possible('pkg/src/', null).toList();
    expect(domain, isNotEmpty);
    expect(
      domain.map((possibility) => possibility.address),
      everyElement(matches(RegExp(r'\.(ts|tsx|mts|cts)$'))),
    );
  });
  test('pure placement facts separate qualified names owners and compiler candidates', () {
    final project = PlanProject('p', dartProjectFormat, ['./'], 0);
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
        }).sourceViews([project.format])[project.format]!,
        adapterLabel: dartProjectFormat.adapterLabel,
        repeatedEvidenceCode: 'DART_ANALYSIS_FAILED',
        contextDescriptorRecovery: 'Repair the context roots, options, package configuration and SDK so repeated admissions of this context agree, then rerun check.',
        contextMembershipRecovery: 'Repair analyzer inclusion, exclusion and source inventory so repeated admissions of this context agree, then rerun check.',
      ),
      [
        ContextAdmission('compiler-only', {}, [
          SourceCell('pkg/src/a/file.dart', 'compiler-only'),
        ]),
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
      expect(result.files.map((fact) => fact.file), [
        same(files[0]),
        same(files[1]),
      ], reason: status);
      expect(
        [
          for (final fact in result.files)
            [
              fact.file.ownership.path,
              fact.file.ownership.ownerId,
              fact.root.path,
              fact.renderedMatches.map((row) => row.effectiveAddress),
              fact.possibleMatches.map((row) => row.original.pointer),
              fact.nameDependency?.original.pointer,
              compiler.candidates(fact.file.ownership.path),
            ],
        ],
        unorderedEquals([
          [
            'pkg/src/a/file.dart',
            'a',
            'pkg/src/',
            <String?>[],
            [if (status != 'valid') '/placements/0/a'],
            status == 'valid' ? null : '/placements/0/a',
            ['compiler-only'],
          ],
          [
            'pkg/src/b/file.dart',
            'b',
            'pkg/src/',
            <String?>[],
            [if (status != 'valid') '/placements/0/b'],
            status == 'valid' ? null : '/placements/0/b',
            <String>[],
          ],
        ]),
        reason: status,
      );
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
      PlanVocabulary({project.id: project}),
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

  test('finite placements use actual names and retain independent unmapped sources', () async {
    final root = await _createTemplatePlacementTree(
      manifestContents: 'name: actual_name',
    );
    final manifest = File('${root.path}/container/pubspec.yaml');
    final policyFile = File('${root.path}/architecture.yaml');
    await policyFile.writeAsString(_templatePlacementPolicy());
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
        bindings: InspectionBindings([dartAdapterBinding]),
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
      startProcess: (
        command,
        arguments, {
        required workingDirectory,
        required environment,
      }) async => throw ProcessException(command, arguments, 'Unavailable SDK'),
      bindings: InspectionBindings([dartAdapterBinding]),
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
  });

  test('special placements take precedence with current ownership and correlated names', () async {
    final root = await _createTemplatePlacementTree(
      manifestContents: 'description: no name',
    );
    final policyFile = File('${root.path}/architecture.yaml');
    final basePolicy = _templatePlacementPolicy();
    final foreignPolicy = jsonDecode(basePolicy) as Map;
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
    await policyFile.writeAsString(jsonEncode(foreignPolicy));
    final foreignSpecial = await Inspection(
      startProcess: (
        command,
        arguments, {
        required workingDirectory,
        required environment,
      }) async => throw ProcessException(command, arguments, 'Unavailable SDK'),
      bindings: InspectionBindings([dartAdapterBinding]),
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
      await policyFile.writeAsString(jsonEncode(foreignPolicy));
      final pendingForeign = await Inspection(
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
    const correlatedPath = 'container/src/area/area.dart';
    const correlatedGroup =
        '/structure/discovery/workspace/membership/placements/0';
    final correlated = File('${root.path}/$correlatedPath');
    await correlated.parent.create();
    await correlated.writeAsString('class Correlated {}');
    ((foreignPolicy['structure'] as Map)['routes'] as Map)['named'] = {
      'template': '{package.name}/',
      'match': 'parent',
      'coordinates': <String, Object?>{},
      'shapes': {
        'none': {
          'required': <String>[],
          'optional': <String>[],
          'absent': <String>[],
        },
      },
    };
    (((foreignPolicy['nodes'] as List).first as Map)['routes'] as List).add(
      'named',
    );
    for (final (pattern, finding, pointer) in [
      (
        'area/{package.name}ea.dart',
        'STRUCTURE_PLACEMENT_UNAVAILABLE',
        '$correlatedGroup/rows/1',
      ),
      (
        'area/{package.name}.dart',
        'STRUCTURE_PLACEMENT_UNMAPPED',
        correlatedGroup,
      ),
    ]) {
      foreignRows
        ..clear()
        ..addAll([
          {
            'owner': 'b',
            'route': 'entry',
            'source_root': 'src/',
            'special_template': pattern,
          },
          {
            'owner': 'a',
            'route': 'named',
            'source_root': 'src/',
            'shape': 'none',
            'coordinates': <String, String>{},
          },
        ]);
      await policyFile.writeAsString(jsonEncode(foreignPolicy));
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
      expect(report.payload['policy_valid'], isTrue, reason: pattern);
      expect(
        [
              ...jsonObjects(report.payload['violations']),
              ...jsonObjects(report.payload['unknowns']),
            ]
            .where(
              (row) =>
                  row['path'] == correlatedPath &&
                  (row['code'] as String).startsWith('STRUCTURE_PLACEMENT'),
            )
            .map(
              (row) => (
                row['code'],
                row['rule_pointer'],
                row['project_id'],
                row['source_range'],
              ),
            ),
        [(finding, pointer, 'app', null)],
        reason: pattern,
      );
    }
    await correlated.delete();
    final precedencePolicy = jsonDecode(basePolicy) as Map;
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
    await policyFile.writeAsString(jsonEncode(precedencePolicy));
    final precedence = await Inspection(
      startProcess: (
        command,
        arguments, {
        required workingDirectory,
        required environment,
      }) async => throw ProcessException(command, arguments, 'Unavailable SDK'),
      bindings: InspectionBindings([dartAdapterBinding]),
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
  });

  test(
    'placements and required files compose Unicode after name substitution',
    () async {
      final root = await _createTemplatePlacementTree(
        manifestContents: 'name: a',
      );
      final manifest = File('${root.path}/container/pubspec.yaml');
      final policyFile = File('${root.path}/architecture.yaml');
      final unicodePolicy = jsonDecode(_templatePlacementPolicy()) as Map;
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
      await policyFile.writeAsString(jsonEncode(unicodePolicy));
      for (final name in ['a', 'missing']) {
        if (name == 'missing') {
          await manifest.writeAsString('description: no name');
        }
        final composed = await Inspection(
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
    },
  );

  test(
    'repeated placement components require a consistent package name',
    () async {
      final root = await _createTemplatePlacementTree(
        manifestContents: 'description: no name',
      );
      final policyFile = File('${root.path}/architecture.yaml');
      final repeatedPolicy = jsonDecode(_templatePlacementPolicy()) as Map;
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
      await policyFile.writeAsString(jsonEncode(repeatedPolicy));
      final repeated = await Inspection(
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
    },
  );

  test(
    'rendered and literal placement addresses report both colliding rows',
    () async {
      final root = await _createTemplatePlacementTree(
        manifestContents: 'name: actual_name',
      );
      final policyFile = File('${root.path}/architecture.yaml');
      final collisionPolicy =
          jsonDecode(_templatePlacementPolicy()) as Map<String, Object?>;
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
        bindings: InspectionBindings([dartAdapterBinding]),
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
        'version': 5,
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
        bindings: InspectionBindings([dartAdapterBinding]),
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
        bindings: InspectionBindings([dartAdapterBinding]),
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
            ('gap-direct-source', [], [0, 2], [1]),
            ('gap-direct-extensionless', [], [0, 1, 2], []),
            ('gap-deep-parent', [], [0, 1, 2], []),
            ('gap-deep-subtree', [], [0, 2], [1]),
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
        if (state.startsWith('gap-direct-')) {
          final child = state == 'gap-direct-source' ? 'broken.dart' : 'broken';
          await Link('${source.path}/right/$child').create('missing');
        }
        if (state.startsWith('gap-deep-')) {
          await Directory('${source.path}/right/deep').create();
          await Link('${source.path}/right/deep/broken.dart').create('missing');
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
            'version': 5,
            'subsystems': <Object?>[],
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
                'right': {
                  'path': 'right/',
                  'match': state == 'gap-deep-subtree' ? 'subtree' : 'parent',
                },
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
          bindings: InspectionBindings([dartAdapterBinding]),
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

  test('pending placement requires a valid native name candidate', () async {
    final temporary = await Directory.systemTemp.createTemp(
      'archway-pending-placement-',
    );
    final root = Directory(await temporary.resolveSymbolicLinks());
    addTearDown(() => root.delete(recursive: true));
    await Directory('${root.path}/pkg/src').create(recursive: true);
    await File('${root.path}/pkg/pubspec.yaml')
        .writeAsString('name: invalid-name');
    for (final name in ['bad-name', '9name', 'valid_name']) {
      await File('${root.path}/pkg/src/facade_$name.dart').writeAsString('');
    }
    await File('${root.path}/architecture.yaml').writeAsString(
      jsonEncode({
        'version': 5,
        'subsystems': <Object?>[],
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
            'public': <Object?>[],
            'allows': <Object?>[],
            'routes': ['entry'],
          },
        ],
        'external_dependencies': {
          'packages': [
            {'project': 'p', 'root': 'pkg/'},
          ],
        },
        'structure': {
          'routes': {
            'entry': {'path': './', 'match': 'parent'},
          },
          'discovery': {
            'workspace': {
              'project': 'p',
              'bindings': ['pkg/'],
              'scope': ['./'],
              'exclude': <Object?>[],
              'source_roots': ['src/'],
              'membership': {
                'placements': [
                  {
                    'root': 'pkg/',
                    'rows': [
                      {
                        'owner': 'app',
                        'route': 'entry',
                        'source_root': 'src/',
                        'special_template': 'facade_{package.name}.dart',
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
      startProcess: (
        command,
        arguments, {
        required workingDirectory,
        required environment,
      }) async => throw ProcessException(command, arguments, 'Unavailable SDK'),
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
    expect(report.payload['policy_valid'], isTrue);
    const groupPointer =
        '/structure/discovery/workspace/membership/placements/0';
    expect(
      [
        for (final category in ['violations', 'unknowns'])
          ...jsonObjects(report.payload[category])
              .where(
                (row) =>
                    (row['code'] as String).startsWith('STRUCTURE_PLACEMENT'),
              )
              .map(
                (row) => (
                  category,
                  row['path'],
                  row['code'],
                  row['rule_pointer'],
                  row['project_id'],
                  row['source_range'],
                ),
              ),
      ],
      unorderedEquals([
        (
          'violations',
          'pkg/src/facade_bad-name.dart',
          'STRUCTURE_PLACEMENT_UNMAPPED',
          groupPointer,
          'p',
          null,
        ),
        (
          'violations',
          'pkg/src/facade_9name.dart',
          'STRUCTURE_PLACEMENT_UNMAPPED',
          groupPointer,
          'p',
          null,
        ),
        (
          'unknowns',
          'pkg/src/facade_valid_name.dart',
          'STRUCTURE_PLACEMENT_UNAVAILABLE',
          '$groupPointer/rows/0',
          'p',
          null,
        ),
      ]),
    );
  });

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
            'version': 5,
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
          bindings: InspectionBindings([dartAdapterBinding]),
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
        final loaded = await loadPlan(
          RepositorySelection(root.path),
          formats: ProjectFormats([dartProjectFormat]),
        );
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
}

Future<Directory> _createTemplatePlacementTree({
  required String manifestContents,
}) async {
  final temporary = await Directory.systemTemp.createTemp('archway-template-');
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
  await manifest.writeAsString(manifestContents);
  return root;
}

// This literal nested policy independently sets up template route, root and placement controls.
// ignore: halstead-volume, maintainability-index, source-lines-of-code
String _templatePlacementPolicy() => jsonEncode({
  'version': 5,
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
});

// One pure membership/placement transaction keeps the original row and root identities.
// ignore: source-lines-of-code, halstead-volume
FilePlacementEvidence _typescriptPlacement(
  String template,
  String path, {
  String? special,
}) {
  final project = PlanProject('ts', typescriptProjectFormat, ['./'], 0);
  final binding = PackageDependencyBinding('pkg/', '/bindings/0', {});
  final owner = PlanNode('app', 'App', ['pkg/'], [], [], [], 0);
  final route = StructuralRoute(
    '/routes/name',
    './',
    'parent',
    template: template.isEmpty ? null : StructuralPathTemplate.parse(template),
  );
  final row = FilePlacementRule(
    '/placements/0',
    owner,
    route,
    'src/',
    null,
    specialTemplate: special == null
        ? null
        : StructuralPathTemplate.parse(special),
  );
  final group = FilePlacementGroup('/placements', binding, [row]);
  final profile = PackageDiscoveryProfile(
    '/profiles/ts',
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
    const SourceRootFact('pkg/src/', 'directory', canonical: '/native/pkg/src'),
    null,
    'pkg/src/',
    true,
  );
  final file = MembershipFileFact(
    profile,
    Ownership('pkg/src/$path', 'owned', 'app'),
    [root],
    [],
    true,
  );
  final package = PackageMembershipFact(
    profile,
    binding,
    [root],
    [file],
    true,
    identity: const PackageIdentityFact('/native/pkg', null, 'unavailable'),
  );
  return joinFilePlacements([
    profile,
  ], PackageMembershipEvidence([file], [package]));
}
