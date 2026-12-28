import 'dart:io';

import 'package:path/path.dart' as p;

import 'package:archway/src/adapters/typescript/manifests.dart';
import 'package:archway/src/observations/observed_inputs.dart';
import 'package:test/test.dart';

import 'support/typescript/manifest_fixture.dart';

// One prepared-input matrix keeps workspace signals, native constraints and
// localized refusal oracles beside the original-route replay witness.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index
void main() {
  late TypeScriptManifestFixture fixture;
  setUp(() async {
    final temporary = await Directory.systemTemp.createTemp(
      'archway-ts-manifest-',
    );
    fixture = TypeScriptManifestFixture(
      Directory(await temporary.resolveSymbolicLinks()),
    );
    addTearDown(() => temporary.delete(recursive: true));
  });

  test(
    'pnpm workspace aliases retain the actual native package identity',
    () async {
      await fixture.workspace('pnpm');
      await fixture.write('packages/app/package.json', {
        'name': 'app',
        'dependencies': {'alias': 'workspace:@scope/actual@^1'},
      });
      final root =
          (await fixture.read()).index['packages/app/']!
              as TypeScriptManifestRoot;
      final alias =
          root.collections['dependencies']!.names['alias']!.single
              as TypeScriptDependency;
      expect(
        [alias.packageName, alias.originRequirement],
        ['@scope/actual', 'workspace'],
      );
    },
  );

  for (final manager in ['npm', 'pnpm']) {
    test(
      '$manager retains sections, aliases, constraints and physical role without uses',
      () async {
        await fixture.workspace(manager);
        await fixture.write('packages/app/package.json', {
          'name': 'app',
          'dependencies': {'alias': 'npm:@scope/actual@^2.0.0'},
          'devDependencies': {'tool': '^1.0.0'},
          'peerDependencies': {'peer': '^3.0.0'},
          'peerDependenciesMeta': {
            'peer': {'optional': true},
          },
          'optionalDependencies': {'optional': 'file:../optional'},
        });
        final result = await fixture.read();
        expect(result.index.keys, ['packages/app/']);
        final root = result.index['packages/app/']! as TypeScriptManifestRoot;
        expect(root.workspace?.manager, manager);
        expect(root.workspace?.root, './');
        expect(root.workspace?.importer, 'packages/app');
        expect(root.mainManifest?.path, 'packages/app/package.json');
        expect(root.mainFact?.qualifiedName, 'app');
        expect(root.collections.keys, [
          'dependencies',
          'dev_dependencies',
          'peer_dependencies',
          'optional_dependencies',
          'overrides',
        ]);
        final alias =
            root.collections['dependencies']!.names['alias']!.single
                as TypeScriptDependency;
        expect(alias.nativeSection, 'dependencies');
        expect(alias.constraint, 'npm:@scope/actual@^2.0.0');
        expect(alias.effectiveConstraint, 'npm:@scope/actual@^2.0.0');
        expect(alias.packageName, '@scope/actual');
        expect(alias.originRequirement, 'registry');
        final optional =
            root.collections['optional_dependencies']!.names['optional']!.single
                as TypeScriptDependency;
        expect(optional.nativeSection, 'optionalDependencies');
        expect(optional.originRequirement, 'path');
        expect(result.issues, isEmpty);
        expect(result.observations, isNotEmpty);
      },
    );

    test('$manager overrides constrain only existing declarations', () async {
      await fixture.workspace(
        manager,
        manifest: {
          if (manager == 'npm') 'overrides': {'present': '^2', 'absent': '^9'},
          if (manager == 'pnpm')
            'pnpm': {
              'overrides': {'present': '^2', 'absent': '^9'},
            },
        },
      );
      await fixture.write('packages/app/package.json', {
        'name': 'app',
        'dependencies': {'present': '^1'},
      });
      final result = await fixture.read();
      expect(result.index.keys, ['packages/app/']);
      final root = result.index['packages/app/']!;
      final present =
          root.collections['dependencies']!.names['present']!.single
              as TypeScriptDependency;
      expect(present.constraint, '^1');
      expect(present.effectiveConstraint, '^2');
      expect(root.mainNamePresence('absent'), (present: false, complete: true));
      expect(root.collections['dependencies']!.names.keys, ['present']);
    });
  }

  test('npm override references use the owning root declaration', () async {
    await fixture.workspace(
      'npm',
      manifest: {
        'dependencies': {'base': '^2'},
        'overrides': {'present': r'$base'},
      },
    );
    await fixture.write('packages/app/package.json', {
      'name': 'app',
      'dependencies': {'present': '^1'},
    });
    final result = await fixture.read();
    final present =
        result
                .index['packages/app/']!
                .collections['dependencies']!
                .names['present']!
                .single
            as TypeScriptDependency;
    expect(present.effectiveConstraint, '^2');
    expect(result.issues, isEmpty);
  });

  test(
    'pnpm parent overrides constrain the source member independently',
    () async {
      await fixture.workspace(
        'pnpm',
        manifest: {
          'pnpm': {
            'overrides': {'app>present': '^2'},
          },
        },
      );
      await fixture.write('packages/app/package.json', {
        'name': 'app',
        'dependencies': {'present': '^1', 'kept': '^3'},
      });
      final result = await fixture.read();
      final names =
          result.index['packages/app/']!.collections['dependencies']!.names;
      expect(
        (names['present']!.single as TypeScriptDependency).effectiveConstraint,
        '^2',
      );
      expect(
        (names['kept']!.single as TypeScriptDependency).effectiveConstraint,
        '^3',
      );
    },
  );

  for (final example
      in <({String name, Map<String, String> overrides, String? expected})>[
        (
          name: 'matching parent beats generic',
          overrides: {'app>present': '^2', 'present': '^3'},
          expected: '^2',
        ),
        (
          name: 'qualified dependency stays unknown',
          overrides: {'present@^1': '^2', 'present': '^3'},
          expected: null,
        ),
        (
          name: 'qualified parent stays unknown',
          overrides: {'app@^1>present': '^2', 'present': '^3'},
          expected: null,
        ),
        (
          name: 'qualified dependency competes with matching parent',
          overrides: {'present@^1': '^3', 'app>present': '^2'},
          expected: null,
        ),
        (
          name: 'irrelevant parent does not constrain',
          overrides: {'other>present': '^2', 'present': '^3'},
          expected: '^3',
        ),
        (
          name: 'irrelevant qualified parent does not constrain',
          overrides: {'other@^1>present': '^2', 'present': '^3'},
          expected: '^3',
        ),
        (name: 'generic alone', overrides: {'present': '^3'}, expected: '^3'),
        (
          name: 'parent alone',
          overrides: {'app>present': '^2'},
          expected: '^2',
        ),
      ]) {
    for (final reversed
        in example.overrides.length > 1 ? [false, true] : [false]) {
      test(
        'pnpm overlapping overrides ${example.name} reversed=$reversed',
        () async {
          final entries = example.overrides.entries;
          await fixture.workspace(
            'pnpm',
            manifest: {
              'pnpm': {
                'overrides': Map.fromEntries(
                  reversed ? entries.toList().reversed : entries,
                ),
              },
            },
          );
          await fixture.write('packages/app/package.json', {
            'name': 'app',
            'dependencies': {'present': '^1', 'kept': '^4'},
          });
          final result = await fixture.read();
          final names =
              result.index['packages/app/']!.collections['dependencies']!.names;
          final present = names['present']!.single as TypeScriptDependency;
          final kept = names['kept']!.single as TypeScriptDependency;
          expect([
            present.effectiveConstraint,
            present.constraintFailure == null,
          ], example.expected == null ? ['', false] : [example.expected, true]);
          expect(
            [kept.effectiveConstraint, kept.constraintFailure],
            ['^4', null],
          );
          expect(
            result.issues.map((i) => i['rule_pointer']),
            example.expected == null ? ['/binding/dependencies'] : isEmpty,
          );
        },
      );
    }
  }

  test(
    'unsupported manager lock leaves workspace authority unproved',
    () async {
      await fixture.workspace('npm');
      await fixture.write('yarn.lock', '# prepared foreign manager metadata');
      await fixture.write('packages/app/package.json', {'name': 'app'});
      final result = await fixture.read();
      expect(
        result.issues.map((i) => i['code']),
        contains('TYPESCRIPT_WORKSPACE_UNPROVED'),
      );
      expect(
        (result.index['packages/app/']! as TypeScriptManifestRoot).workspace,
        isNull,
      );
    },
  );

  test(
    'invalid aliases retain names without claiming registry identity',
    () async {
      await fixture.workspace('npm');
      await fixture.write('packages/app/package.json', {
        'name': 'app',
        'dependencies': {'alias': 'npm:@invalid'},
      });
      final result = await fixture.read();
      final alias =
          result
                  .index['packages/app/']!
                  .collections['dependencies']!
                  .names['alias']!
                  .single
              as TypeScriptDependency;
      expect(alias.originRequirement, 'unknown');
      expect(
        result.issues.map((i) => i['code']),
        contains('PACKAGE_DEPENDENCY_ANALYSIS_FAILED'),
      );
    },
  );

  test(
    'version-qualified overrides leave only the affected constraint unproved',
    () async {
      await fixture.workspace(
        'pnpm',
        manifest: {
          'pnpm': {
            'overrides': {'present@^1': '^2'},
          },
        },
      );
      await fixture.write('packages/app/package.json', {
        'name': 'app',
        'dependencies': {'present': '^1', 'kept': '^3'},
      });
      final result = await fixture.read();
      final names =
          result.index['packages/app/']!.collections['dependencies']!.names;
      expect(
        (names['present']!.single as TypeScriptDependency).constraintFailure,
        isNotNull,
      );
      expect(
        (names['kept']!.single as TypeScriptDependency).constraintFailure,
        isNull,
      );
      expect(
        (names['kept']!.single as TypeScriptDependency).effectiveConstraint,
        '^3',
      );
    },
  );

  test('a linked manifest cannot substitute its parent for the selected package directory', () async {
    await fixture.workspace('npm');
    await fixture.write('packages/shared/package.json', {
      'name': 'app',
      'dependencies': {'kept': '^1'},
    });
    await Directory('${fixture.root.path}/packages/app')
        .create(recursive: true);
    await Link('${fixture.root.path}/packages/app/package.json')
        .create('../shared/package.json');
    final result = await fixture.read();
    final root = result.index['packages/app/']! as TypeScriptManifestRoot;
    expect(
      root.canonicalDirectory,
      p.join(fixture.root.path, 'packages', 'app'),
    );
    expect(root.mainManifest?.path, 'packages/shared/package.json');
    expect(root.workspace, isNull);
    expect(root.collections['dependencies']!.names.keys, ['kept']);
  });

  test('unreadable ancestor membership cannot certify a competing nested workspace', () async {
    await fixture.workspace('pnpm');
    await fixture.write('pnpm-workspace.yaml', '{');
    await fixture.write('packages/app/package.json', {'name': 'app'});
    await fixture.write('packages/app/package-lock.json', {
      'lockfileVersion': 3,
      'packages': {
        '': {'name': 'app'},
      },
    });
    final result = await fixture.read();
    expect(
      (result.index['packages/app/']! as TypeScriptManifestRoot).workspace,
      isNull,
    );
    expect(
      result.issues.map((i) => i['code']),
      contains('TYPESCRIPT_WORKSPACE_UNPROVED'),
    );
  });

  test(
    'malformed peer metadata leaves optionality unproved without losing names',
    () async {
      await fixture.workspace('pnpm');
      await fixture.write('packages/app/package.json', {
        'name': 'app',
        'peerDependencies': {'peer': '^1'},
        'peerDependenciesMeta': {
          'peer': {'optional': 'yes'},
        },
      });
      final result = await fixture.read();
      final peer =
          result
                  .index['packages/app/']!
                  .collections['peer_dependencies']!
                  .names['peer']!
                  .single
              as TypeScriptDependency;
      expect(peer.constraintFailure, isNotNull);
      expect(
        result
            .index['packages/app/']!
            .collections['peer_dependencies']!
            .mainNamesComplete,
        true,
      );
    },
  );

  test('a main-name-only demand retains the manifest identity without declaration sections', () async {
    await fixture.write('packages/app/package.json', {'name': 'app'});
    final result = await readTypeScriptManifests(
      fixture.request(nameOnly: true),
      () => false,
    );
    expect(result.index.keys, ['packages/app/']);
    expect(result.index['packages/app/']!.mainFact?.qualifiedName, 'app');
    expect(result.index['packages/app/']!.collections, isEmpty);
    expect(result.issues, isEmpty);
  });

  for (final manager in ['npm', 'pnpm']) {
    for (final override in <Object?>[
      null,
      <String, Object?>{'.': null},
    ]) {
      test(
        '$manager retains a malformed explicit override $override as a local unknown',
        () async {
          final overrides = {'present': override};
          await fixture.workspace(
            manager,
            manifest: {
              if (manager == 'npm') 'overrides': overrides,
              if (manager == 'pnpm') 'pnpm': {'overrides': overrides},
            },
          );
          await fixture.write('packages/app/package.json', {
            'name': 'app',
            'dependencies': {'present': '^1', 'kept': '^3'},
          });
          final result = await fixture.read();
          final names =
              result.index['packages/app/']!.collections['dependencies']!.names;
          expect(
            (names['present']!.single as TypeScriptDependency)
                .constraintFailure,
            isNotNull,
          );
          expect(
            (names['kept']!.single as TypeScriptDependency).constraintFailure,
            isNull,
          );
          expect(
            (names['kept']!.single as TypeScriptDependency).effectiveConstraint,
            '^3',
          );
          expect(result.issues.map((i) => i['rule_pointer']), [
            '/binding/dependencies',
          ]);
        },
      );
    }
  }

  test('override containers distinguish npm nested rules from unsupported pnpm values', () async {
    await fixture.workspace(
      'npm',
      manifest: {
        'overrides': {
          'present': {'nested': '^2'},
        },
      },
    );
    await fixture.write('packages/app/package.json', {
      'name': 'app',
      'dependencies': {'present': '^1'},
    });
    final npm = await fixture.read();
    final npmDependency =
        npm
                .index['packages/app/']!
                .collections['dependencies']!
                .names['present']!
                .single
            as TypeScriptDependency;
    expect(npmDependency.effectiveConstraint, '^1');
    expect(npm.issues, isEmpty);
    await File('${fixture.root.path}/package-lock.json').delete();
    await fixture.workspace(
      'pnpm',
      manifest: {
        'pnpm': {
          'overrides': {
            'present': {'nested': '^2'},
          },
        },
      },
    );
    final pnpm = await fixture.read();
    final pnpmDependency =
        pnpm
                .index['packages/app/']!
                .collections['dependencies']!
                .names['present']!
                .single
            as TypeScriptDependency;
    expect(pnpmDependency.constraintFailure, isNotNull);
  });

  test('peer optionality and local override conflicts retain independent declarations', () async {
    await fixture.workspace('npm');
    await fixture.write('package.json', {
      'name': 'workspace',
      'dependencies': {'direct': '^1'},
      'peerDependencies': {'peer': '^1'},
      'peerDependenciesMeta': {
        'peer': {'optional': true},
      },
      'overrides': {'direct': '^2'},
    });
    final result = await fixture.read(packageRoot: './');
    final root = result.index['./']!;
    final direct =
        root.collections['dependencies']!.names['direct']!.single
            as TypeScriptDependency;
    final peer =
        root.collections['peer_dependencies']!.names['peer']!.single
            as TypeScriptDependency;
    expect(direct.constraintFailure, isNotNull);
    expect(peer.optional, true);
    expect(root.collections['dependencies']!.mainNamesComplete, true);
    expect(
      result.issues.map((i) => i['code']),
      contains('PACKAGE_DEPENDENCY_ANALYSIS_FAILED'),
    );
  });

  test('malformed pnpm workspace metadata cannot certify the root', () async {
    await fixture.workspace('pnpm');
    await fixture.write('pnpm-workspace.yaml', '{');
    final result = await fixture.read(packageRoot: './');
    final root = result.index['./']! as TypeScriptManifestRoot;
    expect(root.workspace, isNull);
    expect(
      result.issues.map((i) => i['code']),
      contains('TYPESCRIPT_WORKSPACE_UNPROVED'),
    );
  });

  test(
    'workspace glob double-star includes zero directories and exclusions win',
    () async {
      await fixture.workspace('pnpm');
      await fixture.write(
        'pnpm-workspace.yaml',
        'packages: ["**/packages/*", "!packages/ignored"]\n',
      );
      await fixture.write('pnpm-lock.yaml', {
        'lockfileVersion': '9.0',
        'importers': {
          '.': <String, Object?>{},
          'packages/app': {
            'dependencies': {
              'kept': {'specifier': '^1', 'version': '1.0.0'},
            },
          },
          'packages/ignored': {
            'dependencies': {
              'independent': {'specifier': '^2', 'version': '2.0.0'},
            },
          },
        },
      });
      await fixture.write('packages/app/package.json', {
        'name': 'app',
        'version': '1.0.0',
        'dependencies': {'kept': '^1'},
      });
      await fixture.write('packages/ignored/package.json', {
        'name': 'ignored',
        'version': '1.0.0',
        'dependencies': {'independent': '^2'},
      });
      final selected = await fixture.read();
      final app = selected.index['packages/app/']! as TypeScriptManifestRoot;
      expect(
        [app.workspace?.manager, app.workspace?.root, app.workspace?.importer],
        ['pnpm', './', 'packages/app'],
      );
      expect(app.collections['dependencies']!.names.keys, ['kept']);
      expect(selected.issues, isEmpty);
      final excluded = await fixture.read(packageRoot: 'packages/ignored/');
      final ignored =
          excluded.index['packages/ignored/']! as TypeScriptManifestRoot;
      expect(ignored.mainFact?.qualifiedName, 'ignored');
      expect(ignored.collections['dependencies']!.names.keys, ['independent']);
      expect(ignored.workspace, isNull);
      expect(excluded.issues.map((issue) => [issue['code'], issue['path']]), [
        ['TYPESCRIPT_WORKSPACE_UNPROVED', 'packages/ignored/package.json'],
      ]);
      // The same manifest/importer must be eligible when only the exclusion is removed.
      await fixture.write(
        'pnpm-workspace.yaml',
        'packages: ["**/packages/*"]\n',
      );
      final included = await fixture.read(packageRoot: 'packages/ignored/');
      expect(
        (included.index['packages/ignored/']! as TypeScriptManifestRoot)
            .workspace
            ?.importer,
        'packages/ignored',
      );
      expect(included.issues, isEmpty);
    },
  );

  test('competing managers leave authority unknown and retain independent declarations', () async {
    await fixture.workspace('npm');
    await fixture.write('pnpm-workspace.yaml', 'packages: [packages/*]\n');
    await fixture.write(
      'pnpm-lock.yaml',
      "lockfileVersion: '9.0'\nimporters:\n  packages/app: {}\n",
    );
    await fixture.write('packages/app/package.json', {
      'name': 'app',
      'dependencies': {'kept': '^1'},
    });
    final result = await fixture.read();
    expect(
      result.issues.map((i) => i['code']),
      contains('TYPESCRIPT_WORKSPACE_UNPROVED'),
    );
    final root = result.index['packages/app/']! as TypeScriptManifestRoot;
    expect(root.workspace, isNull);
    expect(root.collections['dependencies']!.names.keys, ['kept']);
    expect(root.collections['dependencies']!.mainNamesComplete, true);
  });

  test('nearest manifest is not workspace authority and nested competing owners fail locally', () async {
    await fixture.workspace('npm');
    await fixture.write('packages/package.json', {
      'name': 'unrelated',
      'workspaces': ['elsewhere/*'],
    });
    await fixture.write('packages/app/package.json', {
      'name': 'app',
      'dependencies': {'kept': '^1'},
    });
    var result = await fixture.read();
    expect(result.index.keys, ['packages/app/']);
    expect(
      (result.index['packages/app/']! as TypeScriptManifestRoot)
          .workspace
          ?.root,
      './',
    );
    await fixture.write('packages/package.json', {
      'name': 'nested',
      'workspaces': ['app'],
    });
    await fixture.write('packages/package-lock.json', {
      'lockfileVersion': 3,
      'packages': {
        '': <String, Object?>{},
        'app': {'name': 'app'},
      },
    });
    result = await fixture.read();
    expect(
      (result.index['packages/app/']! as TypeScriptManifestRoot).workspace,
      isNull,
    );
    expect(
      result.issues.map((i) => i['code']),
      contains('TYPESCRIPT_WORKSPACE_UNPROVED'),
    );
  });

  test(
    'missing, unsupported and disagreeing locks never select a manager',
    () async {
      await fixture.write('package.json', {
        'name': 'workspace',
        'packageManager': 'pnpm@10.2.0',
        'workspaces': ['packages/*'],
      });
      await fixture.write('packages/app/package.json', {
        'name': 'app',
        'dependencies': {'kept': '^1'},
      });
      for (final lock in [
        null,
        {'lockfileVersion': 2},
        {
          'lockfileVersion': 3,
          'packages': {
            'packages/app': {'name': 'app'},
          },
        },
      ]) {
        if (lock != null) await fixture.write('package-lock.json', lock);
        final result = await fixture.read();
        expect(
          result.issues.map((i) => i['code']),
          contains('TYPESCRIPT_WORKSPACE_UNPROVED'),
        );
        expect(
          (result.index['packages/app/']! as TypeScriptManifestRoot).workspace,
          isNull,
        );
        expect(
          result
              .index['packages/app/']!
              .collections['dependencies']!
              .names
              .keys,
          ['kept'],
        );
      }
    },
  );

  test('malformed demanded section retains siblings and does not certify missing names', () async {
    await fixture.workspace('pnpm');
    await fixture.write('packages/app/package.json', {
      'name': 'app',
      'dependencies': <Object?>[],
      'peerDependencies': {'peer': '^1'},
      'optionalDependencies': {'optional': '^1'},
    });
    final result = await fixture.read();
    expect(
      result.issues.map((i) => i['rule_pointer']),
      contains('/binding/dependencies'),
    );
    final root = result.index['packages/app/']!;
    expect(root.collections['dependencies']!.mainNamesComplete, false);
    expect(root.collections['peer_dependencies']!.names.keys, ['peer']);
    expect(root.collections['optional_dependencies']!.names.keys, ['optional']);
    await fixture.write('packages/app/package.json', '{');
    final malformed = await fixture.read();
    expect(
      malformed.index['packages/app/']!.mainFact?.documentStatus,
      'invalid',
    );
    expect(malformed.issues, isNotEmpty);
  });

  test(
    'disabled demands do not read malformed manifests or manager metadata',
    () async {
      await fixture.write('packages/app/package.json', '{');
      final result = await fixture.read(sections: {}, presence: false);
      expect(result.index, isEmpty);
      expect(result.issues, isEmpty);
      expect(result.observations, isEmpty);
    },
  );

  test('original manifest, workspace and absent manager routes replay independently', () async {
    await fixture.workspace('npm');
    await fixture.write('packages/app/package.json', {
      'name': 'app',
      'dependencies': {'kept': '^1'},
    });
    final result = await fixture.read();
    expect(result.observations, isNotEmpty);
    final observed = ObservedInputs(fixture.root.path);
    for (final input in result.observations) {
      observed.add(input);
    }
    await observed.recheck();
    expect(observed.changed, isEmpty);
    await fixture.write(
      'pnpm-lock.yaml',
      "lockfileVersion: '9.0'\nimporters: {}\n",
    );
    await observed.recheck();
    expect(observed.changed, isNotEmpty);
  });
}
