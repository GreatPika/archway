import 'package:archway/src/inspection/inspection_adapter_binding.dart';
// Real discovery, native evidence, policy admission and public assessment
// require their existing owners at this one admitted fixture boundary.
// ignore_for_file: number-of-imports

import 'package:archway/src/adapters/dart/dart_adapter.dart';

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archway/src/inspection/inspection.dart';
import 'package:archway/src/inspection/corpus.dart';
import 'package:archway/src/observations/observed_inputs.dart';
import 'package:archway/src/observations/observations.dart';
import 'package:archway/src/core/assessment/input_observation.dart';
import 'package:archway/src/core/assessment/assessment.dart';
import 'package:archway/src/core/assessment/project_evidence.dart';
import 'package:archway/src/core/plan/plan.dart';
import 'package:archway/src/core/plan/project_format.dart';
import 'package:archway/src/policy_loading/policy_loader.dart';
import 'package:archway/src/core/plan/policy_definition.dart';
import 'package:test/test.dart';

import '../support/json_values.dart';

// Registration keeps the existing public-boundary scenarios together; each callback owns its assertions and setup.
// ignore: source-lines-of-code, halstead-volume
void main() {
  // The callback asserts exact public assessment rows after real discovery.
  // ignore: missing-test-assertion
  test(
    'mixed forbidden source branches retain their selected format',
    _mixedDomains,
  );
  // Assertions execute inside the existing fixture callback.
  // ignore: missing-test-assertion
  test('mixed partial suffixes retain their selected format', () async {
    await _mixedDomains(partialSuffix: true);
  });
  // Assertions execute inside the existing fixture callback.
  // ignore: missing-test-assertion
  test('mixed exact source gaps retain local and union domains', () async {
    await _mixedDomains(sourceGaps: true);
  });
  // Assertions execute inside the existing fixture callback.
  // ignore: missing-test-assertion
  test('mixed MAIN search gaps use each supplying manifest basename', () async {
    await _mixedDomains(sourceGaps: true, mainOnly: true);
  });
  // Assertions execute inside the existing fixture callback.
  // ignore: missing-test-assertion
  test('cancelled mixed MAIN coverage retains each manifest domain', () async {
    await _mixedDomains(mainOnly: true, cancelMain: true);
  });
  // Exact rows are asserted by the callback at the Assessment boundary.
  // ignore: missing-test-assertion
  test(
    'mixed folded placement gaps retain their own native alphabet',
    _mixedPlacementGaps,
  );
  // The callback checks exact unknown rows after cancelled source discovery.
  // ignore: missing-test-assertion
  test(
    'mixed folded unfinished source bounds retain the active union',
    _mixedFoldedCoverage,
  );
  // The callback checks raw native identity and exact owner findings.
  // ignore: missing-test-assertion
  test(
    'mixed nonportable MAIN retains the supplying exact owner basename',
    _mixedMainOwners,
    skip: Platform.isWindows
        ? 'Backslash is a native separator on Windows.'
        : false,
  );
  // The callback checks actual native MAIN basenames independently of discovery.
  // ignore: missing-test-assertion
  test(
    'mixed nonportable MAIN retains custom native basenames for exact owners',
    () => _mixedMainOwners(customBasenames: true),
    skip: Platform.isWindows
        ? 'Backslash is a native separator on Windows.'
        : false,
  );
  // The fixture callback below asserts owning results; DCM does not follow assertions across this call.
  // ignore: missing-test-assertion
  test(
    'unread placement conditions share one owner and path domain',
    _predicates,
  );
  // The fixture callback below asserts owning results; DCM does not follow assertions across this call.
  // ignore: missing-test-assertion
  test('unread exact paths retain placement qualification', _qualification);
  // The fixture callback below asserts owning results; DCM does not follow assertions across this call.
  // ignore: missing-test-assertion
  test(
    'completed owner domains cannot hide a new forbidden source',
    _completedOwner,
  );
  // The fixture callback below asserts owning results; DCM does not follow assertions across this call.
  // ignore: missing-test-assertion
  test(
    'unread source domains retain unique membership qualification',
    _membershipQualification,
  );
  // The fixture callback below asserts owning results; DCM does not follow assertions across this call.
  // ignore: missing-test-assertion
  test('pending names compose before comparison folding', _unicodePending);
  // The fixture callback below asserts owning results; DCM does not follow assertions across this call.
  // ignore: missing-test-assertion
  test('pending exact specials retain masks and exemptions', _pendingMasks);
  // The fixture callback below asserts owning results; DCM does not follow assertions across this call.
  // ignore: missing-test-assertion
  test(
    'pending competitors preserve a shared native name',
    _pendingCompetitors,
  );
  // The fixture callback below asserts owning results; DCM does not follow assertions across this call.
  // ignore: missing-test-assertion
  test(
    'folded exact paths subtract collective original case blockers',
    _caseCoverage,
  );
  // The fixture callback below asserts owning results; DCM does not follow assertions across this call.
  // ignore: missing-test-assertion
  test(
    'folded known normal endpoints retain qualification',
    _knownCaseEndpoint,
  );
  // The fixture callback below asserts owning results; DCM does not follow assertions across this call.
  // ignore: missing-test-assertion
  test(
    'finite case coverage preserves correlation and bounded counts',
    _caseCorrelation,
  );
  // The fixture callback below asserts owning results; DCM does not follow assertions across this call.
  // ignore: missing-test-assertion
  test(
    'directory case masks retain normal parents and special endpoints',
    _directoryCaseCoverage,
  );
  // The fixture callback below asserts owning results; DCM does not follow assertions across this call.
  // ignore: missing-test-assertion
  test(
    'folded exact filenames subtract complete original path families',
    _filenameCaseCoverage,
  );
  // The fixture callback below asserts owning results; DCM does not follow assertions across this call.
  // ignore: missing-test-assertion
  test('an unread exact source retains its original owner ban', _exactOwner);
  // The fixture callback below asserts owning results; DCM does not follow assertions across this call.
  // ignore: missing-test-assertion
  test(
    'source membership masks do not erase an unavailable owned MAIN',
    _mainOwner,
  );
}

Iterable<(Object?, Object?, Object?)> _rows(Report report, String category) =>
    jsonObjects(report.payload[category])
        .where(
          (row) =>
              (row['rule_pointer'] as String?)?.startsWith(
                '/structure/forbidden_paths/',
              ) ??
              false,
        )
        .map((row) => (row['code'], row['rule_pointer'], row['path']));

// Direct Inspection fixtures use the physical root for both selection and
// injected file faults, even when the system temporary directory is an alias.
Future<Directory> _createGapRoot(String prefix) async {
  final temporary = Directory(
    await Directory.systemTemp.resolveSymbolicLinks(),
  );
  return temporary.createTemp(prefix);
}

Future<Report> _inspect(Directory root, {File? unreadable}) async {
  final nativeZone = Zone.current;
  final refused = unreadable == null ? null : _UnreadableFile(unreadable);
  String fileKey(String path) =>
      Platform.isWindows ? path.replaceAll('/', r'\') : path;
  final refusedPath = unreadable == null ? null : fileKey(unreadable.path);
  final report = await IOOverrides.runZoned(
    () => Inspection(
      startProcess: (
        command,
        arguments, {
        required workingDirectory,
        required environment,
      }) async => throw ProcessException(command, arguments, 'Unavailable SDK'),
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path)),
    createFile: (path) => fileKey(path) == refusedPath && refused != null
        ? refused
        : nativeZone.run(() => File(path)),
  );
  if (refused != null) expect(refused.attempts, greaterThan(0));
  return report;
}

class _UnreadableFile implements File {
  final File native;
  int attempts = 0;
  _UnreadableFile(this.native);
  @override
  String get path => native.path;
  @override
  Uri get uri => native.uri;
  @override
  String resolveSymbolicLinksSync() => native.resolveSymbolicLinksSync();
  @override
  Future<String> resolveSymbolicLinks() => native.resolveSymbolicLinks();
  @override
  Uint8List readAsBytesSync() {
    attempts++;
    throw FileSystemException('Controlled unavailable read', path);
  }

