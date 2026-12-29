import 'package:archway/src/core/plan/project_format.dart';

import 'dart:io';
import 'dart:convert';

import 'package:archway/src/adapters/dart/project_format.dart';
import 'package:archway/src/core/plan/policy_definition.dart';
import 'package:archway/src/policy_loading/policy_loader.dart';
import 'package:test/test.dart';

const _base = '''
version: 4
projects: [{id: app, adapter: dart, package_roots: [./]}]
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
  _formatTests();
  _kindTests();
  test('direct example uncertainty preserves independent external denials', () async {
    final root = await Directory.systemTemp.createTemp(
      'archway-direct-priority-',
    );
    addTearDown(() => root.delete(recursive: true));
    const rules = '''
forbidden_dependencies:
  entry:
    from: [{module: UI}]
    to: [{dependency: package:river, target_file: hidden.dart}]
''';
    for (final (externalRules, assertion, code, actual)
        in <(String, String, String?, String?)>[
          (
            '',
            'expect: allowed',
            'POLICY_EXAMPLE_UNEVALUABLE',
            'undetermined/external_target_unknown',
          ),
          (
            'external_dependencies: {modules: {UI: {deny: [package:river]}}}',
            'expect: denied',
            null,
            null,
          ),
          (
            'external_dependencies: {modules: {UI: {deny: [package:river]}}}',
            'expect: denied, reason: external_denied',
            'POLICY_EXAMPLE_UNEVALUABLE',
            'denied/external_denied',
          ),
          (
            '',
            'target_file: hidden.dart, expect: denied, reason: not_allowed',
            null,
            null,
          ),
          ('', 'target_file: public.dart, expect: allowed', null, null),
        ]) {
      final extra = assertion.startsWith('target_file:')
          ? assertion.split(', ').first
          : '';
      final expected = extra.isEmpty
          ? assertion
          : assertion.split(', ').skip(1).join(', ');
      await File('${root.path}/architecture.yaml').writeAsString(
        '$_base$rules\n$externalRules\nexamples:\n  - {from: ui/a.dart, to: {dependency: package:river${extra.isEmpty ? '' : ', $extra'}}, $expected}\n',
      );
      final result = await loadPlan(
        RepositorySelection(root.path),
        formats: ProjectFormats([dartProjectFormat]),
        evaluateExamples: true,
      );
      expect(result.status, code == null ? 'ok' : 'invalid_policy');
      if (code != null) {
        expect(result.diagnostics.single.code, code);
        expect(result.diagnostics.single.rulePointer, '/examples/0');
        expect(result.diagnostics.single.message, contains(actual));
      }
    }
  });
  test(
    'entry selectors preserve meaning when target_file appears first',
    () async {
      final root = await Directory.systemTemp.createTemp(
        'archway-entry-order-',
      );
      addTearDown(() => root.delete(recursive: true));
      await File('${root.path}/architecture.yaml').writeAsString('''$_base
forbidden_dependencies:
  entry:
    from: [{module: UI}]
    to: [{target_file: hidden.dart, dependency: package:river}]
examples:
  - {from: ui/a.dart, to: {dependency: package:river, target_file: hidden.dart}, expect: denied, reason: not_allowed}
''');
      final result = await loadPlan(
        RepositorySelection(root.path),
        formats: ProjectFormats([dartProjectFormat]),
        evaluateExamples: true,
      );
      expect(
        result.status,
        'ok',
        reason: result.diagnostics.map((row) => row.message).join(),
      );
    },
  );
  test(
    'named examples prefer a proved direct rule after an unknown rule',
    () async {
      final root = await Directory.systemTemp.createTemp(
        'archway-direct-examples-',
      );
      addTearDown(() => root.delete(recursive: true));
      await File('${root.path}/architecture.yaml').writeAsString('''$_base
forbidden_dependencies:
  entry:
    from: [{module: UI}]
    to: [{dependency: package:river, target_file: hidden.dart}]
  whole:
    from: [{module: UI}]
    to: [{dependency: package:river}]
examples:
  - {from: ui/a.dart, to: {dependency: package:river}, expect: denied, reason: not_allowed}
