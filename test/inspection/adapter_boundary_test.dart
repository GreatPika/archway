// Real policy, filesystem and lifecycle fixtures cross the private composition.
// These dependencies keep the independent assertions at their admitted seams.
// ignore_for_file: number-of-imports

import 'dart:convert';
import 'dart:async';
import 'dart:io';

import 'package:archway/src/cli/cli.dart';
import 'package:archway/src/inspection/assessment.dart';
import 'package:archway/src/inspection/corpus.dart';
import 'package:archway/src/inspection/inspection.dart';
import 'package:archway/src/inspection/inspection_adapter_binding.dart';
import 'package:archway/src/inspection/observations.dart';
import 'package:archway/src/inspection/observed_inputs.dart';
import 'package:archway/src/inspection/project_evidence.dart';
import 'package:archway/src/plan/policy_definition.dart';
import 'package:archway/src/plan/plan.dart';
import 'package:archway/src/plan/policy_loader.dart';
import 'package:archway/src/plan/project_format.dart';
import 'package:test/test.dart';
import 'package:path/path.dart' as p;

import '../support/json_values.dart';

final _alternate = _format({'imports': true, 'patches': false}, {'.unit'}, {
  'sys',
});

ProjectFormat _format(
  Map<String, bool> sections,
  Set<String> extensions,
  Set<String> namespaces,
) => ProjectFormat(
  adapterId: 'fixture',
  adapterLabel: 'Fixture',
  sourceExtensions: extensions,
  mainManifestBasename: 'unit.meta',
  declarationSections: sections,
  nativeNames: NativeNameAlphabet(
    starters: 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ'.split(''),
    continuations: 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ'.split(
      '',
    ),
  ),
  packageNamespace: 'unit',
  additionalUseNamespaces: namespaces,
);

void main() {
  // The fixture callback below asserts owning results; DCM does not follow assertions across this call.
  // ignore: missing-test-assertion
  test(
    'captured alternate format governs both policy dialects',
    _policyCapture,
  );
  // The fixture callback below asserts owning results; DCM does not follow assertions across this call.
  // ignore: missing-test-assertion
  test(
    'alternate filesystem census admits exact alternate sources',
    _physicalDomains,
  );
  // The fixture callback below asserts owning results; DCM does not follow assertions across this call.
  // ignore: missing-test-assertion
  test(
    'alternate check reaches real common decisions and original replay',
    _alternateCheck,
  );
}

Future<Directory> _root() async {
  final temporary = await Directory.systemTemp.createTemp('archway-format-');
  addTearDown(() => temporary.delete(recursive: true));
  return Directory(await temporary.resolveSymbolicLinks());
}

// Literal alternate policy data keeps expected namespaces, section capabilities and original pointers visible together.
// ignore: halstead-volume, source-lines-of-code
Map<String, Object?> _policy(int version) => jsonObject(
  jsonDecode(
    jsonEncode({
      'version': version,
      'projects': [
        {
          'id': 'app',
          'adapter': 'fixture',
          'package_roots': ['./'],
        },
      ],
      'scope': ['./'],
      'exclude': <String>[],
      'nodes': [
        {
          'id': 'app',
          'responsibility': 'App',
          'owns': ['src/', 'unit.meta', 'pkg/'],
          'allows': <String>[],
          'public': <String>[],
        },
        {
          'id': 'other',
          'responsibility': 'Other',
          'owns': ['other/'],
          'allows': <String>[],
          'public': <String>[],
        },
      ],
      if (version == 2) 'subsystems': <Object?>[],
      'external_dependencies': {
        'modules': {
          'app': {
            'allow': ['unit:alpha', 'sys:core'],
          },
        },
        'owners': {'unit:owned': 'app'},
        'packages': [
          {
            'project': 'app',
            'root': './',
            'imports': {
              'allow': ['alpha'],
              'required': ['alpha'],
            },
          },
          {'project': 'app', 'root': 'other/'},
        ],
        'declarations': {
          'unit:alpha': [
            {'project': 'app', 'root': './'},
          ],
        },
      },
    }),
  ),
);

Future<void> _writePolicy(Directory root, Map<String, Object?> policy) async {
  await File('${root.path}/architecture.yaml')
      .writeAsString(jsonEncode(policy));
}