  @override
  Future<Uint8List> readAsBytes() async => readAsBytesSync();
  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// The same unread exact source is checked against independent original owner restrictions.
// ignore: halstead-volume, source-lines-of-code
Future<void> _exactOwner() async {
  final root = await _createGapRoot('archway-exact-owner-gap-');
  try {
    final blocked = File('${root.path}/lib/blocked.dart');
    await blocked.create(recursive: true);
    await blocked.writeAsString('class Blocked {}');

    final policy = {
      'version': 4,
      'subsystems': <Object?>[],
      'projects': [
        {
          'id': 'app',
          'adapter': 'dart',
          'package_roots': ['./'],
        },
      ],
      'scope': ['lib/'],
      'exclude': <String>[],
      'nodes': [
        {
          'id': 'a',
          'responsibility': 'A',
          'owns': ['lib/blocked.dart'],
          'public': <String>[],
          'allows': <String>[],
        },
        {
          'id': 'b',
          'responsibility': 'B',
          'owns': ['lib/other.dart'],
          'public': <String>[],
          'allows': <String>[],
        },
      ],
      'structure': {
        'forbidden_paths': [
          for (final owner in ['a', 'b', null])
            {
              'select': [
                {
                  'kind': 'source',
                  'owner': ?owner,
                  'path': {'exact': 'lib/blocked.dart'},
                },
              ],
            },
        ],
      },
    };
    await File('${root.path}/architecture.yaml')
        .writeAsString(jsonEncode(policy));
    for (final unavailable in [true, false]) {
      final report = await _inspect(
        root,
        unreadable: unavailable ? blocked : null,
      );
      expect(report.diagnostics, isEmpty);
      expect(_rows(report, unavailable ? 'unknowns' : 'violations'), [
        for (final row in [0, 2])
          (
            unavailable ? 'STRUCTURE_UNAVAILABLE' : 'STRUCTURE_PATH_FORBIDDEN',
            '/structure/forbidden_paths/$row',
            unavailable ? 'lib/blocked.dart/' : 'lib/blocked.dart',
          ),
      ], reason: 'unavailable=$unavailable');
      expect(_rows(report, unavailable ? 'violations' : 'unknowns'), isEmpty);
    }
  } finally {
    await root.delete(recursive: true);
  }
}

// Source membership masks and independent unread owned MAIN obligations share one fixture without conflating domains.
// ignore: halstead-volume, maintainability-index, source-lines-of-code
Future<void> _mainOwner() async {
  final root = await _createGapRoot('archway-main-owner-mask-');
  try {
    final manifest = File('${root.path}/pkg/pubspec.yaml');
    await manifest.create(recursive: true);
    await manifest.writeAsString('name: actual');
    final failure = File.fromUri(root.uri.resolve('pkg/entry.txt'));
    await failure.create();
    for (final (mask, unavailable) in [
      (false, true),
      (true, true),
      (true, false),
    ]) {
      final policy = {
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
        'exclude': <String>[],
        'nodes': [
          {
            'id': 'a',
            'responsibility': 'A',
            'owns': ['pkg/pubspec.yaml'],
            'public': <String>[],
            'allows': <String>[],
          },
        ],
        'structure': {
          'discovery': {
            'workspace': {
              'project': 'app',
              'bindings': <String>[],
              'scope': ['pkg/'],
              'exclude': <String>[],
              'source_roots': ['src/'],
              'membership': {
                'exclude': [if (mask) 'pkg/pubspec.yaml'],
              },
            },
          },
          'forbidden_paths': [
            {
              'profile': 'workspace',
              'select': [
                {
                  'kind': 'main',
                  'owner': 'a',
                  'path': {'exact': 'pkg/pubspec.yaml'},
                },
              ],
            },
          ],
        },
      };
      await File('${root.path}/architecture.yaml')
          .writeAsString(jsonEncode(policy));
      var refused = false;
      final report = await runZoned(
        () => _inspect(root),
        zoneValues: {
          #archwayBeforeInventoryEntryStat: (String path) {
            if (unavailable && path == failure.path) {
              refused = true;
              throw FileSystemException(
                'Cannot list controlled directory',
                path,
              );
            }
          },
        },
      );
      expect(report.diagnostics, isEmpty);
      expect(refused, unavailable);
      expect(_rows(report, unavailable ? 'unknowns' : 'violations'), [
        (
          unavailable ? 'STRUCTURE_UNAVAILABLE' : 'STRUCTURE_PATH_FORBIDDEN',
          '/structure/forbidden_paths/0',
          unavailable ? 'pkg/' : 'pkg/pubspec.yaml',
        ),
      ], reason: 'mask=$mask unavailable=$unavailable');
      expect(_rows(report, unavailable ? 'violations' : 'unknowns'), isEmpty);
    }
  } finally {
    await root.delete(recursive: true);
  }
}

// Independent owner and path predicate variants reuse one unread filesystem fixture and assert every named outcome.
// ignore: halstead-volume, maintainability-index, source-lines-of-code
Future<void> _predicates() async {
  final root = await _createGapRoot('archway-assessment-probe-');
  try {
    await Directory('${root.path}/outside').create();
    await Directory('${root.path}/lib').create();
    await Link('${root.path}/lib/gap').create('../outside');
    await File('${root.path}/pubspec.yaml')
        .writeAsString('description: unnamed');
    for (final (label, template, special, path, owns, banOwner, knownName)
        in <
          (String, String, String?, Map<String, Object?>, String, bool, String?)
        >[
          (
            'pending immediate token impossible',
            'gap/other_{package.name}/',
            null,
            {
              'prefix': 'lib/gap/',
              'immediate_tokens': ['selected'],
            },
            'lib/',
            false,
            null,
          ),
          (
            'pending immediate token possible',
            'gap/other_{package.name}/',
            null,
            {
              'prefix': 'lib/gap/',
              'immediate_tokens': ['other_selected'],
            },
            'lib/',
            false,
            null,
          ),
          (
            'pending immediate literal prefix impossible',
            'gap/other_{package.name}/',
            null,
            {'prefix': 'lib/gap/', 'immediate_prefix': 'selected_'},
            'lib/',
            false,
            null,
          ),
          (
            'pending immediate literal prefix possible',
            'gap/other_{package.name}/',
            null,
            {'prefix': 'lib/gap/', 'immediate_prefix': 'other_sel'},
            'lib/',
            false,
            null,
          ),
          (
            'pending exact special rejects basename conjunction',
            'gap/other_{package.name}/',
            'only.dart',
            {
              'prefix': 'lib/gap/',
              'filename_prefix': 'different_',
              'basename_contains': 'different',
              'suffix': '.dart',
            },
            'lib/',
            false,
            null,
          ),
          (
            'pending exact special satisfies basename conjunction',
            'gap/other_{package.name}/',
            'only.dart',
            {
              'prefix': 'lib/gap/',
              'filename_prefix': 'on',
              'basename_contains': 'ly',
              'suffix': '.dart',
            },
            'lib/',
            false,
            null,
          ),
          (
            'resolved normal outside placement owner domain',
            'gap/foreign/',
            null,
            {'prefix': 'lib/gap/'},
            'lib/gap/owned/',
            true,
            'selected',
          ),
          (
            'resolved normal within placement owner domain',
            'gap/owned/',
            null,
            {'prefix': 'lib/gap/'},
            'lib/gap/owned/',
            true,
            'selected',
          ),
          (
            'pending shared name predicates impossible',
            'gap/other_{package.name}/',
            '{package.name}.dart',
            {
              'prefix': 'lib/gap/',
              'immediate_prefix': 'other_sel',
              'filename_prefix': 'different_',
            },
            'lib/',
            false,
            null,
          ),
          (
            'pending shared name predicates possible',
            'gap/other_{package.name}/',
            '{package.name}.dart',
            {
              'prefix': 'lib/gap/',
              'immediate_prefix': 'other_sel',
              'filename_prefix': 'sel',
            },
            'lib/',
            false,
            null,
          ),
          (
            'pending composed Unicode token possible',
            'gap/{package.name}\u0301/',
            null,
            {
              'prefix': 'lib/gap/',
              'immediate_tokens': ['á'],
            },
            'lib/',
            false,
            null,
          ),
          (
            'masked immediate child impossible',
            'gap/other_{package.name}/',
            null,
            {
              'prefix': 'lib/gap/',
              'immediate_tokens': ['other_selected'],
            },
            'lib/',
            false,
            null,
          ),
          (
            'resolved normal owner filter omitted',
            'gap/foreign/',
            null,
            {'prefix': 'lib/gap/'},
            'lib/gap/owned/',
            false,
            'selected',
          ),
        ]) {
      await File('${root.path}/pubspec.yaml').writeAsString(
        knownName == null ? 'description: unnamed' : 'name: $knownName',
      );
      final policy = {
        'version': 4,
        'subsystems': <Object?>[],
        'projects': [
          {
            'id': 'app',
            'adapter': 'dart',
            'package_roots': ['./'],
          },
        ],
        'scope': ['lib/'],
        'exclude': <String>[
          if (label == 'masked immediate child impossible')
            'lib/gap/other_selected/',
        ],
        'nodes': [
          {
            'id': 'a',
            'responsibility': 'A',
            'owns': [owns],
            'public': <String>[],
            'allows': <String>[],
            'routes': ['area'],
          },
        ],
        'external_dependencies': {
          'packages': [
            {'project': 'app', 'root': './'},
          ],
        },
        'structure': {
          'routes': {
            'area': {
              'template': template,
              'match': 'subtree',
              'coordinates': <String, Object?>{},
              'shapes': {
                'none': {
                  'required': <String>[],
                  'optional': <String>[],
                  'absent': <String>[],
                },
              },
            },
          },
          'discovery': {
            'workspace': {
              'project': 'app',
              'bindings': ['./'],
              'scope': ['./'],
              'exclude': <String>[],
              'source_roots': ['lib/'],
              'membership': {
                'placements': [
                  {
                    'root': './',
                    'rows': [
                      {
                        'owner': 'a',
                        'route': 'area',
                        'source_root': 'lib/',
                        'shape': 'none',
                        'special_template': ?special,
                        'coordinates': <String, String>{},
                      },
                    ],
                  },
                ],
              },
            },
          },
          'forbidden_paths': [
            {
              'profile': 'workspace',
              'select': [
                {
                  'kind': 'source',
                  'route': 'area',
                  if (banOwner) 'owner': 'a',
                  'path': path,
                },
              ],
            },
          ],
        },
      };
      await File('${root.path}/architecture.yaml')
          .writeAsString(jsonEncode(policy));
      final report = await _inspect(root);
      const possible = {
        'pending immediate token possible',
        'pending immediate literal prefix possible',
        'pending exact special satisfies basename conjunction',
        'resolved normal within placement owner domain',
        'pending shared name predicates possible',
        'pending composed Unicode token possible',
      };
      expect(report.diagnostics, isEmpty);
      expect(_rows(report, 'unknowns'), [
        if (possible.contains(label))
          ('STRUCTURE_UNAVAILABLE', '/structure/forbidden_paths/0', 'lib/gap/'),
      ], reason: label);
      expect(_rows(report, 'violations'), isEmpty);
    }
  } finally {
    await root.delete(recursive: true);
  }
}