''');
      final result = await loadPlan(
        RepositorySelection(root.path),
        formats: ProjectFormats([dartProjectFormat]),
        evaluateExamples: true,
      );
      expect(
        result.status,
        'ok',
        reason: result.diagnostics.map((row) => row.message).join(),
      );
    },
  );
  test('runtime examples admit local shape and retain original invalid fields', () async {
    final root = await Directory.systemTemp.createTemp('archway-examples-');
    addTearDown(() => root.delete(recursive: true));
    final policy = File('${root.path}/architecture.yaml');
    for (final enabled in [false, true]) {
      Future<PlanLoad> load(String examples) async {
        await policy.writeAsString('$_base$examples');
        return loadPlan(
          RepositorySelection(root.path),
          formats: ProjectFormats([dartProjectFormat]),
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
          '[{from: ui/a.dart, to: {dependency: "other:io"}, expect: allowed}]',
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
  test('named runtime shape preserves exact facets and original errors on every load', () async {
    final root = await Directory.systemTemp.createTemp('archway-named-shape-');
    addTearDown(() => root.delete(recursive: true));
    final policy = File('${root.path}/architecture.yaml');
    for (final enabled in [false, true]) {
      Future<PlanLoad> load(Map<String, Object?> target) async {
        await policy.writeAsString(
          '$_base'
          'examples: [${jsonEncode({'from': 'ui/future.dart', 'to': target, 'expect': 'allowed'})}]\n',
        );
        return loadPlan(
          RepositorySelection(root.path),
          formats: ProjectFormats([dartProjectFormat]),
          evaluateExamples: enabled,
        );
      }

      for (final target in <Map<String, Object?>>[
        {'dependency': 'dart:io', 'specifier': 'dart:io/io.dart'},
        {
          'dependency': 'package:collection',
          'specifier': 'package:%63ollection/api.dart',
        },
        {
          'dependency': 'package:collection',
          'specifier': 'file:///tmp/other.dart',
        },
        for (final key in ['dart:io', 'package:collection']) ...[
          {'dependency': key},
          {'dependency': key, 'specifier': ' exact decoded \u00e9 value '},
          {'dependency': key, 'target_file': r'src\a/../café.dart'},
          {'dependency': key, 'specifier': 'x', 'target_file': 'api.dart'},
        ],
      ]) {
        final loaded = await load(target);
        expect(
          loaded.status,
          'ok',
          reason: '$target ${loaded.diagnostics.map((d) => d.message)}',
        );
      }
      for (final (target, field) in <(Map<String, Object?>, String)>[
        ({'dependency': 'dart:io', 'path': 'ui/a.dart'}, 'path'),
        ({'dependency': 'dart:io', 'other/key~': 1}, 'other~1key~0'),
        for (final key in [
          3,
          '',
          'io',
          'other:io',
          'dart:io/path',
          'dart:*',
          'package:foo-bar',
          'dart:io\n',
        ])
          ({'dependency': key}, 'dependency'),
        for (final literal in [
          3,
          '',
          null,
          'dart:async',
          'package:io/io.dart',
          'dart:async/../foo',
        ])
          ({'dependency': 'dart:io', 'specifier': literal}, 'specifier'),
        (
          {
            'dependency': 'package:path',
            'specifier': 'package:path_utils/api.dart',
          },
          'specifier',
        ),
        for (final file in [
          3,
          null,
          '',
          '../a.dart',
          'src/../../a.dart',
          '/a.dart',
          r'\a.dart',
          'C:/a.dart',
          'src/',
          'src/.',
          'src/..',
          'a*.dart',
          'CON.dart',
          'a.',
        ])
          ({'dependency': 'dart:io', 'target_file': file}, 'target_file'),
        ({'specifier': 'dart:io'}, 'specifier'),
      ]) {
        final loaded = await load(target);
        expect(loaded.status, 'invalid_policy', reason: '$target');
        expect(loaded.diagnostics.single.code, 'POLICY_SCHEMA_INVALID');
        expect(
          loaded.diagnostics.single.rulePointer,
          '/examples/0/to/$field',
          reason: '$target',
        );
        expect((await load({'dependency': 'dart:io'})).status, 'ok');
      }
    }
  });
  test('named policy verdicts preserve owner name file and literal precedence', () async {
    final root = await Directory.systemTemp.createTemp(
      'archway-named-verdicts-',
    );
    addTearDown(() => root.delete(recursive: true));
    final policy = File('${root.path}/architecture.yaml');
    for (final key in ['package:collection', 'dart:io']) {
      final prefix = '/external_dependencies/modules/UI';
      final entry = '$prefix/entrypoints/$key';
      for (final (rules, facets, decision, reason, pointer)
          in <
            (
              Map<String, Object?>,
              Map<String, Object?>,
              String,
              String,
              String?,
            )
          >[
            ({}, {}, 'allowed', 'external_unrestricted', null),
            (
              {
                'allow': [key],
              },
              {},
              'allowed',
              'external_unrestricted',
              null,
            ),
            (
              {'allow': []},
              {},
              'denied',
              'external_not_allowed',
              '$prefix/allow',
            ),
            (
              {
                'deny': [key],
                'entrypoints': {
                  key: {
                    'targets': {
                      'allow': ['api.dart'],
                    },
                    'specifiers': {
                      'allow': ['public'],
                    },
                  },
                },
              },
              {},
              'denied',
              'external_denied',
              '$prefix/deny/0',
            ),
            (
              {
                'entrypoints': {
                  key: {
                    'targets': {'allow': <String>[]},
                    'specifiers': {
                      'allow': ['public'],
                    },
                  },
                },
              },
              {},
              'denied',
              'external_not_allowed',
              '$entry/targets/allow',
            ),
            (
              {
                'entrypoints': {
                  key: {
                    'targets': {
                      'allow': ['api.dart'],
                    },
                    'specifiers': {
                      'allow': ['public'],
                    },
                  },
                },
              },
              {'target_file': 'private.dart'},
              'denied',
              'external_not_allowed',
              '$entry/targets/allow',
            ),
            (
              {
                'entrypoints': {
                  key: {
                    'targets': {
                      'allow': ['api.dart'],
                    },
                    'specifiers': {
                      'allow': ['public'],
                    },
                  },
                },
              },
              {'target_file': 'api.dart'},
              'undetermined',
              'external_specifier_unknown',
              null,
            ),
            (
              {
                'entrypoints': {
                  key: {
                    'targets': {
                      'allow': ['api.dart'],
                    },
                    'specifiers': {
                      'allow': ['public'],
                    },
                  },
                },
              },
              {},
              'undetermined',
              'external_target_unknown',
              null,
            ),
            (
              {
                'entrypoints': {
                  key: {
                    'targets': {
                      'allow': ['src/café.dart'],
                    },
                    'specifiers': {
                      'allow': [' exact é value '],
                    },
                  },
                },
              },
              {
                'target_file': r'src\nested/../café.dart',
                'specifier': ' exact é value ',
              },
              'allowed',
              'external_unrestricted',
              null,
            ),
            (
              {
                'entrypoints': {
                  key: {
                    'specifiers': {
                      'allow': [' exact é value '],
                    },
                  },
                },
              },
              {'specifier': 'exact é value'},
              'denied',
              'external_not_allowed',
              '$entry/specifiers/allow',
            ),
            (
              {
                'entrypoints': {
                  key: {
                    'specifiers': {
                      'deny': ['blocked'],
                    },
                  },
                },
              },
              {'specifier': 'blocked'},
              'denied',
              'external_denied',
              '$entry/specifiers/deny/0',
            ),
            (
              {
                'entrypoints': {
                  key: {
                    'specifiers': {
                      'deny': ['blocked'],
                    },
                  },
                },
              },
              {'specifier': 'public'},
              'allowed',
              'external_unrestricted',
              null,
            ),
          ]) {
        final target = {'dependency': key, ...facets};
        final row = {
          'from': 'ui/future.dart',
          'to': target,
          'expect': decision == 'undetermined' ? 'allowed' : decision,
          if (decision == 'denied') 'reason': reason,
        };
        await policy.writeAsString(
          '$_base'
          'external_dependencies: ${jsonEncode({
            'modules': {'UI': rules},
          })}\nexamples: [${jsonEncode(row)}]\n',
        );
        final loaded = await loadPlan(
          RepositorySelection(root.path),
          formats: ProjectFormats([dartProjectFormat]),
          evaluateExamples: true,
        );
        expect(
          loaded.status,
          decision == 'undetermined' ? 'invalid_policy' : 'ok',
          reason:
              '$key $rules $facets ${loaded.diagnostics.map((d) => d.message)}',
        );
        if (decision == 'undetermined') {
          expect(loaded.diagnostics.single.code, 'POLICY_EXAMPLE_UNEVALUABLE');
          expect(
            loaded.diagnostics.single.message,
            contains('actual undetermined/$reason'),
          );
        } else if (decision == 'denied') {
          row['expect'] = 'allowed';
          row.remove('reason');
          await policy.writeAsString(
            '$_base'
            'external_dependencies: ${jsonEncode({
              'modules': {'UI': rules},
            })}\nexamples: [${jsonEncode(row)}]\n',
          );
          final mismatch = await loadPlan(
            RepositorySelection(root.path),
            formats: ProjectFormats([dartProjectFormat]),
            evaluateExamples: true,
          );
          expect(mismatch.diagnostics.single.code, 'POLICY_EXAMPLE_MISMATCH');
          expect(
            mismatch.diagnostics.single.message,
            contains('actual denied/$reason'),
          );
          expect(
            mismatch.diagnostics.single.message,
            contains('Governing policy: $pointer.'),
          );
        }
        if (reason == 'external_specifier_unknown') {
          final ordinary = await loadPlan(
            RepositorySelection(root.path),
            formats: ProjectFormats([dartProjectFormat]),
          );
          final plan = ordinary.plan ?? fail('Expected ordinary named Plan.');
          expect(
            plan.nonlocalUse('UI', key, targetFile: 'api.dart').decision,
            'allowed',
          );
        }
      }
    }
    await policy.writeAsString(
      '$_base'
      'external_dependencies: {owners: {"package:collection": Billing}, modules: {UI: {allow: [], entrypoints: {"package:collection": {specifiers: {allow: []}}}}}}\nexamples: [{from: ui/future.dart, to: {dependency: "package:collection"}, expect: allowed}]\n',
    );
    final owned = await loadPlan(
      RepositorySelection(root.path),
      formats: ProjectFormats([dartProjectFormat]),
      evaluateExamples: true,
    );
    expect(
      owned.diagnostics.single.message,
      contains('actual denied/external_owned_by_other'),
    );
    expect(
      owned.diagnostics.single.message,
      contains('/external_dependencies/owners/package:collection'),
    );
  });
  test('named priority reasons separate known denial from unavailable principal', () async {
    final root = await Directory.systemTemp.createTemp(
      'archway-named-priority-',
    );
    addTearDown(() => root.delete(recursive: true));
    final policy = File('${root.path}/architecture.yaml');
    for (final key in ['package:collection', 'dart:io']) {
      final entry = '/external_dependencies/modules/UI/entrypoints/$key';
      final rules = {
        'modules': {
          'UI': {
            'entrypoints': {
              key: {
                'targets': {
                  'allow': ['api.dart'],
                },
                'specifiers': {
                  'deny': ['blocked'],
                },
              },
            },
          },
        },
      };
      final rows = [
        {
          'from': 'ui/future.dart',
          'to': {'dependency': key, 'specifier': 'blocked'},
          'expect': 'denied',
        },
        {
          'from': 'ui/future.dart',
          'to': {'dependency': key, 'specifier': 'blocked'},
          'expect': 'allowed',
        },
        {
          'from': 'ui/future.dart',
          'to': {'dependency': key, 'specifier': 'blocked'},
          'expect': 'denied',
          'reason': 'external_denied',
        },
      ];
      await policy.writeAsString(
        '$_base'
        'external_dependencies: ${jsonEncode(rules)}\nexamples: ${jsonEncode(rows)}\n',
      );
      final loaded = await loadPlan(
        RepositorySelection(root.path),
        formats: ProjectFormats([dartProjectFormat]),
        evaluateExamples: true,
      );
      expect(loaded.diagnostics.map((d) => d.rulePointer), [
        '/examples/1',
        '/examples/2',
      ]);
      expect(loaded.diagnostics.map((d) => d.code), [
        'POLICY_EXAMPLE_MISMATCH',
        'POLICY_EXAMPLE_UNEVALUABLE',
      ]);
      for (final diagnostic in loaded.diagnostics) {
        expect(diagnostic.message, contains('actual denied/external_denied'));
        expect(diagnostic.message, contains('$entry/specifiers/deny/0'));
        expect(diagnostic.message, contains('priority reason unknown'));
      }
      for (final (file, governing, reason, otherReason) in [
        (
          'api.dart',
          '$entry/specifiers/deny/0',
          'external_denied',
          'external_not_allowed',
        ),
        (
          'private.dart',
          '$entry/targets/allow',
          'external_not_allowed',
          'external_denied',
        ),
      ]) {
        final row = {
          'from': 'ui/future.dart',
          'to': {
            'dependency': key,
            'specifier': 'blocked',
            'target_file': file,
          },
          'expect': 'allowed',
        };
        await policy.writeAsString(
          '$_base'
          'external_dependencies: ${jsonEncode(rules)}\nexamples: [${jsonEncode(row)}]\n',
        );
        final complete = await loadPlan(
          RepositorySelection(root.path),
          formats: ProjectFormats([dartProjectFormat]),
          evaluateExamples: true,
        );
        expect(complete.diagnostics.single.code, 'POLICY_EXAMPLE_MISMATCH');
        expect(
          complete.diagnostics.single.message,
          contains('Governing policy: $governing.'),
        );
        row['expect'] = 'denied';
        row['reason'] = reason;
        await policy.writeAsString(
          '$_base'
          'external_dependencies: ${jsonEncode(rules)}\nexamples: [${jsonEncode(row)}]\n',
        );
        expect(
          (await loadPlan(
            RepositorySelection(root.path),
            formats: ProjectFormats([dartProjectFormat]),
            evaluateExamples: true,
          )).status,
          'ok',
        );
        row['reason'] = otherReason;
        await policy.writeAsString(
          '$_base'
          'external_dependencies: ${jsonEncode(rules)}\nexamples: [${jsonEncode(row)}]\n',
        );
        final wrongReason = await loadPlan(
          RepositorySelection(root.path),
          formats: ProjectFormats([dartProjectFormat]),
          evaluateExamples: true,
        );
        expect(wrongReason.diagnostics.single.code, 'POLICY_EXAMPLE_MISMATCH');
        expect(
          wrongReason.diagnostics.single.message,
          contains('actual denied/$reason'),
        );
      }
    }
  });
  test('named source ownership rejects excluded outside and unowned sources', () async {
    final root = await Directory.systemTemp.createTemp('archway-named-owner-');
    addTearDown(() => root.delete(recursive: true));
    final policy = File('${root.path}/architecture.yaml');
    for (final key in ['package:collection', 'dart:io']) {
      for (final (source, ownership) in [
        ('ui/excluded/a.dart', 'excluded'),
        ('outside/a.dart', 'outside_scope'),
        ('unowned/a.dart', 'unowned'),
        ('ui/future.dart', 'owned'),
      ]) {
        await policy.writeAsString(
          '$_base'
          'external_dependencies: ${jsonEncode({
            'modules': {
              'UI': {
                'deny': [key],
              },
            },
          })}\nexamples: [{from: $source, to: {dependency: "$key"}, expect: denied}]\n',
        );
        final loaded = await loadPlan(
          RepositorySelection(root.path),
          formats: ProjectFormats([dartProjectFormat]),
          evaluateExamples: true,
        );
        expect(loaded.status, ownership == 'owned' ? 'ok' : 'invalid_policy');
        if (ownership != 'owned') {
          expect(loaded.diagnostics.single.code, 'POLICY_EXAMPLE_UNEVALUABLE');
          expect(loaded.diagnostics.single.rulePointer, '/examples/0');
          expect(
            loaded.diagnostics.single.message,
            contains('actual undetermined/ownership_unknown'),
          );
          expect(
            loaded.diagnostics.single.message,
            contains('from $source: $ownership'),
          );
        }
      }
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
          formats: ProjectFormats([dartProjectFormat]),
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
      final error = layerFailure.diagnostics.single;
      expect(error.code, 'POLICY_ALLOW_DENIED_BY_LAYER');
      expect(error.rulePointer, '/nodes/0/allows/0');
      expect(error.message, contains('/subsystems/0/layers'));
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
          formats: ProjectFormats([dartProjectFormat]),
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
            formats: ProjectFormats([dartProjectFormat]),
            evaluateExamples: true,
          )).status,
          'ok',
        );
      }
    }
  });
}

ProjectFormat _configured(String key, {bool extended = false}) => ProjectFormat(
  adapterId: 'fixture',
  adapterLabel: 'Fixture',
  sourceExtensions: {'.unit'},
  supportsTypeOnly: true,
  mainManifestBasename: 'fixture.json',
  configField: key,
  declarationSections: {},
  nativeNames: extended
      ? NativeNameAlphabet(
          starters: 'aA1-'.split(''),
          continuations: 'aA1-.'.split(''),
          allowsScopes: true,
        )
      : dartProjectFormat.nativeNames,
  packageNamespace: 'unit',
  additionalUseNamespaces: {},
  specifierComparison: SpecifierComparison.literal,
);

// Keep the valid policy, each one-field mutation and the original pointer
// together at loadPlan. Separate helpers would hide the contrasting domains.
// ignore: source-lines-of-code, halstead-volume, maintainability-index
void _formatTests() {
  test('config field cannot shadow project fields or escape token syntax', () {
    for (final key in [
      'id',
      'adapter',
      'package_roots',
      '',
      '1config',
      'cfg-file',
      'Config',
      '_cfg',
    ]) {
      expect(() => _configured(key), throwsArgumentError, reason: key);
    }
  });
  test('only a parsed root version selects the extended generation', () async {
    for (final (source, expected) in [
      ('version: 5\nunknown: true', true),
      ('version: 5\nversion: 5', false),
      ('version: 5\n[', false),
      ('nested: {version: 5}', false),
      ('version: "5"', false),
      ('version: 6', false),
    ]) {
      final result = await _readFormat(source);
      expect(result.status, 'invalid_policy');
      expect(result.usesV5, expected, reason: source);
    }
  });
  test(
    'project configuration binds only its declared repository file',
    () async {
      final source = _base
          .replaceFirst('version: 4', 'version: 5')
          .replaceFirst(
            'adapter: dart',
            'adapter: fixture, cfg_1: ./a/../config.json',
          );
      final loaded = await _readFormat(source);
      expect(loaded.status, 'ok');
      expect(loaded.usesV5, isTrue);
      expect(loaded.plan?.projectsById['app']?.configFile, 'config.json');
      for (final (bad, pointer) in [
        (source.replaceFirst(', cfg_1: ./a/../config.json', ''), 'cfg_1'),
        (source.replaceFirst('./a/../config.json', '../config.json'), 'cfg_1'),
        (source.replaceFirst('./a/../config.json', 'config/'), 'cfg_1'),
        (source.replaceFirst('fixture', 'dart'), 'cfg_1'),
        (source.replaceFirst('cfg_1', 'other'), 'other'),
      ]) {
        final invalid = await _readFormat(bad);
        expect(
          invalid.diagnostics.single.rulePointer,
          '/projects/0/$pointer',
          reason: bad,
        );
        expect(invalid.usesV5, isTrue);
      }
    },
  );
  test('only extended names pass their own named selector domain', () async {
    final source = _base
        .replaceFirst('version: 4', 'version: 5')
        .replaceFirst('adapter: dart', 'adapter: fixture, cfg_1: cfg');
    for (final key in [
      'unit:1a.a',
      'unit:-a',
      'unit:@1a/-a.a',
      'unit:.a',
      'unit:a/a',
      'package:1a',
      'package:-a',
      'package:a.a',
      'package:a',
    ]) {
      final policy = key.startsWith('unit:') ? source : _base;
      final result = await _readFormat(
        '${policy}examples: [{from: ui/a.unit, to: {dependency: "$key"}, expect: allowed}]',
        extended: true,
      );
      if ([
        'unit:1a.a',
        'unit:-a',
        'unit:@1a/-a.a',
        'package:a',
      ].contains(key)) {
        expect(result.status, 'ok', reason: key);
      } else {
        expect(
          result.diagnostics.single.rulePointer,
          '/examples/0/to/dependency',
          reason: key,
        );
      }
    }
  });
}

Future<PlanLoad> _readFormat(
  String source, {
  bool extended = false,
  bool examples = false,
}) async {
  final root = await Directory.systemTemp.createTemp('archway-formats-');
  addTearDown(() => root.delete(recursive: true));
  await File('${root.path}/architecture.yaml').writeAsString(source);
  return loadPlan(
    RepositorySelection(root.path),
    formats: ProjectFormats([
      dartProjectFormat,
      _configured('cfg_1', extended: extended),
    ]),
    allowV5: true,
    evaluateExamples: examples,
  );
}

final _dartOnly = _base.replaceFirst('version: 4', 'version: 5');
final _mixed = _dartOnly.replaceFirst(
  'package_roots: [./]}]',
  'package_roots: [./]}, {id: web, adapter: fixture, cfg_1: cfg, package_roots: [./]}]',
);
const _types = '''
forbidden_dependencies:
  types: {from: [{module: UI}], to: [{module: Billing}, {dependency: package:river}], type_only: true}
