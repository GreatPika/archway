// The context tests exercise the real adapter, CLI and identity trace at their own seams.
// ignore_for_file: number-of-imports

import 'package:archway/src/inspection/dart_adapter.dart';

import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:archway/src/cli/cli.dart';
import 'package:archway/src/inspection/inspection.dart';
import 'package:archway/src/plan/policy_definition.dart';
import 'package:crypto/crypto.dart';
import 'package:test/test.dart';

import 'support/dart_context_trace.dart';
import 'support/dart_fixture.dart' show dartFixture, siblingContextFixture;
import 'support/json_values.dart';

Future<(Report, Report)> _checkBuiltInLintOptions() async {
  final root = await dartFixture(
    main: "import '../core/private.dart';\nObject make() => Thing();\n",
  );
  await File('${root.path}/lib/core/private.dart')
      .writeAsString('class Thing { const Thing(); }\n');
  final options = File('${root.path}/analysis_options.yaml');
  await options.writeAsString('');
  final baseline = await _check(root);
  _expectCompleteDenial(baseline);

  await options.writeAsString('''
analyzer:
  errors:
    prefer_const_constructors: error
linter:
  rules:
    - prefer_const_constructors
''');
  return (baseline, await _check(root));
}

Future<(Report, Report)> _checkRecommendedLintOptions() async {
  final root = await dartFixture();
  final (core, recommended) = await _lintOptionsPackage(root);
  await File('${root.path}/analysis_options.yaml').writeAsString('''
include: shared.yaml
analyzer:
  language:
    strict-casts: true
    strict-inference: true
    strict-raw-types: true
''');
  final shared = File('${root.path}/shared.yaml');
  await shared.writeAsString('include: package:lints/recommended.yaml\n');
  await recommended.writeAsString('include: core.yaml\n');
  await core.writeAsString('{}');

  final baseline = await _check(root);
  _expectCompleteDenial(baseline);
  await _copyLockedLintOptions(core);
  await _copyLockedLintOptions(recommended);
  await shared.writeAsString('''
include: package:lints/recommended.yaml
analyzer:
  cannot-ignore: [prefer_const_constructors]
linter:
  rules:
    prefer_const_constructors: false
    always_declare_return_types: true
''');
  return (baseline, await _check(root));
}

Future<void> _copyLockedLintOptions(File destination) async {
  final name = destination.uri.pathSegments.last;
  final uri = await Isolate.resolvePackageUri(Uri.parse('package:lints/$name'));
  if (uri == null) throw StateError('Missing locked lints package: $name');
  await File.fromUri(uri).copy(destination.path);
}

void _expectRecommendedOptionPaths(Report report) {
  final projects = jsonObjects(
    jsonObject(report.payload['coverage'])['projects'],
  );
  final context = jsonObjects(projects.single['contexts']).single;
  expect(jsonObject(context['descriptor'])['options_paths'], [
    'analysis_options.yaml',
    'lints/lib/core.yaml',
    'lints/lib/recommended.yaml',
    'shared.yaml',
  ]);
}

void _expectCompleteDenial(Report report) {
  expect(report.status, 'negative', reason: '${report.payload['tool_errors']}');
  expect(report.payload['analysis_complete'], true);
  expect(
    jsonObjects(report.payload['violations']).single['code'],
    'DEPENDENCY_NOT_ALLOWED',
  );
}

void _expectSameArchitecture(Report baseline, Report report) {
  for (final key in [
    'analysis_complete',
    'observed',
    'coverage',
    'facts',
    'violations',
  ]) {
    expect(report.payload[key], baseline.payload[key], reason: key);
  }
}

Future<Report> _check(Directory root) =>
    Inspection(adapter: dartAdapterBinding)
        .check(RepositorySelection(root.path));

Future<(File, File)> _lintOptionsPackage(Directory root) async {
  final lib = await Directory('${root.path}/lints/lib').create(recursive: true);
  final configFile = File('${root.path}/.dart_tool/package_config.json');
  final config = jsonObject(jsonDecode(await configFile.readAsString()));
  jsonObjects(config['packages']).add({
    'name': 'lints',
    'rootUri': '../lints/',
    'packageUri': 'lib/',
    'languageVersion': '3.13',
  });
  await configFile.writeAsString(jsonEncode(config));
  return (File('${lib.path}/core.yaml'), File('${lib.path}/recommended.yaml'));
}