// Known and unavailable placement controls qualify the same original source and MAIN domains.
// ignore: cyclomatic-complexity, halstead-volume, maintainability-index, source-lines-of-code
Future<void> _qualification() async {
  final root = await _createGapRoot('archway-placement-qualification-');
  try {
    await Directory('${root.path}/outside').create();
    await Directory('${root.path}/lib').create();
    final gap = Link('${root.path}/lib/gap');
    await gap.create('../outside');
    final main = File('${root.path}/pubspec.yaml');
    await main.writeAsString('name: actual');
    for (final scenario in [
      'one route',
      'ambiguous normal',
      'normal shadowed by special',
      'name and template disagree',
      'name and template agree',
      'broad one route',
      'broad ambiguous normal',
      'exact owned normal shadowed by special',
      'exact owned one route',
      'folded exact normal shadowed by special',
    ]) {
      final knownName = !scenario.startsWith('name ');

      final template = knownName ? 'gap/' : 'gap/{package.name}/';
      final endpoint = knownName
          ? 'lib/gap/sub/unread.dart'
          : 'lib/gap/other/unread.dart';
      final policy = {
        'version': 4,
        'subsystems': <Object?>[],
        'projects': [
          {
            'id': 'app',
            'adapter': 'dart',
            'package_roots': ['./'],
          },
        ],
        'scope': ['lib/'],
        'exclude': <String>[],
        'nodes': [
          {
            'id': 'a',
            'responsibility': 'A',
            'owns': [
              if (scenario.startsWith('exact owned') ||
                  scenario.startsWith('folded'))
                endpoint
              else
                'lib/',
            ],
            'public': <String>[],
            'allows': <String>[],
            'routes': ['area', 'additional'],
          },
        ],
        'external_dependencies': {
          'packages': [
            {'project': 'app', 'root': './'},
          ],
        },
        'structure': {
          'routes': {
            'area': {
              'template': template,
              'match': 'subtree',
              'coordinates': <String, Object?>{},
              'shapes': {
                'none': {
                  'required': <String>[],
                  'optional': <String>[],
                  'absent': <String>[],
                },
              },
            },
            'additional': {'path': 'gap/sub/', 'match': 'subtree'},
          },
          'discovery': {
            'workspace': {
              'project': 'app',
              'bindings': ['./'],
              'scope': ['./'],
              'exclude': <String>[],
              'source_roots': ['lib/'],
              'membership': {
                'placements': [
                  {
                    'root': './',
                    'rows': [
                      {
                        'owner': 'a',
                        'route': 'area',
                        'source_root': 'lib/',
                        'shape': 'none',
                        'coordinates': <String, String>{},
                      },
                      if (scenario.contains('ambiguous normal') ||
                          scenario.contains('shadowed by special'))
                        {
                          'owner': 'a',
                          'route': 'additional',
                          'source_root': 'lib/',
                          if (scenario.contains('shadowed by special'))
                            'special_path': 'unread.dart',
                        },
                    ],
                  },
                ],
              },
            },
          },
          'forbidden_paths': [
            {
              'profile': 'workspace',
              if (scenario.startsWith('folded'))
                'comparison': 'unicode_lowercase',
              'select': [
                {
                  'kind': 'source',
                  'route': 'area',
                  if (!knownName)
                    'package_name': scenario == 'name and template disagree'
                        ? 'actual'
                        : 'other',
                  'path': {
                    if (scenario.startsWith('broad') ||
                        scenario.startsWith('exact owned'))
                      'prefix': 'lib/gap/sub/'
                    else
                      'exact': scenario.startsWith('folded')
                          ? endpoint.toUpperCase()
                          : endpoint,
                  },
                },
              ],
            },
          ],
        },
      };
      await File('${root.path}/architecture.yaml')
          .writeAsString(jsonEncode(policy));
      final report = await _inspect(root, unreadable: knownName ? null : main);
      expect(report.diagnostics, isEmpty);
      expect(_rows(report, 'unknowns'), [
        if (scenario.contains('one route') ||
            scenario == 'name and template agree')
          ('STRUCTURE_UNAVAILABLE', '/structure/forbidden_paths/0', 'lib/gap/'),
      ], reason: scenario);
      expect(_rows(report, 'violations'), isEmpty);
    }
  } finally {
    await root.delete(recursive: true);
  }
}

// A completed unrelated owner domain must not close the same fixture's unfinished forbidden source.
// ignore: cyclomatic-complexity, halstead-volume, maintainability-index, source-lines-of-code
Future<void> _completedOwner() async {
  final root = await _createGapRoot('archway-completed-owner-gap-');
  try {
    final cancellationBoundary = Directory.fromUri(root.uri.resolve('b')).path;
    final completedSource = File.fromUri(root.uri.resolve('a/other.dart')).path;
    await Directory('${root.path}/a').create();
    await Directory('${root.path}/b').create();
    await File('${root.path}/a/other.dart').writeAsString('class Other {}');
    await File('${root.path}/b/blocked.dart').writeAsString('class Blocked {}');
    final policy = {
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
      'exclude': <String>[],
      'nodes': [
        for (final name in ['a', 'b'])
          {
            'id': name,
            'responsibility': 'Owner $name',
            'owns': ['$name/'],
            'public': <String>[],
            'allows': <String>[],
          },
      ],
      'structure': {
        'forbidden_paths': [
          for (final name in ['a', 'b', null])
            {
              'select': [
                {
                  'kind': 'source',
                  'owner': ?name,
                  'path': {'prefix': './', 'filename_prefix': 'blocked'},
                },
              ],
            },
        ],
      },
    };
    await File('${root.path}/architecture.yaml')
        .writeAsString(jsonEncode(policy));
    for (final cancel in [true, false]) {
      final latch = Completer<void>();
      final visits = <String>[];
      var rechecking = false;
      final report = await runZoned(
        () => Inspection(
          cancelled: cancel ? latch.future : null,
          bindings: InspectionBindings([dartAdapterBinding]),
        ).check(RepositorySelection(root.path)),
        zoneValues: {
          #archwayBeforeObservationCanonical: (String path) {
            if (rechecking) return;
            visits.add(path);
            if (cancel && path == cancellationBoundary && !latch.isCompleted) {
              latch.complete();
            }
          },
          #archwayBeforeInputRecheck: () => rechecking = true,
        },
      );
      expect(report.diagnostics, isEmpty);
      expect(latch.isCompleted, cancel);
      expect(visits, contains(completedSource));
      expect(_rows(report, cancel ? 'unknowns' : 'violations'), [
        for (final pointer in [1, 2])
          (
            cancel ? 'STRUCTURE_UNAVAILABLE' : 'STRUCTURE_PATH_FORBIDDEN',
            '/structure/forbidden_paths/$pointer',
            cancel ? './' : 'b/blocked.dart',
          ),
      ], reason: 'cancel=$cancel');
      expect(_rows(report, cancel ? 'violations' : 'unknowns'), isEmpty);
    }
  } finally {
    await root.delete(recursive: true);
  }
}

// Selected roots and membership masks qualify the same unread source independently of unrelated coverage.
// ignore: cyclomatic-complexity, halstead-volume, maintainability-index, source-lines-of-code
Future<void> _membershipQualification() async {
  final root = await _createGapRoot('archway-membership-gap-');
  try {
    await Directory('${root.path}/outside').create();
    await Directory('${root.path}/lib/sub').create(recursive: true);
    await File('${root.path}/pubspec.yaml').writeAsString('name: project');
    final gap = Link('${root.path}/lib/sub/gap');
    await gap.create('../../outside');
    for (final (ambiguous, unavailable) in [
      (false, true),
      (true, true),
      (true, false),
      (false, false),
    ]) {
      if (!unavailable &&
          await FileSystemEntity.type(gap.path, followLinks: false) ==
              FileSystemEntityType.link) {
        await gap.delete();
        await File('${gap.path}/blocked.dart').create(recursive: true);
      }
      final policy = {
        'version': 4,
        'subsystems': <Object?>[],
        'projects': [
          {
            'id': 'app',
            'adapter': 'dart',
            'package_roots': ['./'],
          },
        ],
        'scope': ['lib/'],
        'exclude': <String>[],
        'nodes': [
          {
            'id': 'a',
            'responsibility': 'A',
            'owns': ['lib/'],
            'public': <String>[],
            'allows': <String>[],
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
              'exclude': <String>[],
              'source_roots': ['lib/', if (ambiguous) 'lib/sub/'],
              'membership': <String, Object?>{},
            },
          },
          'forbidden_paths': [
            {
              'profile': 'workspace',
              'select': [
                {
                  'kind': 'source',
                  'path': {'prefix': 'lib/sub/gap/'},
                },
              ],
            },
          ],
        },
      };
      await File('${root.path}/architecture.yaml')
          .writeAsString(jsonEncode(policy));
      final report = await _inspect(root);
      expect(report.diagnostics, isEmpty);
      expect(_rows(report, unavailable ? 'unknowns' : 'violations'), [
        if (!ambiguous)
          (
            unavailable ? 'STRUCTURE_UNAVAILABLE' : 'STRUCTURE_PATH_FORBIDDEN',
            '/structure/forbidden_paths/0',
            unavailable ? 'lib/sub/gap/' : 'lib/sub/gap/blocked.dart',
          ),
      ], reason: 'ambiguous=$ambiguous unavailable=$unavailable');
      expect(_rows(report, unavailable ? 'violations' : 'unknowns'), isEmpty);
      if (ambiguous && !unavailable) {
        expect(
          jsonObjects(report.payload['violations']).map((row) => row['code']),
          contains('STRUCTURE_MEMBERSHIP_AMBIGUOUS'),
        );
      }
    }
  } finally {
    await root.delete(recursive: true);
  }
}