''';

void _kindTests() {
  _actualKinds();
  _plannedKinds();
  _pinnedReasons();
  test('v5 alone admits boolean type_only filters', () async {
    const rule = '''
forbidden_dependencies:
  types: {from: [{module: UI}], to: [{module: Billing}], type_only: true}
''';
    final source = _base.replaceFirst('version: 4', 'version: 5') + rule;
    for (final invalid in [
      _base + rule,
      source.replaceFirst('true', '"true"'),
      source.replaceFirst('true', 'null'),
    ]) {
      expect(
        (await _readFormat(invalid)).diagnostics.single.rulePointer,
        '/forbidden_dependencies/types/type_only',
      );
    }
    expect((await _readFormat(source)).status, 'ok');
  });
}

// One paired truth table checks literal ordering and demand with and without entry proof.
// ignore: source-lines-of-code, halstead-volume
void _actualKinds() {
  for (final (typeOnly, expected, pending) in [
    (true, ['types', 'both'], true),
    (false, ['both', 'runtime'], false),
  ]) {
    test(
      'actual use kind $typeOnly selects ordered matches and entry demand',
      () async {
        final plan =
            (await _readFormat('''$_mixed$_types
  except: {from: [{module: UI}], to: [{module: Billing}, {dependency: package:river, target_file: hidden}], except_from: [{path: ui/a.unit}]}
  both: {from: [{module: UI}], to: [{module: Billing}, {dependency: package:river}]}
  runtime: {from: [{module: UI}], to: [{module: Billing}, {dependency: package:river}], type_only: false}
  hidden: {from: [{module: UI}], to: [{dependency: package:river, target_file: hidden}], type_only: true}
  value: {from: [{module: UI}], to: [{dependency: package:value, target_file: hidden}], type_only: false}
  any: {from: [{module: UI}], to: [{dependency: package:any, target_file: hidden}]}
