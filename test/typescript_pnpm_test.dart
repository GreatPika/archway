import 'dart:convert';
import 'dart:io';

import 'package:archway/src/adapters/typescript/package_identity.dart';
import 'package:archway/src/observations/observed_inputs.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import 'support/typescript/pnpm_fixture.dart';

// All keys and physical paths below are authored examples, never proof output.
// ignore: source-lines-of-code, halstead-volume, maintainability-index, cyclomatic-complexity
void main() {
  final build = Platform.environment['ARCHWAY_TYPESCRIPT_BUILD'];
  late TypeScriptPnpmFixture fixture;
  setUp(() async {
    final temporary = await Directory.systemTemp.createTemp('archway-ts-pnpm-');
    fixture = TypeScriptPnpmFixture(
      Directory(await temporary.resolveSymbolicLinks()),
    );
    addTearDown(() => temporary.delete(recursive: true));
  });
  group(
    'native pnpm instance proof',
    skip: build == null ? 'Requires authenticated native build' : false,
    () {
      for (final qualified in [false, true]) {
        for (final reversed in [false, true]) {
          test(
            'native overlapping overrides qualified=$qualified reversed=$reversed',
            () async {
              await fixture.registry();
              final overrides = qualified
                  ? {'pkg@^1': '^2', 'pkg': '^1'}
                  : {'app>pkg': '^1', 'pkg': '^2'};
              await fixture.workspace(
                'pnpm',
                manifest: {
                  'pnpm': {
                    'overrides': Map.fromEntries(
                      reversed
                          ? overrides.entries.toList().reversed
                          : overrides.entries,
                    ),
                  },
                },
              );
              await fixture.saveLock();
              final selected = await fixture.resolve(build, ['pkg', 'kept']);
              final affected = (await fixture.prove(
                'pkg',
                selected['pkg']!,
              )).proof;
              final sibling = (await fixture.prove(
                'kept',
                selected['kept']!,
              )).proof;
              expect(
                affected.value?.provenance,
                qualified ? isNull : 'registry',
              );
              expect(sibling.value?.provenance, 'registry');
            },
          );
        }
      }

      test(
        'unsafe numeric prereleases use the shared constraint boundary',
        () async {
          final results = <Object?>[];
          for (final example in [
            (
              version: '1.2.3-9007199254740992',
              constraint: '<1.2.3-9007199254740993',
            ),
            (
              version: '1.2.3-9007199254740991',
              constraint: '<1.2.3-9007199254740993',
            ),
            (
              version: '1.2.3-9007199254740990',
              constraint: '<1.2.3-9007199254740991',
            ),
            (version: '1.2.3-alpha.1', constraint: '^1.2.3-alpha.0'),
          ]) {
            await fixture.registry();
            await fixture.prepare({'pkg': example.constraint, 'kept': '^1'});
            fixture.importers['packages/app'] = {
              'dependencies': {
                'pkg': {
                  'specifier': example.constraint,
                  'version': example.version,
                },
                'kept': {'specifier': '^1', 'version': '1.0.0'},
              },
            };
            fixture.packages['pkg@${example.version}'] = {
              'resolution': {
                'integrity': 'sha512-${base64Encode(List.filled(64, 7))}',
              },
            };
            fixture.snapshots['pkg@${example.version}'] = <String, Object?>{};
            final directory =
                'node_modules/.pnpm/pkg@${example.version}/node_modules/pkg';
            await fixture.install(directory, 'pkg', example.version);
            await fixture.link('packages/app/node_modules/pkg', directory);
            await fixture.saveLock();
            final selected = await fixture.resolve(build, ['pkg', 'kept']);
            final result = await fixture.prove('pkg', selected['pkg']!);
            results.add([result.proof.value?.provenance, result.proof.causes]);
            expect(
              (await fixture.prove(
                'kept',
                selected['kept']!,
              )).proof.value?.provenance,
              'registry',
            );
          }
          expect(results, [
            [
              null,
              ['version'],
            ],
            [
              null,
              ['constraint'],
            ],
            ['registry', <String>[]],
            ['registry', <String>[]],
          ]);
        },
      );
      test('two contexts retain exact peer-specific instances and subpath entries', () async {
        await fixture.registry();
        await fixture.write('packages/other/package.json', {
          'name': 'other',
          'dependencies': {'pkg': '^1'},
        });
        fixture.importers['packages/other'] = {
          'dependencies': {
            'pkg': {'specifier': '^1', 'version': '1.0.0(peer@3.0.0)'},
          },
        };
        await fixture.link(
          'packages/other/node_modules/pkg',
          'node_modules/.pnpm/pkg@1.0.0_peer@3.0.0/node_modules/pkg',
        );
        await fixture.saveLock();
        final app = (await fixture.resolve(build, ['pkg/sub']))['pkg/sub']!;
        final other = (await fixture.resolve(build, [
          'pkg/sub',
        ], source: 'packages/other/main.ts'))['pkg/sub']!;
        expect(
          app.target,
          'node_modules/.pnpm/pkg@1.0.0_peer@2.0.0/node_modules/pkg/sub.d.ts',
        );
        expect(
          other.target,
          'node_modules/.pnpm/pkg@1.0.0_peer@3.0.0/node_modules/pkg/sub.d.ts',
        );
        final a = (await fixture.prove(
          'pkg/sub',
          app,
          entryFile: true,
        )).proof.value;
        final b = (await fixture.prove(
          'pkg/sub',
          other,
          packageRoot: 'packages/other/',
          entryFile: true,
        )).proof.value;
        expect(
          [
            a?.provenance,
            a?.dependencyKey,
            a?.entryFile,
            a?.origin,
            b?.packageRoot,
          ],
          [
            'registry',
            'npm:pkg',
            'sub.d.ts',
            TypeScriptOrigin.external,
            p.join(
              fixture.root.path,
              'node_modules',
              '.pnpm',
              'pkg@1.0.0_peer@3.0.0',
              'node_modules',
              'pkg',
            ),
          ],
        );
      });
      test(
        'importer version cannot borrow an equal-version peer snapshot',
        () async {
          await fixture.registry();
          final selected = (await fixture.resolve(build, ['pkg']))['pkg']!;
          fixture.importers['packages/app'] = {
            'dependencies': {
              'pkg': {'specifier': '^1', 'version': '1.0.0(peer@3.0.0)'},
            },
          };
          await fixture.saveLock();
          expect((await fixture.prove('pkg', selected)).proof.causes, [
            'instance',
          ]);
        },
      );
      test('missing importer, package and snapshot stay localized beside valid sibling', () async {
        final causes = <Object?>[];
        final siblings = <Object?>[];
        for (final mutation in ['importer', 'package', 'snapshot']) {
          await fixture.registry();
          final selected = await fixture.resolve(build, ['pkg', 'kept']);
          if (mutation == 'importer') {
            fixture.importers.remove('packages/app');
          } else if (mutation == 'package') {
            fixture.packages.remove('pkg@1.0.0');
          } else {
            fixture.snapshots.remove('pkg@1.0.0(peer@2.0.0)');
          }
          await fixture.saveLock();
          causes.add(
            (await fixture.prove('pkg', selected['pkg']!)).proof.causes,
          );
          if (mutation != 'importer') {
            siblings.add(
              (await fixture.prove(
                'kept',
                selected['kept']!,
              )).proof.value?.provenance,
            );
          }
        }
        expect(
          [causes, siblings],
          [
            [
              ['workspace'],
              ['instance'],
              ['instance'],
            ],
            ['registry', 'registry'],
          ],
        );
      });
      test('snapshot peer edges and actual peer links must agree', () async {
        await fixture.registry();
        final selected = (await fixture.resolve(build, ['pkg']))['pkg']!;
        fixture.snapshots['pkg@1.0.0(peer@2.0.0)'] = {
          'dependencies': {'peer': '3.0.0'},
        };
        await fixture.saveLock();
        final edge = (await fixture.prove('pkg', selected)).proof;
        final alternatives = <Object?>[];
        for (final sections in [
          {
            'dependencies': {'peer': '3.0.0'},
            'optionalDependencies': {'peer': '2.0.0'},
          },
          {
            'dependencies': {'peer': '2.0.0'},
            'optionalDependencies': {'peer': '3.0.0'},
          },
          {
            'dependencies': {'peer': '2.0.0'},
            'optionalDependencies': {'peer': '2.0.0'},
          },
          {
            'optionalDependencies': {'peer': '2.0.0'},
          },
        ]) {
          fixture.snapshots['pkg@1.0.0(peer@2.0.0)'] = sections;
          await fixture.saveLock();
          final proof = (await fixture.prove('pkg', selected)).proof;
          alternatives.add([proof.value?.provenance, proof.causes]);
        }
        fixture.snapshots['pkg@1.0.0(peer@2.0.0)'] = {
          'dependencies': {'peer': '2.0.0'},
        };
        await fixture.saveLock();
        await fixture.link(
          'node_modules/.pnpm/pkg@1.0.0_peer@2.0.0/node_modules/peer',
          'node_modules/.pnpm/peer@3.0.0/node_modules/peer',
        );
        final link = (await fixture.prove('pkg', selected)).proof;
        expect(
          [edge.causes, alternatives, link.causes],
          [
            ['peer'],
            [
              [
                null,
                ['peer'],
              ],
              [
                null,
                ['peer'],
              ],
              ['registry', <String>[]],
              ['registry', <String>[]],
            ],
            ['peer'],
          ],
        );
      });
      test(
        'retargeted source link cannot reuse the original physical proof',
        () async {
          await fixture.registry();
          final selected = (await fixture.resolve(build, ['pkg']))['pkg']!;
          final good = await fixture.prove('pkg', selected);

          await fixture.link(
            'packages/app/node_modules/pkg',
            'node_modules/.pnpm/pkg@1.0.0_peer@3.0.0/node_modules/pkg',
          );
          final journal = ObservedInputs(fixture.root.path);
          for (final observation in good.inputs.observations) {
            journal.add(observation);
          }
          await journal.recheck();
          final stale = (await fixture.prove('pkg', selected)).proof;
          final changed = (await fixture.resolve(build, ['pkg']))['pkg']!;
          expect(
            [
              journal.changed.isNotEmpty,
              good.proof.value?.provenance,
              stale.causes,
              (await fixture.prove('pkg', changed)).proof.causes,
            ],
            [
              true,
              'registry',
              ['route'],
              ['instance'],
            ],
          );
        },
      );
      test('registry aliases preserve declared key and validate actual installed name', () async {
        await fixture.prepare({'alias': 'npm:@scope/actual@^2'});
        fixture.importers['packages/app'] = {
          'dependencies': {
            'alias': {
              'specifier': 'npm:@scope/actual@^2',
              'version': '@scope/actual@2.1.0',
            },
          },
        };
        fixture.packages['@scope/actual@2.1.0'] = {
          'resolution': {
            'integrity': 'sha512-${base64Encode(List.filled(64, 7))}',
          },
        };
        fixture.snapshots['@scope/actual@2.1.0'] = <String, Object?>{};
        const directory =
            'node_modules/.pnpm/@scope+actual@2.1.0/node_modules/@scope/actual';
        await fixture.install(directory, '@scope/actual', '2.1.0');
        await fixture.link('packages/app/node_modules/alias', directory);
        await fixture.saveLock();
        final selected = (await fixture.resolve(build, [
          'alias/sub',
        ]))['alias/sub']!;
        final good = (await fixture.prove(
          'alias/sub',
          selected,
          entryFile: true,
        )).proof.value;
        await fixture.write('$directory/package.json', {
          'name': 'alias',
          'version': '2.1.0',
          'types': 'index.d.ts',
        });
        expect(
          [
            good?.packageName,
            good?.dependencyKey,
            good?.entryFile,
            (await fixture.prove('alias/sub', selected)).proof.causes,
          ],
          [
            '@scope/actual',
            'npm:alias',
            'sub.d.ts',
            ['target-manifest'],
          ],
        );
      });
      test('workspace and path aliases retain local ownership and physical membership', () async {
        final values = <Object?>[];
        for (final constraint in [
          'workspace:actual@^1',
          'link:../local',
          'file:../local',
        ]) {
          await fixture.prepare({'alias': constraint});
          await fixture.install('packages/local', 'actual', '1.0.0');
          fixture.importers['packages/local'] = <String, Object?>{};
          fixture.importers['packages/app'] = {
            'dependencies': {
              'alias': {'specifier': constraint, 'version': 'link:../local'},
            },
          };
          await fixture.link(
            'packages/app/node_modules/alias',
            'packages/local',
          );
          await fixture.saveLock();
          final selected = (await fixture.resolve(build, [
            'alias/sub',
          ]))['alias/sub']!;
          final result = (await fixture.prove(
            'alias/sub',
            selected,
            entryFile: true,
          )).proof;
          values.add([
            result.value?.origin,
            result.value?.provenance,
            result.value?.packageName,
            result.value?.entryFile,
          ]);
        }
        expect(values, [
          [TypeScriptOrigin.local, 'workspace', 'actual', 'sub.d.ts'],
          [TypeScriptOrigin.local, 'path', 'actual', 'sub.d.ts'],
          [TypeScriptOrigin.local, 'path', 'actual', 'sub.d.ts'],
        ]);
        fixture.importers.remove('packages/local');
        await fixture.saveLock();
        // Path declarations remain valid without workspace membership.
        final selected = (await fixture.resolve(build, ['alias']))['alias']!;
        expect(
          (await fixture.prove('alias', selected)).proof.value?.provenance,
          'path',
        );
      });
      test('workspace aliases reject wrong target membership, version and link route', () async {
        await fixture.prepare({'alias': 'workspace:actual@^1'});
        await fixture.install('packages/local', 'actual', '1.0.0');
        fixture.importers['packages/local'] = <String, Object?>{};
        fixture.importers['packages/app'] = {
          'dependencies': {
            'alias': {
              'specifier': 'workspace:actual@^1',
              'version': 'link:../local',
            },
          },
        };
        await fixture.link('packages/app/node_modules/alias', 'packages/local');
        await fixture.saveLock();
        final selected = (await fixture.resolve(build, ['alias']))['alias']!;
        final good = (await fixture.prove('alias', selected)).proof;
        await fixture.write(
          'pnpm-workspace.yaml',
          'packages:\n  - packages/app\n',
        );
        final member = (await fixture.prove('alias', selected)).proof;
        await fixture.write(
          'pnpm-workspace.yaml',
          'packages:\n  - packages/*\n',
        );
        await fixture.install('packages/local', 'actual', '2.0.0');
        final version = (await fixture.prove('alias', selected)).proof;
        fixture.importers['packages/app'] = {
          'dependencies': {
            'alias': {
              'specifier': 'workspace:actual@^1',
              'version': 'link:../other',
            },
          },
        };
        await fixture.saveLock();
        final route = (await fixture.prove('alias', selected)).proof;
        expect(
          [good.value?.provenance, member.causes, version.causes, route.causes],
          [
            'workspace',
            ['origin'],
            ['constraint'],
            ['instance'],
          ],
        );
      });
      test('file directory snapshots bind installed copy to declared source manifest', () async {
        await fixture.prepare({'alias': 'file:../local'});
        await fixture.install('packages/local', 'actual', '1.0.0');
        const directory =
            'node_modules/.pnpm/actual@file+packages+local/node_modules/actual';
        await fixture.install(directory, 'actual', '1.0.0');
        fixture.importers['packages/app'] = {
          'dependencies': {
            'alias': {
              'specifier': 'file:../local',
              'version': 'actual@file:packages/local',
            },
          },
        };
        fixture.packages['actual@file:packages/local'] = {
          'resolution': {'directory': 'packages/local', 'type': 'directory'},
        };
        fixture.snapshots['actual@file:packages/local'] = <String, Object?>{};
        await fixture.link('packages/app/node_modules/alias', directory);
        await fixture.saveLock();
        final selected = (await fixture.resolve(build, ['alias']))['alias']!;
        final good = (await fixture.prove('alias', selected)).proof;
        await fixture.install('packages/local', 'actual', '2.0.0');
        expect(
          [
            good.value?.provenance,
            (await fixture.prove('alias', selected)).proof.causes,
          ],
          [
            'path',
            ['origin'],
          ],
        );
      });
      test('nested workspace file copies retain paths outside the workspace root', () async {
        await fixture.write('nested/package.json', {
          'name': 'workspace',
          'packageManager': 'pnpm@10.2.0',
        });
        await fixture.write(
          'nested/pnpm-workspace.yaml',
          'packages:\n  - packages/*\n',
        );
        await fixture.write('nested/packages/app/package.json', {
          'name': 'app',
          'dependencies': {'alias': 'file:../../../outside'},
        });
        await fixture.install('outside', 'actual', '1.0.0');
        const directory =
            'nested/node_modules/.pnpm/actual@file+..+outside/node_modules/actual';
        await fixture.install(directory, 'actual', '1.0.0');
        await fixture.link('nested/packages/app/node_modules/alias', directory);
        await fixture.write('nested/pnpm-lock.yaml', {
          'lockfileVersion': '9.0',
          'importers': {
            'packages/app': {
              'dependencies': {
                'alias': {
                  'specifier': 'file:../../../outside',
                  'version': 'actual@file:../outside',
                },
              },
            },
          },
          'packages': {
            'actual@file:../outside': {
              'resolution': {'directory': '../outside', 'type': 'directory'},
            },
          },
          'snapshots': {'actual@file:../outside': <String, Object?>{}},
        });
        final selected = (await fixture.resolve(build, [
          'alias/sub',
        ], source: 'nested/packages/app/main.ts'))['alias/sub']!;
        final proof = (await fixture.prove(
          'alias/sub',
          selected,
          packageRoot: 'nested/packages/app/',
          entryFile: true,
        )).proof;
        expect(
          [
            proof.value?.provenance,
            proof.value?.packageRoot,
            proof.value?.entryFile,
          ],
          [
            'path',
            p.joinAll([fixture.root.path, ...directory.split('/')]),
            'sub.d.ts',
          ],
        );
      });
      test('Git resolution validates every supplied identity claim', () async {
        const revision = '0123456789abcdef0123456789abcdef01234567';
        const repo = 'https://github.com/example/pkg.git';
        const tarball =
            'https://codeload.github.com/example/pkg/tar.gz/$revision';
        const git = 'git+$repo#$revision';
        await fixture.registry();
        await fixture.prepare({'pkg': git, 'kept': '^1'});
        fixture.importers['packages/app'] = {
          'dependencies': {
            'pkg': {'specifier': git, 'version': tarball},
            'kept': {'specifier': '^1', 'version': '1.0.0'},
          },
        };
        const key = 'pkg@$tarball';
        fixture.snapshots[key] = <String, Object?>{};
        const directory =
            'node_modules/.pnpm/pkg@https+++codeload.github.com+example+pkg+tar.gz+$revision/node_modules/pkg';
        await fixture.install(directory, 'pkg', '1.0.0');
        await fixture.link('packages/app/node_modules/pkg', directory);
        final selected = await fixture.resolve(build, ['pkg', 'kept']);
        final results = <Object?>[];
        final expected = <Object?>[];
        for (final example
            in <({String name, Map<String, Object?> claims, bool valid})>[
              (name: 'tarball-only', claims: {'tarball': tarball}, valid: true),
              (
                name: 'all-matching',
                claims: {
                  'tarball': tarball,
                  'repo': repo,
                  'commit': revision,
                  'type': 'git',
                },
                valid: true,
              ),
              (
                name: 'repo-only-matching',
                claims: {'tarball': tarball, 'repo': repo},
                valid: true,
              ),
              (
                name: 'commit-only-matching',
                claims: {'tarball': tarball, 'commit': revision},
                valid: true,
              ),
              (
                name: 'type-only-matching',
                claims: {'tarball': tarball, 'type': 'git'},
                valid: true,
              ),
              (
                name: 'normalized-matching',
                claims: {
                  'tarball': tarball,
                  'repo': 'git+ssh://git@github.com/example/pkg',
                  'commit': revision.toUpperCase(),
                  'type': 'git',
                },
                valid: true,
              ),
              (
                name: 'repo-commit-route',
                claims: {'repo': repo, 'commit': revision, 'type': 'git'},
                valid: true,
              ),
              (
                name: 'other-repository',
                claims: {
                  'tarball': tarball,
                  'repo': 'https://github.com/other/pkg.git',
                  'commit': revision,
                  'type': 'git',
                },
                valid: false,
              ),
              (
                name: 'other-revision',
                claims: {
                  'tarball': tarball,
                  'repo': repo,
                  'commit': 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
                  'type': 'git',
                },
                valid: false,
              ),
              (
                name: 'other-type',
                claims: {'tarball': tarball, 'type': 'directory'},
                valid: false,
              ),
              (
                name: 'moving-commit',
                claims: {'tarball': tarball, 'commit': 'main'},
                valid: false,
              ),
              (
                name: 'repo-with-fragment',
                claims: {'tarball': tarball, 'repo': '$repo#main'},
                valid: false,
              ),
              (
                name: 'repo-wrong-type',
                claims: {'tarball': tarball, 'repo': 7},
                valid: false,
              ),
              (
                name: 'commit-wrong-type',
                claims: {
                  'tarball': tarball,
                  'commit': [revision],
                },
                valid: false,
              ),
              (
                name: 'type-wrong-type',
                claims: {'tarball': tarball, 'type': true},
                valid: false,
              ),
              (
                name: 'repo-null',
                claims: {'tarball': tarball, 'repo': null},
                valid: false,
              ),
              (
                name: 'commit-null',
                claims: {'tarball': tarball, 'commit': null},
                valid: false,
              ),
              (
                name: 'type-null',
                claims: {'tarball': tarball, 'type': null},
                valid: false,
              ),
              (
                name: 'tarball-null',
                claims: {
                  'tarball': null,
                  'repo': repo,
                  'commit': revision,
                  'type': 'git',
                },
                valid: false,
              ),
              (
                name: 'tarball-wrong-type',
                claims: {
                  'tarball': 7,
                  'repo': repo,
                  'commit': revision,
                  'type': 'git',
                },
                valid: false,
              ),
              (
                name: 'tarball-other-revision',
                claims: {
                  'tarball': tarball.replaceFirst('01234567', 'deadbeef'),
                  'repo': repo,
                  'commit': revision,
                  'type': 'git',
                },
                valid: false,
              ),
              (
                name: 'repo-route-missing-type',
                claims: {'repo': repo, 'commit': revision},
                valid: false,
              ),
              (
                name: 'repo-route-missing-commit',
                claims: {'repo': repo, 'type': 'git'},
                valid: false,
              ),
              (name: 'no-claims', claims: {}, valid: false),
            ]) {
          fixture.packages[key] = {
            'name': 'pkg',
            'version': '1.0.0',
            'resolution': example.claims,
          };
          await fixture.saveLock();
          final proof = (await fixture.prove('pkg', selected['pkg']!)).proof;
          final kept = (await fixture.prove('kept', selected['kept']!)).proof;
          final actual = [
            proof.value?.provenance,
            proof.causes,
            kept.value?.provenance,
          ];
          results.add(actual);
          expected.add([
            example.valid ? 'git' : null,
            example.valid ? <String>[] : ['origin'],
            'registry',
          ]);
          print(
            jsonEncode({
              'case': example.name,
              'valid': example.valid,
              'actual': actual,
            }),
          );
        }
        expect(results, expected);
      });
      test('immutable Git requires exact repository revision and rejects moving refs', () async {
        const revision = '0123456789abcdef0123456789abcdef01234567';
        const git = 'git+https://github.com/example/pkg.git#$revision';
        await fixture.prepare({'pkg': git});
        fixture.importers['packages/app'] = {
          'dependencies': {
            'pkg': {
              'specifier': git,
              'version':
                  'https://codeload.github.com/example/pkg/tar.gz/$revision',
            },
          },
        };
        const key =
            'pkg@https://codeload.github.com/example/pkg/tar.gz/$revision';
        fixture.packages[key] = {
          'name': 'pkg',
          'version': '1.0.0',
          'resolution': {'tarball': key.replaceFirst('pkg@', '')},
        };
        fixture.snapshots[key] = <String, Object?>{};
        const directory =
            'node_modules/.pnpm/pkg@https+++codeload.github.com+example+pkg+tar.gz+$revision/node_modules/pkg';
        await fixture.install(directory, 'pkg', '1.0.0');
        await fixture.link('packages/app/node_modules/pkg', directory);
        await fixture.saveLock();
        final selected = (await fixture.resolve(build, ['pkg']))['pkg']!;
        final good = (await fixture.prove('pkg', selected)).proof;
        fixture.packages[key] = {
          'name': 'pkg',
          'version': '1.0.0',
          'resolution': {
            'tarball': key
                .replaceFirst('pkg@', '')
                .replaceFirst('01234567', 'deadbeef'),
          },
        };
        await fixture.saveLock();
        final changed = (await fixture.prove('pkg', selected)).proof;
        await fixture.prepare({'pkg': git.replaceFirst(revision, 'main')});
        fixture.importers['packages/app'] = {
          'dependencies': {
            'pkg': {
              'specifier': git.replaceFirst(revision, 'main'),
              'version': key,
            },
          },
        };
        await fixture.saveLock();
        expect(
          [
            good.value?.provenance,
            changed.causes,
            (await fixture.prove('pkg', selected)).proof.causes,
          ],
          [
            'git',
            ['origin'],
            ['origin'],
          ],
        );
      });
      test('override constraints importer specifiers installed versions and origins all bind', () async {
        await fixture.registry();
        await fixture.write(
          'pnpm-workspace.yaml',
          'packages:\n  - packages/*\noverrides:\n  pkg: ^2\n',
        );
        final selected = (await fixture.resolve(build, ['pkg']))['pkg']!;
        final constraint = (await fixture.prove('pkg', selected)).proof;
        await fixture.write(
          'pnpm-workspace.yaml',
          'packages:\n  - packages/*\noverrides:\n  pkg: ^1\n',
        );
        final good = (await fixture.prove('pkg', selected)).proof;
        fixture.importers['packages/app'] = {
          'dependencies': {
            'pkg': {'specifier': '^9', 'version': '1.0.0(peer@2.0.0)'},
          },
        };
        await fixture.saveLock();
        final importer = (await fixture.prove('pkg', selected)).proof;
        await fixture.registry();
        await fixture.install(
          'node_modules/.pnpm/pkg@1.0.0_peer@2.0.0/node_modules/pkg',
          'pkg',
          '9.0.0',
        );
        final version = (await fixture.prove('pkg', selected)).proof;
        await fixture.registry();
        fixture.packages['pkg@1.0.0'] = {
          'resolution': {'integrity': 'unproved'},
        };
        await fixture.saveLock();
        final origin = (await fixture.prove('pkg', selected)).proof;
        expect(
          [
            constraint.causes,
            good.value?.provenance,
            importer.causes,
            version.causes,
            origin.causes,
          ],
          [
            ['constraint'],
            'registry',
            ['source-declaration'],
            ['version'],
            ['origin'],
          ],
        );
      });
      test('scoped packages bind peers beside the scope directory', () async {
        await fixture.registry();
        await fixture.prepare({'alias': 'npm:@scope/actual@^2'});
        fixture.importers['packages/app'] = {
          'dependencies': {
            'alias': {
              'specifier': 'npm:@scope/actual@^2',
              'version': '@scope/actual@2.1.0(peer@2.0.0)',
            },
          },
        };
        fixture.packages['@scope/actual@2.1.0'] = {
          'resolution': {
            'integrity': 'sha512-${base64Encode(List.filled(64, 7))}',
          },
          'peerDependencies': {'peer': '^2', 'optional': '^1'},
          'peerDependenciesMeta': {
            'optional': {'optional': true},
          },
        };
        fixture.snapshots['@scope/actual@2.1.0(peer@2.0.0)'] = {
          'dependencies': {'peer': '2.0.0'},
        };
        const directory =
            'node_modules/.pnpm/@scope+actual@2.1.0_peer@2.0.0/node_modules/@scope/actual';
        await fixture.install(directory, '@scope/actual', '2.1.0');
        await fixture.link('packages/app/node_modules/alias', directory);
        await fixture.link(
          'node_modules/.pnpm/@scope+actual@2.1.0_peer@2.0.0/node_modules/peer',
          'node_modules/.pnpm/peer@2.0.0/node_modules/peer',
        );
        await fixture.saveLock();
        final selected = (await fixture.resolve(build, ['alias']))['alias']!;
        expect(
          (await fixture.prove('alias', selected)).proof.value?.provenance,
          'registry',
        );
      });
      test(
        'transitive peer contexts retain their exact selected snapshot',
        () async {
          await fixture.registry();
          fixture.importers['packages/app'] = {
            'dependencies': {
              'kept': {'specifier': '^1', 'version': '1.0.0(peer@2.0.0)'},
            },
          };
          fixture.snapshots['kept@1.0.0(peer@2.0.0)'] = {
            'transitivePeerDependencies': ['peer'],
          };
          const directory =
              'node_modules/.pnpm/kept@1.0.0_peer@2.0.0/node_modules/kept';
          await fixture.install(directory, 'kept', '1.0.0');
          await fixture.link('packages/app/node_modules/kept', directory);
          await fixture.saveLock();
          final selected = (await fixture.resolve(build, ['kept']))['kept']!;
          final good = (await fixture.prove('kept', selected)).proof;
          fixture.snapshots['kept@1.0.0(peer@2.0.0)'] = <String, Object?>{};
          await fixture.saveLock();
          expect(
            [
              good.value?.provenance,
              (await fixture.prove('kept', selected)).proof.causes,
            ],
            [
              'registry',
              ['peer'],
            ],
          );
        },
      );
      test('hashed virtual-store names retain the exact long peer identity', () async {
        await fixture.registry();
        const peer =
            'peeraaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
        const reference =
            '1.0.0(peeraaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa@2.0.0)';
        fixture.importers['packages/app'] = {
          'dependencies': {
            'pkg': {'specifier': '^1', 'version': reference},
          },
        };
        fixture.packages['pkg@1.0.0'] = {
          'resolution': {
            'integrity': 'sha512-${base64Encode(List.filled(64, 7))}',
          },
          'peerDependencies': {peer: '^2'},
        };
        fixture.snapshots['pkg@$reference'] = {
          'dependencies': {peer: '2.0.0'},
        };
        const peerDirectory =
            'node_modules/.pnpm/peeraaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa@2.0.0/node_modules/peeraaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
        await fixture.install(peerDirectory, peer, '2.0.0');
        await fixture.saveLock();
        final origins = <String?>[];
        for (final store in [
          'pkg@1.0.0_peeraaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa_7bb1ec9c5c04c2eb5e71a46897c865ec',
          'pkg@1.0.0_peeraaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa_wmcxgfjdvgllilogrpnfdeespq',
        ]) {
          final directory = 'node_modules/.pnpm/$store/node_modules/pkg';
          await fixture.install(directory, 'pkg', '1.0.0');
          await fixture.link('packages/app/node_modules/pkg', directory);
          await fixture.link(
            'node_modules/.pnpm/$store/node_modules/$peer',
            peerDirectory,
          );
          final selected = (await fixture.resolve(build, ['pkg']))['pkg']!;
          origins.add(
            (await fixture.prove('pkg', selected)).proof.value?.provenance,
          );
        }
        expect(origins, ['registry', 'registry']);
      });
      test('competing metadata missing demanded entries and wrong original routes stay unresolved', () async {
        await fixture.registry();
        final selected = (await fixture.resolve(build, [
          'pkg/sub',
        ]))['pkg/sub']!;
        await fixture.write('package-lock.json', {
          'lockfileVersion': 3,
          'packages': <String, Object?>{},
        });
        final competing = (await fixture.prove('pkg/sub', selected)).proof;
        await File('${fixture.root.path}/package-lock.json').delete();
        final forged = (await fixture.prove('pkg/sub', (
          target: selected.target,
          originalPath: 'packages/app/main.ts',
        ))).proof;
        await File('${fixture.root.path}/${selected.target}').delete();
        final missing = (await fixture.prove(
          'pkg/sub',
          selected,
          entryFile: true,
        )).proof;
        expect(
          [competing.causes, forged.notApplicable, missing.causes],
          [
            ['workspace'],
            true,
            ['entry'],
          ],
        );
      });
    },
  );
}