// Unicode affixes, original-name case families and normalization controls share one pending-placement fixture.
// ignore: halstead-volume, maintainability-index, source-lines-of-code
Future<void> _unicodePending() async {
  final root = await _createGapRoot('archway-pending-unicode-');
  try {
    await Directory('${root.path}/outside').create();
    await Directory('${root.path}/lib').create();
    await Link('${root.path}/lib/gap').create('../outside');
    await File('${root.path}/pubspec.yaml')
        .writeAsString('description: unnamed');
    for (final (label, template, special, path, name, possible)
        in <(String, String, String?, Map<String, Object?>, String?, bool)>[
          (
            'NFC token',
            'gap/{package.name}\u0301/',
            null,
            {
              'prefix': 'lib/gap/',
              'immediate_tokens': ['é'],
            },
            null,
            true,
          ),
          (
            'NFC prefix',
            'gap/{package.name}\u0301/',
            null,
            {'prefix': 'lib/gap/', 'immediate_prefix': 'é'},
            null,
            true,
          ),
          (
            'NFC special prefix',
            'gap/',
            '{package.name}\u0301.dart',
            {'prefix': 'lib/gap/', 'filename_prefix': 'é', 'suffix': '.dart'},
            null,
            true,
          ),
          (
            'literal decomposed substring is not enough',
            'gap/{package.name}/',
            'é{package.name}.dart',
            {
              'prefix': 'lib/gap/',
              'filename_prefix': 'é',
              'basename_contains': 'e',
              'suffix': '.dart',
            },
            null,
            true,
          ),
          (
            'fixed name component prefix is NFC',
            'gap/{package.name}\u0301/',
            null,
            {'prefix': 'lib/gap/', 'immediate_prefix': 'e'},
            'e',
            false,
          ),
          (
            'fixed name special prefix is NFC',
            'gap/',
            '{package.name}\u0301.dart',
            {'prefix': 'lib/gap/', 'filename_prefix': 'e'},
            'e',
            false,
          ),
          (
            'fixed name special substring is NFC',
            'gap/',
            '{package.name}\u0301.dart',
            {'prefix': 'lib/gap/', 'basename_contains': '\u0301'},
            'e',
            false,
          ),
          (
            'folded NFC token',
            'gap/{package.name}\u0307/',
            null,
            {
              'prefix': 'lib/gap/',
              'immediate_tokens': ['i'],
            },
            null,
            true,
          ),
          (
            'folded NFC prefix',
            'gap/{package.name}\u0307/',
            null,
            {'prefix': 'lib/gap/', 'immediate_prefix': 'i'},
            null,
            true,
          ),
          (
            'folded NFC exact',
            'gap/{package.name}\u0307/',
            null,
            {'exact': 'lib/gap/i/only.dart'},
            null,
            true,
          ),
          (
            'folded NFC special suffix',
            'gap/',
            '{package.name}\u0307.dart',
            {'prefix': 'lib/gap/', 'suffix': 'i.dart'},
            null,
            true,
          ),
          (
            'folded fixed uppercase name',
            'gap/{package.name}\u0307/',
            null,
            {
              'prefix': 'lib/gap/',
              'immediate_tokens': ['i'],
            },
            'I',
            true,
          ),
          (
            'folded fixed lowercase name',
            'gap/{package.name}\u0307/',
            null,
            {
              'prefix': 'lib/gap/',
              'immediate_tokens': ['i'],
            },
            'i',
            false,
          ),
          (
            'folded fixed path prefix survives',
            'gap/Fixed/{package.name}/',
            null,
            {'prefix': 'lib/gap/fixed/'},
            null,
            true,
          ),
          (
            'folded disjoint fixed path',
            'gap/Else/{package.name}/',
            null,
            {'prefix': 'lib/gap/fixed/'},
            null,
            false,
          ),
          (
            'non ASCII native name impossible',
            'gap/{package.name}/',
            null,
            {
              'prefix': 'lib/gap/',
              'immediate_tokens': ['é'],
            },
            null,
            false,
          ),
          (
            'folded exact non ASCII special prefix',
            'gap/',
            'É{package.name}.dart',
            {'exact': 'lib/gap/éname.dart'},
            null,
            true,
          ),
          (
            'folded exact composing special affix',
            'gap/',
            'FIXED_{package.name}\u0307_DONE.dart',
            {'exact': 'lib/gap/fixed_i_done.dart'},
            'I',
            true,
          ),
        ]) {
      await File('${root.path}/architecture.yaml').writeAsString(
        jsonEncode(
          _pendingPolicy(
            template,
            special,
            path,
            name: name,
            folded: label.startsWith('folded'),
          ),
        ),
      );
      final report = await _inspect(
        root,
        unreadable: name == null ? null : File('${root.path}/pubspec.yaml'),
      );
      expect(report.diagnostics, isEmpty, reason: label);
      expect(_rows(report, 'unknowns'), [
        if (possible)
          ('STRUCTURE_UNAVAILABLE', '/structure/forbidden_paths/0', 'lib/gap/'),
      ], reason: label);
      expect(_rows(report, 'violations'), isEmpty, reason: label);
    }
  } finally {
    await root.delete(recursive: true);
  }
}

// One pending-name fixture compares exact masks and exemptions without changing its admitted name domain.
// ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code
Future<void> _pendingMasks() async {
  final root = await _createGapRoot('archway-pending-masks-');
  try {
    await Directory('${root.path}/outside').create();
    await Directory('${root.path}/lib').create();
    await Link('${root.path}/lib/gap').create('../outside');
    await File('${root.path}/pubspec.yaml')
        .writeAsString('description: unnamed');
    for (final folded in [false, true]) {
      for (final mask in [
        'none',
        'exact exemption',
        'near exemption',
        'ordinary',
        'membership',
      ]) {
        await File('${root.path}/architecture.yaml').writeAsString(
          jsonEncode(
            _pendingPolicy(
              'gap/{package.name}/',
              'only.dart',
              {
                'prefix': 'lib/gap/',
                'immediate_tokens': ['right'],
              },
              folded: folded,
              exclude: [if (mask == 'ordinary') 'lib/gap/right/only.dart'],
              membershipExclude: [
                if (mask == 'membership') 'lib/gap/right/only.dart',
              ],
              exempt: [
                if (mask == 'exact exemption') 'lib/gap/right/only.dart',
                if (mask == 'near exemption') 'lib/gap/right/only_else.dart',
              ],
            ),
          ),
        );
        final report = await _inspect(root);
        final possible =
            mask == 'none' ||
            mask == 'near exemption' ||
            folded && mask != 'exact exemption';
        expect(report.diagnostics, isEmpty);
        expect(_rows(report, 'unknowns'), [
          if (possible)
            (
              'STRUCTURE_UNAVAILABLE',
              '/structure/forbidden_paths/0',
              'lib/gap/',
            ),
        ], reason: 'folded=$folded mask=$mask');
        expect(_rows(report, 'violations'), isEmpty);
      }
    }
  } finally {
    await root.delete(recursive: true);
  }
}

// Literal nested policy builds route, name and blocker controls without deriving production verdicts.
// ignore: halstead-volume, maintainability-index, number-of-parameters, source-lines-of-code
Map<String, Object?> _pendingPolicy(
  String template,
  String? special,
  Map<String, Object?> path, {
  String? name,
  ({String template, String owner, String? special})? competitor,
  bool folded = false,
  List<String> exclude = const [],
  List<String> membershipExclude = const [],
  List<String> exempt = const [],
}) => {
  'version': 4,
  'subsystems': <Object?>[],
  'projects': [
    {
      'id': 'app',
      'adapter': 'dart',
      'package_roots': ['./'],
    },
  ],
  'scope': ['lib/'],
  'exclude': exclude,
  'nodes': [
    {
      'id': 'a',
      'responsibility': 'A',
      'owns': ['lib/'],
      'public': <String>[],
      'allows': <String>[],
      'routes': ['area', if (competitor?.owner == 'a') 'additional'],
    },
    if (competitor != null && competitor.owner != 'a')
      {
        'id': competitor.owner,
        'responsibility': 'Competing special owner',
        'owns': <String>[],
        'public': <String>[],
        'allows': <String>[],
        'routes': ['additional'],
      },
  ],
  'external_dependencies': {
    'packages': [
      {'project': 'app', 'root': './'},
    ],
  },
  'structure': {
    'routes': {
      for (final (route, pattern) in [
        ('area', template),
        if (competitor != null) ('additional', competitor.template),
      ])
        route: {
          'template': pattern,
          'match': 'subtree',
          'coordinates': <String, Object?>{},
          'shapes': {
            'none': {
              'required': <String>[],
              'optional': <String>[],
              'absent': <String>[],
            },
          },
        },
    },
    'discovery': {
      'workspace': {
        'project': 'app',
        'bindings': ['./'],
        'scope': ['./'],
        'exclude': <String>[],
        'source_roots': ['lib/'],
        'membership': {
          'exclude': membershipExclude,
          'placements': [
            {
              'root': './',
              'rows': [
                {
                  'owner': 'a',
                  'route': 'area',
                  'source_root': 'lib/',
                  'shape': 'none',
                  'special_template': ?special,
                  'coordinates': <String, String>{},
                },
                if (competitor != null)
                  {
                    'owner': competitor.owner,
                    'route': 'additional',
                    'source_root': 'lib/',
                    'shape': 'none',
                    'special_path': ?competitor.special,
                    'coordinates': <String, String>{},
                  },
              ],
            },
          ],
        },
      },
    },
    'forbidden_paths': [
      {
        'profile': 'workspace',
        if (folded) 'comparison': 'unicode_lowercase',
        'exempt': exempt,
        'select': [
          {
            'kind': 'source',
            'route': 'area',
            'package_name': ?name,
            'path': path,
          },
        ],
      },
    ],
  },
};