const _invalidOptionsCases = [
  (
    'missing nested include',
    {'relay.yaml': 'include: absent.yaml\n'},
    'absent.yaml',
    'Dart input file is missing',
    'FileSystemException',
  ),
  (
    'unresolvable package include',
    {'relay.yaml': 'include: package:missing_rules/options.yaml\n'},
    'relay.yaml',
    '[INCLUDE_FILE_NOT_FOUND]',
    'package:missing_rules/options.yaml',
  ),
  (
    'invalid nested YAML',
    {'relay.yaml': 'include: leaf.yaml\n', 'leaf.yaml': 'analyzer: [\n'},
    'leaf.yaml',
    '[INCLUDED_FILE_PARSE_ERROR]',
    'Expected node content',
  ),
  (
    'invalid nested exclude alongside lint warnings',
    {
      'relay.yaml': 'include: leaf.yaml\n',
      'leaf.yaml': '''
linter:
  rules: [prefer_const_constructors, avoid_print]
analyzer:
  exclude: 3
''',
    },
    'leaf.yaml',
    '[INVALID_SECTION_FORMAT]',
    "Invalid format for the 'exclude' section",
  ),
  (
    'recursive nested include',
    {
      'relay.yaml': 'include: leaf.yaml\n',
      'leaf.yaml': 'include: relay.yaml\n',
    },
    'relay.yaml',
    '[INCLUDED_FILE_WARNING]',
    'includes itself recursively',
  ),
  (
    'a non-string in an include list',
    {'relay.yaml': 'include: [leaf.yaml, 3]\n', 'leaf.yaml': '{}'},
    'relay.yaml',
    'invalid include',
    'expected a URI or a list of URIs',
  ),
  (
    'a non-mapping options document',
    {'relay.yaml': '[analyzer, ??]\n'},
    'relay.yaml',
    'must be a mapping',
    'Dart analysis options',
  ),
  (
    'an experimental language flag inside an include',
    {'relay.yaml': 'analyzer: {enable-experiment: [enhanced-parts]}\n'},
    'relay.yaml',
    'Experimental Dart analysis flags',
    'unsupported',
  ),
];

void _testInvalidOptions() {
  for (final (label, options, source, code, reason) in _invalidOptionsCases) {
    test('$label blocks admission with attributed options evidence', () async {
      final root = await dartFixture();
      await File('${root.path}/analysis_options.yaml').writeAsString('''
include: relay.yaml
linter:
  rules: [prefer_const_constructors]
''');
      for (final MapEntry(key: name, value: contents) in options.entries) {
        await File('${root.path}/$name').writeAsString(contents);
      }
      final report = await _check(root);
      expect(report.status, 'incomplete');
      _expectOptionsError(
        report,
        allOf(
          contains(File.fromUri(root.uri.resolve(source)).path),
          contains(code),
          contains(reason),
        ),
      );
    });
  }
}

void _expectOptionsError(Report report, Matcher message) {
  expect(report.payload['analysis_complete'], false);
  final errors = jsonObjects(report.payload['tool_errors']);
  final specifics = errors.where(
    (error) => error['code'] == 'DART_OPTIONS_INVALID',
  );
  final diagnostic = specifics.isEmpty ? errors.single : specifics.single;
  expect(errors.map((error) => error['code']), [
    'DART_ANALYSIS_FAILED',
    if (specifics.isNotEmpty) 'DART_OPTIONS_INVALID',
  ]);
  expect(diagnostic['message'], message);
}

// Authored wire expectations protect the complete options failure transaction,
// including source assignment and the compatible project-only stage summary.
void _expectLocatedOptionsPayload(
  Map<String, Object?> payload,
  List<Map<String, Object?>> specifics,
) {
  expect(payload['analysis_complete'], false);
  expect(payload['tool_errors'], [
    {
      'code': 'DART_ANALYSIS_FAILED',
      'severity': 'error',
      'message':
          'Dart context admission failed; see the specific operational causes.',
      'rule_pointer': null,
      'source_range': null,
      'project_id': 'app',
      'path': null,
      'recovery_hints': <String>[],
    },
    ...specifics,
  ]);
  expect(payload['unknowns'], [
    for (final path in ['lib/app/main.dart', 'lib/core/private.dart'])
      {
        'code': 'ANALYSIS_CONTEXT_DISCOVERY_FAILED',
        'severity': 'error',
        'message': 'Source assignment is failed.',
        'rule_pointer': null,
        'source_range': null,
        'project_id': null,
        'path': path,
        'recovery_hints': <String>[],
      },
  ]);
  final project = jsonObjects(jsonObject(payload['coverage'])['projects'])
      .single;
  expect(project['contexts'], isEmpty);
}

