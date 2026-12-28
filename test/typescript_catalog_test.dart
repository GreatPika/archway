import 'dart:convert';
import 'dart:io';

import 'package:archway/src/adapters/dart/project_format.dart';
import 'package:archway/src/adapters/typescript/project_format.dart';
import 'package:archway/src/adapters/typescript/use_catalogs.g.dart';
import 'package:archway/src/core/plan/project_format.dart';
import 'package:archway/src/core/plan/policy_definition.dart';
import 'package:archway/src/policy_loading/policy_loader.dart';
import 'package:test/test.dart';

// Independent catalog boundary examples stay together with their negative spellings.
// ignore: source-lines-of-code, halstead-volume, maintainability-index
void main() {
  final reference =
      Platform.environment['ARCHWAY_TYPESCRIPT_CATALOG_REFERENCE'];
  if (reference != null) {
    // Assertions live in the shared native-inventory and real Plan transaction.
    // ignore: missing-test-assertion
    test(
      'independent native inventories agree through every planned query',
      () => _verifyReference(reference),
    );
  }
  // Independent D-002/A-017 worked examples: prefix-only members and subpaths
  // must survive the real detached format boundary, not a URI-head projection.
  for (final (specifier, key) in [
    ('fs', 'node:fs'),
    ('node:fs', 'node:fs'),
    ('fs/promises', 'node:fs/promises'),
    ('node:fs/promises', 'node:fs/promises'),
    ('node:test', 'node:test'),
    ('node:test/reporters', 'node:test/reporters'),
  ]) {
    test('closed builtin vocabulary retains $specifier as $key', () {
      expect(nodeBuiltinSpecifiers[specifier], key);
    });
    test('detached format admits the full builtin key $key for $specifier', () {
      expect(typescriptProjectFormat.admitsUseSelector(key), isTrue);
    });
    test('detached format compares builtin literal $specifier with $key', () {
      expect(
        typescriptProjectFormat.admitsUseSpecifier(key, specifier),
        isTrue,
      );
      expect(typescriptProjectFormat.admitsPackageSelector(key), isFalse);
    });
  }
  for (final value in [
    'test',
    'test/reporters',
    'node:FS',
    'node:invented',
    'node:fs/promises/more',
  ]) {
    test('closed builtin vocabulary rejects $value', () {
      expect(nodeBuiltinSpecifiers[value], isNull);
      expect(
        typescriptProjectFormat.admitsUseSpecifier('node:fs', value),
        isFalse,
      );
    });
  }
  test('full builtin keys cannot borrow another entry', () {
    expect(
      typescriptProjectFormat.admitsUseSpecifier('node:fs', 'node:fs/promises'),
      isFalse,
    );
    expect(
      typescriptProjectFormat.admitsUseSpecifier('node:fs/promises', 'fs'),
      isFalse,
    );
    for (final key in ['node:FS', 'node:invented', 'node:fs/extra']) {
      expect(typescriptProjectFormat.admitsUseSelector(key), isFalse);
    }
  });
  test(
    'compiler libraries accept canonical keys and compare canonical literals',
    () {
      for (final name in [
        'es5',
        'es2022',
        'es2022.array',
        'dom',
        'decorators.legacy',
      ]) {
        expect(typescriptLibraryNames, contains(name));
        expect(
          typescriptProjectFormat.admitsUseSelector('ts_lib:$name'),
          isTrue,
        );
        expect(
          typescriptProjectFormat.admitsUseSpecifier(
            'ts_lib:$name',
            name.toUpperCase(),
          ),
          isTrue,
        );
        expect(
          typescriptProjectFormat.admitsPackageSelector('ts_lib:$name'),
          isFalse,
        );
      }
      for (final name in [
        'ES2022',
        'lib.es2022.d.ts',
        'invented',
        'es2022/array',
      ]) {
        expect(
          typescriptProjectFormat.admitsUseSelector('ts_lib:$name'),
          isFalse,
        );
      }
      expect(
        typescriptProjectFormat.admitsUseSpecifier('ts_lib:es2022', 'es2021'),
        isFalse,
      );
    },
  );
  test('canonical compiler library selectors use the closed catalog', () {
    expect(
      typescriptProjectFormat.admitsUseSelector('ts_lib:es2022.array'),
      isTrue,
    );
  });
  test(
    'compiler library literals compare canonically without changing keys',
    () {
      expect(
        typescriptProjectFormat.admitsUseSpecifier('ts_lib:es2022', 'ES2022'),
        isTrue,
      );
      expect(
        typescriptProjectFormat.admitsUseSpecifier('ts_lib:es2022', 'ES2021'),
        isFalse,
      );
    },
  );
}