// Admission, original pointers, frozen caller containers and reloaded bytes
// belong to one generation experiment; separate tests would lose that identity.
// The same loaded generation is compared before and after caller-container and real policy-byte mutation.
// ignore: halstead-volume, maintainability-index, source-lines-of-code
Future<void> _policyCapture() async {
  for (final version in [1, 2]) {
    final root = await _root();
    final sections = {'imports': true, 'patches': false};
    final extensions = {'.unit'};
    final namespaces = {'sys'};
    final format = _format(sections, extensions, namespaces);
    final policy = _policy(version);
    await _writePolicy(root, policy);
    final selection = RepositorySelection(root.path);
    final loaded = await loadPlan(selection, format: format);
    expect(loaded.status, 'ok');
    final plan = loaded.plan as Plan;
    expect(identical(plan.format, format), true);
    sections.clear();
    extensions.clear();
    namespaces.clear();
    expect(
      plan
          .selectedDependencies('app')
          .map((row) => [row.root, row.sections.keys.toList()]),
      [
        [
          './',
          ['imports', 'patches'],
        ],
        [
          'other/',
          ['imports', 'patches'],
        ],
      ],
    );
    expect(plan.nonlocalUse('app', 'unit:alpha').decision, 'allowed');
    expect(plan.nonlocalUse('app', 'sys:core').decision, 'allowed');
    expect(
      plan.nonlocalUse('app', 'unit:missing').rulePointer,
      '/external_dependencies/modules/app/allow',
    );
    expect(
      plan.nonlocalUse('other', 'unit:owned').rulePointer,
      '/external_dependencies/owners/unit:owned',
    );
    expect(
      plan
          .declarationPermission('app', 'other/', 'imports', 'alpha')
          .rulePointer,
      '/external_dependencies/declarations/unit:alpha',
    );
    expect(
      plan.declarationPermission('app', './', 'imports', 'alpha').decision,
      'allowed',
    );
    expect(
      plan.declarationPermission('app', './', 'imports', 'beta').decision,
      'denied',
    );
    const required = '/external_dependencies/packages/0/imports/required/0';
    expect(
      plan
          .requiredDeclarationPermission(
            'app',
            './',
            'imports',
            'alpha',
            present: false,
            namesComplete: true,
          )
          .rulePointer,
      required,
    );
    expect(
      plan
          .requiredDeclarationPermission(
            'app',
            './',
            'imports',
            'alpha',
            present: true,
            namesComplete: true,
          )
          .decision,
      'allowed',
    );
    expect(
      plan
          .requiredDeclarationPermission(
            'app',
            './',
            'imports',
            'alpha',
            present: false,
            namesComplete: false,
          )
          .decision,
      'undetermined',
    );
    final external = policy['external_dependencies']! as Map<String, Object?>;
    final packages = (external['packages']! as List<Object?>)
        .cast<Map<String, Object?>>();
    packages[1]['imports'] = {
      'required': ['alpha'],
    };
    await _writePolicy(root, policy);
    final impossible = await loadPlan(selection, format: format);
    expect(impossible.diagnostics.single.code, 'REQUIRED_DEPENDENCY_CONFLICT');
    expect(
      impossible.diagnostics.single.rulePointer,
      '/external_dependencies/packages/1/imports/required/0',
    );
    packages[1].remove('imports');
    packages[0]['patches'] = {
      'required': ['alpha'],
    };
    await _writePolicy(root, policy);
    expect(
      (await loadPlan(
        selection,
        format: format,
      )).diagnostics.single.rulePointer,
      '/external_dependencies/packages/0/patches/required',
    );
    packages[0].remove('patches');
    packages[0]['imports'] = {
      'required': ['alpha2'],
    };
    await _writePolicy(root, policy);
    expect(
      (await loadPlan(
        selection,
        format: format,
      )).diagnostics.single.rulePointer,
      required,
    );
    packages[0]['imports'] = {
      'required': ['beta'],
    };
    await _writePolicy(root, policy);
    final reloaded = await loadPlan(selection, format: format);
    expect(reloaded.status, 'ok');
    expect(reloaded.policyHash, isNot(loaded.policyHash));
    expect(plan.requiredDependencies('app').single.names.keys, ['alpha']);
    expect(
      (reloaded.plan as Plan).requiredDependencies('app').single.names.keys,
      ['beta'],
    );
    expect(plan.format.isSourcePath('x.unit'), true);
    expect(plan.format.sourceExtensions, {'.unit'});
    final foreignNamespacePolicy = <String, Object?>{
      'version': version,
      'projects': <Object?>[],
      'scope': ['lib/'],
      'exclude': <String>[],
      'nodes': [
        {
          'id': 'app',
          'responsibility': 'App',
          'owns': ['lib/'],
          'allows': <String>[],
          'public': <String>[],
        },
      ],
      if (version == 2) 'subsystems': <Object?>[],
      'external_dependencies': {
        'modules': {
          'app': {
            'allow': ['dart:a'],
          },
        },
      },
    };
    await _writePolicy(root, foreignNamespacePolicy);
    final rejected = await loadPlan(selection, format: format);
    expect(rejected.status, 'invalid_policy');
    expect(rejected.plan, isNull);
    expect(rejected.diagnostics.single.code, 'POLICY_SCHEMA_INVALID');
    expect(
      rejected.diagnostics.single.rulePointer,
      '/external_dependencies/modules/app/allow/0',
    );
  }
}