Map<String, Object?> _locatedOptionsError(
  String message,
  ({int line, int column}) start,
  ({int line, int column}) end, {
  String path = 'analysis_options.yaml',
}) => {
  'code': 'DART_OPTIONS_INVALID',
  'severity': 'error',
  'message': message,
  'rule_pointer': null,
  'source_range': {
    'path': path,
    'start': {'line': start.line, 'column': start.column},
    'end': {'line': end.line, 'column': end.column},
  },
  'project_id': 'app',
  'path': path,
  'recovery_hints': [
    'Repair the reported analysis options or their includes outside check, then rerun check.',
  ],
};

// A real workspace-selected map and two separately prepared peer packages.
Future<Directory> _packageMapFixture() async {
  final root = await siblingContextFixture();
  await File('${root.path}/a/.dart_tool/package_config.json').delete();
  await File('${root.path}/pubspec.yaml').writeAsString(
    'name: workspace\nworkspace: [a]\nenvironment:\n  sdk: ">=3.13.0 <4.0.0"\n',
  );
  await File('${root.path}/a/pubspec.yaml').writeAsString(
    'name: fixture_a\nresolution: workspace\nenvironment:\n  sdk: ">=3.13.0 <4.0.0"\n',
  );
  final config = File('${root.path}/.dart_tool/package_config.json');
  await config.create(recursive: true);
  await config.writeAsString(_workspacePackageMap);
  return root;
}

const _workspacePackageMap = '''{
  "configVersion": 2,
  "packages": [
    {"name":"workspace","rootUri":"../","packageUri":"lib/","languageVersion":"3.13"},
    {"name":"fixture_a","rootUri":"../a/","packageUri":"lib/","languageVersion":"3.13"}
  ]
}''';

// This check observes the actual SDK launch, original contexts and report.
// Keeping these observations together proves context identity and no pub launch.
// ignore: source-lines-of-code, halstead-volume
Future<Report> _checkPackageMap(
  Directory root, {
  String rejectedRoot = '.',
  bool constructorFailed = false,
}) async {
  var launches = 0;
  final trace = DartContextTrace(root.path);
  final report = await trace.observe(
    () => Inspection(
      adapter: dartAdapterBinding,
      startProcess:
          (
            executable,
            arguments, {
            required workingDirectory,
            required environment,
          }) {
            launches++;
            expect(arguments, ['--suppress-analytics', '--version']);
            return Process.start(
              executable,
              arguments,
              workingDirectory: workingDirectory,
              environment: environment,
            );
          },
    ).check(RepositorySelection(root.path)),
  );
  expect(
    launches,
    1,
    reason: 'One SDK preflight; no pub or diagnostic process.',
  );
  trace.expectContexts({
    if (!constructorFailed) ...{
      ('combined', rejectedRoot): null,
      ('combined', 'z'): [
        'z/lib/entry.dart',
        'z/lib/helper.dart',
        'z/lib/value.dart',
      ],
    },
    ('independent', 'm'): [
      'm/lib/entry.dart',
      'm/lib/helper.dart',
      'm/lib/value.dart',
    ],
  });
  final config = File('${root.path}/.dart_tool/package_config.json');
  if (await config.exists()) {
    _expectPackageMapInput(report, await config.readAsBytes());
  }
  return report;
}

Future<void> _expectValidWorkspace(Directory root) async {
  final report = await _check(root);
  expect(report.status, 'negative');
  expect(report.payload['analysis_complete'], true);
  expect(report.payload['tool_errors'], isEmpty);
  final projects = jsonObjects(
    jsonObject(report.payload['coverage'])['projects'],
  );
  final contexts = jsonObjects(projects.first['contexts']);
  final workspace = contexts
      .map((e) => jsonObject(e['descriptor']))
      .singleWhere((e) => e['root'] == './');
  expect(workspace['package_config_path'], '.dart_tool/package_config.json');
  expect(workspace['included_paths'], ['a']);
  expect(workspace['excluded_paths'], ['z']);
  expect(jsonObject(report.payload['observed'])['analyzed_files'], 9);
  _expectPackageMapInput(report, utf8.encode(_workspacePackageMap));
}