''')).plan ??
            fail('Expected an admitted v5 policy.');
        const path = 'ui/a.unit';
        final local = plan.directLocalMatches(
          path,
          'billing/api.dart',
          typeOnly: typeOnly,
        );
        List<Object> named(String key) {
          final missing = plan.directNamedMatches(path, (
            key: key,
            entry: null,
          ), typeOnly: typeOnly);
          final known = plan.directNamedMatches(path, (
            key: key,
            entry: 'hidden',
          ), typeOnly: typeOnly);
          return [
            missing.rules.map((r) => r.id),
            missing.needsEntry,
            known.rules.map((r) => r.id),
            known.needsEntry,
          ];
        }

        final river = [...expected, if (typeOnly) 'hidden'];
        final value = [if (!typeOnly) 'value'];
        const empty = <String>[];
        expect(
          [
            local.rules.map((r) => r.id),
            named('package:river'),
            named('package:value'),
            named('package:any'),
          ],
          [
            expected,
            [expected, pending, river, false],
            [empty, !typeOnly, value, false],
            [
              empty,
              true,
              ['any'],
              false,
            ],
          ],
        );
      },
    );
  }
}

const _deny = 'external_dependencies: {modules: {UI: {deny: [package:river]}}}';
// Compare both Plan projections against the same independently worked cases.
// ignore: source-lines-of-code, halstead-volume
void _plannedKinds() {
  const pending = '''