// Competing placements share one native-name atom; compare correlated and independent names explicitly.
// ignore: cyclomatic-complexity, halstead-volume, maintainability-index, maximum-nesting-level, source-lines-of-code
Future<void> _pendingCompetitors() async {
  for (final (correlated, special) in [
    (false, false),
    (true, false),
    (true, true),
  ]) {
    final root = await _createGapRoot('archway-pending-competitors-');
    try {
      await Directory('${root.path}/outside').create();
      await Directory('${root.path}/lib').create();
      final main = File('${root.path}/pubspec.yaml');
      final gap = Link('${root.path}/lib/gap');
      await main.writeAsString('name: uncaptured');
      await gap.create('../outside');
      final source = special
          ? 'lib/gap/sub/entry.dart'
          : 'lib/gap/sub/deep/blocked.dart';
      for (final (matching, unavailable) in [
        (true, true),
        (false, true),
        (true, false),
        (false, false),
      ]) {
        final name = correlated || matching ? 'sub' : 'other';
        if (!unavailable) {
          if (await FileSystemEntity.type(gap.path, followLinks: false) ==
              FileSystemEntityType.link) {
            await gap.delete();
            await File('${root.path}/$source').create(recursive: true);
          }
          await main.writeAsString('name: $name');
        }
        await File('${root.path}/architecture.yaml').writeAsString(
          jsonEncode(
            _pendingPolicy(
              special
                  ? 'gap/{package.name}/'
                  : correlated
                  ? 'gap/{package.name}/deep/'
                  : 'gap/sub/deep/',
              special ? 'entry.dart' : null,
              {'prefix': correlated ? 'lib/gap/' : 'lib/gap/sub/deep/'},
              name: correlated ? null : name,
              competitor: (
                template: correlated && !matching
                    ? 'gap/other_{package.name}/'
                    : 'gap/{package.name}/',
                owner: special ? 'b' : 'a',
                special: special ? 'entry.dart' : null,
              ),
            ),
          ),
        );
        final report = await _inspect(
          root,
          unreadable: unavailable ? main : null,
        );
        expect(report.diagnostics, isEmpty);
        expect(
          _rows(report, unavailable ? 'unknowns' : 'violations'),
          [
            if (!matching)
              (
                unavailable
                    ? 'STRUCTURE_UNAVAILABLE'
                    : 'STRUCTURE_PATH_FORBIDDEN',
                '/structure/forbidden_paths/0',
                unavailable ? 'lib/gap/' : source,
              ),
          ],
          reason:
              'special=$special correlated=$correlated matching=$matching unavailable=$unavailable',
        );
        expect(_rows(report, unavailable ? 'violations' : 'unknowns'), isEmpty);
        if (matching && !unavailable) {
          expect(
            jsonObjects(report.payload['violations']).map((row) => row['code']),
            contains('STRUCTURE_PLACEMENT_AMBIGUOUS'),
          );
        }
      }
    } finally {
      await root.delete(recursive: true);
    }
  }
}

// Complete and partial original-case blocker families are compared under the same exact endpoint selection.
// ignore: cyclomatic-complexity, halstead-volume, maintainability-index, maximum-nesting-level, source-lines-of-code
Future<void> _caseCoverage() async {
  for (final special in [true, false]) {
    for (final kind in [
      'special',
      'ordinary',
      'membership',
      'mixed',
      if (!special) ...['normal subtree', 'normal parent'],
    ]) {
      for (final (unavailable, upper, name) in [
        (true, true, 'a_'),
        (true, false, 'a_'),
        (false, true, 'A_'),
        (false, true, 'a_'),
        (false, false, 'A_'),
      ]) {
        final root = await _createGapRoot('archway-case-cover-');
        try {
          await Directory('${root.path}/outside').create();
          await Directory('${root.path}/lib').create();
          final main = File('${root.path}/pubspec.yaml');
          final basename = special ? 'entry.dart' : '1.dart';
          final endpoint = 'lib/gap/$name/$basename';
          await main.writeAsString('name: $name');
          if (unavailable) {
            await Link('${root.path}/lib/gap').create('../outside');
          } else {
            await File('${root.path}/$endpoint').create(recursive: true);
          }
          final originalNames = ['a_', if (upper) 'A_'];
          final policy = _casePolicy(
            special: special,
            basename: basename,
            blockers: kind == 'special' || kind.startsWith('normal ')
                ? originalNames
                : kind == 'mixed' && upper
                ? ['A_']
                : [],
            normalBlockers: kind.startsWith('normal '),
            match: kind == 'normal parent' ? 'parent' : 'subtree',
            exclude: kind == 'ordinary'
                ? [for (final name in originalNames) 'lib/gap/$name/$basename']
                : kind == 'mixed'
                ? ['lib/gap/a_/$basename']
                : [],
            membershipExclude: kind == 'membership'
                ? [for (final name in originalNames) 'lib/gap/$name/$basename']
                : [],
          );
          await File('${root.path}/architecture.yaml')
              .writeAsString(jsonEncode(policy));
          final report = await _inspect(
            root,
            unreadable: unavailable ? main : null,
          );
          expect(report.diagnostics, isEmpty);
          expect(
            _rows(report, unavailable ? 'unknowns' : 'violations'),
            [
              if (!upper)
                (
                  unavailable
                      ? 'STRUCTURE_UNAVAILABLE'
                      : 'STRUCTURE_PATH_FORBIDDEN',
                  '/structure/forbidden_paths/0',
                  unavailable ? 'lib/gap/' : endpoint,
                ),
            ],
            reason:
                'special=$special kind=$kind unavailable=$unavailable upper=$upper name=$name',
          );
          expect(
            _rows(report, unavailable ? 'violations' : 'unknowns'),
            isEmpty,
          );
        } finally {
          await root.delete(recursive: true);
        }
      }
    }
  }
}

// The same lexical endpoint is compared with known and unavailable placement evidence.
// ignore: halstead-volume
Future<void> _knownCaseEndpoint() async {
  for (final basename in ['1.dart', 'entry.dart']) {
    for (final unavailable in [true, false]) {
      final root = await _createGapRoot('archway-known-case-endpoint-');
      try {
        await Directory('${root.path}/outside').create();
        await Directory('${root.path}/lib').create();
        await File('${root.path}/pubspec.yaml').writeAsString('name: a_');
        final endpoint =
            'lib/gap/a_/${basename == 'entry.dart' ? 'Entry.dart' : basename}';
        if (unavailable) {
          await Link('${root.path}/lib/gap').create('../outside');
        } else {
          await File('${root.path}/$endpoint').create(recursive: true);
        }
        await File('${root.path}/architecture.yaml').writeAsString(
          jsonEncode(
            _casePolicy(special: false, basename: basename, blockers: ['a_']),
          ),
        );
        final report = await _inspect(root);
        expect(report.diagnostics, isEmpty);
        expect(_rows(report, unavailable ? 'unknowns' : 'violations'), [
          if (basename == 'entry.dart')
            (
              unavailable
                  ? 'STRUCTURE_UNAVAILABLE'
                  : 'STRUCTURE_PATH_FORBIDDEN',
              '/structure/forbidden_paths/0',
              unavailable ? 'lib/gap/' : endpoint,
            ),
        ], reason: 'basename=$basename unavailable=$unavailable');
        expect(_rows(report, unavailable ? 'violations' : 'unknowns'), isEmpty);
      } finally {
        await root.delete(recursive: true);
      }
    }
  }
}

// Literal case-policy fields preserve exact route, native name and blocker differences as independent inputs.
// ignore: cyclomatic-complexity, halstead-volume, maintainability-index, number-of-parameters, source-lines-of-code
Map<String, Object?> _casePolicy({
  required bool special,
  required String basename,
  required List<String> blockers,
  String template = 'gap/{package.name}/',
  String foldedName = 'a_',
  String match = 'subtree',
  String? exact,
  List<(String, String)> blockerPaths = const [],
  bool normalBlockers = false,
  List<String> exclude = const [],
  List<String> membershipExclude = const [],
}) {
  final routes = [
    ('area', template, 'a', special ? basename : null),
    for (final (index, entry) in [
      for (final name in blockers) ('gap/$name/', basename),
      ...blockerPaths,
    ].indexed)
      (
        'blocked_$index',
        entry.$1,
        normalBlockers ? 'a' : 'b',
        normalBlockers ? null : entry.$2,
      ),
  ];
  return {
    'version': 4,
    'subsystems': <Object?>[],
    'projects': [
      {
        'id': 'app',
        'adapter': 'dart',
        'package_roots': ['./'],
      },
    ],
    'scope': ['lib/'],
    'exclude': exclude,
    'nodes': [
      {
        'id': 'a',
        'responsibility': 'A',
        'owns': ['lib/'],
        'public': <String>[],
        'allows': <String>[],
        'routes': [
          for (final (id, _, owner, _) in routes)
            if (owner == 'a') id,
        ],
      },
      {
        'id': 'b',
        'responsibility': 'B',
        'owns': <String>[],
        'public': <String>[],
        'allows': <String>[],
        'routes': [
          for (final (id, _, owner, _) in routes)
            if (owner == 'b') id,
        ],
      },
    ],
    'external_dependencies': {
      'packages': [
        {'project': 'app', 'root': './'},
      ],
    },
    'structure': {
      'routes': {
        for (final (id, path, _, _) in routes)
          id: {
            'template': path,
            'match': match,
            'coordinates': <String, Object?>{},
            'shapes': {
              'none': {
                'required': <String>[],
                'optional': <String>[],
                'absent': <String>[],
              },
            },
          },
      },
      'discovery': {
        'workspace': {
          'project': 'app',
          'bindings': ['./'],
          'scope': ['./'],
          'exclude': <String>[],
          'source_roots': ['lib/'],
          'membership': {
            'exclude': membershipExclude,
            'placements': [
              {
                'root': './',
                'rows': [
                  for (final (id, _, owner, specialPath) in routes)
                    {
                      'owner': owner,
                      'route': id,
                      'source_root': 'lib/',
                      'shape': 'none',
                      'coordinates': <String, String>{},
                      'special_path': ?specialPath,
                    },
                ],
              },
            ],
          },
        },
      },
      'forbidden_paths': [
        {
          'profile': 'workspace',
          'comparison': 'unicode_lowercase',
          'select': [
            {
              'kind': 'source',
              'route': 'area',
              'path': {'exact': exact ?? 'lib/gap/$foldedName/$basename'},
            },
          ],
        },
      ],
    },
  };
}