// One independent inventory is compared with detached data and the same admitted Plan.
// Splitting this transaction would obscure which expected inventory drives its queries.
// ignore: source-lines-of-code, halstead-volume, maintainability-index
Future<void> _verifyReference(String path) async {
  final data =
      jsonDecode(await File(path).readAsString()) as Map<String, Object?>;
  final accepted = (data['accepted'] as Map<String, Object?>)
      .cast<String, String>();
  final rejected = (data['rejected'] as List<Object?>).cast<String>();
  final libraries = (data['libraries'] as List<Object?>).cast<String>();
  expect(
    (data['version'], data['platform'], data['arch']),
    ('v26.15.0', 'linux', 'x64'),
  );
  expect(nodeBuiltinSpecifiers, accepted);
  expect(typescriptLibraryNames, unorderedEquals(libraries));
  final root = await Directory.systemTemp.createTemp('archway-catalog-plan-');
  addTearDown(() => root.delete(recursive: true));
  final keys = {
    ...accepted.values,
    for (final name in libraries) 'ts_lib:$name',
  };
  await File('${root.path}/architecture.yaml').writeAsString(
    jsonEncode({
      'version': 5,
      'scope': ['./'],
      'exclude': <String>[],
      'subsystems': <Object?>[],
      'projects': [
        {
          'id': 'dart',
          'adapter': 'dart',
          'package_roots': ['./'],
        },
        {
          'id': 'ts',
          'adapter': 'typescript',
          'package_roots': ['./'],
          'tsconfig': 'tsconfig.json',
        },
      ],
      'nodes': [
        {
          'id': 'app',
          'responsibility': 'App',
          'owns': ['src/'],
          'allows': <String>[],
          'public': <String>[],
        },
      ],
      'external_dependencies': {
        'modules': {
          'app': {'allow': keys.toList()},
        },
      },
    }),
  );
  final loaded = await loadPlan(
    RepositorySelection(root.path),
    formats: ProjectFormats([dartProjectFormat, typescriptProjectFormat]),
  );
  expect(loaded.status, 'ok');
  final plan = loaded.plan ?? fail('Expected an admitted Plan.');
  for (final entry in accepted.entries) {
    expect(
      typescriptProjectFormat.admitsUseSpecifier(entry.value, entry.key),
      isTrue,
      reason: entry.key,
    );
    expect(
      plan
          .namedPermission('src/planned.ts', entry.value, specifier: entry.key)
          .decision
          .decision,
      'allowed',
      reason: entry.key,
    );
  }
  for (final name in libraries) {
    expect(
      typescriptProjectFormat.admitsUseSpecifier(
        'ts_lib:$name',
        name.toUpperCase(),
      ),
      isTrue,
      reason: name,
    );
    expect(
      plan
          .namedPermission(
            'src/planned.ts',
            'ts_lib:$name',
            specifier: name.toUpperCase(),
          )
          .decision
          .decision,
      'allowed',
      reason: name,
    );
  }
  for (final spelling in rejected) {
    expect(
      typescriptProjectFormat.admitsUseSpecifier('node:fs', spelling),
      isFalse,
      reason: spelling,
    );
  }
}
