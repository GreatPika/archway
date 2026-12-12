import 'dart:io';

import 'package:archway/src/inspection/dart_project_format.dart';
import 'package:archway/src/plan/policy_definition.dart';
import 'package:archway/src/plan/policy_loader.dart';
import 'package:test/test.dart';

const _base = '''
version: 2
projects: []
scope: [ui/, billing/, unowned/]
exclude: [ui/excluded/, billing/excluded/]
subsystems: []
nodes:
  - id: UI
    responsibility: User interface
    public: []
    owns: [ui/]
    allows: [Billing]
  - id: Billing
    responsibility: Billing
    allows: []
    owns: [billing/]
    public: [billing/api.dart]
''';

// Disposable YAML tables exercise the same public load boundary with independent
// verdicts and repaired shape controls; splitting callbacks would hide each setup.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index
void main() {
  test('runtime examples admit local shape and retain original invalid fields', () async {
    final root = await Directory.systemTemp.createTemp('archway-examples-');
    addTearDown(() => root.delete(recursive: true));
    final policy = File('${root.path}/architecture.yaml');
    for (final enabled in [false, true]) {
      Future<PlanLoad> load(String examples) async {
        await policy.writeAsString('$_base$examples');
        return loadPlan(
          RepositorySelection(root.path),
          format: dartProjectFormat,
          evaluateExamples: enabled,
        );
      }

      const row =
          '{from: ui/future.dart, to: {path: billing/api.dart}, expect: allowed}';
      for (final suffix in ['', 'examples: []\n', 'examples: [$row]\n']) {
        final loaded = await load(suffix);
        expect(
          loaded.status,
          'ok',
          reason:
              '$suffix: ${loaded.diagnostics.map((d) => (d.code, d.rulePointer, d.message)).toList()}',
        );
      }
      for (final (value, pointer) in <(String, String)>[
        ('null', ''),
        ('{}', ''),
        ('[null]', '/0'),
        ('[{from: ui/a.dart, expect: allowed}]', '/0/to'),
        ('[{from: ui/a.dart, to: null, expect: allowed}]', '/0/to'),
        ('[{from: ui/a.dart, to: {path: billing/api.dart}}]', '/0/expect'),
        ('[{from: ui/a.dart, to: {path: 3}, expect: allowed}]', '/0/to/path'),
        (
          '[{from: ui/a.dart, to: {dependency: "dart:io"}, expect: allowed}]',
          '/0/to/dependency',
        ),
        (
          '[{from: ui/a.dart, to: {path: billing/api.dart}, expect: denied, reason: 3}]',
          '/0/reason',
        ),
        (
          '[{from: ui/a.dart, to: {path: billing/api.dart}, expect: allowed, "a/b~c": 1}]',
          '/0/a~1b~0c',
        ),
        ('[{to: {path: billing/api.dart}, expect: allowed}]', '/0/from'),
        (
          '[{from: 3, to: {path: billing/api.dart}, expect: allowed}]',
          '/0/from',
        ),
        ('[{from: ui/a.dart, to: {}, expect: allowed}]', '/0/to/path'),
        (
          '[{from: ui/a.dart, to: {path: billing/api.dart, other: 1}, expect: allowed}]',
          '/0/to/other',
        ),
        (
          '[{from: ui/a.dart, to: {path: billing/api.dart}, expect: maybe}]',
          '/0/expect',
        ),
        (
          '[{from: ui/a.dart, to: {path: billing/api.dart}, expect: allowed, reason: target_not_public}]',
          '/0/reason',
        ),
        (
          '[{from: ui/a.dart, to: {path: billing/api.dart}, expect: denied, reason: ""}]',
          '/0/reason',
        ),
        (
          '[{from: ui/a.dart, to: {path: billing/api.dart}, expect: allowed, other: 1}]',
          '/0/other',
        ),
        for (final path in [
          'ui/',
          'ui/.',
          '../ui/a.dart',
          '/ui/a.dart',
          'C:/ui/a.dart',
          'ui/*.dart',
          'ui/CON.dart',
          'ui/a.',
        ])
          (
            '[{from: "$path", to: {path: billing/api.dart}, expect: allowed}]',
            '/0/from',
          ),
        for (final path in ['billing/', 'billing/..', '../billing/a.dart'])
          (
            '[{from: ui/a.dart, to: {path: "$path"}, expect: allowed}]',
            '/0/to/path',
          ),
      ]) {
        final loaded = await load('examples: $value\n');
        expect(loaded.status, 'invalid_policy', reason: value);
        expect(loaded.plan, isNull);
        expect(
          loaded.diagnostics.single.rulePointer,
          '/examples$pointer',
          reason: value,
        );
        expect((await load('examples: [$row]\n')).status, 'ok');
      }
      final normalized = await load(
        "examples: [{from: 'ui\\café.dart', to: {path: 'billing/./a/../api.dart'}, expect: allowed}]\n",
      );
      expect(normalized.status, 'ok');
    }
  });
  test(
    'local examples pin absent-file decisions and exact denial reasons',
    () async {
      final root = await Directory.systemTemp.createTemp(
        'archway-example-verdicts-',
      );
      addTearDown(() => root.delete(recursive: true));
      final policy = File('${root.path}/architecture.yaml');
      const examples = """
examples:
  - {from: ui/future.dart, to: {path: billing/api.dart}, expect: allowed}
  - {from: ui/future.dart, to: {path: billing/private.dart}, expect: denied, reason: target_not_public}
  - {from: ui/future.dart, to: {path: ui/other.dart}, expect: allowed}
  - {from: ui/future.dart, to: {path: billing/private.dart}, expect: denied}
""";
      Future<PlanLoad> load(String base, {bool enabled = true}) async {
        await policy.writeAsString('$base$examples');
        return loadPlan(
          RepositorySelection(root.path),
          format: dartProjectFormat,
          evaluateExamples: enabled,
        );
      }

      expect((await load(_base)).status, 'ok');
      expect(await Directory('${root.path}/ui').exists(), false);
      expect(await Directory('${root.path}/billing').exists(), false);
      final noGrant = _base.replaceFirst('allows: [Billing]', 'allows: []');
      final failed = await load(noGrant);
      expect(failed.status, 'invalid_policy');
      expect(failed.plan, isNull);
      expect(failed.diagnostics.map((d) => d.rulePointer), [
        '/examples/0',
        '/examples/1',
      ]);
      expect(
        failed.diagnostics.every((d) => d.code == 'POLICY_EXAMPLE_MISMATCH'),
        true,
      );
      expect(failed.diagnostics[0].message, contains('expected allowed'));
      expect(
        failed.diagnostics[0].message,
        contains('actual denied/not_allowed'),
      );
      expect(
        failed.diagnostics[1].message,
        contains('expected denied/target_not_public'),
      );
      expect(failed.diagnostics[1].message, contains('/nodes/0/allows'));
      expect((await load(noGrant, enabled: false)).status, 'ok');
      final exposed = await load(
        _base.replaceFirst(
          'public: [billing/api.dart]',
          'public: [billing/api.dart, billing/private.dart]',
        ),
      );
      expect(exposed.diagnostics.map((d) => d.rulePointer), [
        '/examples/1',
        '/examples/3',
      ]);
      expect(
        exposed.diagnostics.first.message,
        contains('actual allowed/declared_allow'),
      );
      final layered = _base
          .replaceFirst(
            'subsystems: []',
            "subsystems: [{id: Product, responsibility: Product, layers: [{id: upper, members: [Billing]}, {id: lower, members: [UI]}]}]",
          )
          .replaceFirst(
            'responsibility: User interface',
            'responsibility: User interface\n    parent: Product',
          )
          .replaceFirst(
            'responsibility: Billing',
            'responsibility: Billing\n    parent: Product',
          );
      final layerFailure = await load(layered);
      expect(layerFailure.status, 'invalid_policy');
      expect(layerFailure.diagnostics.map((d) => d.rulePointer), [
        '/examples/0',
        '/examples/1',
      ]);
      expect(
        layerFailure.diagnostics.first.message,
        contains('actual denied/layer_not_allowed'),
      );
      expect(
        layerFailure.diagnostics.first.message,
        contains('/subsystems/0/layers'),
      );
      expect((await load(_base)).status, 'ok');
    },
  );

  test('unowned endpoints cannot satisfy denied examples', () async {
    final root = await Directory.systemTemp.createTemp(
      'archway-example-ownership-',
    );
    addTearDown(() => root.delete(recursive: true));
    final file = File('${root.path}/architecture.yaml');
    for (final endpoint in ['from', 'to']) {
      for (final (path, status) in [
        ('unowned/future.dart', 'unowned'),
        ('outside/future.dart', 'outside_scope'),
        (
          '${endpoint == 'from' ? 'ui' : 'billing'}/excluded/future.dart',
          'excluded',
        ),
      ]) {
        final from = endpoint == 'from' ? path : 'ui/a.dart';
        final to = endpoint == 'to' ? path : 'billing/private.dart';
        await file.writeAsString(
          '$_base'
          'examples: [{from: $from, to: {path: $to}, expect: denied}]\n',
        );
        final loaded = await loadPlan(
          RepositorySelection(root.path),
          format: dartProjectFormat,
          evaluateExamples: true,
        );
        expect(loaded.status, 'invalid_policy');
        expect(loaded.plan, isNull);
        final diagnostic = loaded.diagnostics.single;
        expect(diagnostic.code, 'POLICY_EXAMPLE_UNEVALUABLE');
        expect(diagnostic.rulePointer, '/examples/0');
        expect(diagnostic.message, contains('expected denied'));
        expect(
          diagnostic.message,
          contains('actual undetermined/ownership_unknown'),
        );
        expect(diagnostic.message, contains('$endpoint $path: $status'));
        await file.writeAsString(
          '$_base'
          'examples: [{from: ui/a.dart, to: {path: billing/private.dart}, expect: denied}]\n',
        );
        expect(
          (await loadPlan(
            RepositorySelection(root.path),
            format: dartProjectFormat,
            evaluateExamples: true,
          )).status,
          'ok',
        );
      }
    }
  });
}