// The exact admitted source set and independent package inventory come from real
// no-follow traversal, while explicit native observation retains an alias route.
// One real filesystem fixture distinguishes admitted sources, no-follow discovery and explicit native MAIN role evidence.
// ignore: halstead-volume, maintainability-index, source-lines-of-code
Future<void> _physicalDomains() async {
  final root = await _root();
  final policy = _policy(1)..['exclude'] = ['drop/'];
  final external = policy['external_dependencies']! as Map<String, Object?>;
  ((external['packages']! as List<Object?>).cast<Map<String, Object?>>()).add({
    'project': 'app',
    'root': 'pkg/',
  });
  final app = (policy['nodes']! as List<Object?>).first as Map<String, Object?>;
  (app['owns']! as List<Object?>).addAll(['real.unit', 'unread/']);
  policy['structure'] = {
    'forbidden_paths': [
      {
        'select': [
          {
            'kind': 'source',
            'path': {'prefix': 'unread/', 'suffix': 'nit'},
          },
        ],
      },
      {
        'select': [
          {
            'kind': 'source',
            'path': {'prefix': 'unread/', 'suffix': '.dart'},
          },
        ],
      },
      {
        'select': [
          {
            'kind': 'source',
            'path': {'exact': 'real.unit'},
          },
        ],
      },
    ],
    'discovery': {
      'workspace': {
        'project': 'app',
        'bindings': ['pkg/'],
        'scope': ['./'],
        'exclude': <String>[],
        'source_roots': ['lib/'],
      },
    },
  };
  await _writePolicy(root, policy);
  for (final path in [
    'real.unit',
    '.unit',
    'incomplete.nit',
    'decoy.dart',
    'pkg/lib/member.unit',
    'pkg/unit.meta',
    'pkg/pubspec.yaml',
    'decoy/pubspec.yaml',
    'drop/hidden.unit',
    'other/actual.meta',
    'unread/hidden.unit',
  ]) {
    final file = File(p.joinAll([root.path, ...path.split('/')]));
    await file.parent.create(recursive: true);
    await file.writeAsString('fixture');
  }
  await Directory(p.join(root.path, 'decoy', 'lib')).create();
  await Link(p.join(root.path, 'linked.unit')).create('real.unit');
  await Link(p.join(root.path, 'alias')).create('pkg');
  final explicitMainAlias = p.join(root.path, 'pkg', 'explicit.meta');
  await Link(explicitMainAlias).create(p.join('..', 'other', 'actual.meta'));
  final loaded = await loadPlan(
    RepositorySelection(root.path),
    format: _alternate,
  );
  expect(
    loaded.status,
    'ok',
    reason: '${loaded.diagnostics.map((d) => (d.code, d.rulePointer))}',
  );
  final plan = loaded.plan as Plan;
  final inputs = ObservedInputs(root.path);
  final unknowns = <Map<String, Object?>>[];
  final nativeZone = Zone.current;
  // The unique fixture basename also selects extended native listing paths.
  var unreadListRefused = false;
  final corpus = await IOOverrides.runZoned(
    () => enumerateCorpus(plan, inputs, unknowns, [], isCancelled: () => false),
    createDirectory: (path) => p.basename(path) == 'unread'
        ? _UnreadDirectory(path, () => unreadListRefused = true)
        : nativeZone.run(() => Directory(path)),
  );
  expect(unreadListRefused, true);
  expect(corpus.sourceGaps, contains('unread/'));
  expect(corpus.files, ['pkg/lib/member.unit', 'real.unit']);
  final search = corpus.packageSearches['workspace']!;
  expect(search.packages['pkg/']!.isCandidate, true);
  expect(
    search.packages.entries
        .where((entry) => entry.value.isCandidate)
        .map((entry) => entry.key),
    ['pkg/'],
  );
  expect(search.packages.containsKey('alias/'), false);
  expect(plan.format.isSourcePath('.unit'), false);
  expect(plan.format.sourceSuffixMayMatch('nit'), true);
  expect(plan.format.isSourcePath('incomplete.nit'), false);
  expect(plan.format.sourceSuffixMayMatch('.dart'), false);
  final original = await observeInput(explicitMainAlias, 'manifest', 'app');
  expect(original.native, explicitMainAlias);
  expect(
    original.canonical,
    Uri.file(p.join(root.path, 'other', 'actual.meta')).toString(),
  );
  expect(original.symlinkHops, isNotEmpty);
  final request = ProjectRequest(
    RepositorySelection(root.path),
    plan.projects.single,
    corpus,
    adapterLabel: 'Fixture',
    repeatedEvidenceCode: 'FIXTURE_REPEAT',
  );
  final evidence = ProjectEvidence(
    request,
    [],
    [original],
    [],
    discoveryComplete: true,
    declarations: {
      './': PackageDeclarationRoot(
        {},
        mainManifest: (
          canonical: original.canonical as String,
          path: 'other/actual.meta',
        ),
      ),
    },
  );
  final assessment = assignEvidence(plan, corpus.files, {'app': evidence});
  assessment.projectEvidence(plan, {'app': evidence}, {});
  assessment.assessPackageMembership(plan, corpus, {'app': evidence}, {}, []);
  assessment.assessFilePlacements(plan);
  assessment.assessForbiddenPaths(
    plan,
    corpus,
    (paths: <String>[], originalChanged: (_) => false),
    {'app': evidence},
  );
  expect(
    assessment.violations.singleWhere(
      (row) => row['code'] == 'STRUCTURE_PATH_FORBIDDEN',
    )['rule_pointer'],
    '/structure/forbidden_paths/2',
  );
  expect(
    assessment.unknowns.any(
      (row) => row['rule_pointer'] == '/structure/forbidden_paths/0',
    ),
    true,
  );
  expect(
    assessment.unknowns.any(
      (row) => row['rule_pointer'] == '/structure/forbidden_paths/1',
    ),
    false,
  );
  expect(
    assessment.unknowns.any(
      (row) =>
          row['code'] == 'PACKAGE_DEPENDENCY_ANALYSIS_FAILED' &&
          row['path'] == 'unit.meta',
    ),
    true,
  );
  final absent = assignEvidence(plan, corpus.files, {'app': evidence});
  absent.assessPackageMains(plan, corpus, {'app': evidence}, []);
  expect(absent.unknowns.any((row) => row['path'] == 'pkg/unit.meta'), true);
}