void _expectPackageMapInput(Report report, List<int> bytes) {
  final identity = jsonObject(report.payload['input_identity']);
  expect(identity['rechecked'], true);
  expect(
    jsonObjects(identity['inputs']),
    contains(
      allOf(
        containsPair('location', {
          'kind': 'repository',
          'path': '.dart_tool/package_config.json',
        }),
        containsPair('presence', 'present'),
        containsPair('hash', 'sha256:${sha256.convert(bytes)}'),
      ),
    ),
  );
}

// This one admission failure contract includes exact diagnostics, surviving
// native peers, useful findings and conserved coverage from the same report.
// ignore: halstead-volume
void _expectPackageMapFailure(
  Report report,
  String code,
  String reason, {
  String? path = '.dart_tool/package_config.json',
}) {
  expect(report.status, 'incomplete');
  expect(report.payload['analysis_complete'], false);
  final errors = jsonObjects(report.payload['tool_errors']);
  expect(errors.map((e) => e['code']), ['DART_ANALYSIS_FAILED', code]);
  expect(errors.map((e) => e['project_id']), ['combined', 'combined']);
  expect(errors.first['path'], isNull);
  expect(errors.first['source_range'], isNull);
  final specific = errors.last;
  expect(specific['path'], path);
  expect(specific['message'], contains(reason));
  expect(
    specific['message'],
    isNot(contains('a/.dart_tool/package_config.json')),
  );
  expect(
    specific['recovery_hints'],
    contains(allOf(contains('outside check'), contains('workspace'))),
  );
  final projects = jsonObjects(
    jsonObject(report.payload['coverage'])['projects'],
  );
  final combined = projects.first;
  expect(combined['status'], 'partial');
  final descriptor = jsonObject(
    jsonObjects(combined['contexts']).single['descriptor'],
  );
  expect(descriptor['package_config_path'], 'z/.dart_tool/package_config.json');
  expect(descriptor['root'], 'z');
  expect(projects.last['status'], 'complete');
  expect(jsonObject(report.payload['observed'])['files'], 9);
  expect(jsonObject(report.payload['observed'])['analyzed_files'], 6);
  expect(
    jsonObjects(report.payload['violations']),
    contains(
      allOf(
        containsPair('code', 'DEPENDENCY_NOT_ALLOWED'),
        containsPair('path', 'z/lib/entry.dart'),
      ),
    ),
  );
}

