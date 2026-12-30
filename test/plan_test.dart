// Explicit composition and direct owning seams require these imports; a barrel would obscure dependency direction.
// ignore_for_file: number-of-imports

import 'package:archway/src/core/plan/project_format.dart';
import 'package:archway/src/adapters/dart/project_format.dart';
// Native policy bytes, typed streams and cancellation require the Dart I/O,
// async, conversion and byte APIs. Crypto supplies independent policy hashes
// alongside the test API at the Plan loading boundary.
// ignore_for_file: number-of-external-imports

import 'dart:async';
import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:archway/src/core/plan/policy_definition.dart';
import 'package:archway/src/core/plan/plan.dart';
import 'package:archway/src/policy_loading/policy_loader.dart';
import 'package:test/test.dart';

import '../contracts/json/entrypoint_oracle.dart' as reference;

// Independent callbacks isolate policy bytes, I/O overrides and teardown while
// checking immutable publication, permissions, original diagnostics and hashes.
// Cancellation cases protect the same Plan loading and publication boundary.
// ignore: source-lines-of-code, halstead-volume, maximum-nesting-level, cyclomatic-complexity, maintainability-index
void main() {
  test('named local reachability admits closed immutable YAML rules', () async {
    final root = await Directory.systemTemp.createTemp('archway-reach-policy-');
    addTearDown(() => root.delete(recursive: true));
    const base =
        'version: 5\nprojects: [{id: app, adapter: dart, package_roots: [./]}]\nscope: []\nexclude: []\nnodes: []\nsubsystems: []\n';
    const valid =
        'forbidden_reachability:\n  UI_Data:\n    from: [{path: "a/"}]\n    to: [{path: "b/file.dart"}]\n    ignore_edges: [{from: "a/one.dart", to: {path: "b/file.dart"}}, {from: \'a\\one.dart\', to: {path: "b/file.dart"}}]\n';
    final file = File('${root.path}/architecture.yaml');
    await file.writeAsString('$base$valid');
    final loaded = await loadPlan(
      RepositorySelection(root.path),
      formats: ProjectFormats([dartProjectFormat]),
    );
    expect(loaded.status, 'ok');
    final plan = loaded.plan ?? fail('Expected admitted reachability Plan.');
    expect(plan.forbiddenReachability.single.id, 'UI_Data');
    expect(plan.forbiddenReachability.single.matchesSource('a/one.dart'), true);
    expect(() => plan.forbiddenReachability.clear(), throwsUnsupportedError);
    expect(
      () => plan.forbiddenReachability.single.from.clear(),
      throwsUnsupportedError,
    );
    await file.writeAsString('${base}forbidden_reachability: {}\n');
    expect(
      plan.forbiddenReachability.single.matchesTarget('b/file.dart'),
      true,
    );
    final fresh = await loadPlan(
      RepositorySelection(root.path),
      formats: ProjectFormats([dartProjectFormat]),
    );
    expect(
      (fresh.plan ?? fail('Expected fresh Plan.')).forbiddenReachability,
      isEmpty,
    );
    await file.writeAsString(
      '${base}forbidden_reachability: {named: {from: [{path: a/}], to: [{dependency: "dart:io"}], ignore_edges: [{from: a/one.dart, to: {dependency: "dart:io", uri: "dart:io/io.dart"}}]}}\n',
    );
    final named = await loadPlan(
      RepositorySelection(root.path),
      formats: ProjectFormats([dartProjectFormat]),
    );
    expect(named.status, 'ok');
    for (final (value, pointer) in <(String, String)>[
      (
        '{ban: {from: [{dependency: "dart:io"}], to: [{path: b/}]}}',
        '/ban/from/0/dependency',
      ),
      (
        '{ban: {from: [{path: a/}], to: [{path: b/}], ignore_edges: [{from: a/file.dart, to: {dependency: "dart:io", uri: "relative.dart"}}]}}',
        '/ban/ignore_edges/0/to/uri',
      ),
      (
        '{ban: {from: [{path: a/}], to: [{path: b/}], ignore_edges: [{from: a/file.dart, to: {dependency: "dart:io", uri: "dart:bad%Q0"}}]}}',
        '/ban/ignore_edges/0/to/uri',
      ),
      (
        '{ban: {from: [{path: a/}], to: [{path: b/}], ignore_edges: [{from: a/file.dart, to: {dependency: "other:io", uri: "dart:io"}}]}}',
        '/ban/ignore_edges/0/to/dependency',
      ),
      ('null', ''),
      ('[]', ''),
      ('{1bad: {from: [{path: a/}], to: [{path: b/}]}}', '/1bad'),
      ('{ban: {from: [], to: [{path: b/}]}}', '/ban/from'),
      ('{ban: {from: [{path: a/}], to: null}}', '/ban/to'),
      (
        '{ban: {from: [{path: a/}], to: [{path: "b/a**.dart"}]}}',
        '/ban/to/0/path',
      ),
      ('{ban: {from: [{module: a}], to: [{path: b/}]}}', '/ban/from/0/module'),
      (
        '{ban: {from: [{path: a/, module: a}], to: [{path: b/}]}}',
        '/ban/from/0/module',
      ),
      (
        '{ban: {from: [{path: a/}], to: [{dependency: "other:io"}]}}',
        '/ban/to/0/dependency',
      ),
      (
        '{ban: {from: [{path: a/}], to: [{path: b/}], ignore_edges: null}}',
        '/ban/ignore_edges',
      ),
      (
        '{ban: {from: [{path: a/}], to: [{path: b/}], ignore_edges: [{from: a/, to: {path: b/file.dart}}]}}',
        '/ban/ignore_edges/0/from',
      ),
      (
        '{ban: {from: [{path: a/}], to: [{path: b/}], ignore_edges: [{from: a/file.dart, to: {path: b/}}]}}',
        '/ban/ignore_edges/0/to/path',
      ),
      (
        '{ban: {from: [{path: a/}], to: [{path: b/}], ignore_edges: [{from: a/file.dart, to: {dependency: dart}}]}}',
        '/ban/ignore_edges/0/to/uri',
      ),
      (
        '{ban: {from: [{path: a/}], to: [{path: b/}], extra: true}}',
        '/ban/extra',
      ),
    ]) {
      await file.writeAsString('${base}forbidden_reachability: $value\n');
      final rejected = await loadPlan(
        RepositorySelection(root.path),
        formats: ProjectFormats([dartProjectFormat]),
      );
      expect(rejected.status, 'invalid_policy', reason: value);
      expect(rejected.plan, isNull);
      expect(
        rejected.diagnostics.single.rulePointer,
        '/forbidden_reachability$pointer',
        reason: value,
      );
    }
  });
  test(
    'structural reachability validates declared kinds at original pointers',
    () async {
      final policy = <String, Object?>{
        'version': 5,
        'projects': [
          {
            'id': 'app',
            'adapter': 'dart',
            'package_roots': ['./'],
          },
        ],
        'scope': ['./'],
        'exclude': [],
        'nodes': [
          {
            'id': 'z',
            'responsibility': 'Z',
            'owns': ['z/'],
            'allows': <String>[],
            'public': <String>[],
            'parent': 'inner',
          },
          {
            'id': 'a',
            'responsibility': 'A',
            'owns': ['a/'],
            'allows': <String>[],
            'public': <String>[],
          },
        ],
        'subsystems': [
          {'id': 'outer', 'responsibility': 'Outer'},
          {'id': 'inner', 'responsibility': 'Inner', 'parent': 'outer'},
        ],
        'forbidden_reachability': <String, Object?>{
          'groups': {
            'from': [
              {'module': 'z'},
              {'subsystem': 'outer'},
            ],
            'to': [
              {'module': 'a'},
            ],
          },
        },
      };
      expect(
        (await loadPolicy(policy, format: dartProjectFormat)).status,
        'ok',
      );
      for (final (selector, pointer) in <(Object?, String)>[
        ({'module': 'outer'}, '/module'),
        ({'module': 'missing'}, '/module'),
        ({'subsystem': 'z'}, '/subsystem'),
        ({'subsystem': 'missing'}, '/subsystem'),
        ({'module': null}, '/module'),
        ({'subsystem': 3}, '/subsystem'),
        ({'module': 'z', 'path': 'z/'}, '/path'),
        ({'unknown': 'z'}, '/unknown'),
        ({}, ''),
      ]) {
        (policy['forbidden_reachability'] as Map)['groups'] = {
          'from': [
            {'path': 'a/'},
            selector,
          ],
          'to': [
            {'path': 'z/'},
          ],
        };
        final rejected = await loadPolicy(policy, format: dartProjectFormat);
        expect(rejected.status, 'invalid_policy', reason: '$selector');
        expect(
          rejected.diagnostics.single.rulePointer,
          '/forbidden_reachability/groups/from/1$pointer',
          reason: '$selector',
        );
      }
    },
  );
  test(
    'reachability glob selectors match bounded canonical component paths',
    () async {
      final policy = <String, Object?>{
        'version': 5,
        'projects': [
          {
            'id': 'app',
            'adapter': 'dart',
            'package_roots': ['./'],
          },
        ],
        'scope': [],
        'exclude': [],
        'nodes': [],
        'subsystems': [],
        'forbidden_reachability': <String, Object?>{},
      };
      for (final (pattern, selected, rejected)
          in <(String, List<String>, List<String>)>[
            (
              'lib/*.dart',
              ['lib/a.dart', 'lib/.dart'],
              ['lib/deep/a.dart', 'other/a.dart', 'lib/A.DART'],
            ),
            (
              '**/a.unit',
              ['a.unit', 'x/a.unit', 'x/y/a.unit'],
              ['a.unit/x', 'x/b.unit'],
            ),
            (
              'lib/**/a.unit',
              ['lib/a.unit', 'lib/x/a.unit', 'lib/x/y/a.unit'],
              ['lib/a.unit/x', 'Lib/a.unit'],
            ),
            (
              'lib/**',
              ['lib/a.unit', 'lib/x/a.unit'],
              ['library/a.unit', 'x/lib/a.unit'],
            ),
            ('a/[ab].unit', ['a/[ab].unit'], ['a/a.unit', 'a/b.unit']),
            ('a/[id]/*.unit', ['a/[id]/x.unit'], ['a/i/x.unit']),
            ('**', ['a.unit', 'x/y.unit'], []),
            (
              'l*e/a*b*c.unit',
              ['line/abc.unit', 'le/axbyc.unit'],
              ['line/a/bc.unit', 'line/ab.unit'],
            ),
            (
              r'café\**\*.unit',
              ['café/a.unit', 'café/x/a.unit'],
              ['cafe/a.unit'],
            ),
          ]) {
        (policy['forbidden_reachability'] as Map)['glob'] = {
          'from': [
            {'path': pattern},
          ],
          'to': [
            {'path': pattern},
          ],
        };
        final loaded = await loadPolicy(policy, format: dartProjectFormat);
        expect(loaded.status, 'ok', reason: pattern);
        final rule = (loaded.plan ?? fail('Expected admitted glob Plan.'))
            .forbiddenReachability
            .single;
        for (final path in selected) {
          expect(
            rule.matchesSource(path),
            true,
            reason: '$pattern selects $path',
          );
          expect(
            rule.matchesTarget(path),
            true,
            reason: '$pattern selects $path',
          );
        }
        for (final path in rejected) {
          expect(
            rule.matchesTarget(path),
            false,
            reason: '$pattern rejects $path',
          );
        }
      }
      for (final pattern in [
        'a/**b',
        'a/b**',
        'a/***',
        'a//*.unit',
        './*.unit',
        'a/../*.unit',
        '/**',
        'a/*/',
        'a/?.unit',
        'a/{b,c}.unit',
        'a/CON.*',
        'a/*.',
        'a/* ',
        'C:/*.unit',
      ]) {
        (policy['forbidden_reachability'] as Map)['glob'] = {
          'from': [
            {'path': 'a/'},
          ],
          'to': [
            {'path': pattern},
          ],
        };
        final loaded = await loadPolicy(policy, format: dartProjectFormat);
        expect(loaded.status, 'invalid_policy', reason: pattern);
        expect(
          loaded.diagnostics.single.rulePointer,
          '/forbidden_reachability/glob/to/0/path',
          reason: pattern,
        );
      }
    },
  );
  test('file cycle setting admits only literal optional Booleans', () async {
    final root = await Directory.systemTemp.createTemp('archway-file-setting-');
    addTearDown(() => root.delete(recursive: true));
    for (final (setting, accepted, pointer) in [
      ('', true, null),
      ('intra_module_file_cycles: false', true, null),
      ('intra_module_file_cycles: true', true, null),
      ('intra_module_file_cycles: null', false, '/intra_module_file_cycles'),
      ('intra_module_file_cycles: "true"', false, '/intra_module_file_cycles'),
      ('intra_module_file_cycles: 1', false, '/intra_module_file_cycles'),
      ('file_cycles: true', false, '/file_cycles'),
    ]) {
      await File('${root.path}/architecture.yaml').writeAsString(
        'version: 5\nprojects: [{id: app, adapter: dart, package_roots: [./]}]\nscope: []\nexclude: []\nnodes: []\nsubsystems: []\n$setting\n',
      );
      final loaded = await loadPlan(
        RepositorySelection(root.path),
        formats: ProjectFormats([dartProjectFormat]),
      );
      expect(
        loaded.status,
        accepted ? 'ok' : 'invalid_policy',
        reason: setting,
      );
      if (!accepted) {
        expect(loaded.diagnostics.single.code, 'POLICY_SCHEMA_INVALID');
        expect(loaded.diagnostics.single.rulePointer, pointer);
      }
    }
  });
  test('bounded discovery references resolve before acquisition', () async {
    final profile = <String, Object?>{
      'project': 'app',
      'bindings': ['./', 'packages/a/'],
      'scope': ['./'],
      'exclude': ['vendor/'],
      'source_roots': ['lib/'],
      'membership': <String, Object?>{},
    };
    final required = <String, Object?>{
      'project': 'app',
      'root': 'packages/a/',
      'path': 'LICENSE',
    };
    final forbidden = <String, Object?>{
      'profile': 'workspace',
      'select': [
        <String, Object?>{
          'kind': 'source',
          'root': 'packages/a/',
          'owner': 'app',
          'path': {
            'prefix': 'packages/a/',
            'immediate_tokens': ['blocked'],
            'suffix': '.dart',
          },
        },
      ],
      'exempt': ['packages/a/blocked/allowed.dart'],
    };
    final policy = <String, Object?>{
      'version': 5,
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
          'id': 'app',
          'responsibility': 'App',
          'owns': <Object?>[],
          'allows': <Object?>[],
          'public': <Object?>[],
          'contracts': ['missing-proof.md'],
        },
      ],
      'subsystems': <Object?>[],
      'external_dependencies': {
        'packages': [
          {'project': 'app', 'root': './'},
          {'project': 'app', 'root': 'packages/a/'},
        ],
      },
      'structure': {
        'discovery': {'workspace': profile},
        'required_files': [required],
        'forbidden_paths': [forbidden],
      },
    };
    final loaded = await loadPolicy(policy, format: dartProjectFormat);
    expect(loaded.status, 'ok');
    final plan = loaded.plan ?? fail('Expected required-file Plan.');
    final paths = plan.structure.forbiddenPaths;
    expect(paths.single.profile, same(plan.structure.discovery['workspace']));
    expect(() => paths.clear(), throwsUnsupportedError);
    expect(() => paths.single.select.clear(), throwsUnsupportedError);
    expect(() => paths.single.exempt.clear(), throwsUnsupportedError);
    final predicate =
        paths.single.select.single.path ??
        fail('Expected finite path predicate.');
    expect(() => predicate.immediateTokens.clear(), throwsUnsupportedError);
    final rules = plan.structure.requiredFiles;
    expect(identical(rules.single.project, plan.projects.single), isTrue);
    expect(() => rules.clear(), throwsUnsupportedError);
    final branch = (forbidden['select'] as List).single as Map<String, Object?>;
    for (final (key, value, pointer) in <(String, Object?, String)>[
      ('owner', 'missing', '/owner'),
      ('root', 'missing/', '/root'),
      ('route', 'missing', '/route'),
      ('placement', '/not/an/original/row', '/placement'),
      ('occupied', true, '/occupied'),
      ('required', true, '/required'),
    ]) {
      final original = Map<String, Object?>.of(branch);
      branch[key] = value;
      final invalid = await loadPolicy(policy, format: dartProjectFormat);
      expect(invalid.status, 'invalid_policy');
      expect(
        invalid.diagnostics.single.rulePointer,
        '/structure/forbidden_paths/0/select/0$pointer',
      );
      branch
        ..clear()
        ..addAll(original);
    }
    forbidden['profile'] = 'missing';
    final unknownProfile = await loadPolicy(policy, format: dartProjectFormat);
    expect(
      unknownProfile.diagnostics.single.rulePointer,
      '/structure/forbidden_paths/0/profile',
    );
    forbidden['profile'] = 'workspace';
    expect(predicate.immediateTokens, {'blocked'});
    for (final (patch, pointer) in <(Map<String, Object?>, String)>[
      ({'project': 'missing'}, '/project'),
      ({'root': 'missing/'}, '/root'),
      ({'owner': 'missing'}, '/owner'),
      ({'public': true}, '/owner'),
      ({'path': null, 'template': '{coordinate}'}, '/template'),
      (
        {
          'when': {
            'has_current_owned_source': {'profile': 'missing', 'owner': 'app'},
          },
        },
        '/when/has_current_owned_source/profile',
      ),
      (
        {
          'when': {
            'has_current_owned_source': {
              'profile': 'workspace',
              'owner': 'missing',
            },
          },
        },
        '/when/has_current_owned_source/owner',
      ),
    ]) {
      final original = Map<String, Object?>.of(required);
      required.addAll(patch);
      required.removeWhere((key, value) => value == null);
      final invalid = await loadPolicy(policy, format: dartProjectFormat);
      expect(invalid.status, 'invalid_policy', reason: '$patch');
      expect(
        invalid.diagnostics.single.rulePointer,
        '/structure/required_files/0$pointer',
      );
      required
        ..clear()
        ..addAll(original);
    }

    for (final (key, value, pointer) in <(String, Object?, String)>[
      ('project', 'missing', '/project'),
      ('bindings', ['missing/'], '/bindings/0'),
      ('scope', ['exact.dart'], '/scope/0'),
      ('source_roots', <Object?>[], '/source_roots'),
      ('extra', true, '/extra'),
    ]) {
      final old = profile[key];
      profile[key] = value;
      final attempts = <String>[];
      final native = _NativeFiles();
      final invalid = await IOOverrides.runZoned(
        () => loadPolicy(policy, format: dartProjectFormat),
        createFile: (path) => path.endsWith('/missing-proof.md')
            ? _ContractProbeFile(() => attempts.add(path))
            : native.createFile(path),
      );
      expect(invalid.status, 'invalid_policy');
      expect(attempts, isEmpty);
      expect(
        invalid.diagnostics.single.rulePointer,
        '/structure/discovery/workspace$pointer',
      );
      old == null ? profile.remove(key) : profile[key] = old;
    }
  });
  test('selected occupancy admits exact references and reject exact bad references', () async {
    final policy = <String, Object?>{
      'version': 5,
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
          'id': 'app',
          'responsibility': 'App',
          'owns': ['lib/'],
          'allows': <Object?>[],
          'public': <Object?>[],
        },
      ],
      'subsystems': <Object?>[],
      'structure': {
        'occupancy': {
          'nodes': ['app', 'app'],
          'owns': ['app', 'app'],
        },
      },
    };
    final loaded = await loadPolicy(policy, format: dartProjectFormat);
    expect(loaded.status, 'ok');
    policy['structure'] = {
      'occupancy': {
        'nodes': ['missing'],
      },
    };
    final invalid = await loadPolicy(policy, format: dartProjectFormat);
    expect(invalid.status, 'invalid_policy');
    expect(invalid.diagnostics.single.code, 'UNKNOWN_NODE_ID');
    expect(
      invalid.diagnostics.single.rulePointer,
      '/structure/occupancy/nodes/0',
    );
    policy['structure'] = {
      'occupancy': {'extra': true},
    };
    final unknown = await loadPolicy(policy, format: dartProjectFormat);
    expect(
      unknown.diagnostics.single.rulePointer,
      '/structure/occupancy/extra',
    );
  });
  test(
    'exact main override name rules are admitted before acquisition',
    () async {
      final policy = <String, Object?>{
        'version': 5,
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
        'subsystems': <Object?>[],
        'external_dependencies': {
          'packages': [
            {
              'project': 'app',
              'root': './',
              'dependency_overrides': {
                'deny': ['blocked', 'blocked'],
              },
            },
          ],
        },
      };
      final loaded = await loadPolicy(policy, format: dartProjectFormat);
      expect(loaded.status, 'ok');
      final plan = loaded.plan ?? fail('Expected immutable Plan.');
      expect(
        plan
            .declarationPermission(
              'app',
              './',
              'dependency_overrides',
              'blocked',
            )
            .rulePointer,
        '/external_dependencies/packages/0/dependency_overrides/deny/0',
      );
      expect(
        plan
            .declarationPermission('app', './', 'dependency_overrides', 'other')
            .decision,
        'allowed',
      );
    },
  );
  test(
    'static manifest roles use only scope-aware modules before any acquisition',
    () async {
      final native = _NativeFiles();
      for (final (owner, scope, exclude, requiredNames, pointer)
          in <(String?, List<String>, List<String>, List<String>, String?)>[
            (null, ['packages/'], [], ['http'], null),
            ('app', [], [], ['http'], null),
            ('app', ['packages/'], ['packages/'], ['http'], null),
            (null, [], [], [], null),
            (
              null,
              ['packages/'],
              ['packages/'],
              ['http'],
              'dependencies/required/0',
            ),
            (null, [], [], ['http'], 'dependencies/required/0'),
            ('other', ['packages/'], [], ['http'], 'owner'),
            ('missing', [], [], [], 'owner'),
            ('group', [], [], [], 'owner'),
          ]) {
        final attempts = <String>[];
        final policy = <String, Object?>{
          'version': 5,
          'projects': [
            {
              'id': 'p',
              'adapter': 'dart',
              'package_roots': ['./'],
            },
          ],
          'scope': scope,
          'exclude': exclude,
          'nodes': [
            {
              'id': 'app',
              'responsibility': 'App',
              'owns': ['packages/'],
              'allows': <Object?>[],
              'public': <Object?>[],
            },
            {
              'id': 'other',
              'responsibility': 'Other',
              'owns': ['other/'],
              'allows': <Object?>[],
              'public': <Object?>[],
            },
          ],
          'subsystems': [
            {'id': 'group', 'responsibility': 'Group'},
          ],
          'external_dependencies': {
            'packages': [
              {
                'project': 'p',
                'root': 'packages/',
                'owner': ?owner,
                'dependencies': {'required': requiredNames},
              },
            ],
          },
        };
        final loaded = await IOOverrides.runZoned(
          () => loadPolicy(policy, format: dartProjectFormat),
          createFile: (path) {
            if (!path.endsWith('/architecture.yaml')) attempts.add(path);
            return native.createFile(path);
          },
        );
        expect(
          loaded.status,
          pointer == null ? 'ok' : 'invalid_policy',
          reason: '$owner $scope $exclude $requiredNames',
        );
        expect(attempts, isEmpty);
        expect(
          () => reference.validatePolicy(policy),
          pointer == null ? returnsNormally : throwsFormatException,
        );
        if (pointer != null) {
          expect(loaded.plan, isNull);
          expect(
            loaded.diagnostics.single.rulePointer,
            '/external_dependencies/packages/0/$pointer',
          );
        }
      }
    },
  );
  test('path references normalize immutably and reject invalid refs before acquisition', () async {
    final roots = {('p', 'target/'): '/constraints/core/roots/0'};
    final snapshot = DependencyPathConstraint(
      '/constraints/core',
      roots,
      'lib/api.dart',
    );
    roots.clear();
    expect(snapshot.roots, {('p', 'target/'): '/constraints/core/roots/0'});
    expect(() => snapshot.roots.clear(), throwsUnsupportedError);
    final native = _NativeFiles();
    for (final (project, root, role, entry, pointer)
        in <(String, String, String?, String, String?)>[
          ('p', 'target/./', 'app', 'lib/api.dart', null),
          ('missing', 'target/', 'app', 'lib/api.dart', '/roots/0/project'),
          ('q', 'target/', 'app', 'lib/api.dart', '/roots/0/root'),
          ('p', 'missing/', 'app', 'lib/api.dart', '/roots/0/root'),
          ('p', '../target/', 'app', 'lib/api.dart', '/roots/0/root'),
          ('p', 'target/', null, 'lib/api.dart', '/roots/0'),
          ('p', 'target/', 'app', 'lib/../api.dart', '/entrypoint'),
          ('p', 'target/', 'app', 'lib/', '/entrypoint'),
          ('p', 'target/', 'app', '../escape.api', '/entrypoint'),
        ]) {
      final policy = <String, Object?>{
        'version': 5,
        'subsystems': <Object?>[],
        'projects': [
          {
            'id': 'q',
            'adapter': 'dart',
            'package_roots': ['./'],
          },
          {
            'id': 'p',
            'adapter': 'dart',
            'package_roots': ['./'],
          },
        ],
        'scope': <String>[],
        'exclude': <String>[],
        'nodes': [
          {
            'id': 'app',
            'responsibility': 'App',
            'owns': <String>[],
            'public': <String>[],
            'allows': <String>[],
          },
        ],
        'external_dependencies': {
          'packages': [
            {
              'project': 'p',
              'root': 'selected/',
              'owner': 'app',
              'dependencies': {
                'constraints': {
                  'core': {
                    'source': 'path',
                    'roots': [
                      {'project': project, 'root': root},
                    ],
                    'entrypoint': entry,
                  },
                },
              },
            },
            {'project': 'p', 'root': 'target/', 'owner': ?role},
          ],
        },
      };
      final attempts = <String>[];
      final loaded = await IOOverrides.runZoned(
        () => loadPolicy(policy, format: dartProjectFormat),
        createFile: (path) {
          if (!path.endsWith('/architecture.yaml')) attempts.add(path);
          return native.createFile(path);
        },
      );
      expect(
        loaded.status,
        pointer == null ? 'ok' : 'invalid_policy',
        reason: root,
      );
      expect(attempts, isEmpty);
      expect(
        () => reference.validatePolicy(policy),
        pointer == null ? returnsNormally : throwsFormatException,
        reason: entry,
      );
      if (pointer != null) {
        expect(loaded.plan, isNull);
        expect(
          loaded.diagnostics.single.rulePointer,
          '/external_dependencies/packages/0/dependencies/constraints/core$pointer',
        );
      } else {
        final plan = loaded.plan ?? fail('Expected path Plan.');
        final constraint =
            plan.declarationConstraint(
              'p',
              'selected/',
              'dependencies',
              'core',
            ) ??
            fail('Expected normalized immutable path requirement.');
        expect(constraint.roots, {
          ('p', 'target/'): '/external_dependencies/packages/0/dependencies/constraints/core/roots/0',
        });
        expect(() => constraint.roots.clear(), throwsUnsupportedError);
        expect(
          () => plan.selectedDependencies('p').single.constraints.clear(),
          throwsUnsupportedError,
        );
        expect(constraint.entrypoint, 'lib/api.dart');
        final projected =
            plan
                .selectedDependencies('p')
                .single
                .constraints['dependencies']?['core'] ??
            fail('Expected acquisition semantics.');
        expect(projected.roots, {
          ('p', 'target/'): '/external_dependencies/packages/0/dependencies/constraints/core/roots/0',
        });
        expect(projected.entrypoint, 'lib/api.dart');
        expect(plan.selectedDependencies('p').single.root, 'selected/');
      }
    }
  });
  test('central references and required placement reject before publication without acquisition', () async {
    final native = _NativeFiles();
    for (final (references, role, required, pointer)
        in <(List<Object?>, String?, bool, String?)>[
          (
            [
              {'project': 'p', 'root': 'selected/./'},
              {'project': 'p', 'root': 'selected/'},
            ],
            'app',
            true,
            null,
          ),
          (
            [
              {'project': 'missing', 'root': 'selected/'},
            ],
            'app',
            false,
            '/external_dependencies/declarations/package:http/0/project',
          ),
          (
            [
              {'project': 'p', 'root': 'missing/'},
            ],
            'app',
            false,
            '/external_dependencies/declarations/package:http/0/root',
          ),
          (
            [
              {'project': 'p', 'root': 'selected/'},
            ],
            null,
            false,
            '/external_dependencies/declarations/package:http/0',
          ),
          (
            [],
            'app',
            true,
            '/external_dependencies/packages/0/dependencies/required/0',
          ),
        ]) {
      final policy = <String, Object?>{
        'version': 5,
        'projects': [
          {
            'id': 'p',
            'adapter': 'dart',
            'package_roots': ['./'],
          },
        ],
        'scope': [],
        'exclude': [],
        'nodes': [
          {
            'id': 'app',
            'responsibility': 'App',
            'owns': <Object?>[],
            'public': <Object?>[],
            'allows': <Object?>[],
          },
        ],
        'subsystems': [],
        'external_dependencies': {
          'declarations': {'package:http': references},
          'packages': [
            {
              'project': 'p',
              'root': 'selected/',
              'owner': ?role,
              if (required)
                'dependencies': {
                  'required': ['http', 'http'],
                },
            },
          ],
        },
      };
      final attempts = <String>[];
      final loaded = await IOOverrides.runZoned(
        () => loadPolicy(policy, format: dartProjectFormat),
        createFile: (path) {
          if (!path.endsWith('/architecture.yaml')) attempts.add(path);
          return native.createFile(path);
        },
      );
      expect(loaded.status, pointer == null ? 'ok' : 'invalid_policy');
      expect(attempts, isEmpty);
      expect(
        () => reference.validatePolicy(policy),
        pointer == null ? returnsNormally : throwsFormatException,
      );
      if (pointer != null) {
        expect(loaded.plan, isNull);
        expect(loaded.diagnostics.single.rulePointer, pointer);
      } else {
        expect(
          (loaded.plan ?? fail('Expected validated Plan.'))
              .declarationPermission(
                'p',
                'selected/',
                'dependency_overrides',
                'http',
              )
              .decision,
          'allowed',
        );
      }
    }
  });
  test('impossible required names reject their first original element before publication', () async {
    for (final section in ['dependencies', 'dev_dependencies']) {
      for (final rules in [
        {
          'required': ['http', 'http'],
          'deny': ['http'],
        },
        {
          'required': ['http'],
          'allow': <String>[],
        },
        {
          'required': ['safe', 'http', 'http'],
          'allow': ['safe'],
        },
      ]) {
        final policy = <String, Object?>{
          'version': 5,
          'projects': [
            {
              'id': 'p',
              'adapter': 'dart',
              'package_roots': ['./'],
            },
          ],
          'scope': <Object?>[],
          'exclude': <Object?>[],
          'nodes': [
            {
              'id': 'app',
              'responsibility': 'App',
              'owns': <Object?>[],
              'allows': <Object?>[],
              'public': <Object?>[],
            },
          ],
          'subsystems': <Object?>[],
          'external_dependencies': {
            'packages': [
              {'project': 'p', 'root': './', 'owner': 'app', section: rules},
            ],
          },
        };
        final loaded = await loadPolicy(policy, format: dartProjectFormat);
        expect(() => reference.validatePolicy(policy), throwsFormatException);
        expect(loaded.status, 'invalid_policy', reason: '$rules');
        expect(loaded.plan, isNull);
        expect(
          loaded.diagnostics.single.rulePointer,
          '/external_dependencies/packages/0/$section/required/${(rules['required'] as List).indexOf('http')}',
        );
      }
    }
  });
  test('explicit package bindings normalize within their named inclusion roots before acquisition', () async {
    for (final (bindings, pointer, code) in <(List<Object?>, String?, String?)>[
      (
        [
          {
            'project': 'a',
            'root': 'packages/nested/./',
            'dependencies': <String, Object?>{},
          },
        ],
        null,
        null,
      ),
      (
        [
          {
            'project': 'a',
            'root': 'packages/',
            'dependencies': <String, Object?>{},
          },
        ],
        null,
        null,
      ),
      (
        [
          {
            'project': 'a',
            'root': 'packages/alias/',
            'dependencies': <String, Object?>{},
          },
          {
            'project': 'b',
            'root': 'packages/alias/',
            'dependencies': <String, Object?>{},
          },
        ],
        null,
        null,
      ),
      (
        [
          {
            'project': 'a',
            'root': 'packages/a/',
            'dependencies': <String, Object?>{},
          },
          {
            'project': 'a',
            'root': r'packages\a/./',
            'dependencies': <String, Object?>{},
          },
        ],
        '/external_dependencies/packages/1/root',
        'DUPLICATE_PACKAGE_BINDING',
      ),
      (
        [
          {
            'project': 'missing',
            'root': 'packages/',
            'dependencies': <String, Object?>{},
          },
        ],
        '/external_dependencies/packages/0/project',
        'UNKNOWN_PROJECT_ID',
      ),
      (
        [
          {
            'project': 'a',
            'root': 'outside/',
            'dependencies': <String, Object?>{},
          },
        ],
        '/external_dependencies/packages/0/root',
        'PACKAGE_ROOT_OUTSIDE_PROJECT',
      ),
      (
        [
          {
            'project': 'a',
            'root': '../../outside/',
            'dependencies': <String, Object?>{},
          },
        ],
        '/external_dependencies/packages/0/root',
        'POLICY_PATH_INVALID',
      ),
    ]) {
      final policy = <String, Object?>{
        'version': 5,
        'projects': [
          for (final id in ['a', 'b'])
            {
              'id': id,
              'adapter': 'dart',
              'package_roots': ['packages/'],
            },
        ],
        'scope': [],
        'exclude': [],
        'nodes': [],
        'subsystems': [],
        'external_dependencies': {'packages': bindings},
      };
      final native = _NativeFiles();
      final attempts = <String>[];
      final loaded = await IOOverrides.runZoned(
        () => loadPolicy(policy, format: dartProjectFormat),
        createFile: (path) {
          if (!path.endsWith('/architecture.yaml')) attempts.add(path);
          return native.createFile(path);
        },
      );
      expect(
        loaded.status,
        pointer == null ? 'ok' : 'invalid_policy',
        reason: '$bindings',
      );
      expect(attempts, isEmpty);
      if (pointer != null) {
        expect(loaded.diagnostics.single.rulePointer, pointer);
        expect(loaded.diagnostics.single.code, code);
        expect(() => reference.validatePolicy(policy), throwsFormatException);
      }
    }
    final wrongAdapter = await loadPolicy({
      'version': 5,
      'subsystems': <Object?>[],
      'projects': [
        {
          'id': 'a',
          'adapter': 'other',
          'package_roots': ['./'],
        },
      ],
      'scope': [],
      'exclude': [],
      'nodes': [],
      'external_dependencies': {
        'packages': [
          {'project': 'a', 'root': './', 'dependencies': <String, Object?>{}},
        ],
      },
    }, format: dartProjectFormat);
    expect(wrongAdapter.diagnostics.single.rulePointer, '/projects/0/adapter');
  });
  test('external rules reject unknown module and owner references before contract probes', () async {
    for (final (block, pointer) in <(Map<String, Object?>, String)>[
      (
        {
          'modules': {
            'missing/route~': {
              'deny': ['package:river'],
            },
          },
        },
        '/external_dependencies/modules/missing~1route~0',
      ),
      (
        {
          'owners': {'package:river': 'missing'},
        },
        '/external_dependencies/owners/package:river',
      ),
      (
        {
          'owners': {'package:river': 'z'},
        },
        '/external_dependencies/owners/package:river',
      ),
    ]) {
      final policy = layerPolicy();
      policy['external_dependencies'] = block;
      final node = (policy['nodes'] as List<Map<String, Object?>>).first;
      node['contracts'] = ['missing-proof.md'];
      final attempts = <String>[];
      final native = _NativeFiles();
      final loaded = await IOOverrides.runZoned(
        () => loadPolicy(policy, format: dartProjectFormat),
        createFile: (path) => path.endsWith('/missing-proof.md')
            ? _ContractProbeFile(() => attempts.add(path))
            : native.createFile(path),
      );
      expect(loaded.status, 'invalid_policy');
      expect(attempts, isEmpty);
      expect(loaded.plan, isNull);
      expect(loaded.diagnostics.single.code, 'UNKNOWN_NODE_ID');
      expect(loaded.diagnostics.single.rulePointer, pointer);
      expect(() => reference.validatePolicy(policy), throwsFormatException);
    }
  });
  test('package owners precede deny and allow without granting access', () async {
    for (final owner in <String?>['b', 'a', null]) {
      for (final (rule, expectedReason, expectedPointer)
          in <(Map<String, Object?>, String, String?)>[
            ({}, 'external_unrestricted', null),
            (
              {'allow': <String>[]},
              'external_not_allowed',
              '/external_dependencies/modules/a/allow',
            ),
            (
              {
                'allow': ['package:river'],
              },
              'external_unrestricted',
              null,
            ),
            (
              {
                'deny': ['package:river', 'package:river'],
              },
              'external_denied',
              '/external_dependencies/modules/a/deny/0',
            ),
            (
              {
                'allow': <String>[],
                'deny': ['package:river'],
              },
              'external_denied',
              '/external_dependencies/modules/a/deny/0',
            ),
            (
              {
                'allow': ['package:river'],
                'deny': ['package:river'],
              },
              'external_denied',
              '/external_dependencies/modules/a/deny/0',
            ),
          ]) {
        final policy = layerPolicy();
        policy['external_dependencies'] = {
          'modules': {'a': rule},
          'owners': {'package:river': ?owner},
        };
        final loaded = await loadPolicy(policy, format: dartProjectFormat);
        expect(loaded.status, 'ok', reason: 'owner=$owner rule=$rule');
        final plan = loaded.plan ?? fail('Expected package-owner Plan.');
        final decision = plan.nonlocalUse('a', 'package:river');
        final reason = owner == 'b'
            ? 'external_owned_by_other'
            : expectedReason;
        final pointer = owner == 'b'
            ? '/external_dependencies/owners/package:river'
            : expectedPointer;
        expect(
          (decision.decision, decision.reason, decision.rulePointer),
          (pointer == null ? 'allowed' : 'denied', reason, pointer),
          reason: 'owner=$owner rule=$rule',
        );
        // Siblings and descendants do not inherit the assigned module's access.
        if (owner == 'a') {
          for (final module in ['b', 'grandchild']) {
            final foreign = plan.nonlocalUse(module, 'package:river');
            expect(
              (foreign.decision, foreign.reason, foreign.rulePointer),
              (
                'denied',
                'external_owned_by_other',
                '/external_dependencies/owners/package:river',
              ),
            );
          }
        }
        expect(plan.nonlocalUse('b', 'package:River').decision, 'allowed');
        expect(plan.nonlocalUse('b', 'dart:river').decision, 'allowed');
        expect(
          plan.nonlocalUse('b', 'dart:nonstandard/key').decision,
          'allowed',
        );
      }
    }
  });
  test('package target entries keep normalized first pointers and independent uncertainty', () async {
    const prefix = '/external_dependencies/modules/a';
    const target = '$prefix/entrypoints/package:river/targets';
    const literal = '$prefix/entrypoints/package:river/specifiers';
    final policy = _flatPolicy(['a', 'b']);
    for (final (files, file, spelling, expected, pointer, unknown)
        in <(Map<String, Object?>, String?, String, String, String?, bool)>[
          (
            {
              'deny': ['a/../private.dart', 'private.dart'],
            },
            'private.dart',
            'public',
            'denied',
            '$target/deny/0',
            false,
          ),
          (
            {
              'allow': ['api.dart'],
            },
            'api.dart',
            'public',
            'allowed',
            null,
            false,
          ),
          (
            {
              'allow': ['api.dart'],
            },
            'API.dart',
            'public',
            'denied',
            '$target/allow',
            false,
          ),
          (
            {
              'allow': ['api.dart'],
            },
            null,
            'public',
            'undetermined',
            null,
            true,
          ),
          (
            {
              'deny': ['private.dart'],
            },
            null,
            'blocked',
            'denied',
            '$literal/deny/0',
            true,
          ),
          (
            {
              'deny': ['private.dart'],
            },
            'private.dart',
            'blocked',
            'denied',
            '$target/deny/0',
            false,
          ),
          (
            {'allow': <String>[]},
            null,
            'blocked',
            'denied',
            '$target/allow',
            false,
          ),
          (
            {
              'allow': <String>[],
              'deny': ['private.dart'],
            },
            null,
            'blocked',
            'denied',
            '$target/allow',
            false,
          ),
          (
            {
              'allow': <String>[],
              'deny': ['private.dart'],
            },
            'private.dart',
            'blocked',
            'denied',
            '$target/deny/0',
            false,
          ),
          (
            {
              'deny': ['é.dart', 'e\u0301.dart'],
            },
            'é.dart',
            'public',
            'denied',
            '$target/deny/0',
            false,
          ),
          (
            {
              'deny': [r'src\private.dart', 'src/private.dart'],
            },
            'src/private.dart',
            'public',
            'denied',
            '$target/deny/0',
            false,
          ),
        ]) {
      policy['external_dependencies'] = {
        'modules': {
          'a': {
            'entrypoints': {
              'package:river': {
                'targets': files,
                'specifiers': {
                  'deny': ['blocked'],
                },
              },
            },
          },
        },
      };
      final loaded = await loadPolicy(policy, format: dartProjectFormat);
      expect(loaded.status, 'ok');
      final plan = loaded.plan ?? fail('Expected package target Plan.');
      final verdict = plan.nonlocalUseVerdicts(
        'a',
        'package:river',
        specifier: spelling,
        targetFile: file,
      );
      expect(
        (
          verdict.decision.decision,
          verdict.decision.rulePointer,
          verdict.fileUnknown,
        ),
        (expected, pointer, unknown),
        reason: '$files $file $spelling',
      );
      expect(
        plan
            .nonlocalUse(
              'a',
              'package:river',
              specifier: spelling,
              targetFile: file,
            )
            .decision,
        expected,
      );
      expect(
        plan.nonlocalUse('b', 'package:river', specifier: spelling).decision,
        'allowed',
      );
      final captured =
          (files['allow'] as List<Object?>?)?.isNotEmpty == true ||
          (files['deny'] as List<Object?>? ?? const []).isNotEmpty;
      expect(plan.entryFileKeys, {if (captured) 'package:river'});
      expect(
        () => plan.entryFileKeys.add('package:other'),
        throwsUnsupportedError,
      );
      files.clear();
      expect(
        plan
            .nonlocalUse(
              'a',
              'package:river',
              specifier: spelling,
              targetFile: file,
            )
            .rulePointer,
        pointer,
      );
    }
    for (final path in ['../api.dart', 'lib/', '.', 'CON.dart']) {
      policy['external_dependencies'] = {
        'modules': {
          'a': {
            'entrypoints': {
              'package:river': {
                'targets': {
                  'deny': [path],
                },
              },
            },
          },
        },
      };
      final invalid = await loadPolicy(policy, format: dartProjectFormat);
      expect(invalid.status, 'invalid_policy');
      expect(invalid.diagnostics.single.rulePointer, '$target/deny/0');
    }
  });
  test(
    'literal entry rules use exact spellings after owner and name permission',
    () async {
      final root = await Directory.systemTemp.createTemp(
        'archway-literal-rules-',
      );
      addTearDown(() => root.delete(recursive: true));
      const prefix = '/external_dependencies/modules/a';
      const literals = '$prefix/entrypoints/package:river/specifiers';
      for (final hierarchical in [false, true]) {
        final policy = hierarchical
            ? layerPolicy()
            : _flatPolicy(['a', 'b', 'grandchild']);
        for (final (rule, owner, key, literal, pointer)
            in <(Map<String, Object?>, String?, String, String, String?)>[
              (
                {
                  'deny': ['package:river'],
                },
                null,
                'package:river',
                'api.dart',
                '$prefix/deny/0',
              ),
              (
                {'allow': <String>[]},
                null,
                'package:river',
                'api.dart',
                '$prefix/allow',
              ),
              (
                {},
                'b',
                'package:river',
                'api.dart',
                '/external_dependencies/owners/package:river',
              ),
              ({}, null, 'package:river', 'api.dart', '$literals/deny/0'),
              ({}, null, 'package:river', 'a/../api.dart', null),
              ({}, null, 'package:river', r'a\api.dart', null),
              ({}, null, 'package:river', '%61pi.dart', null),
              ({}, null, 'package:river', 'e\u0301.dart', null),
              ({}, null, 'dart:io', 'api.dart', null),
            ]) {
          policy['external_dependencies'] = {
            if (owner != null) 'owners': {'package:river': owner},
            'modules': {
              'a': {
                ...rule,
                'entrypoints': {
                  'package:river': {
                    'specifiers': {
                      'deny': ['api.dart', 'api.dart', 'é.dart'],
                    },
                  },
                },
              },
            },
          };
          await File('${root.path}/architecture.yaml')
              .writeAsString(jsonEncode(policy));
          final plan =
              (await loadPlan(
                RepositorySelection(root.path),
                formats: ProjectFormats([dartProjectFormat]),
              )).plan ??
              fail('Expected literal Plan.');
          final decision = plan.nonlocalUse('a', key, specifier: literal);
          expect(
            (decision.decision, decision.rulePointer),
            (pointer == null ? 'allowed' : 'denied', pointer),
            reason: 'hierarchical=$hierarchical $rule $literal',
          );
          expect(
            plan.nonlocalUse('grandchild', key, specifier: literal).decision,
            owner == null ? 'allowed' : 'denied',
          );
        }
      }
      final allow = ['package:river/api.dart'];
      final deny = ['package:river/blocked.dart', 'package:river/blocked.dart'];
      final entries = {
        'package:river': DependencyEntryRules(
          specifiers: DependencyNameRules(
            pointer: literals,
            allow: allow,
            deny: deny,
          ),
        ),
      };
      final modules = {
        'a': DependencyUseRules(pointer: prefix, entrypoints: entries),
      };
      final plan = Plan.validated(
        PlanVocabulary({
          'app': PlanProject('app', dartProjectFormat, ['./'], 0),
        }),
        [],
        [],
        [],
        externalRules: modules,
      );
      allow.clear();
      deny.clear();
      entries.clear();
      modules.clear();
      expect(plan.hasNonlocalConstraints, true);
      for (final (literal, pointer) in [
        ('package:river/api.dart', null),
        ('package:river/blocked.dart', '$literals/deny/0'),
        ('package:river/other.dart', '$literals/allow'),
      ]) {
        expect(
          plan
              .nonlocalUse('a', 'package:river', specifier: literal)
              .rulePointer,
          pointer,
        );
      }
      expect(plan.nonlocalUse('a', 'package:river').decision, 'allowed');
    },
  );
  test('nonlocal allow algebra keeps exact principal decisions', () async {
    for (final (rule, key, verdict, reason, pointer)
        in <(Map<String, Object?>, String, String, String, String?)>[
          ({}, 'package:river', 'allowed', 'external_unrestricted', null),
          (
            {'allow': <String>[]},
            'package:river',
            'denied',
            'external_not_allowed',
            '/external_dependencies/modules/a/allow',
          ),
          (
            {
              'allow': ['package:River', 'dart:io'],
            },
            'package:River',
            'allowed',
            'external_unrestricted',
            null,
          ),
          (
            {
              'allow': ['package:River', 'dart:io'],
            },
            'package:river',
            'denied',
            'external_not_allowed',
            '/external_dependencies/modules/a/allow',
          ),
          (
            {
              'allow': ['dart:io'],
            },
            'dart:io',
            'allowed',
            'external_unrestricted',
            null,
          ),
          (
            {'allow': <String>[]},
            'dart:nonstandard/key',
            'denied',
            'external_not_allowed',
            '/external_dependencies/modules/a/allow',
          ),
          (
            {
              'allow': ['package:river'],
              'deny': ['package:river', 'package:river'],
            },
            'package:river',
            'denied',
            'external_denied',
            '/external_dependencies/modules/a/deny/0',
          ),
          (
            {
              'allow': <String>[],
              'deny': ['dart:io', 'dart:io'],
            },
            'dart:io',
            'denied',
            'external_denied',
            '/external_dependencies/modules/a/deny/0',
          ),
        ]) {
      final policy = layerPolicy();
      policy['external_dependencies'] = {
        'modules': {'a': rule},
      };
      final loaded = await loadPolicy(policy, format: dartProjectFormat);
      expect(loaded.status, 'ok');
      final plan = loaded.plan ?? fail('Expected loaded Plan.');
      final decision = plan.nonlocalUse('a', key);
      expect(
        (decision.decision, decision.reason, decision.rulePointer),
        (verdict, reason, pointer),
        reason: '$rule / $key',
      );
      expect(plan.nonlocalUse('b', key).decision, 'allowed');
      expect(plan.nonlocalUse('grandchild', key).decision, 'allowed');
    }
  });
  test(
    'rewriting the policy file preserves nonlocal rules in an earlier Plan',
    () async {
      final root = await Directory.systemTemp.createTemp(
        'archway-rule-generation-',
      );
      addTearDown(() => root.delete(recursive: true));
      final file = File('${root.path}/architecture.yaml');
      final policy = layerPolicy();
      policy['external_dependencies'] = {
        'owners': {'package:river': 'a'},
        'modules': {
          'a': {
            'allow': ['package:river', 'package:river'],
            'deny': ['dart:io', 'dart:io'],
          },
        },
      };
      await file.writeAsString(jsonEncode(policy));
      final old =
          (await loadPlan(
            RepositorySelection(root.path),
            formats: ProjectFormats([dartProjectFormat]),
          )).plan ??
          fail('Expected original Plan.');
      policy['external_dependencies'] = {
        'owners': {'package:river': 'b'},
        'modules': {
          'a': {'allow': <String>[]},
        },
      };
      await file.writeAsString(jsonEncode(policy));
      final fresh =
          (await loadPlan(
            RepositorySelection(root.path),
            formats: ProjectFormats([dartProjectFormat]),
          )).plan ??
          fail('Expected fresh Plan.');
      expect(old.nonlocalUse('a', 'package:river').decision, 'allowed');
      expect(
        old.nonlocalUse('b', 'package:river').rulePointer,
        '/external_dependencies/owners/package:river',
      );
      expect(fresh.nonlocalUse('b', 'package:river').decision, 'allowed');
      expect(
        old.nonlocalUse('a', 'dart:io').rulePointer,
        '/external_dependencies/modules/a/deny/0',
      );
      expect(
        fresh.nonlocalUse('a', 'package:river').rulePointer,
        '/external_dependencies/owners/package:river',
      );
    },
  );
  test(
    'Plan.validated isolates dependency rules from caller collection mutations',
    () {
      final allow = ['package:river', 'package:river'];
      final deny = ['dart:io', 'dart:io'];
      final rules = DependencyUseRules(
        allow: allow,
        deny: deny,
        pointer: '/external_dependencies/modules/a~1b~0',
      );
      final bareAllow = ['safe'];
      final bareDeny = ['unused', 'unused'];
      final bareRequired = ['safe', 'safe'];
      final collections = {
        'dependencies': DependencyDeclarationRules(
          pointer: '/external_dependencies/packages/7/dependencies',
          allow: bareAllow,
          deny: bareDeny,
          required: bareRequired,
        ),
        'dependency_overrides': DependencyDeclarationRules(
          pointer: '/external_dependencies/packages/7/dependency_overrides',
          deny: ['replacement', 'replacement'],
        ),
      };
      final bindings = {
        'project': {
          'foreign/': PackageDependencyBinding('foreign/', '/foreign', {}),
          'nested/': PackageDependencyBinding(
            'nested/',
            '/external_dependencies/packages/7',
            collections,
          ),
        },
      };
      final modules = {'a/b~': rules};
      final owners = <String, DependencyOwner>{
        'package:river': (
          moduleId: 'a/b~',
          pointer: '/external_dependencies/owners/package:river',
        ),
      };
      final placementReferences = <(String, String), String>{
        ('project', 'nested/'): '/central/0',
      };
      final placements = {
        'package:safe': DependencyPlacementRule(
          '/central',
          placementReferences,
        ),
      };
      final plan = Plan.validated(
        PlanVocabulary({
          'project': PlanProject('project', dartProjectFormat, ['./'], 0),
        }),
        [],
        [],
        [],
        packageBindings: bindings,
        declarationPlacements: placements,
        externalRules: modules,
        externalOwners: owners,
      );
      final selected = plan.selectedDependencies('project');
      expect(
        plan
            .declarationPermission(
              'project',
              'nested/',
              'dependency_overrides',
              'replacement',
            )
            .rulePointer,
        '/external_dependencies/packages/7/dependency_overrides/deny/0',
      );
      expect(
        plan
            .requiredDeclarationPermission(
              'project',
              'nested/',
              'dependencies',
              'safe',
              present: false,
              namesComplete: true,
            )
            .rulePointer,
        '/external_dependencies/packages/7/dependencies/required/0',
      );
      final requiredView = plan.requiredDependencies('project');
      expect(() => requiredView.clear(), throwsUnsupportedError);
      try {
        requiredView.single.names.clear();
        // A caller may attempt mutation of the public shared view.
        // ignore: avoid_catching_errors
      } on UnsupportedError {
        /* Immutable public view. */
      }
      bareRequired.clear();
      collections.clear();
      expect(
        plan
            .declarationPermission(
              'project',
              'nested/',
              'dependency_overrides',
              'replacement',
            )
            .rulePointer,
        '/external_dependencies/packages/7/dependency_overrides/deny/0',
      );

      bareAllow.clear();
      bareDeny.clear();
      bindings['project']!.clear();
      bindings.clear();
      expect(
        plan
            .requiredDeclarationPermission(
              'project',
              'nested/',
              'dependencies',
              'safe',
              present: false,
              namesComplete: true,
            )
            .rulePointer,
        '/external_dependencies/packages/7/dependencies/required/0',
      );
      expect(
        selected.map((binding) => binding.root),
        unorderedEquals(['nested/', 'foreign/']),
      );
      expect(() => selected.clear(), throwsUnsupportedError);
      expect(
        plan
            .declarationPermission(
              'project',
              'nested/',
              'dependencies',
              'unused',
            )
            .rulePointer,
        '/external_dependencies/packages/7/dependencies/deny/0',
      );
      expect(
        plan
            .declarationPermission(
              'project',
              'nested/',
              'dependencies',
              'other',
            )
            .rulePointer,
        '/external_dependencies/packages/7/dependencies/allow',
      );
      expect(
        plan
            .declarationPermission('project', 'nested/', 'dependencies', 'safe')
            .decision,
        'allowed',
      );
      expect(
        plan
            .declarationPermission('missing', 'nested/', 'dependencies', 'safe')
            .decision,
        'undetermined',
      );
      allow.clear();
      deny.clear();
      modules.clear();
      placementReferences.clear();
      placements.clear();
      expect(
        plan
            .declarationPermission('project', 'nested/', 'dependencies', 'safe')
            .decision,
        'allowed',
      );
      expect(
        plan
            .declarationPermission(
              'project',
              'foreign/',
              'dependencies',
              'safe',
            )
            .rulePointer,
        '/central',
      );
      owners.clear();
      expect(plan.nonlocalUse('a/b~', 'package:river').decision, 'allowed');
      expect(
        plan.nonlocalUse('other', 'package:river').rulePointer,
        '/external_dependencies/owners/package:river',
      );
      expect(
        plan.nonlocalUse('a/b~', 'dart:io').rulePointer,
        '/external_dependencies/modules/a~1b~0/deny/0',
      );
      expect(
        plan.nonlocalUse('a/b~', 'package:other').rulePointer,
        '/external_dependencies/modules/a~1b~0/allow',
      );
    },
  );
  test('nonlocal deny keeps first pointers and exact module rules', () async {
    for (final (module, prefix, package) in [
      ('a', 'package', 'River'),
      ('root_module', 'package', '_ordinary7'),
      ('a', 'dart', 'River'),
      ('root_module', 'dart', '_ordinary7'),
    ]) {
      final policy = layerPolicy();
      policy['external_dependencies'] = {
        'modules': {
          module: {
            'deny': ['$prefix:$package', '$prefix:other', '$prefix:$package'],
          },
        },
      };
      final loaded = await loadPolicy(policy, format: dartProjectFormat);
      expect(loaded.status, 'ok');
      final plan = loaded.plan ?? fail('Expected a loaded Plan.');
      expect(plan.nonlocalUse(module, '$prefix:$package').decision, 'denied');
      expect(
        plan.nonlocalUse(module, '$prefix:$package').rulePointer,
        '/external_dependencies/modules/$module/deny/0',
      );
      for (final (source, key) in [
        ('b', '$prefix:$package'),
        (module, '$prefix:${package.toLowerCase()}x'),
        (module, 'dart:io'),
      ]) {
        expect(plan.nonlocalUse(source, key).decision, 'allowed');
      }
      if (prefix == 'package') {
        final external =
            policy['external_dependencies'] as Map<String, Object?>;
        policy['external_dependencies'] = <String, Object?>{
          ...external,
          'owners': {'$prefix:$package': module},
        };
        final assigned =
            (await loadPolicy(policy, format: dartProjectFormat)).plan ??
            fail('Expected assigned Plan.');
        expect(
          assigned.nonlocalUse(module, '$prefix:$package').rulePointer,
          '/external_dependencies/modules/$module/deny/0',
        );
        final foreign = assigned.nonlocalUse('b', '$prefix:$package');
        expect(
          (foreign.decision, foreign.reason, foreign.rulePointer),
          (
            'denied',
            'external_owned_by_other',
            '/external_dependencies/owners/$prefix:$package',
          ),
        );
      }
    }
  });
  test(
    'root layers compare branches while nested grants keep their local order',
    () async {
      final upper = {
        'id': 'upper',
        'members': ['root_module'],
      };
      final lower = {
        'id': 'lower',
        'members': ['z'],
      };
      final policy = layerPolicy()..['layers'] = [upper, lower];
      expect(
        (await loadPolicy(policy, format: dartProjectFormat)).status,
        'ok',
      );
      reference.validatePolicy(policy);
      for (final (groups, code, pointer) in [
        ([lower, upper], 'POLICY_ALLOW_DENIED_BY_LAYER', '/nodes/3/allows/0'),
        ([upper], 'LAYER_MEMBERSHIP_INCOMPLETE', '/layers'),
        (
          [
            {
              'id': 'only',
              'members': ['b'],
            },
          ],
          'LAYER_MEMBER_NOT_CHILD',
          '/layers/0/members/0',
        ),
        (
          [
            upper,
            {
              'id': 'other',
              'members': ['root_module'],
            },
          ],
          'DUPLICATE_LAYER_MEMBER',
          '/layers/1/members/0',
        ),
      ]) {
        policy['layers'] = groups;
        final result = await loadPolicy(policy, format: dartProjectFormat);
        expect(result.diagnostics.single.code, code);
        expect(result.diagnostics.single.rulePointer, pointer);
        expect(
          () => reference.validatePolicy(policy),
          throwsA(
            isA<FormatException>().having(
              (e) => e.message,
              'reason',
              startsWith('$code: $pointer'),
            ),
          ),
        );
      }
    },
  );
  test(
    'local layers partition immediate children before Plan publication',
    () async {
      final policy = layerPolicy();
      final loaded = await loadPolicy(policy, format: dartProjectFormat);
      expect(loaded.status, 'ok');
      expect(loaded.plan?.node('a')?['ancestor_ids'], ['z']);
      for (final (groups, code, pointer) in <(Object?, String, String)>[
        ([], 'POLICY_SCHEMA_INVALID', '/subsystems/0/layers'),
        (
          [
            {'id': 'one', 'members': <Object?>[]},
          ],
          'POLICY_SCHEMA_INVALID',
          '/subsystems/0/layers/0/members',
        ),
        (
          [
            {
              'id': 'one',
              'members': ['a'],
              'extra': true,
            },
          ],
          'POLICY_SCHEMA_INVALID',
          '/subsystems/0/layers/0/extra',
        ),
        (
          [
            {'id': 'one'},
          ],
          'POLICY_SCHEMA_INVALID',
          '/subsystems/0/layers/0/members',
        ),
        (
          [
            {
              'id': '1bad',
              'members': ['a'],
            },
          ],
          'POLICY_SCHEMA_INVALID',
          '/subsystems/0/layers/0/id',
        ),
        (
          [
            {
              'id': 'one',
              'members': [null],
            },
          ],
          'POLICY_SCHEMA_INVALID',
          '/subsystems/0/layers/0/members/0',
        ),
        (
          [
            {
              'id': 'one',
              'members': ['a'],
            },
            {
              'id': 'one',
              'members': ['b', 'empty'],
            },
          ],
          'DUPLICATE_LAYER_ID',
          '/subsystems/0/layers/1/id',
        ),
        (
          [
            {
              'id': 'one',
              'members': ['a', 'absent'],
            },
          ],
          'UNKNOWN_ARCHITECTURE_ID',
          '/subsystems/0/layers/0/members/1',
        ),
        (
          [
            {
              'id': 'one',
              'members': ['z'],
            },
          ],
          'LAYER_MEMBER_NOT_CHILD',
          '/subsystems/0/layers/0/members/0',
        ),
        (
          [
            {
              'id': 'one',
              'members': ['root_module'],
            },
          ],
          'LAYER_MEMBER_NOT_CHILD',
          '/subsystems/0/layers/0/members/0',
        ),
        (
          [
            {
              'id': 'one',
              'members': ['grandchild'],
            },
          ],
          'LAYER_MEMBER_NOT_CHILD',
          '/subsystems/0/layers/0/members/0',
        ),
        (
          [
            {
              'id': 'one',
              'members': ['b', 'a', 'b'],
            },
          ],
          'DUPLICATE_LAYER_MEMBER',
          '/subsystems/0/layers/0/members/2',
        ),
        (
          [
            {
              'id': 'one',
              'members': ['b'],
            },
            {
              'id': 'two',
              'members': ['b', 'a', 'empty'],
            },
          ],
          'DUPLICATE_LAYER_MEMBER',
          '/subsystems/0/layers/1/members/0',
        ),
        (
          [
            {
              'id': 'one',
              'members': ['a', 'b'],
            },
          ],
          'LAYER_MEMBERSHIP_INCOMPLETE',
          '/subsystems/0/layers',
        ),
      ]) {
        final candidate = layerPolicy();
        (candidate['subsystems'] as List<Map<String, Object?>>)
                .first['layers'] =
            groups;
        final result = await loadPolicy(candidate, format: dartProjectFormat);
        expect(result.status, 'invalid_policy', reason: '$groups');
        expect(result.plan, isNull);
        expect(result.diagnostics.single.code, code);
        expect(result.diagnostics.single.rulePointer, pointer);
        if (code != 'POLICY_SCHEMA_INVALID') {
          expect(
            () => reference.validatePolicy(candidate),
            throwsA(
              isA<FormatException>().having(
                (e) => e.message,
                'partition diagnostic',
                '$code: $pointer',
              ),
            ),
          );
        }
      }
      final originalOrder = layerPolicy();
      final ordered = originalOrder['subsystems'] as List<Map<String, Object?>>;
      ordered.first['layers'] = [
        {
          'id': 'one',
          'members': ['absent'],
        },
      ];
      ordered.last['layers'] = [
        {
          'id': 'one',
          'members': ['other_absent'],
        },
      ];
      final firstError = await loadPolicy(
        originalOrder,
        format: dartProjectFormat,
      );
      expect(firstError.diagnostics.single.code, 'UNKNOWN_ARCHITECTURE_ID');
      expect(
        firstError.diagnostics.single.rulePointer,
        '/subsystems/0/layers/0/members/0',
      );
      final invalidForest = layerPolicy();
      final subsystems =
          invalidForest['subsystems'] as List<Map<String, Object?>>;
      subsystems.first['layers'] = [
        {
          'id': 'one',
          'members': ['absent'],
        },
      ];
      subsystems.last['parent'] = 'missing';
      final rejected = await loadPolicy(
        invalidForest,
        format: dartProjectFormat,
      );
      expect(rejected.plan, isNull);
      expect(rejected.diagnostics.single.code, 'UNKNOWN_SUBSYSTEM_ID');
      expect(rejected.diagnostics.single.rulePointer, '/subsystems/1/parent');
    },
  );
  test(
    'direct grants and exact public apply in their respective query modes',
    () async {
      for (final (grant, order, public, idReason, pathReason, pointer) in [
        (false, false, false, 'not_allowed', 'not_allowed', '/nodes/1/allows'),
        (false, true, true, 'not_allowed', 'not_allowed', '/nodes/1/allows'),
        (
          true,
          true,
          false,
          'declared_allow',
          'target_not_public',
          '/nodes/0/public',
        ),
        (true, true, true, 'declared_allow', 'declared_allow', null),
      ]) {
        final policy = layerPolicy();
        final nodes = policy['nodes'] as List<Map<String, Object?>>;
        nodes[1]['allows'] = grant ? ['b'] : <Object?>[];
        nodes[0]['public'] = public ? ['src/b/api'] : <Object?>[];
        (policy['subsystems'] as List<Map<String, Object?>>).first['layers'] = [
          {
            'id': 'first',
            'members': [order ? 'a' : 'b', 'empty'],
          },
          {
            'id': 'last',
            'members': [order ? 'b' : 'a'],
          },
        ];
        final loaded = await loadPolicy(policy, format: dartProjectFormat);
        expect(loaded.status, 'ok');
        final plan = loaded.plan ?? fail('Expected a complete partition.');
        expect(loaded.diagnostics, isEmpty);
        final ids = plan.allows('a', 'b');
        final paths = plan.allowsPaths('src/a/future', 'src/b/api');
        expect(
          (ids.decision, ids.reason, ids.rulePointer),
          (
            idReason == 'declared_allow' ? 'allowed' : 'denied',
            idReason,
            idReason == 'declared_allow' ? null : pointer,
          ),
        );
        expect(
          (paths.decision, paths.reason, paths.rulePointer),
          (
            pathReason == 'declared_allow' ? 'allowed' : 'denied',
            pathReason,
            pointer,
          ),
        );
        expect(reference.decide(policy, 'a', 'b', mode: 'ids'), (
          ids.decision,
          ids.reason,
          ids.rulePointer,
        ));
        expect(reference.decide(policy, 'src/a/future', 'src/b/api'), (
          paths.decision,
          paths.reason,
          paths.rulePointer,
        ));
        expect(
          (plan.allows('a', 'a').reason, plan.allows('a', 'a').rulePointer),
          ('same_owner', null),
        );
        expect(
          plan.allowsPaths('src/a/one', 'src/a/private').reason,
          'same_owner',
        );
        expect(() => plan.allows('a', 'z'), throwsArgumentError);
        final unknown = plan.allowsPaths('src/unowned', 'src/b/api');
        expect(
          (unknown.decision, unknown.reason, unknown.rulePointer),
          ('undetermined', 'ownership_unknown', null),
        );
      }
    },
  );
  test(
    'layer grant errors follow hierarchy checks and original list order',
    () async {
      final policy = layerPolicy();
      final nodes = policy['nodes'] as List<Map<String, Object?>>;
      nodes[0]['allows'] = ['b', 'a', 'a'];
      nodes[0]['public'] = ['src/a/api'];
      nodes[2]['allows'] = ['a'];
      nodes[3]['allows'] = ['unknown'];
      final unknown = await loadPolicy(policy, format: dartProjectFormat);
      expect(unknown.diagnostics.single.code, 'UNKNOWN_NODE_ID');
      expect(unknown.diagnostics.single.rulePointer, '/nodes/3/allows/0');

      nodes[3]['allows'] = [];
      final conflicting = await loadPolicy(policy, format: dartProjectFormat);
      expect(conflicting.status, 'invalid_policy');
      expect(
        conflicting.diagnostics.single.code,
        'POLICY_ALLOW_DENIED_BY_LAYER',
      );
      expect(conflicting.diagnostics.single.rulePointer, '/nodes/0/allows/1');
      expect(conflicting.diagnostics.single.message, contains('b → a'));

      nodes[0]['allows'] = [];
      nodes[2]['allows'] = [];
      final public = await loadPolicy(policy, format: dartProjectFormat);
      expect(public.diagnostics.single.code, 'PUBLIC_PATH_NOT_OWNED');
      expect(public.diagnostics.single.rulePointer, '/nodes/0/public/0');
    },
  );

  test(
    'nested layers use only the LCA including equal skipped and moved branches',
    () async {
      for (final (move, pairs) in <(String, List<(String, String, String?)>)>[
        (
          'original',
          [
            ('detail', 'base', '/subsystems/1/layers'),
            ('detail', 'y', null),
            ('y', 'detail', '/subsystems/0/layers'),
            ('peer', 'detail', null),
            ('root', 'detail', null),
            ('detail', 'root', null),
          ],
        ),
        (
          'within',
          [
            ('detail', 'base', '/subsystems/1/layers'),
            ('detail', 'y', null),
            ('y', 'detail', '/subsystems/0/layers'),
          ],
        ),
        (
          'across',
          [
            ('detail', 'base', '/subsystems/0/layers'),
            ('detail', 'y', null),
            ('y', 'detail', null),
            ('base', 'detail', null),
          ],
        ),
        (
          'unlayered',
          [('y', 'detail', null), ('detail', 'base', '/subsystems/1/layers')],
        ),
      ]) {
        for (final (from, to, layerPointer) in pairs) {
          final policy = nestedLayerPolicy(move);
          final nodes = policy['nodes'] as List<Map<String, Object?>>;
          final index = nodes.indexWhere((node) => node['id'] == from);
          nodes[index]['allows'] = [from, to, to];
          final loaded = await loadPolicy(policy, format: dartProjectFormat);
          if (layerPointer != null) {
            expect(
              loaded.status,
              'invalid_policy',
              reason: '$move: $from → $to',
            );
            expect(loaded.plan, isNull);
            final error = loaded.diagnostics.single;
            expect(error.code, 'POLICY_ALLOW_DENIED_BY_LAYER');
            expect(error.rulePointer, '/nodes/$index/allows/1');
            expect(error.message, contains(layerPointer));
            continue;
          }
          expect(loaded.status, 'ok');
          final plan = loaded.plan ?? fail('Expected a valid moved partition.');
          for (final decision in [
            plan.allows(from, to),
            plan.allowsPaths('src/$from/private', 'src/$to/api'),
          ]) {
            expect(
              (decision.decision, decision.reason, decision.rulePointer),
              ('allowed', 'declared_allow', null),
              reason: '$move: $from → $to',
            );
          }
        }
      }
    },
  );
  test(
    'unlayered hierarchy preserves module ownership and node ancestry',
    () async {
      final result = await loadPolicy({
        'version': 5,
        'projects': [
          {
            'id': 'root',
            'adapter': 'dart',
            'package_roots': ['future/'],
          },
        ],
        'scope': ['src/'],
        'exclude': ['src/app/generated/'],
        'nodes': [
          {
            'id': 'app',
            'responsibility': 'App',
            'owns': ['src/app/'],
            'public': <Object?>[],
            'allows': ['core'],
            'parent': 'inner',
          },
          {
            'id': 'core',
            'responsibility': 'Core',
            'owns': ['src/core/'],
            'public': ['src/core/api'],
            'allows': <Object?>[],
          },
        ],
        'subsystems': [
          {'id': 'inner', 'responsibility': 'Inner', 'parent': 'root'},
          {'id': 'root', 'responsibility': 'Outer'},
          {'id': 'empty', 'responsibility': 'Empty'},
        ],
      }, format: dartProjectFormat);
      expect(result.status, 'ok');
      final plan = result.plan ?? fail('Expected a published hierarchy.');
      expect(plan.nodeCount, 2);
      expect(plan.projectCount, 1);
      expect(plan.node('app')?['parent_id'], 'inner');
      expect(plan.node('app')?['ancestor_ids'], ['root', 'inner']);
      expect(plan.node('core')?['ancestor_ids'], isEmpty);
      expect(plan.node('root'), isNull);
      expect(plan.owner('src/app/future.dart').ownerId, 'app');
      expect(plan.owner('src/future.dart').ownership, 'unowned');
      expect(plan.owner('src/app/generated/future.dart').ownership, 'excluded');
      expect(plan.owner('outside/future.dart').ownership, 'outside_scope');
      expect(
        plan.allowsPaths('src/app/future.dart', 'src/core/private').reason,
        'target_not_public',
      );
      expect(plan.allows('app', 'core').reason, 'declared_allow');
      expect(
        plan.allowsPaths('src/app/future.dart', 'src/core/api').decision,
        'allowed',
      );
      expect(() => plan.allows('app', 'root'), throwsArgumentError);
    },
  );
  test(
    'hierarchy rejects IDs parents and every cycle at original locations',
    () async {
      Map<String, Object?> subsystem(String id, [String? parent]) => {
        'id': id,
        'responsibility': id,
        'parent': ?parent,
      };
      final module = {
        'id': 'app',
        'responsibility': 'App',
        'owns': <Object?>[],
        'public': <Object?>[],
        'allows': <Object?>[],
      };
      for (final (changes, code, pointer)
          in <(Map<String, Object?>, String, String)>[
            (
              {
                'subsystems': [subsystem('app')],
              },
              'DUPLICATE_ARCHITECTURE_ID',
              '/subsystems/0/id',
            ),
            (
              {
                'nodes': [module, module],
                'subsystems': [subsystem('app')],
              },
              'DUPLICATE_NODE_ID',
              '/nodes/1/id',
            ),
            (
              {
                'subsystems': [subsystem('z'), subsystem('z')],
              },
              'DUPLICATE_ARCHITECTURE_ID',
              '/subsystems/1/id',
            ),
            (
              {
                'subsystems': [subsystem('z', 'absent')],
              },
              'UNKNOWN_SUBSYSTEM_ID',
              '/subsystems/0/parent',
            ),
            (
              {
                'nodes': [
                  {...module, 'id': 'z', 'parent': 'absent'},
                  {...module, 'id': 'a', 'parent': 'z'},
                ],
                'subsystems': [subsystem('root', 'root')],
              },
              'UNKNOWN_SUBSYSTEM_ID',
              '/nodes/0/parent',
            ),
            (
              {
                'nodes': [
                  {...module, 'id': 'z', 'parent': 'a'},
                  {...module, 'id': 'a', 'parent': 'absent'},
                ],
                'subsystems': [subsystem('root', 'absent')],
              },
              'PARENT_NOT_SUBSYSTEM',
              '/nodes/0/parent',
            ),
            (
              {
                'subsystems': [subsystem('z', 'absent'), subsystem('a', 'app')],
              },
              'UNKNOWN_SUBSYSTEM_ID',
              '/subsystems/0/parent',
            ),
            (
              {
                'subsystems': [subsystem('z', 'app'), subsystem('a', 'absent')],
              },
              'PARENT_NOT_SUBSYSTEM',
              '/subsystems/0/parent',
            ),
            (
              {
                'nodes': [
                  {...module, 'parent': 'absent'},
                ],
              },
              'UNKNOWN_SUBSYSTEM_ID',
              '/nodes/0/parent',
            ),
            (
              {
                'nodes': [
                  {...module, 'parent': 'app'},
                ],
              },
              'PARENT_NOT_SUBSYSTEM',
              '/nodes/0/parent',
            ),
            (
              {
                'subsystems': [subsystem('z', 'app')],
              },
              'PARENT_NOT_SUBSYSTEM',
              '/subsystems/0/parent',
            ),
            (
              {
                'subsystems': [subsystem('z', 'z')],
              },
              'SUBSYSTEM_PARENT_CYCLE',
              '/subsystems/0/parent',
            ),
            // The first walk reaches a later cycle; the second contains index one.
            (
              {
                'subsystems': [
                  subsystem('a', 'd'),
                  subsystem('b', 'c'),
                  subsystem('c', 'b'),
                  subsystem('d', 'e'),
                  subsystem('e', 'd'),
                ],
              },
              'SUBSYSTEM_PARENT_CYCLE',
              '/subsystems/1/parent',
            ),
            (
              {
                'subsystems': [subsystem('a', 'a'), subsystem('b', 'absent')],
              },
              'UNKNOWN_SUBSYSTEM_ID',
              '/subsystems/1/parent',
            ),
          ]) {
        final policy = <String, Object?>{
          'version': 5,
          'projects': [
            {
              'id': 'app',
              'adapter': 'dart',
              'package_roots': ['./'],
            },
          ],
          'scope': <Object?>[],
          'exclude': <Object?>[],
          'nodes': [module],
          'subsystems': <Object?>[],
          ...changes,
        };
        final result = await loadPolicy(policy, format: dartProjectFormat);
        expect(result.status, 'invalid_policy', reason: changes.toString());
        expect(result.plan, isNull);
        expect(result.diagnostics.single.code, code);
        expect(result.diagnostics.single.rulePointer, pointer);
        expect(
          () => reference.validatePolicy(policy),
          throwsA(
            isA<FormatException>().having(
              (error) => error.message,
              'code and original pointer',
              '$code: $pointer',
            ),
          ),
        );
      }
    },
  );
  test(
    'published hierarchy survives alias mutation and later policy bytes',
    () async {
      final root = await Directory.systemTemp.createTemp('archway-generation-');
      addTearDown(() => root.delete(recursive: true));
      final file = File('${root.path}/architecture.yaml');
      final policy = layerPolicy();
      await file.writeAsString(jsonEncode(policy));
      final loaded = await loadPlan(
        RepositorySelection(root.path),
        formats: ProjectFormats([dartProjectFormat]),
      );
      expect(loaded.status, 'ok');
      final plan = loaded.plan ?? fail('Expected a published hierarchy.');
      expect(plan.allows('a', 'b').decision, 'allowed');
      expect(
        (plan.allows('b', 'a').reason, plan.allows('b', 'a').rulePointer),
        ('not_allowed', '/nodes/0/allows'),
      );
      final original = jsonEncode(plan.node('a'));
      final context = plan.node('a') ?? fail('Expected module context.');
      for (final mutate in <void Function()>[
        () => plan.subsystems.singleWhere((s) => s.id == 'z').layers?.clear(),
        () => plan.subsystems
            .singleWhere((s) => s.id == 'z')
            .layers
            ?.first
            .members
            .clear(),
        () => plan.childrenByParent['z']?.clear(),
        () => plan.nodes.clear(),
        () => plan.nodes.first.allows.clear(),
        () => (context['ancestor_ids'] as List<String>).clear(),
        () => (context['owns'] as List<String>).clear(),
      ]) {
        try {
          mutate();
        } on Object catch (error) {
          expect(error, isA<UnsupportedError>());
          /* Immutable aliases may reject mutation. */
        }
      }
      expect(plan.subsystem('z')?['children'], [
        {'id': 'a', 'kind': 'module', 'responsibility': 'a'},
        {'id': 'b', 'kind': 'module', 'responsibility': 'b'},
        {'id': 'empty', 'kind': 'subsystem', 'responsibility': 'Empty'},
      ]);
      context['parent_id'] = null;
      final layers =
          (policy['subsystems'] as List<Map<String, Object?>>).first['layers']
              as List<Map<String, Object?>>;
      (layers[0]['members'] as List<String>)[0] = 'b';
      (layers[1]['members'] as List<String>)[0] = 'a';
      final definitions = policy['nodes'] as List<Map<String, Object?>>;
      definitions[0]['allows'] = ['a'];
      definitions[1]['allows'] = [];
      definitions[2]['allows'] = [];
      definitions[1]['owns'] = ['src/moved/'];
      definitions[1]['public'] = ['src/moved/api'];
      definitions.last['parent'] = 'empty';
      definitions.last['allows'] = [];
      await file.writeAsString(jsonEncode(policy));
      expect(jsonEncode(plan.node('a')), original);
      expect(plan.owner('src/a/future').ownerId, 'a');
      expect(
        plan.subsystems.singleWhere((s) => s.id == 'z').layers?.first.members,
        ['a'],
      );
      expect(plan.allowsPaths('src/a/future', 'src/b/api').decision, 'allowed');
      expect(
        (plan.allows('b', 'a').reason, plan.allows('b', 'a').rulePointer),
        ('not_allowed', '/nodes/0/allows'),
      );
      final fresh = await loadPlan(
        RepositorySelection(root.path),
        formats: ProjectFormats([dartProjectFormat]),
      );
      expect(fresh.policyHash, isNot(loaded.policyHash));
      expect(plan.node('root_module')?['ancestor_ids'], isEmpty);
      expect(fresh.plan?.node('root_module')?['ancestor_ids'], ['z', 'empty']);
      expect(fresh.plan?.owner('src/a/future').ownership, 'unowned');
      expect(
        (
          fresh.plan?.allows('a', 'b').reason,
          fresh.plan?.allows('a', 'b').rulePointer,
        ),
        ('not_allowed', '/nodes/1/allows'),
      );
      expect(fresh.plan?.allows('b', 'a').reason, 'declared_allow');
    },
  );
  test('pre-completed load cancellation starts no policy admission', () async {
    final root = await Directory.systemTemp.createTemp(
      'archway-cancel-before-',
    );
    addTearDown(() => root.delete(recursive: true));
    var typeRequests = 0;
    final result = await IOOverrides.runZoned(
      () => loadPlan(
        RepositorySelection(root.path),
        cancelled: Future.value(),
        formats: ProjectFormats([dartProjectFormat]),
        evaluateExamples: true,
      ),
      fseGetType: (path, followLinks) {
        typeRequests++;
        return Future.value(FileSystemEntityType.file);
      },
    );
    expect(typeRequests, 0);
    expect(result.status, 'error');
    expect(result.policyHash, isNull);
    expect(result.plan, isNull);
    expect(result.diagnostics.single.code, 'POLICY_LOAD_CANCELLED');
  });

  for (final order in [
    'accepted first',
    'cancel first',
    'completed before handler',
  ]) {
    test('cancelled byte acquisition keeps the right hash: $order', () async {
      final root = await Directory.systemTemp.createTemp(
        'archway-cancel-order-',
      );
      addTearDown(() => root.delete(recursive: true));
      final policy =
          'version: 5\nsubsystems: []\nprojects: [{id: app, adapter: dart, package_roots: [./]}]\nscope: []\nexclude: []\nnodes: []\nexamples: [{from: planned/a.dart, to: {path: planned/b.dart}, expect: denied}]\n';
      final bytes = Uint8List.fromList(utf8.encode(policy));
      await File('${root.path}/architecture.yaml').writeAsBytes(bytes);
      final cancellation = Completer<void>();
      final read = Completer<Uint8List>();
      final active = Completer<void>();
      final resultFuture = IOOverrides.runZoned(
        () => loadPlan(
          RepositorySelection(root.path),
          cancelled: cancellation.future,
          formats: ProjectFormats([dartProjectFormat]),
          evaluateExamples: true,
        ),
        createFile: (path) => path == '${root.path}/architecture.yaml'
            ? _ControlledReadFile(path, () {
                if (!active.isCompleted) active.complete();
                if (order == 'completed before handler') {
                  final completed = Completer<Uint8List>.sync()
                    ..complete(bytes);
                  cancellation.complete();
                  return completed.future;
                }
                return read.future;
              })
            : Zone.root.run(() => File(path)),
      );
      await active.future;
      if (order == 'accepted first') {
        read.complete(bytes);
        cancellation.complete();
      } else if (order == 'cancel first') {
        cancellation.complete();
        read.complete(bytes);
      }
      final result = await resultFuture;
      expect(result.status, 'error');
      expect(result.plan, isNull);
      expect(result.diagnostics.single.code, 'POLICY_LOAD_CANCELLED');
      expect(
        result.policyHash,
        order == 'accepted first' ? 'sha256:${sha256.convert(bytes)}' : null,
      );
    });
  }

  for (final lateError in [false, true]) {
    test(
      'cancelled loading retires later I/O and consumes late ${lateError ? 'error' : 'success'}',
      () async {
        final root = await Directory.systemTemp.createTemp(
          'archway-cancel-late-',
        );
        addTearDown(() => root.delete(recursive: true));
        final policy =
            'version: 5\nsubsystems: []\nprojects: [{id: app, adapter: dart, package_roots: [./]}]\nscope: [src/]\nexclude: []\nnodes:\n  - id: app\n    responsibility: App\n    owns: [src/]\n    public: []\n    allows: []\n    contracts: [reference.md]\nexamples: [{from: src/future.dart, to: {path: src/other.dart}, expect: allowed}]\n';
        final bytes = Uint8List.fromList(utf8.encode(policy));
        await File('${root.path}/architecture.yaml').writeAsBytes(bytes);
        final cancellation = Completer<void>();
        var referenceProbes = 0;
        final uncaught = <Object>[];
        final pending = runZonedGuarded<Future<PlanLoad>>(() async {
          final read = Completer<Uint8List>();
          final active = Completer<void>();
          final loading = IOOverrides.runZoned(
            () => loadPlan(
              RepositorySelection(root.path),
              cancelled: cancellation.future,
              formats: ProjectFormats([dartProjectFormat]),
              evaluateExamples: true,
            ),
            createFile: (path) {
              if (path == '${root.path}/architecture.yaml') {
                return _ControlledReadFile(path, () {
                  active.complete();
                  return read.future;
                });
              }
              if (path == '${root.path}/reference.md') referenceProbes++;
              return Zone.root.run(() => File(path));
            },
          );
          await active.future;
          cancellation.complete();
          final result = await loading;
          if (lateError) {
            read.completeError(StateError('late read failure'));
          } else {
            read.complete(bytes);
          }
          await Future<void>.delayed(Duration.zero);
          return result;
        }, (error, stack) => uncaught.add(error));
        final result =
            await (pending ?? fail('Expected a guarded asynchronous load.'));
        expect(result.status, 'error');
        expect(result.plan, isNull);
        expect(result.policyHash, isNull);
        expect(referenceProbes, 0);
        expect(uncaught, isEmpty);
        final next = await loadPlan(
          RepositorySelection(root.path),
          formats: ProjectFormats([dartProjectFormat]),
          evaluateExamples: true,
        );
        expect(next.status, 'ok');
        expect(next.plan, isNotNull);
      },
    );
  }
  test('reference cancellation after passing examples retains the hash and stops loading', () async {
    final root = await Directory.systemTemp.createTemp('archway-cancel-ref-');
    addTearDown(() => root.delete(recursive: true));
    final path = await root.resolveSymbolicLinks();
    const policy = '''
version: 5
subsystems: []
projects: [{id: app, adapter: dart, package_roots: [./]}]
scope: [src/]
exclude: []
nodes:
  - id: app
    responsibility: App
    owns: [src/]
    public: []
    allows: []
    contracts: [first.md, later.md]
examples:
  - {from: src/future.dart, to: {path: src/other.dart}, expect: allowed}
''';
    final bytes = utf8.encode(policy);
    await File('$path/architecture.yaml').writeAsBytes(bytes);
    final cancellation = Completer<void>();
    final started = Completer<void>();
    final pending = Completer<bool>();
    final probes = <String>[];
    final native = _NativeFiles();
    final loading = IOOverrides.runZoned(
      () => loadPlan(
        RepositorySelection(path),
        formats: ProjectFormats([dartProjectFormat]),
        cancelled: cancellation.future,
        evaluateExamples: true,
      ),
      createFile: (file) => switch (file) {
        _ when file == '$path/first.md' => _ContractProbeFile(() {
          probes.add(file);
          started.complete();
        }, pending: pending.future),
        _ when file == '$path/later.md' => _ContractProbeFile(
          () => probes.add(file),
        ),
        _ => native.createFile(file),
      },
    );
    await Future.any<void>([
      started.future,
      loading.then((result) {
        if (!started.isCompleted) {
          fail(
            'Expected the first reference wait, got ${result.status}: '
            '${result.diagnostics.map((d) => d.code).join(', ')}',
          );
        }
      }),
    ]);
    cancellation.complete();
    final result = await loading.timeout(const Duration(seconds: 2));
    expect(result.status, 'error');
    expect(result.diagnostics.single.code, 'POLICY_LOAD_CANCELLED');
    expect(result.policyHash, 'sha256:${sha256.convert(bytes)}');
    expect(result.plan, isNull);
    pending.complete(false);
    await Future<void>.delayed(Duration.zero);
    expect(probes, ['$path/first.md']);
  });
  test('loads exact explicit empty-scope policy bytes with counts and no warnings', () async {
    final root = await Directory.systemTemp.createTemp('archway-plan-');
    addTearDown(() => root.delete(recursive: true));
    await File('${root.path}/architecture.yaml').writeAsString(
      'version: 5\nsubsystems: []\nprojects: [{id: app, adapter: dart, package_roots: [./]}]\nscope: []\nexclude: []\nnodes: []\n',
    );
    final result = await loadPlan(
      RepositorySelection(root.path),
      formats: ProjectFormats([dartProjectFormat]),
    );
    expect(
      result.status,
      'ok',
      reason: result.diagnostics
          .map((d) => '${d.code}:${d.message}:${d.rulePointer}')
          .join(';'),
    );
    expect((result.plan ?? fail('Expected a loaded Plan.')).projectCount, 1);
    expect((result.plan ?? fail('Expected a loaded Plan.')).nodeCount, 0);
    expect(
      result.policyHash,
      'sha256:a8ade7e8730bbebd6eccd424c7ea79fb3b666b815bcd0afc36695d457dfde4f1',
    );
    expect(result.diagnostics, isEmpty);
  });
  test(
    'owns future paths lexically with exclusion and scope precedence',
    () async {
      final result = await loadPolicy({
        'version': 5,
        'subsystems': <Object?>[],
        'projects': [
          {
            'id': 'app',
            'adapter': 'dart',
            'package_roots': ['./'],
          },
        ],
        'scope': ['src/'],
        'exclude': ['src/app/generated/'],
        'nodes': [
          {
            'id': 'app',
            'responsibility': 'Compose app',
            'owns': ['src/app/', 'outside/'],
            'public': <Object?>[],
            'allows': <Object?>[],
          },
        ],
      }, format: dartProjectFormat);
      expect(
        result.status,
        'ok',
        reason: result.diagnostics
            .map((d) => '${d.code}:${d.message}:${d.rulePointer}')
            .join(';'),
      );
      expect(
        (result.plan ?? fail('Expected a loaded Plan.'))
            .owner(r'./src\app\future.ts')
            .toJson(),
        {'path': 'src/app/future.ts', 'ownership': 'owned', 'owner_id': 'app'},
      );
      expect(
        (result.plan ?? fail('Expected a loaded Plan.'))
            .owner('src/app/generated/a.ts')
            .ownership,
        'excluded',
      );
      expect(
        (result.plan ?? fail('Expected a loaded Plan.'))
            .owner('outside/a.ts')
            .ownership,
        'outside_scope',
      );
      expect(
        (result.plan ?? fail('Expected a loaded Plan.'))
            .owner('src/app2/a.ts')
            .ownership,
        'unowned',
      );
      expect(result.diagnostics, isEmpty);
    },
  );
  test('exact files and directories sharing a name remain independent', () {
    final plan = Plan.validated(
      PlanVocabulary({}),
      ['lib/', 'single'],
      ['lib/a/tmp', 'out/'],
      [
        PlanNode('file', 'File', ['lib/a', 'single'], [], [], [], 1),
        PlanNode('dir', 'Directory', ['lib/a/'], [], [], [], 0),
      ],
    );
    for (final (path, state, id) in [
      ('lib/a', 'owned', 'file'),
      ('lib/a/', 'owned', 'dir'),
      (r'lib\a\nested\..\file', 'owned', 'dir'),
      ('lib/ab', 'unowned', null),
      ('lib/a/tmp', 'excluded', null),
      ('lib/a/tmp/child', 'owned', 'dir'),
      ('single', 'owned', 'file'),
      ('single/child', 'outside_scope', null),
      ('out/file', 'excluded', null),
      ('./', 'outside_scope', null),
    ]) {
      final result = plan.owner(path);
      expect((result.ownership, result.ownerId), (state, id), reason: path);
    }
  });
  test('local permission rejects stale or unrelated file assignments', () {
    const source = 'app/main.dart';
    const target = 'core/private.dart';
    final prior = Plan.validated(
      PlanVocabulary({}),
      ['./'],
      [],
      [
        PlanNode('app', 'App', ['./'], [], [], [], 0),
      ],
    );
    final plan = Plan.validated(
      PlanVocabulary({}),
      ['./'],
      [],
      [
        PlanNode('app', 'App', ['app/'], [], ['core'], [], 0),
        PlanNode('core', 'Core', ['core/'], ['core/api.dart'], [], [], 1),
      ],
    );
    for (final row in [
      prior.owner(target),
      plan.owner('core/api.dart'),
      const Ownership(target, 'owned', 'app'),
      plan.owner(target),
      null,
    ]) {
      final pair = plan.localPathPermission(
        source,
        target,
        assigned: (source: plan.owner(source), target: row),
      );
      expect((pair.target.path, pair.target.ownerId), (target, 'core'));
      expect(
        (pair.decision?.reason, pair.decision?.rulePointer),
        ('target_not_public', '/nodes/1/public'),
      );
    }
    final unowned = plan.localPathPermission('../escape', 'other/file');
    expect(
      (unowned.source, unowned.target.ownership, unowned.decision),
      (null, 'unowned', null),
    );
  });
  test('rejects overlapping future ownership even when excluded', () async {
    final result = await loadPolicy({
      'version': 5,
      'subsystems': <Object?>[],
      'projects': [
        {
          'id': 'app',
          'adapter': 'dart',
          'package_roots': ['./'],
        },
      ],
      'scope': <Object?>[],
      'exclude': ['./'],
      'nodes': [
        {
          'id': 'app',
          'responsibility': 'App',
          'owns': ['src/'],
          'public': <Object?>[],
          'allows': <Object?>[],
        },
        {
          'id': 'core',
          'responsibility': 'Core',
          'owns': ['src/future.ts'],
          'public': <Object?>[],
          'allows': <Object?>[],
        },
      ],
    }, format: dartProjectFormat);
    expect(result.status, 'invalid_policy');
    expect(result.diagnostics.single.code, 'OWNERSHIP_OVERLAP');
    expect(result.diagnostics.single.rulePointer, '/nodes/1/owns/0');
  });
  test(
    'node detail returns normalized direct context without transitive grants',
    () async {
      final result = await loadPolicy({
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
            'id': 'app',
            'responsibility': 'App',
            'owns': ['src/app/', 'src/app/a.ts', 'src/app/'],
            'public': ['src/app/index.ts'],
            'allows': ['core', 'app', 'core'],
          },
          {
            'id': 'core',
            'responsibility': 'Core',
            'owns': ['src/core/'],
            'public': <Object?>[],
            'allows': ['data'],
          },
          {
            'id': 'data',
            'responsibility': 'Data',
            'owns': <Object?>[],
            'public': <Object?>[],
            'allows': <Object?>[],
          },
        ],
      }, format: dartProjectFormat);
      expect(result.status, 'ok');
      expect((result.plan ?? fail('Expected a loaded Plan.')).node('app'), {
        'id': 'app',
        'responsibility': 'App',
        'parent_id': null,
        'ancestor_ids': <Object?>[],
        'owns': ['src/app/'],
        'public': ['src/app/index.ts'],
        'contracts': <Object?>[],
        'allows': [
          {'id': 'core', 'responsibility': 'Core'},
        ],
        'allowed_dependents': <Object?>[],
      });
      expect(
        ((result.plan ?? fail('Expected a loaded Plan.')).node('data') ??
            fail('Expected a declared node.'))['allowed_dependents'],
        [
          {'id': 'core', 'responsibility': 'Core'},
        ],
      );
      expect(
        (result.plan ?? fail('Expected a loaded Plan.')).node('absent'),
        isNull,
      );
    },
  );
  test(
    'public declarations reject directory intent before lexical normalization',
    () async {
      final result = await loadPolicy({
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
            'id': 'app',
            'responsibility': 'App',
            'owns': ['src/'],
            'public': ['src/a/..'],
            'allows': <Object?>[],
          },
        ],
      }, format: dartProjectFormat);
      expect(result.status, 'invalid_policy');
      expect(result.diagnostics.single.code, 'PUBLIC_PATH_NOT_FILE');
      expect(result.diagnostics.single.rulePointer, '/nodes/0/public/0');
    },
  );
  test(
    'public files must be owned in scope and exclusion has precedence',
    () async {
      for (final entry in {
        'src/private/a.ts': 'PUBLIC_PATH_EXCLUDED',
        'outside/a.ts': 'PUBLIC_PATH_OUTSIDE_SCOPE',
        'src/other/a.ts': 'PUBLIC_PATH_NOT_OWNED',
      }.entries) {
        final result = await loadPolicy({
          'version': 5,
          'subsystems': <Object?>[],
          'projects': [
            {
              'id': 'app',
              'adapter': 'dart',
              'package_roots': ['./'],
            },
          ],
          'scope': ['src/'],
          'exclude': ['src/private/'],
          'nodes': [
            {
              'id': 'app',
              'responsibility': 'App',
              'owns': ['src/app/'],
              'public': [entry.key],
              'allows': <Object?>[],
            },
          ],
        }, format: dartProjectFormat);
        expect(result.status, 'invalid_policy');
        expect(result.diagnostics.single.code, entry.value);
        expect(result.diagnostics.single.rulePointer, '/nodes/0/public/0');
      }
    },
  );
  test(
    'invalid nested lexical paths report their original policy pointer',
    () async {
      final result = await loadPolicy({
        'version': 5,
        'subsystems': <Object?>[],
        'projects': [
          {
            'id': 'app',
            'adapter': 'dart',
            'package_roots': ['a/../../'],
          },
        ],
        'scope': <Object?>[],
        'exclude': <Object?>[],
        'nodes': <Object?>[],
      }, format: dartProjectFormat);
      expect(result.status, 'invalid_policy');
      expect(result.diagnostics.single.code, 'POLICY_PATH_INVALID');
      expect(
        result.diagnostics.single.rulePointer,
        '/projects/0/package_roots/0',
      );
    },
  );
  test(
    'file permission needs a direct grant and exact target public file',
    () async {
      final result = await loadPolicy({
        'version': 5,
        'subsystems': <Object?>[],
        'projects': [
          {
            'id': 'app',
            'adapter': 'dart',
            'package_roots': ['./'],
          },
        ],
        'scope': ['src/'],
        'exclude': <Object?>[],
        'nodes': [
          {
            'id': 'core',
            'responsibility': 'Core',
            'owns': ['src/core/'],
            'public': ['src/core/api'],
            'allows': ['data'],
          },
          {
            'id': 'data',
            'responsibility': 'Data',
            'owns': ['src/data/'],
            'public': ['src/data/api'],
            'allows': <Object?>[],
          },
          {
            'id': 'app',
            'responsibility': 'App',
            'owns': ['src/app/'],
            'public': <Object?>[],
            'allows': ['core'],
          },
        ],
      }, format: dartProjectFormat);
      final plan = (result.plan ?? fail('Expected a loaded Plan.'));
      expect(plan.allows('app', 'data').reason, 'not_allowed');
      expect(plan.allows('app', 'data').rulePointer, '/nodes/2/allows');
      expect(plan.allows('core', 'data').reason, 'declared_allow');
      expect(plan.allows('core', 'data').rulePointer, isNull);
      expect(plan.allows('app', 'app').reason, 'same_owner');
      expect(plan.allows('app', 'app').rulePointer, isNull);
      expect(
        plan.allowsPaths('src/app/new', 'src/core/api').decision,
        'allowed',
      );
      expect(
        plan.allowsPaths('src/app/new', 'src/core/api').rulePointer,
        isNull,
      );
      expect(
        plan.allowsPaths('src/app/new', 'src/core/private').reason,
        'target_not_public',
      );
      expect(
        plan.allowsPaths('src/app/new', 'src/core/private').rulePointer,
        '/nodes/0/public',
      );
      expect(
        plan.allowsPaths('src/core/a', 'src/core/private').reason,
        'same_owner',
      );
      expect(
        plan.allowsPaths('src/core/a', 'src/core/private').rulePointer,
        isNull,
      );
      expect(
        plan.allowsPaths('src/app/a', 'src/data/private').reason,
        'not_allowed',
      );
      expect(
        plan.allowsPaths('src/app/a', 'src/data/private').rulePointer,
        '/nodes/2/allows',
      );
      expect(
        plan.allowsPaths('src/unowned/a', 'src/core/api').decision,
        'undetermined',
      );
      expect(
        plan.allowsPaths('src/unowned/a', 'src/core/api').rulePointer,
        isNull,
      );
      expect(
        plan.allowsPaths('src/app/a', 'src/unowned/api').rulePointer,
        isNull,
      );
    },
  );
  test(
    'unknown permission targets fail at the original allows pointer',
    () async {
      final result = await loadPolicy({
        'version': 5,
        'subsystems': <Object?>[],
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
            'id': 'app',
            'responsibility': 'App',
            'owns': <Object?>[],
            'public': <Object?>[],
            'allows': ['missing'],
          },
        ],
      }, format: dartProjectFormat);
      expect(result.status, 'invalid_policy');
      expect(result.diagnostics.single.code, 'UNKNOWN_NODE_ID');
      expect(result.diagnostics.single.rulePointer, '/nodes/0/allows/0');
    },
  );
  test('duplicate IDs fail independently within each namespace', () async {
    for (final kind in ['projects', 'nodes']) {
      final item = kind == 'projects'
          ? {
              'id': 'app',
              'adapter': 'dart',
              'package_roots': ['./'],
            }
          : {
              'id': 'app',
              'responsibility': 'App',
              'owns': <Object?>[],
              'public': <Object?>[],
              'allows': <Object?>[],
            };
      final result = await loadPolicy({
        'version': 5,
        'subsystems': <Object?>[],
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
        kind: [item, item],
      }, format: dartProjectFormat);
      expect(result.status, 'invalid_policy');
      expect(
        result.diagnostics.single.code,
        kind == 'nodes' ? 'DUPLICATE_NODE_ID' : 'DUPLICATE_PROJECT_ID',
      );
      expect(result.diagnostics.single.rulePointer, '/$kind/1/id');
    }
  });
  test(
    'missing local contracts warn while remote references remain metadata',
    () async {
      final requests = <Uri>[];
      final result = await HttpOverrides.runZoned(
        () => loadPolicy({
          'version': 5,
          'subsystems': <Object?>[],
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
              'id': 'app',
              'responsibility': 'App',
              'owns': <Object?>[],
              'public': <Object?>[],
              'allows': <Object?>[],
              'contracts': [
                'docs/./missing.md',
                'https://invalid.example/never-fetch',
                'docs/missing.md',
              ],
            },
          ],
        }, format: dartProjectFormat),
        createHttpClient: (_) => _RecordingHttpClient(requests),
      );
      expect(result.status, 'ok');
      expect(
        ((result.plan ?? fail('Expected a loaded Plan.')).node('app') ??
            fail('Expected a declared node.'))['contracts'],
        ['docs/missing.md', 'https://invalid.example/never-fetch'],
      );
      expect(result.diagnostics.single.code, 'CONTRACT_NOT_FOUND');
      expect(result.diagnostics.single.rulePointer, '/nodes/0/contracts/0');
      expect(result.diagnostics.single.path, 'docs/missing.md');
      expect(requests, isEmpty, reason: 'Remote contracts remain metadata.');
    },
  );
  test(
    'declared cycles show actual chains and original grants in admitted layers',
    () async {
      final result = await loadPolicy({
        'version': 5,
        'subsystems': [
          {
            'id': 's',
            'responsibility': 'Layered cycle',
            'layers': [
              {
                'id': 'first',
                'members': ['a', 'b', 'c'],
              },
            ],
          },
        ],
        'projects': [
          {
            'id': 'app',
            'adapter': 'dart',
            'package_roots': ['./'],
          },
        ],
        'scope': ['src/'],
        'exclude': <Object?>[],
        'nodes': [
          for (final (id, targets) in <(String, List<String>)>[
            ('z', ['y']),
            ('c', ['tail', 'b']),
            ('a', ['c']),
            ('y', ['x']),
            ('b', ['a']),
            ('x', ['z']),
            ('tail', []),
            ('self', ['self']),
          ])
            {
              'id': id,
              'responsibility': id,
              if (['a', 'b', 'c'].contains(id)) 'parent': 's',
              'owns': ['src/$id/'],
              'public': ['src/$id/api'],
              'allows': targets,
            },
        ],
      }, format: dartProjectFormat);
      expect(result.status, 'ok');
      expect(
        result.diagnostics.map(
          (d) => (d.code, d.severity, d.rulePointer, d.message),
        ),
        [
          (
            'POLICY_CYCLE',
            'warning',
            '/nodes/2/allows',
            'Declared dependency cycle: a → c → b → a. Evidence: '
                'a (/nodes/2/allows) → c; c (/nodes/1/allows) → b; '
                'b (/nodes/4/allows) → a.',
          ),
          (
            'POLICY_CYCLE',
            'warning',
            '/nodes/5/allows',
            'Declared dependency cycle: x → z → y → x. Evidence: '
                'x (/nodes/5/allows) → z; z (/nodes/0/allows) → y; '
                'y (/nodes/3/allows) → x.',
          ),
        ],
      );
      final plan = result.plan ?? fail('Expected a loaded Plan.');
      expect(plan.allows('a', 'c').decision, 'allowed');
      expect(plan.allows('c', 'b').decision, 'allowed');
      expect(
        plan.allowsPaths('src/b/file', 'src/a/api').reason,
        'declared_allow',
      );
      expect(plan.allows('a', 'b').reason, 'not_allowed');
      expect(plan.node('self')?['allows'], isEmpty);
      expect(plan.allows('self', 'self').decision, 'allowed');
    },
  );
  test(
    'unknown mapping keys identify their RFC6901 escaped property',
    () async {
      final result = await loadPolicy({
        'version': 5,
        'subsystems': <Object?>[],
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
            'id': 'app',
            'responsibility': 'App',
            'owns': <Object?>[],
            'public': <Object?>[],
            'allows': <Object?>[],
            'extra/~': true,
          },
        ],
      }, format: dartProjectFormat);
      expect(result.status, 'invalid_policy');
      expect(result.diagnostics.single.code, 'POLICY_SCHEMA_INVALID');
      expect(result.diagnostics.single.rulePointer, '/nodes/0/extra~1~0');
    },
  );
  test('selected original owns keeps every normalized declaration beside minimized ownership', () async {
    final result = await loadPolicy({
      'version': 5,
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
          'id': 'app',
          'responsibility': 'App',
          'owns': ['a/', 'a/./b/', r'a\b\', 'a/exact.dart', '..foo/'],
          'public': <Object?>[],
          'allows': <Object?>[],
        },
        {
          'id': 'unselected',
          'responsibility': 'Unselected',
          'owns': ['b/', 'b/./nested/', r'b\nested\'],
          'public': <Object?>[],
          'allows': <Object?>[],
        },
      ],
      'subsystems': <Object?>[],
      'structure': {
        'occupancy': {
          'owns': ['app', 'app'],
        },
      },
    }, format: dartProjectFormat);
    expect(result.status, 'ok');
    final plan = result.plan ?? fail('Expected a loaded Plan.');
    final node = plan.nodes.first;
    expect(node.originalOwns.map((own) => (own.path, own.pointer)), [
      ('a/', '/nodes/0/owns/0'),
      ('a/b/', '/nodes/0/owns/1'),
      ('a/b/', '/nodes/0/owns/2'),
      ('a/exact.dart', '/nodes/0/owns/3'),
      ('..foo/', '/nodes/0/owns/4'),
    ]);
    expect(node.owns, ['..foo/', 'a/']);
    final unselected = plan.nodes.last;
    expect(unselected.id, 'unselected');
    expect(unselected.owns, ['b/']);
    expect(unselected.originalOwns, isEmpty);
    expect(plan.owner('b/nested/future.dart').ownerId, 'unselected');
    expect(plan.owner('a/b/future.dart').ownerId, 'app');
    expect(plan.owner('a/exact.dart/child.dart').ownerId, 'app');
    expect(plan.structure.occupiedOwns, {'app'});
    expect(() => node.originalOwns.clear(), throwsUnsupportedError);
    expect(() => plan.structure.occupiedOwns.clear(), throwsUnsupportedError);
    final supplied = [const OriginalOwnsOccurrence('z/', '/original/0')];
    final frozen = PlanNode(
      'z',
      'Z',
      ['z/'],
      [],
      [],
      [],
      0,
      null,
      [],
      supplied,
    );
    supplied.clear();
    expect(frozen.originalOwns.single.path, 'z/');
  });
  test(
    'normalizes the whole plan before evaluating ownership overlaps',
    () async {
      final result = await loadPolicy({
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
            'owns': ['src/'],
            'public': <Object?>[],
            'allows': <Object?>[],
          },
          {
            'id': 'b',
            'responsibility': 'B',
            'owns': ['src/'],
            'public': <Object?>[],
            'allows': <Object?>[],
          },
          {
            'id': 'c',
            'responsibility': 'C',
            'owns': ['../escape'],
            'public': <Object?>[],
            'allows': <Object?>[],
          },
        ],
      }, format: dartProjectFormat);
      expect(result.status, 'invalid_policy');
      expect(result.diagnostics.single.code, 'POLICY_PATH_INVALID');
      expect(result.diagnostics.single.rulePointer, '/nodes/2/owns/0');
    },
  );
  test('normalized path sets are ordered by Unicode code point', () async {
    final result = await loadPolicy({
      'version': 5,
      'subsystems': <Object?>[],
      'projects': [
        {
          'id': 'app',
          'adapter': 'dart',
          'package_roots': ['./'],
        },
      ],
      'scope': ['src/'],
      'exclude': <Object?>[],
      'nodes': [
        {
          'id': 'app',
          'responsibility': 'App',
          'owns': ['src/'],
          'public': ['src/😀', 'src/\ue000'],
          'allows': <Object?>[],
        },
      ],
    }, format: dartProjectFormat);
    expect(
      ((result.plan ?? fail('Expected a loaded Plan.')).node('app') ??
          fail('Expected a declared node.'))['public'],
      ['src/\ue000', 'src/😀'],
    );
  });
  test('malformed bytes retain their real hash and return invalid_policy', () async {
    final root = await Directory.systemTemp.createTemp('archway-bad-policy-');
    addTearDown(() => root.delete(recursive: true));
    await File('${root.path}/architecture.yaml').writeAsString('[');
    final result = await loadPlan(
      RepositorySelection(root.path),
      formats: ProjectFormats([dartProjectFormat]),
    );
    expect(result.status, 'invalid_policy');
    expect(result.plan, isNull);
    expect(
      result.policyHash,
      'sha256:245843abef9e72e7efac30138a994bf6301e7e1d7d7042a33d42e863d2638811',
    );
    expect(result.diagnostics.single.code, 'POLICY_PARSE_ERROR');
  });

  test('missing policy is a read error with no invented hash', () async {
    final root = await Directory.systemTemp.createTemp(
      'archway-missing-policy-',
    );
    addTearDown(() => root.delete(recursive: true));
    final result = await loadPlan(
      RepositorySelection(root.path),
      formats: ProjectFormats([dartProjectFormat]),
    );
    expect(result.status, 'error');
    expect(result.policyHash, isNull);
    expect(result.diagnostics.single.code, 'POLICY_READ_FAILED');
  });

  test(
    'empty policy still requires the closed typed versioned root shape',
    () async {
      final root = await Directory.systemTemp.createTemp('archway-shape-');
      addTearDown(() => root.delete(recursive: true));
      await File('${root.path}/architecture.yaml').writeAsString(
        'projects: [{id: app, adapter: dart, package_roots: [./]}]\nscope: []\nexclude: []\nnodes: []\n',
      );
      final result = await loadPlan(
        RepositorySelection(root.path),
        formats: ProjectFormats([dartProjectFormat]),
      );
      expect(result.status, 'invalid_policy');
      expect(result.diagnostics.single.code, 'POLICY_SCHEMA_INVALID');
      expect(result.diagnostics.single.rulePointer, '/version');
    },
  );

  test(
    'scope-only empty plan validates without inspecting future source files',
    () async {
      final root = await Directory.systemTemp.createTemp('archway-not-yet-');
      addTearDown(() => root.delete(recursive: true));
      await File('${root.path}/architecture.yaml').writeAsString(
        'version: 5\nsubsystems: []\nprojects: [{id: app, adapter: dart, package_roots: [./]}]\nscope: [src/]\nexclude: []\nnodes: []\n',
      );
      final result = await loadPlan(
        RepositorySelection(root.path),
        formats: ProjectFormats([dartProjectFormat]),
      );
      expect(
        result.status,
        'ok',
        reason: result.diagnostics
            .map((d) => '${d.code}:${d.message}:${d.rulePointer}')
            .join(';'),
      );
      expect((result.plan ?? fail('Expected a loaded Plan.')).nodeCount, 0);
      expect(result.diagnostics, isEmpty);
    },
  );
}

