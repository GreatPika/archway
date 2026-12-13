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
import 'support/dart_fixture.dart' show dartFixture;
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
  final diagnostic = jsonObjects(report.payload['tool_errors']).single;
  expect(diagnostic['code'], 'DART_ANALYSIS_FAILED');
  expect(diagnostic['message'], message);
}

// Keep option interpretation together: included descriptors, exclusions, and
// unsupported plugins retain their distinct Inspection and CLI evidence.
// ignore: halstead-volume, source-lines-of-code, maintainability-index
void main() {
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
  test('invalid root YAML reports the analyzer parse code', () async {
    final root = await dartFixture();
    final options = File.fromUri(root.uri.resolve('analysis_options.yaml'));
    await options.writeAsString('analyzer: [\n');
    final report = await _check(root);
    expect(report.status, 'incomplete');
    _expectOptionsError(
      report,
      allOf(
        contains(options.path),
        contains('[PARSE_ERROR]'),
        contains('Expected node content'),
      ),
    );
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
    await File('${root.path}/analysis_options.yaml').writeAsString(
      'plugins:\n  custom_analyzer:\n    path: tools/custom_analyzer\n',
    );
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
    expect(payload['analysis_complete'], false);
    expect(
      jsonObjects(payload['tool_errors']).single['message'],
      allOf(
        contains('Plugin-dependent Dart analysis'),
        contains(File.fromUri(root.uri.resolve('analysis_options.yaml')).path),
      ),
    );
    expect(
      jsonObject(jsonObject(report['payload'])['input_identity'])['rechecked'],
      true,
    );
    expect(err.toString(), '');
    expect(out.toString().split('\n'), hasLength(2));
  });
}