// Keep context interpretation together: package maps, included descriptors,
// exclusions and plugins retain their distinct Inspection and CLI evidence.
// ignore: halstead-volume, source-lines-of-code, maintainability-index
void main() {
  test('invalid UTF8 before returned collection names actual input and retains independent project', () async {
    final root = await _packageMapFixture();
    await File('${root.path}/.dart_tool/package_config.json')
        .writeAsBytes([0xff, 0xfe]);
    final report = await _checkPackageMap(root, constructorFailed: true);
    expect(report.status, 'incomplete');
    final errors = jsonObjects(report.payload['tool_errors']);
    expect(errors.map((e) => (e['code'], e['project_id'])), [
      ('DART_ANALYSIS_FAILED', 'combined'),
    ]);
    expect(
      errors.single['message'],
      allOf(
        contains('invalid UTF-8'),
        contains('/.dart_tool/package_config.json'),
      ),
    );
    expect(errors.single['path'], isNull);
    expect(errors.single['source_range'], isNull);
    expect(
      errors.single['recovery_hints'],
      contains(contains('outside check')),
    );
    final projects = jsonObjects(
      jsonObject(report.payload['coverage'])['projects'],
    );
    expect(projects.first['contexts'], isEmpty);
    expect(projects.first['status'], 'failed');
    expect(projects.last['status'], 'complete');
    expect(jsonObject(report.payload['observed'])['files'], 9);
    expect(jsonObject(report.payload['observed'])['analyzed_files'], 3);
    expect(
      jsonObjects(report.payload['violations']),
      contains(
        allOf(
          containsPair('code', 'DEPENDENCY_NOT_ALLOWED'),
          containsPair('path', 'm/lib/entry.dart'),
        ),
      ),
    );
  });

  test('missing workspace package map reports no selection without guessing child config', () async {
    final root = await _packageMapFixture();
    await File('${root.path}/.dart_tool/package_config.json').delete();
    final report = await _checkPackageMap(root, rejectedRoot: 'a');
    _expectPackageMapFailure(
      report,
      'DART_PACKAGE_CONFIG_MISSING',
      'Analyzer selected no package configuration',
      path: null,
    );
    final error = jsonObjects(report.payload['tool_errors']).last;
    expect(error['source_range'], isNull);
    expect(
      error['message'],
      allOf(
        contains('/a'),
        contains('enclosing workspace'),
        contains('Expected'),
      ),
    );
    expect(
      error['message'],
      isNot(contains('a/.dart_tool/package_config.json')),
    );
  });

  test(
    'selected workspace package map requires actual manifest mapping',
    () async {
      final root = await _packageMapFixture();
      final config = jsonObject(jsonDecode(_workspacePackageMap));
      jsonObjects(config['packages']).removeLast();
      await File('${root.path}/.dart_tool/package_config.json')
          .writeAsString(jsonEncode(config));
      final report = await _checkPackageMap(root);
      _expectPackageMapFailure(
        report,
        'DART_PACKAGE_CONFIG_INVALID',
        'Package manifest disagrees with the selected prepared mapping.',
      );
      expect(
        jsonObjects(report.payload['tool_errors']).last['source_range'],
        isNull,
      );
    },
  );

  test(
    'selected workspace package map requires context root mapping',
    () async {
      final root = await _packageMapFixture();
      final config = jsonObject(jsonDecode(_workspacePackageMap));
      jsonObjects(config['packages']).removeAt(0);
      await File('${root.path}/.dart_tool/package_config.json')
          .writeAsString(jsonEncode(config));
      final report = await _checkPackageMap(root);
      _expectPackageMapFailure(
        report,
        'DART_PACKAGE_CONFIG_INVALID',
        'Declared context lacks a prepared package mapping.',
      );
      expect(
        jsonObjects(report.payload['tool_errors']).last['source_range'],
        isNull,
      );
    },
  );

  test(
    'selected workspace package map rejects language beyond selected SDK',
    () async {
      final root = await _packageMapFixture();
      await File('${root.path}/.dart_tool/package_config.json').writeAsString(
        _workspacePackageMap.replaceFirst(
          '"languageVersion":"3.13"',
          '"languageVersion":"3.99"',
        ),
      );
      final report = await _checkPackageMap(root);
      _expectPackageMapFailure(
        report,
        'DART_PACKAGE_CONFIG_INVALID',
        'Unsupported prepared package language version 3.99',
      );
      expect(
        jsonObjects(report.payload['tool_errors']).last['source_range'],
        isNull,
      );
      expect(
        jsonObjects(report.payload['tool_errors']).last['message'],
        contains(Platform.version.split(' ').first),
      );
    },
  );

  test(
    'selected workspace package map rejects legacy document version',
    () async {
      final root = await _packageMapFixture();
      await File('${root.path}/.dart_tool/package_config.json').writeAsString(
        _workspacePackageMap.replaceFirst(
          '"configVersion": 2',
          '"configVersion": 1',
        ),
      );
      final report = await _checkPackageMap(root);
      _expectPackageMapFailure(
        report,
        'DART_PACKAGE_CONFIG_INVALID',
        'Prepared package config version 2 is required.',
      );
      expect(
        jsonObjects(report.payload['tool_errors']).last['source_range'],
        isNull,
      );
    },
  );

  test('selected workspace package map reports original JSON position and retains peers', () async {
    final root = await _packageMapFixture();
    await _expectValidWorkspace(root);
    await File('${root.path}/.dart_tool/package_config.json')
        .writeAsString('{"note":"😀",\r\n"packages": @}');
    final report = await _checkPackageMap(root);
    _expectPackageMapFailure(
      report,
      'DART_PACKAGE_CONFIG_INVALID',
      'Invalid package configuration JSON',
    );
    expect(jsonObjects(report.payload['tool_errors']).last['source_range'], {
      'path': '.dart_tool/package_config.json',
      'start': {'line': 2, 'column': 13},
      'end': {'line': 2, 'column': 14},
    });
  });

  test('built-in lint rules preserve complete architecture evidence', () async {
    final (baseline, report) = await _checkBuiltInLintOptions();
    expect(
      report.status,
      'negative',
      reason: '${report.payload['tool_errors']}',
    );
    _expectSameArchitecture(baseline, report);
  });
  test(
    'recommended lints and local overrides preserve nested options evidence',
    () async {
      final (baseline, report) = await _checkRecommendedLintOptions();
      expect(
        report.status,
        'negative',
        reason: '${report.payload['tool_errors']}',
      );
      _expectSameArchitecture(baseline, report);
      _expectRecommendedOptionPaths(report);
    },
  );
  _testInvalidOptions();
  test('every native options blocker retains its UTF16 range after reporting warnings', () async {
    final root = await dartFixture();
    final options = File('${root.path}/analysis_options.yaml');
    await options.writeAsString(
      "# heading\r\nanalyzer: {errors: {'😀': ignore}, exclude: 3, language: 5}\r\n",
    );
    final report = await _check(root);
    expect(report.status, 'incomplete');
    _expectLocatedOptionsPayload(report.payload, [
      _locatedOptionsError(
        "Dart analysis options ${options.uri} [INVALID_SECTION_FORMAT]: Invalid format for the 'exclude' section.",
        (line: 2, column: 45),
        (line: 2, column: 46),
      ),
      _locatedOptionsError(
        "Dart analysis options ${options.uri} [INVALID_SECTION_FORMAT]: Invalid format for the 'language' section.",
        (line: 2, column: 58),
        (line: 2, column: 59),
      ),
    ]);
  });
  test('invalid root YAML retains exact UTF16 CRLF EOF coordinates', () async {
    final root = await dartFixture();
    final options = File.fromUri(root.uri.resolve('analysis_options.yaml'));
    await options.writeAsString('# 😀\r\nanalyzer: [');
    final report = await _check(root);
    expect(report.status, 'incomplete');
    _expectLocatedOptionsPayload(report.payload, [
      _locatedOptionsError(
        'Dart analysis options ${options.uri} [PARSE_ERROR]: Expected node content.',
        (line: 2, column: 12),
        (line: 2, column: 12),
      ),
    ]);
  });
  test('later wrapped blocker keeps its returned anchor and safe verified detail', () async {
    final root = await dartFixture();
    final options = File('${root.path}/analysis_options.yaml');
    final blocking = File('${root.path}/blocking.yaml');
    await options.writeAsString(
      'analyzer: {exclude: 3}\ninclude: [reporting.yaml, blocking.yaml]\n',
    );
    await File('${root.path}/reporting.yaml')
        .writeAsString('linter: {rules: [unit5_unknown_lint]}\n');
    await blocking.writeAsString('analyzer: {language: 5}\n');
    final report = await _check(root);
    expect(report.status, 'incomplete');
    _expectLocatedOptionsPayload(report.payload, [
      _locatedOptionsError(
        "Dart analysis options ${options.uri} [INVALID_SECTION_FORMAT]: Invalid format for the 'exclude' section.",
        (line: 1, column: 21),
        (line: 1, column: 22),
      ),
      _locatedOptionsError(
        "Dart analysis options ${options.uri} [INCLUDED_FILE_WARNING]: Dart analysis options ${blocking.uri} [INVALID_SECTION_FORMAT]: Invalid format for the 'language' section.",
        (line: 2, column: 27),
        (line: 2, column: 40),
      ),
    ]);
  });
  test('nonmapping options retain the actual YAML document span', () async {
    final root = await dartFixture();
    final options = File('${root.path}/analysis_options.yaml');
    await options.writeAsString('# 😀\r\n[analyzer, ??]\r\n');
    final report = await _check(root);
    expect(report.status, 'incomplete');
    _expectLocatedOptionsPayload(report.payload, [
      _locatedOptionsError(
        'Dart analysis options ${options.uri} must be a mapping.',
        (line: 2, column: 1),
        (line: 2, column: 15),
      ),
    ]);
  });
  test('invalid include shape retains its actual YAML value span', () async {
    final root = await dartFixture();
    final options = File('${root.path}/analysis_options.yaml');
    await options.writeAsString('# 😀\r\ninclude: [3]\r\n');
    final report = await _check(root);
    expect(report.status, 'incomplete');
    _expectLocatedOptionsPayload(report.payload, [
      _locatedOptionsError(
        'Dart analysis options ${options.uri} has an invalid include; expected a URI or a list of URIs.',
        (line: 2, column: 10),
        (line: 2, column: 13),
      ),
    ]);
  });
  test('experimental options retain their actual YAML flag span', () async {
    final root = await dartFixture();
    final options = File('${root.path}/analysis_options.yaml');
    await options.writeAsString(
      '# 😀\r\nanalyzer: {enable-experiment: [enhanced-parts]}\r\n',
    );
    final report = await _check(root);
    expect(report.status, 'incomplete');
    _expectLocatedOptionsPayload(report.payload, [
      _locatedOptionsError(
        'Experimental Dart analysis flags are unsupported in ${options.uri}.',
        (line: 2, column: 31),
        (line: 2, column: 47),
      ),
    ]);
  });
  test('actual nested and package-included option sources define one context descriptor', () async {
    final root = await dartFixture();
    await Directory('${root.path}/rules/lib').create(recursive: true);
    await File('${root.path}/shared.yaml')
        .writeAsString('analyzer:\n  language:\n    strict-inference: true\n');
    await File('${root.path}/rules/lib/base.yaml')
        .writeAsString('include: ../../shared.yaml\n');
    await File('${root.path}/analysis_options.yaml')
        .writeAsString('include: package:rules/base.yaml\n');
    await File('${root.path}/lib/app/analysis_options.yaml')
        .writeAsString('analyzer:\n  language:\n    strict-casts: true\n');
    final configFile = File('${root.path}/.dart_tool/package_config.json');
    final config = jsonObject(jsonDecode(await configFile.readAsString()));
    jsonObjects(config['packages']).add({
      'name': 'rules',
      'rootUri': '../rules/',
      'packageUri': 'lib/',
      'languageVersion': '3.13',
    });
    await configFile.writeAsString(jsonEncode(config));
    final trace = DartContextTrace(root.path);
    final report = await trace.observe(
      () =>
          Inspection(adapter: dartAdapterBinding)
              .check(RepositorySelection(root.path)),
    );
    trace.expectContexts({
      ('app', '.'): ['lib/app/main.dart', 'lib/core/private.dart'],
    });
    expect(
      report.status,
      'negative',
      reason: jsonEncode(report.payload['tool_errors']),
    );
    final contexts = jsonObjects(
      jsonObjects(jsonObject(report.payload['coverage'])['projects'])
          .single['contexts'],
    );
    final descriptor = {
      'excluded_paths': <Object?>[],
      'included_paths': ['./'],
      'options_paths': [
        'analysis_options.yaml',
        'lib/app/analysis_options.yaml',
        'rules/lib/base.yaml',
        'shared.yaml',
      ],
      'package_config_path': '.dart_tool/package_config.json',
      'root': './',
      'sdk_version': Platform.version.split(' ').first,
    };
    expect(contexts.single['descriptor'], descriptor);
    expect(
      contexts.single['context_id'],
      'dart:app:${sha256.convert(utf8.encode(jsonEncode(descriptor)))}',
    );
  });
  test(
    'analyzer file exclusions preserve complete dependency and part evidence',
    () async {
      final root = await dartFixture(
        main: "import '../core/private.dart';\npart 'model.g.dart';\n",
      );
      await File.fromUri(root.uri.resolve('lib/app/model.g.dart'))
          .writeAsString("part of 'main.dart';\n");
      await File.fromUri(root.uri.resolve('lib/core/private.dart'))
          .writeAsString(
            "export 'model.freezed.dart' if (dart.library.io) 'io.dart';\n",
          );
      await File.fromUri(root.uri.resolve('lib/core/model.freezed.dart'))
          .writeAsString("import '../app/main.dart';\n");
      await File.fromUri(root.uri.resolve('lib/core/io.dart'))
          .writeAsString('const io = true;\n');
      final options = File.fromUri(root.uri.resolve('analysis_options.yaml'));
      await options.writeAsString('analyzer:\n  exclude: []\n');
      final baseline = (await _check(root)).payload;
      final edges = jsonObjects(jsonObject(baseline['facts'])['edges']);
      expect(edges.map((edge) => (edge['kind'], edge['specifier'])), [
        ('import', '../core/private.dart'),
        ('part', 'model.g.dart'),
        ('part_of', 'main.dart'),
        ('import', '../app/main.dart'),
        ('export', 'io.dart'),
        ('export', 'model.freezed.dart'),
      ]);
      expect(
        jsonObjects(baseline['violations']).map((entry) => entry['code']),
        unorderedEquals([
          'DEPENDENCY_NOT_ALLOWED',
          'DEPENDENCY_NOT_ALLOWED',
          'MODULE_DEPENDENCY_CYCLE',
        ]),
      );
      await options.writeAsString('''
analyzer:
  exclude: ['**/*.g.dart', '**/*.freezed.dart', lib/core/private.dart]
''');
      final report = (await _check(root)).payload;
      expect(report['analysis_complete'], isTrue);
      expect(report['facts'], baseline['facts']);
      expect(report['violations'], baseline['violations']);
    },
  );

  test(
    'analyzer directory pruning cannot admit a hidden nested context',
    () async {
      final root = await dartFixture();
      final nested = Directory.fromUri(root.uri.resolve('lib/nested/'));
      await nested.create();
      await File.fromUri(
        nested.uri.resolve('pubspec.yaml'),
      ).writeAsString('name: nested\nenvironment:\n  sdk: ">=3.13.0 <4.0.0"\n');
      final packages = File.fromUri(
        nested.uri.resolve('.dart_tool/package_config.json'),
      );
      await packages.create(recursive: true);
      await packages.writeAsString(
        jsonEncode({
          'configVersion': 2,
          'packages': [
            {
              'name': 'nested',
              'rootUri': '../',
              'packageUri': 'lib/',
              'languageVersion': '3.13',
            },
          ],
        }),
      );
      final entry = File.fromUri(nested.uri.resolve('lib/entry.dart'));
      await entry.create(recursive: true);
      await entry.writeAsString("import 'package:nested/target.dart';");
      await File.fromUri(nested.uri.resolve('lib/target.dart'))
          .writeAsString('const target = true;');
      await File.fromUri(root.uri.resolve('analysis_options.yaml'))
          .writeAsString('analyzer:\n  exclude: [lib/nested]\n');
      final report = await _check(root);
      expect(report.status, 'incomplete');
      const path = 'lib/nested/lib/entry.dart';
      final rows = jsonObjects(jsonObject(report.payload['coverage'])['files']);
      expect(
        rows.singleWhere((row) => row['path'] == path)['candidates'],
        isEmpty,
      );
      final issues = jsonObjects(report.payload['unknowns'])
          .where((issue) => issue['path'] == path);
      expect(
        issues,
        contains(
          allOf(
            containsPair('code', 'ANALYSIS_CONTEXT_DISCOVERY_FAILED'),
            containsPair('message', contains('analyzer.exclude')),
          ),
        ),
      );
      expect(
        jsonObjects(report.payload['violations']),
        contains(
          allOf(
            containsPair('path', 'lib/app/main.dart'),
            containsPair('code', 'DEPENDENCY_NOT_ALLOWED'),
          ),
        ),
      );
    },
  );

  test('plugin-dependent analysis options remain incomplete', () async {
    final root = await dartFixture();
    await File('${root.path}/analysis_options.yaml')
        .writeAsString('# 😀\r\nplugins: {custom: {path: tools/custom}}\r\n');
    final out = StringBuffer(), err = StringBuffer();
    final exit = await CLI().run([
      '--root',
      root.path,
      'check',
    ], CliStreams(out, err));
    final report = jsonObject(jsonDecode(out.toString()));
    expect(exit, 2);
    expect(report['status'], 'incomplete');
    final payload = jsonObject(report['payload']);
    _expectLocatedOptionsPayload(payload, [
      _locatedOptionsError(
        'Plugin-dependent Dart analysis is unsupported in ${root.uri.resolve('analysis_options.yaml')}.',
        (line: 2, column: 10),
        (line: 2, column: 40),
      ),
    ]);
    expect(
      jsonObject(jsonObject(report['payload'])['input_identity'])['rechecked'],
      true,
    );
    expect(err.toString(), '');
    expect(out.toString().split('\n'), hasLength(2));
  });
}