Future<PlanLoad> loadPolicy(
  Map<String, Object?> policy, {
  required ProjectFormat format,
}) async {
  final root = await Directory.systemTemp.createTemp('archway-policy-');
  addTearDown(() => root.delete(recursive: true));
  await File('${root.path}/architecture.yaml')
      .writeAsString(jsonEncode(policy));
  return loadPlan(
    RepositorySelection(root.path),
    formats: ProjectFormats([format]),
  );
}

class _ControlledReadFile implements File {
  @override
  final String path;
  final Future<Uint8List> Function() read;

  _ControlledReadFile(this.path, this.read);

  @override
  Future<Uint8List> readAsBytes() => read();

  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// Observe requests, not harmless client construction, without opening a socket.
class _RecordingHttpClient implements HttpClient {
  _RecordingHttpClient(this.requests);

  final List<Uri> requests;

  @override
  Future<HttpClientRequest> getUrl(Uri url) => openUrl('GET', url);

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) {
    requests.add(url);
    return Future.error(StateError('Unexpected contract request: $url'));
  }

  @override
  // This networkless recorder owns no connection or socket to release.
  // ignore: no-empty-block
  void close({bool force = false}) {}

  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Map<String, Object?> _flatPolicy(List<String> moduleIds) => {
  'version': 5,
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
    for (final id in moduleIds)
      {
        'id': id,
        'responsibility': id,
        'owns': <Object?>[],
        'public': <Object?>[],
        'allows': <Object?>[],
      },
  ],
  'subsystems': <Object?>[],
};