// The supplier reports only native facts. Real common assignment, Plan decisions,
// retirement and G replay produce the independently asserted final report.
// One two-project invocation observes admission, extraction, retirement and late replay beside the independent Plan denial.
// ignore: halstead-volume, maintainability-index, source-lines-of-code
Future<void> _alternateCheck() async {
  final root = await _root();
  final policy = _policy(2);
  policy['projects'] = [
    {
      'id': 'b',
      'adapter': 'fixture',
      'package_roots': ['./'],
    },
    {
      'id': 'app',
      'adapter': 'fixture',
      'package_roots': ['./'],
    },
  ];
  await _writePolicy(root, policy);
  await Directory('${root.path}/src').create();
  await File('${root.path}/src/one.unit').writeAsString('use forbidden');
  await File('${root.path}/src/decoy.dart').writeAsString('decoy');
  final events = <String>[];
  List<String>? sharedCorpus;
  final binding = InspectionAdapterBinding(
    format: _alternate,
    adapterVersion: 'fixture-release',
    repeatedEvidenceCode: 'FIXTURE_REPEAT',
    open: (runtime, selectedMainRoot) {
      events.add('open');
      return InspectionAdapter(
        analysisRuntimeVersion: () => 'fixture-runtime',
        admit: (request) async {
          final project = request.project.id;
          events.add('admit:$project');
          expect(request.expectedFiles, ['src/one.unit']);
          expect(
            sharedCorpus == null ||
                identical(sharedCorpus, request.expectedFiles),
            true,
          );
          sharedCorpus = request.expectedFiles;
          final cell = SourceCell('src/one.unit', '$project-context');
          final observed = await observeInput(
            '${root.path}/src/one.unit',
            'source',
            project,
          );
          final evidence = ProjectEvidence(
            request,
            [
              ContextAdmission(
                '$project-context',
                {'fixture': project},
                project == 'app' ? [cell] : [],
                [],
              ),
            ],
            [observed],
            [],
            discoveryComplete: true,
          );
          return ProjectSession(
            evidence,
            acquire: () async {
              events.add('acquire:$project');
              if (project == 'app') {
                cell.coverage = WorkCoverage.complete;
                evidence.facts.add(
                  DirectDependencyFact(
                    contextId: cell.contextId,
                    source: cell.file,
                    span: (
                      startLine: 1,
                      startColumn: 1,
                      endLine: 1,
                      endColumn: 14,
                    ),
                    kind: DirectDirectiveKind.importDirective,
                    specifier: 'unit:forbidden',
                    typeOnly: false,
                    target: const DirectNamedTarget(
                      DirectNamedTargetKind.external,
                      'native-unit',
                      'unit:forbidden',
                    ),
                  ),
                );
              } else {
                evidence.unknowns.add({
                  'code': 'FIXTURE_INCOMPLETE',
                  'message': 'Independent sibling failure.',
                });
              }
            },
            retire: () async {
              events.add('retire:$project');
              if (project == 'b') {
                await File('${root.path}/src/one.unit')
                    .writeAsString('changed after extraction');
              }
            },
          );
        },
      );
    },
  );
  final report = await Inspection(adapter: binding)
      .check(RepositorySelection(root.path));
  expect(events, [
    'open',
    'admit:app',
    'admit:b',
    'acquire:app',
    'acquire:b',
    'retire:app',
    'retire:b',
  ]);
  expect(report.status, 'incomplete');
  expect(report.adapterVersion, 'fixture-release');
  expect(report.analysisRuntimeVersion, 'fixture-runtime');
  final denied = jsonObjects(report.payload['violations'])
      .singleWhere((row) => row['code'] == 'EXTERNAL_DEPENDENCY_NOT_ALLOWED');
  expect(denied['rule_pointer'], '/external_dependencies/modules/app/allow');
  expect(denied['path'], 'src/one.unit');
  expect(
    jsonObjects(report.payload['unknowns'])
        .any((row) => row['code'] == 'FIXTURE_INCOMPLETE'),
    true,
  );
  expect(
    jsonObjects(report.payload['unknowns'])
        .any((row) => row['code'] == 'INPUT_CHANGED'),
    true,
  );
  final stdout = StringBuffer(), stderr = StringBuffer();
  final exit = await CLI().run([
    '--root',
    root.path,
    'check',
  ], CliStreams(stdout, stderr));
  expect(exit, 2);
  final production = jsonObject(jsonDecode(stdout.toString()));
  expect(production['status'], 'invalid_policy');
  expect(
    jsonObjects(production['diagnostics']).single['rule_pointer'],
    '/projects/0/adapter',
  );
  expect(stderr.toString(), isEmpty);
}

/// Only the external directory-list effect is refused; the real tree and kinds remain observable.
class _UnreadDirectory implements Directory {
  @override
  final String path;
  final void Function() _onList;
  _UnreadDirectory(this.path, this._onList);
  @override
  Stream<FileSystemEntity> list({
    bool recursive = false,
    bool followLinks = true,
  }) {
    _onList();
    return Stream.error(FileSystemException('Unread fixture directory', path));
  }

  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