forbidden_dependencies:
  entry: {from: [{module: UI}], to: [{dependency: package:river, target_file: hidden}], type_only: true}
''';
  const specifier =
      'external_dependencies: {modules: {UI: {entrypoints: {package:river: {specifiers: {deny: [blocked]}}}}}}';
  const split = '''$_types
  runtime: {from: [{module: UI}], to: [{module: Billing}, {dependency: package:river}], type_only: false}
''';
  const unknown = 'undetermined/use_kind_unknown';
  const allowed = 'allowed/declared_allow';
  const denied = 'denied/not_allowed';
  const unrestricted = 'allowed/external_unrestricted';
  for (final (source, policy, path, named) in [
    ('ui/a.unit', '$_mixed$_types', unknown, unknown),
    ('ui/missing', '$_mixed$_types', unknown, unknown),
    ('ui/missing', '$_dartOnly$_types', allowed, unrestricted),
    ('ui/a.dart', '$_mixed$_types', allowed, unrestricted),
    ('ui/a.unit', '$_mixed$split', denied, denied),
    ('ui/a.unit', '$_mixed$pending$specifier', allowed, unknown),
    ('ui/a.unit', '$_mixed$pending$_deny', allowed, 'denied/external_denied'),
  ]) {
    test('possible kinds for $source yield $path and $named', () async {
      final plan =
          (await _readFormat(policy)).plan ??
          fail('Expected an admitted v5 policy.');
      final local = plan.pathPermission(source, 'billing/api.dart');
      final external = plan.namedPermission(source, 'package:river');
      expect(
        [
          _projection(local.decision, local.priorityUnknown),
          _projection(external.decision, external.priorityUnknown),
        ],
        [
          (path, null, false),
          if (named == 'denied/external_denied')
            (named, '/external_dependencies/modules/UI/deny/0', true)
          else
            (named, null, false),
        ],
      );
      if (named == 'denied/external_denied') {
        final dart = plan.namedPermission('ui/app.dart', 'package:river');
        expect(dart.priorityUnknown, false);
      }
      expect(
        plan.pathPermission(source, 'unowned/missing').decision.reason,
        'ownership_unknown',
      );
      expect(
        plan
            .namedPermission('unowned/missing', 'package:river')
            .decision
            .reason,
        'ownership_unknown',
      );
    });
  }
}

void _pinnedReasons() {
  test('different denial reasons clear both pointers and make pinned examples unevaluable', () async {
    final source = '$_mixed$_types$_deny\n';
    final plan =
        (await _readFormat(source)).plan ??
        fail('Expected an admitted v5 policy.');
    final local = plan.pathPermission('ui/a.unit', 'billing/private.dart');
    final named = plan.namedPermission('ui/a.unit', 'package:river');
    final loaded = await _readFormat('''${source}examples:
  - {from: ui/a.unit, to: {path: billing/private.dart}, expect: denied}
  - {from: ui/a.unit, to: {dependency: package:river}, expect: denied}
  - {from: ui/a.unit, to: {path: billing/private.dart}, expect: denied, reason: not_allowed}
  - {from: ui/a.unit, to: {dependency: package:river}, expect: denied, reason: not_allowed}
  - {from: ui/a.unit, to: {path: billing/api.dart}, expect: denied}
''', examples: true);
    expect(
      [
        _projection(local.decision, local.priorityUnknown),
        _projection(named.decision, named.priorityUnknown),
        ...loaded.diagnostics.map((d) => (d.code, d.rulePointer)),
      ],
      [
        ('denied/not_allowed', null, true),
        ('denied/not_allowed', null, true),
        for (final i in [2, 3, 4])
          ('POLICY_EXAMPLE_UNEVALUABLE', '/examples/$i'),
      ],
    );
  });
}

(String, String?, bool) _projection(
  PolicyDecision decision,
  bool priorityUnknown,
) => (
  '${decision.decision}/${decision.reason}',
  decision.rulePointer,
  priorityUnknown,
);