Map<String, Object?> layerPolicy() => {
  'version': 5,
  'projects': [
    {
      'id': 'app',
      'adapter': 'dart',
      'package_roots': ['./'],
    },
  ],
  'scope': ['src/'],
  'exclude': <Object?>[],
  'nodes': [
    for (final id in ['b', 'a', 'grandchild', 'root_module'])
      {
        'id': id,
        'responsibility': id,
        'owns': ['src/$id/'],
        'public': ['src/$id/api'],
        'allows': id == 'b' || id == 'grandchild' ? ['b'] : ['a', 'b'],
        if (id != 'root_module') 'parent': id == 'grandchild' ? 'empty' : 'z',
      },
  ],
  'subsystems': <Map<String, Object?>>[
    {
      'id': 'z',
      'responsibility': 'Z',
      'layers': [
        {
          'id': 'upper',
          'members': ['a'],
        },
        {
          'id': 'lower',
          'members': ['b', 'empty'],
        },
      ],
    },
    {'id': 'empty', 'responsibility': 'Empty', 'parent': 'z'},
  ],
};

// One declarative fixture expresses the hand-specified within/across moves.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity
Map<String, Object?> nestedLayerPolicy(String move) => {
  'version': 5,
  'projects': [
    {
      'id': 'app',
      'adapter': 'dart',
      'package_roots': ['./'],
    },
  ],
  'scope': ['src/'],
  'exclude': <Object?>[],
  'nodes': [
    for (final id in ['base', 'detail', 'peer', 'y', 'root'])
      {
        'id': id,
        'responsibility': id,
        'owns': ['src/$id/'],
        'public': ['src/$id/api'],
        'allows': <String>[],
        if (id != 'root')
          'parent': id == 'y' || (id == 'detail' && move == 'across')
              ? 'Y'
              : id == 'detail' && move == 'within'
              ? 'Q'
              : 'X',
      },
  ],
  'subsystems': [
    {
      'id': 'S',
      'responsibility': 'S',
      if (move != 'unlayered')
        'layers': [
          {
            'id': 'first',
            'members': ['X'],
          },
          {
            'id': 'gap',
            'members': ['empty'],
          },
          {
            'id': 'last',
            'members': ['Y'],
          },
        ],
    },
    {
      'id': 'X',
      'responsibility': 'X',
      'parent': 'S',
      'layers': [
        {
          'id': 'first',
          'members': ['base'],
        },
        {
          'id': 'last',
          'members': [
            'peer',
            if (move != 'across') move == 'within' ? 'Q' : 'detail',
          ],
        },
      ],
    },
    {'id': 'Y', 'responsibility': 'Y', 'parent': 'S'},
    {'id': 'empty', 'responsibility': 'Empty', 'parent': 'S'},
    if (move == 'within') {'id': 'Q', 'responsibility': 'Q', 'parent': 'X'},
  ],
};

final class _NativeFiles extends IOOverrides {}

final class _ContractProbeFile implements File {
  final void Function() _probe;
  final Future<bool>? pending;
  _ContractProbeFile(this._probe, {this.pending});
  @override
  Future<bool> exists() {
    _probe();
    return pending ?? Future.value(false);
  }

  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