// Bounded long-name and repeated-component fixtures distinguish coverage from lost name correlation.
// ignore: halstead-volume, source-lines-of-code
Future<void> _caseCorrelation() async {
  final longName = '${'a' * 70}_';
  for (final (label, template, selected, blockers, possible) in [
    (
      'repeated complete',
      'gap/{package.name}/{package.name}/',
      'a_/a_',
      ['a_/a_', 'A_/A_'],
      false,
    ),
    (
      'repeated independent spellings do not count',
      'gap/{package.name}/{package.name}/',
      'a_/a_',
      ['a_/a_', 'A_/a_'],
      true,
    ),
    (
      'long native name does not overflow',
      'gap/{package.name}/',
      longName,
      [longName],
      true,
    ),
  ]) {
    final root = await _createGapRoot('archway-case-correlation-');
    try {
      await Directory('${root.path}/outside').create();
      await Directory('${root.path}/lib').create();
      await Link('${root.path}/lib/gap').create('../outside');
      final main = File('${root.path}/pubspec.yaml');
      await main.writeAsString('name: unavailable');
      await File('${root.path}/architecture.yaml').writeAsString(
        jsonEncode(
          _casePolicy(
            special: true,
            basename: 'entry.dart',
            blockers: blockers,
            template: template,
            foldedName: selected,
          ),
        ),
      );
      final report = await _inspect(root, unreadable: main);
      expect(report.diagnostics, isEmpty);
      expect(_rows(report, 'unknowns'), [
        if (possible)
          ('STRUCTURE_UNAVAILABLE', '/structure/forbidden_paths/0', 'lib/gap/'),
      ], reason: label);
      expect(_rows(report, 'violations'), isEmpty);
    } finally {
      await root.delete(recursive: true);
    }
  }
}

// Parent, subtree and special endpoint variants share the same original directory-case family.
// ignore: cyclomatic-complexity, halstead-volume, maintainability-index, maximum-nesting-level, source-lines-of-code
Future<void> _directoryCaseCoverage() async {
  for (final match in ['subtree', 'parent', 'special endpoint']) {
    final special = match == 'special endpoint';
    final basename = special ? 'entry.dart' : '1.dart';
    for (final membership in [false, true]) {
      for (final (unavailable, upper, name) in [
        (true, true, 'a_'),
        (true, false, 'a_'),
        (false, true, 'A_'),
        (false, true, 'a_'),
        (false, false, 'A_'),
      ]) {
        final root = await _createGapRoot('archway-directory-case-');
        try {
          await Directory('${root.path}/outside').create();
          await Directory('${root.path}/lib').create();
          final main = File('${root.path}/pubspec.yaml');
          final endpoint = 'lib/gap/$name/$basename';
          await main.writeAsString('name: $name');
          if (unavailable) {
            await Link('${root.path}/lib/gap').create('../outside');
          } else {
            await File('${root.path}/$endpoint').create(recursive: true);
          }
          final excluded = [
            for (final value in ['a_', if (upper) 'A_'])
              special ? 'lib/gap/$value/$basename/' : 'lib/gap/$value/',
          ];
          await File('${root.path}/architecture.yaml').writeAsString(
            jsonEncode(
              _casePolicy(
                special: special,
                basename: basename,
                blockers: [],
                match: special ? 'subtree' : match,
                exclude: membership ? [] : excluded,
                membershipExclude: membership ? excluded : [],
              ),
            ),
          );
          final report = await _inspect(
            root,
            unreadable: unavailable ? main : null,
          );
          expect(report.diagnostics, isEmpty);
          expect(
            _rows(report, unavailable ? 'unknowns' : 'violations'),
            [
              if (special || !upper)
                (
                  unavailable
                      ? 'STRUCTURE_UNAVAILABLE'
                      : 'STRUCTURE_PATH_FORBIDDEN',
                  '/structure/forbidden_paths/0',
                  unavailable ? 'lib/gap/' : endpoint,
                ),
            ],
            reason:
                'match=$match membership=$membership unavailable=$unavailable upper=$upper name=$name',
          );
          expect(
            _rows(report, unavailable ? 'violations' : 'unknowns'),
            isEmpty,
          );
        } finally {
          await root.delete(recursive: true);
        }
      }
    }
  }
}

// Known and pending filenames compare exhaustive and incomplete original families under the same masks.
// ignore: cyclomatic-complexity, halstead-volume, maintainability-index, maximum-nesting-level, source-lines-of-code
Future<void> _filenameCaseCoverage() async {
  for (final pending in [false, true]) {
    for (final (folded, originals, exhaustive) in [
      ('a', ['a', 'A'], true),
      ('i', ['i', 'I', 'İ'], true),
      ('λ', ['λ', 'Λ'], true),
      ('J\u030c', ['J\u030c'], true),
      ('İ\u0301', ['İ\u0301'], true),
      ('i\u0307', ['i\u0307', 'İ\u0307'], true),
      ('a' * 70, ['a' * 70, 'A${'a' * 69}'], false),
    ]) {
      final names = pending ? ['a_', 'A_'] : ['app'];
      final allPaths = [
        for (final name in names)
          for (final original in originals)
            (pending ? 'gap/$name/' : 'gap/', '$original.dart'),
      ];
      for (final (unavailable, complete, name, original) in [
        (true, true, names.first, originals.first),
        (true, false, names.last, originals.last),
        for (final name in names)
          for (final original in originals) (false, true, name, original),
        (false, false, names.last, originals.last),
      ]) {
        final root = await _createGapRoot('archway-filename-case-');
        try {
          await Directory('${root.path}/outside').create();
          await Directory('${root.path}/lib').create();
          final main = File('${root.path}/pubspec.yaml');
          await main.writeAsString('name: $name');
          final endpoint = pending
              ? 'lib/gap/$name/$original.dart'
              : 'lib/gap/$original.dart';
          if (unavailable) {
            await Link('${root.path}/lib/gap').create('../outside');
          } else {
            await File('${root.path}/$endpoint').create(recursive: true);
          }
          await File('${root.path}/architecture.yaml').writeAsString(
            jsonEncode(
              _casePolicy(
                special: false,
                basename: '$folded.dart',
                blockers: [],
                template: pending ? 'gap/{package.name}/' : 'gap/',
                match: 'parent',
                exact: pending
                    ? 'lib/gap/a_/$folded.dart'
                    : 'lib/gap/$folded.dart',
                blockerPaths: complete
                    ? allPaths
                    : allPaths.take(allPaths.length - 1).toList(),
              ),
            ),
          );
          final report = await _inspect(
            root,
            unreadable: pending && unavailable ? main : null,
          );
          expect(report.diagnostics, isEmpty);
          expect(
            _rows(report, unavailable ? 'unknowns' : 'violations'),
            [
              if (!complete || unavailable && !exhaustive)
                (
                  unavailable
                      ? 'STRUCTURE_UNAVAILABLE'
                      : 'STRUCTURE_PATH_FORBIDDEN',
                  '/structure/forbidden_paths/0',
                  unavailable ? 'lib/gap/' : endpoint,
                ),
            ],
            reason:
                'pending=$pending folded=$folded unavailable=$unavailable complete=$complete name=$name original=$original',
          );
          expect(
            _rows(report, unavailable ? 'violations' : 'unknowns'),
            isEmpty,
          );
        } finally {
          await root.delete(recursive: true);
        }
      }
    }
  }
}

// Real discovery supplies the corpus and roots; only native declaration evidence
// is supplied at Assessment's existing acquisition boundary.
// The fixed fixture keeps its literal policy and independent source/MAIN oracles together.
// ignore: cyclomatic-complexity, halstead-volume, maintainability-index, source-lines-of-code
Future<void> _mixedDomains({
  bool partialSuffix = false,
  bool sourceGaps = false,
  bool mainOnly = false,
  bool cancelMain = false,
}) async {
  final root = await _createGapRoot('archway-mixed-forbidden-');
  try {
    for (final path in [
      'pkg/pubspec.yaml',
      'pkg/unit.meta',
      'pkg/lib/a.dart',
      'pkg/lib/b.unit',
    ]) {
      final file = File('${root.path}/$path');
      await file.create(recursive: true);
      await file.writeAsString('fixture');
    }
    final policy = {
      'version': 4,
      'subsystems': <Object?>[],
      'projects': [
        for (final (id, adapter) in [('app', 'dart'), ('other', 'fixture')])
          {
            'id': id,
            'adapter': adapter,
            'package_roots': ['pkg/'],
          },
      ],
      'scope': sourceGaps ? ['pkg/lib/a.dart', 'pkg/lib/b.unit'] : ['pkg/lib/'],
      'exclude': <String>[],
      'nodes': [
        {
          'id': 'a',
          'responsibility': 'A',
          'owns': ['pkg/'],
          'public': <String>[],
          'allows': <String>[],
        },
      ],
      'external_dependencies': {
        'packages': [
          for (final id in ['app', 'other']) {'project': id, 'root': 'pkg/'},
        ],
      },
      'structure': {
        'discovery': {
          for (final id in ['app', 'other'])
            id: {
              'project': id,
              'bindings': ['pkg/'],
              'scope': ['pkg/'],
              'exclude': <String>[],
              'source_roots': ['lib/'],
              'membership': <String, Object?>{},
            },
        },
        'forbidden_paths': [
          for (final profile in [null, 'app', 'other'])
            for (final path
                in mainOnly
                    ? ['pkg/pubspec.yaml', 'pkg/unit.meta']
                    : ['pkg/lib/a.dart', 'pkg/lib/b.unit'])
              {
                'profile': ?profile,
                'select': [
                  {
                    'kind': mainOnly ? 'main' : 'source',
                    'path': partialSuffix
                        ? {
                            'prefix': 'pkg/lib/',
                            'suffix': path.endsWith('.dart') ? 'art' : 'nit',
                          }
                        : {'exact': path},
                  },
                ],
              },
        ],
      },
    };
    final refused = <String>{};
    final (
      :plan,
      :corpus,
      :evidence,
      :assessment,
    ) = await _prepareMixedForbiddenAssessment(
      root,
      policy,
      isCancelled: () => cancelMain,
      beforeInventoryEntryStat: (path) {
        final name = path.split(Platform.pathSeparator).last;
        if (sourceGaps &&
            (mainOnly ? name == 'lib' : name == 'a.dart' || name == 'b.unit')) {
          refused.add(path);
          throw FileSystemException('Controlled exact source gap', path);
        }
      },
    );
    expect(refused.length, sourceGaps ? 1 : 0);
    expect(corpus.traversalCancelled, cancelMain);
    expect(
      corpus.files,
      (sourceGaps || cancelMain)
          ? isEmpty
          : ['pkg/lib/a.dart', 'pkg/lib/b.unit'],
    );
    expect(
      corpus.sourceGaps,
      sourceGaps ? [mainOnly ? 'pkg/' : 'pkg/lib/'] : isEmpty,
    );
    final membership = assessment.membership;
    if (membership == null) fail('Expected prepared package membership.');
    expect(
      membership.packages.map(
        (package) => (
          package.profile.project.id,
          package.complete,
          package.hasCurrentOwner('a'),
        ),
      ),
      (sourceGaps || cancelMain)
          ? [('app', false, null), ('other', false, null)]
          : [('app', true, true), ('other', true, true)],
    );
    expect(
      membership.files.map(
        (file) => (
          file.profile.project.id,
          file.ownership.path,
          file.sourceAvailable,
          file.unique,
          file.roots.single.path,
          file.roots.single.available,
          file.unfinishedRoots.isEmpty,
        ),
      ),
      (sourceGaps || cancelMain)
          ? <Object?>[]
          : [
              ('app', 'pkg/lib/a.dart', true, true, 'pkg/lib/', true, true),
              ('other', 'pkg/lib/b.unit', true, true, 'pkg/lib/', true, true),
            ],
    );
    assessment.assessForbiddenPaths(plan, corpus, (
      paths: <String>[],
      originalChanged: (_) => false,
    ), evidence);
    Iterable<(Object?, Object?, Object?, Object?)> rows(
      List<Map<String, Object?>> values,
    ) => values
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
          ),
        );
    final code = (sourceGaps || cancelMain)
        ? 'STRUCTURE_UNAVAILABLE'
        : 'STRUCTURE_PATH_FORBIDDEN';
    expect(
      rows(
        (sourceGaps || cancelMain)
            ? assessment.unknowns
            : assessment.violations,
      ),
      mainOnly
          ? [
              (code, '/structure/forbidden_paths/0', 'pkg/', 'app'),
              (code, '/structure/forbidden_paths/2', 'pkg/', 'app'),
              (code, '/structure/forbidden_paths/1', 'pkg/', 'other'),
              (code, '/structure/forbidden_paths/5', 'pkg/', 'other'),
            ]
          : [
              (code, '/structure/forbidden_paths/0', 'pkg/lib/a.dart', null),
              (code, '/structure/forbidden_paths/2', 'pkg/lib/a.dart', 'app'),
              (code, '/structure/forbidden_paths/1', 'pkg/lib/b.unit', null),
              (code, '/structure/forbidden_paths/5', 'pkg/lib/b.unit', 'other'),
            ],
    );
    expect(
      rows(
        (sourceGaps || cancelMain)
            ? assessment.violations
            : assessment.unknowns,
      ),
      isEmpty,
    );
  } finally {
    await root.delete(recursive: true);
  }
}

// One native-boundary protocol preserves the required discovery-to-placement lifecycle.
// ignore: halstead-volume, source-lines-of-code
Future<
  ({
    Plan plan,
    CanonicalCorpus corpus,
    Map<String, ProjectEvidence> evidence,
    InspectionAssessment assessment,
  })
>
_prepareMixedForbiddenAssessment(
  Directory root,
  Map<String, Object?> policy, {
  bool Function()? isCancelled,
  void Function(String)? beforeInventoryEntryStat,
}) async {
  await File('${root.path}/architecture.yaml')
      .writeAsString(jsonEncode(policy));
  final selection = RepositorySelection(root.path);
  final loaded = await loadPlan(
    selection,
    formats: ProjectFormats([dartAdapterBinding.format, _alternateFormat]),
  );
  expect(loaded.status, 'ok', reason: '${loaded.diagnostics}');
  final plan = loaded.plan as Plan;
  final corpus = await runZoned(
    () => enumerateCorpus(
      plan,
      ObservedInputs(root.path),
      [],
      [],
      isCancelled: isCancelled ?? () => false,
    ),
    zoneValues: {#archwayBeforeInventoryEntryStat: ?beforeInventoryEntryStat},
  );
  final views = corpus.sourceViews([
    dartAdapterBinding.format,
    _alternateFormat,
  ]);
  final evidence = <String, ProjectEvidence>{};
  for (final project in plan.projects) {
    final path = 'pkg/${project.format.mainManifestBasename}';
    evidence[project.id] = ProjectEvidence(
      ProjectRequest(
        selection,
        project,
        views[project.format]!,
        adapterLabel: project.format.adapterLabel,
        repeatedEvidenceCode: 'FIXTURE_REPEAT',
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
          canonicalDirectory: await Directory('${root.path}/pkg')
              .resolveSymbolicLinks(),
          mainManifest: (
            canonical: File('${root.path}/$path').uri.toString(),
            path: path,
          ),
        ),
      },
    );
  }
  final assessment = assignEvidence(plan, corpus.files, evidence);
  assessment.assessPackageMembership(plan, corpus, evidence, {}, []);
  assessment.assessFilePlacements(plan);
  return (
    plan: plan,
    corpus: corpus,
    evidence: evidence,
    assessment: assessment,
  );
}

// Paired alphabets and exact suffix controls share one real gap and literal route policy.
// ignore: cyclomatic-complexity, halstead-volume, maintainability-index, source-lines-of-code
Future<void> _mixedPlacementGaps() async {
  final root = await _createGapRoot('archway-mixed-placement-gap-');
  try {
    await Directory('${root.path}/outside').create();
    await Directory('${root.path}/pkg/lib').create(recursive: true);
    await Link('${root.path}/pkg/lib/gap').create('../../outside');
    for (final basename in ['pubspec.yaml', 'unit.meta']) {
      await File('${root.path}/pkg/$basename').writeAsString('fixture');
    }
    for (final name in ['a', 'z']) {
      final policy = _pendingPolicy('gap/{package.name}/', null, {
        'exact': 'pkg/lib/gap/$name/1.unit',
      }, folded: true);
      policy['projects'] = [
        {
          'id': 'app',
          'adapter': 'dart',
          'package_roots': ['pkg/'],
        },
        {
          'id': 'other',
          'adapter': 'fixture',
          'package_roots': ['pkg/'],
        },
      ];
      policy['scope'] = ['pkg/lib/'];
      final nodes = policy['nodes']! as List<Map<String, Object?>>;
      nodes.first['owns'] = ['pkg/lib/'];
      policy['external_dependencies'] = {
        'packages': [
          for (final id in ['app', 'other']) {'project': id, 'root': 'pkg/'},
        ],
      };
      final structure = policy['structure']! as Map<String, Object?>;
      structure['discovery'] = {
        for (final id in ['app', 'other'])
          id: {
            'project': id,
            'bindings': ['pkg/'],
            'scope': ['pkg/'],
            'exclude': <String>[],
            'source_roots': ['lib/'],
            'membership': {
              'placements': [
                {
                  'root': 'pkg/',
                  'rows': [
                    {
                      'owner': 'a',
                      'route': 'area',
                      'source_root': 'lib/',
                      'shape': 'none',
                      'coordinates': <String, String>{},
                    },
                  ],
                },
              ],
            },
          },
      };
      structure['forbidden_paths'] = [
        for (final id in ['app', 'other'])
          for (final extension in ['dart', 'unit'])
            {
              'profile': id,
              'comparison': 'unicode_lowercase',
              'select': [
                {
                  'kind': 'source',
                  'route': 'area',
                  'path': {'exact': 'pkg/lib/gap/$name/1.$extension'},
                },
              ],
            },
      ];
      final (:plan, :corpus, :evidence, :assessment) =
          await _prepareMixedForbiddenAssessment(root, policy);
      expect(corpus.files, isEmpty);
      expect(corpus.sourceGaps, ['pkg/lib/gap']);
      final membership = assessment.membership;
      if (membership == null) fail('Expected prepared package membership.');
      expect(
        membership.packages.map(
          (package) => (
            package.profile.project.id,
            package.complete,
            package.roots.single.available,
          ),
        ),
        [('app', false, true), ('other', false, true)],
      );
      expect(membership.files, isEmpty);
      assessment.assessForbiddenPaths(plan, corpus, (
        paths: <String>[],
        originalChanged: (_) => false,
      ), evidence);
      final unknowns = assessment.unknowns.where(
        (row) =>
            (row['rule_pointer'] as String?)?.startsWith(
              '/structure/forbidden_paths/',
            ) ??
            false,
      );
      expect(
        unknowns.map(
          (row) => (
            row['code'],
            row['rule_pointer'],
            row['path'],
            row['project_id'],
          ),
        ),
        [
          (
            'STRUCTURE_UNAVAILABLE',
            '/structure/forbidden_paths/0',
            'pkg/lib/gap/',
            'app',
          ),
          if (name == 'a')
            (
              'STRUCTURE_UNAVAILABLE',
              '/structure/forbidden_paths/3',
              'pkg/lib/gap/',
              'other',
            ),
        ],
        reason: name,
      );
      expect(
        assessment.violations.where(
          (row) =>
              (row['rule_pointer'] as String?)?.startsWith(
                '/structure/forbidden_paths/',
              ) ??
              false,
        ),
        isEmpty,
      );
    }
  } finally {
    await root.delete(recursive: true);
  }
}

// Cancelled union and local domains share the same literal selectors and exact row oracle.
// ignore: cyclomatic-complexity, halstead-volume, maintainability-index, source-lines-of-code
Future<void> _mixedFoldedCoverage() async {
  final root = await _createGapRoot('archway-mixed-folded-coverage-');
  try {
    await Directory('${root.path}/pkg/lib').create(recursive: true);
    for (final basename in ['pubspec.yaml', 'unit.meta']) {
      await File('${root.path}/pkg/$basename').writeAsString('fixture');
    }
    final policy = <String, Object?>{
      'version': 4,
      'subsystems': <Object?>[],
      'projects': [
        {
          'id': 'app',
          'adapter': 'dart',
          'package_roots': ['pkg/'],
        },
        {
          'id': 'other',
          'adapter': 'fixture',
          'package_roots': ['pkg/'],
        },
      ],
      'scope': ['pkg/lib/'],
      'exclude': <String>[],
      'nodes': [
        {
          'id': 'a',
          'responsibility': 'A',
          'owns': ['pkg/'],
          'public': <String>[],
          'allows': <String>[],
        },
      ],
      'external_dependencies': {
        'packages': [
          for (final id in ['app', 'other']) {'project': id, 'root': 'pkg/'},
        ],
      },
      'structure': {
        'discovery': {
          for (final id in ['app', 'other'])
            id: {
              'project': id,
              'bindings': ['pkg/'],
              'scope': ['pkg/'],
              'exclude': <String>[],
              'source_roots': ['lib/'],
              'membership': <String, Object?>{},
            },
        },
        'forbidden_paths': [
          for (final profile in [null, 'app', 'other'])
            for (final extension in ['dart', 'unit'])
              {
                'profile': ?profile,
                'comparison': 'unicode_lowercase',
                'select': [
                  {
                    'kind': 'source',
                    'path': {'exact': 'pkg/lib/1.$extension'},
                  },
                ],
              },
        ],
      },
    };
    final (
      :plan,
      :corpus,
      :evidence,
      :assessment,
    ) = await _prepareMixedForbiddenAssessment(
      root,
      policy,
      isCancelled: () => true,
    );
    expect(corpus.traversalCancelled, true);
    expect(corpus.files, isEmpty);
    expect(corpus.sourceGaps, isEmpty);
    final membership = assessment.membership;
    if (membership == null) fail('Expected prepared package membership.');
    expect(
      membership.packages.map(
        (package) => (
          package.profile.project.id,
          package.complete,
          package.roots.single.available,
        ),
      ),
      [('app', false, false), ('other', false, false)],
    );
    assessment.assessForbiddenPaths(plan, corpus, (
      paths: <String>[],
      originalChanged: (_) => false,
    ), evidence);
    final rows = assessment.unknowns
        .where(
          (r) =>
              (r['rule_pointer'] as String?)?.startsWith(
                '/structure/forbidden_paths/',
              ) ??
              false,
        )
        .map((r) => (r['code'], r['rule_pointer'], r['path'], r['project_id']));
    expect(rows, [
      (
        'STRUCTURE_UNAVAILABLE',
        '/structure/forbidden_paths/0',
        'pkg/lib/',
        null,
      ),
      (
        'STRUCTURE_UNAVAILABLE',
        '/structure/forbidden_paths/1',
        'pkg/lib/',
        null,
      ),
      (
        'STRUCTURE_UNAVAILABLE',
        '/structure/forbidden_paths/2',
        'pkg/lib/',
        'app',
      ),
      (
        'STRUCTURE_UNAVAILABLE',
        '/structure/forbidden_paths/5',
        'pkg/lib/',
        'other',
      ),
    ]);
    expect(
      assessment.violations.where(
        (r) =>
            (r['rule_pointer'] as String?)?.startsWith(
              '/structure/forbidden_paths/',
            ) ??
            false,
      ),
      isEmpty,
    );
  } finally {
    await root.delete(recursive: true);
  }
}

final _alternateFormat = ProjectFormat(
  specifierComparison: SpecifierComparison.uriHead,
  adapterId: 'fixture',
  adapterLabel: 'Fixture',
  sourceExtensions: {'.unit'},
  mainManifestBasename: 'unit.meta',
  declarationSections: {'imports': true},
  nativeNames: NativeNameAlphabet(
    starters: ['a', 'A'],
    continuations: ['a', 'A'],
  ),
  packageNamespace: 'unit',
  additionalUseNamespaces: {},
);

// Real raw MAIN observations and all exact owner controls share one native lifecycle.
// ignore: halstead-volume, maintainability-index, source-lines-of-code
Future<void> _mixedMainOwners({bool customBasenames = false}) async {
  final root = await _createGapRoot('archway-mixed-raw-main-owner-');
  try {
    final basenames = customBasenames
        ? {'app': 'native-pubspec.meta', 'other': 'native-unit.meta'}
        : {'app': 'pubspec.yaml', 'other': 'unit.meta'};
    final policy = <String, Object?>{
      'version': 4,
      'subsystems': <Object?>[],
      'projects': [
        {
          'id': 'app',
          'adapter': 'dart',
          'package_roots': ['pkg/'],
        },
        {
          'id': 'other',
          'adapter': 'fixture',
          'package_roots': ['pkg/'],
        },
      ],
      'scope': ['pkg/'],
      'exclude': <String>[],
      'nodes': [
        for (final (id, path) in [
          ('a', 'pkg/${basenames['app']}'),
          ('b', 'pkg/${basenames['other']}'),
          ('c', 'elsewhere/unit.meta'),
        ])
          {
            'id': id,
            'responsibility': id,
            'owns': [path],
            'public': <String>[],
            'allows': <String>[],
          },
      ],
      'structure': {
        'forbidden_paths': [
          for (final owner in ['a', 'b', 'c'])
            {
              'select': [
                {
                  'kind': 'main',
                  'owner': owner,
                  'path': {'prefix': 'pkg/'},
                },
              ],
            },
        ],
      },
    };
    await File('${root.path}/architecture.yaml')
        .writeAsString(jsonEncode(policy));
    final selection = RepositorySelection(root.path);
    final loaded = await loadPlan(
      selection,
      formats: ProjectFormats([dartAdapterBinding.format, _alternateFormat]),
    );
    expect(loaded.status, 'ok', reason: '${loaded.diagnostics}');
    final plan = loaded.plan as Plan;
    expect(
      plan.projects.map(
        (project) => (project.id, project.format.mainManifestBasename),
      ),
      [('app', 'pubspec.yaml'), ('other', 'unit.meta')],
    );
    for (final project in plan.projects) {
      final file = File(
        '${root.path}/pkg/native\\root/${basenames[project.id]}',
      );
      await file.create(recursive: true);
      await file.writeAsString('fixture');
    }
    final corpus = await enumerateCorpus(
      plan,
      ObservedInputs(root.path),
      [],
      [],
      isCancelled: () => false,
    );
    expect(corpus.files, isEmpty);
    expect(corpus.sourceGaps, [r'pkg/native\root']);
    final views = corpus.sourceViews([
      dartAdapterBinding.format,
      _alternateFormat,
    ]);
    final evidence = <String, ProjectEvidence>{};
    for (final project in plan.projects) {
      final relative = 'pkg/native\\root/${basenames[project.id]}';
      final file = File('${root.path}/$relative');
      final original = await observeInput(file.path, 'manifest', project.id);
      expect(original.kind, 'file');
      expect(original.observed, file.uri.toString());
      expect(original.native, file.path);
      expect(relative.contains(r'native\root'), true);
      evidence[project.id] = ProjectEvidence(
        ProjectRequest(
          selection,
          project,
          views[project.format]!,
          adapterLabel: project.format.adapterLabel,
          repeatedEvidenceCode: 'FIXTURE_REPEAT',
          contextDescriptorRecovery:
              'Repair the fixture context descriptor, then rerun check.',
          contextMembershipRecovery:
              'Repair the fixture context membership, then rerun check.',
        ),
        [],
        [original],
        [],
        discoveryComplete: true,
        selectedMains: [
          SelectedPackageMain(relative, 'pkg/', original, publicPath: null),
        ],
      );
    }
    expect(
      evidence.values.map((project) => project.selectedMains.single.publicPath),
      [null, null],
    );
    final assessment = assignEvidence(plan, corpus.files, evidence);
    assessment.assessPackageMembership(plan, corpus, evidence, {}, []);
    assessment.assessFilePlacements(plan);
    assessment.assessForbiddenPaths(plan, corpus, (
      paths: <String>[],
      originalChanged: (_) => false,
    ), evidence);
    expect(
      assessment.unknowns.map(
        (row) =>
            (row['code'], row['rule_pointer'], row['path'], row['project_id']),
      ),
      [
        ('STRUCTURE_UNAVAILABLE', '/structure/forbidden_paths/0', null, 'app'),
        (
          'STRUCTURE_UNAVAILABLE',
          '/structure/forbidden_paths/1',
          null,
          'other',
        ),
      ],
    );
    expect(assessment.violations, isEmpty);
  } finally {
    await root.delete(recursive: true);
  }
}
