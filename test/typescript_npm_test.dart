import 'dart:io';

import 'package:path/path.dart' as p;

import 'package:archway/src/adapters/typescript/manifests.dart';
import 'package:archway/src/adapters/typescript/npm_instances.dart';
import 'package:archway/src/observations/observed_inputs.dart';
import 'package:test/test.dart';

import 'support/typescript/npm_fixture.dart';

// Each mutation keeps independently valid sibling metadata in place. Expected
// package paths, versions and origins are the prepared example, not reader output.
// ignore: source-lines-of-code, halstead-volume, maintainability-index, cyclomatic-complexity
void main() {
  final build = Platform.environment['ARCHWAY_TYPESCRIPT_BUILD'];
  late TypeScriptNpmFixture fixture;
  setUp(() async {
    final temporary = await Directory.systemTemp.createTemp('archway-ts-npm-');
    fixture = TypeScriptNpmFixture(
      Directory(await temporary.resolveSymbolicLinks()),
    );
    addTearDown(() => temporary.delete(recursive: true));
  });

  group(
    'native npm instance proof',
    skip: build == null ? 'Requires authenticated native build' : false,
    () {
      test('unsafe numeric prereleases stay unresolved beside safe registry evidence', () async {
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
          (version: '1.2.3+9007199254740993', constraint: '1.2.3'),
        ]) {
          await fixture.prepare({'pkg': example.constraint, 'kept': '^1'});
          await fixture.install('node_modules/pkg', 'pkg', example.version);
          await fixture.install('node_modules/kept', 'kept', '1.0.0');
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
          expect(result.source.mainNamePresence('pkg'), (
            present: true,
            complete: true,
          ));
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
          ['registry', <String>[]],
        ]);
      });
      test('ambiguous wildcard constraints retain declarations and independent registry proof', () async {
        await fixture.prepare({'uncertain': '1.x.2', 'kept': '^1'});
        await fixture.install('node_modules/uncertain', 'uncertain', '1.2.3');
        await fixture.install('node_modules/kept', 'kept', '1.2.3');
        await fixture.saveLock();
        final selected = await fixture.resolve(build, ['uncertain', 'kept']);
        final uncertain = await fixture.prove(
          'uncertain',
          selected['uncertain']!,
        );
        final kept = await fixture.prove('kept', selected['kept']!);
        final declaration =
            uncertain
                    .source
                    .collections['dependencies']!
                    .names['uncertain']!
                    .single
                as TypeScriptDependency;
        expect(declaration.constraint, '1.x.2');
        expect(declaration.effectiveConstraint, '1.x.2');
        expect(
          [
            uncertain.proof.value,
            uncertain.proof.causes,
            kept.proof.value?.provenance,
          ],
          [
            null,
            ['constraint'],
            'registry',
          ],
        );
        expect(uncertain.source.mainNamePresence('uncertain'), (
          present: true,
          complete: true,
        ));
      });
      test('range bounds exclude next-release prereleases beside an explicit prerelease comparator', () async {
        final results = <bool>[];
        for (final example in [
          (constraint: '>=2.0.0-alpha <2', version: '2.0.0-alpha'),
          (constraint: '~1.2.3 >=1.3.0-beta', version: '1.3.0-beta'),
          (constraint: '^1.2.3 >=2.0.0-beta', version: '2.0.0-beta'),
          (constraint: '<=1.2 >=1.3.0-beta', version: '1.3.0-beta'),
          (constraint: '1.2.x >=1.3.0-beta', version: '1.3.0-beta'),
          (constraint: '>=1.2.3-beta <1.3', version: '1.2.3-beta.2'),
        ]) {
          await fixture.prepare({'pkg': example.constraint});
          await fixture.install('node_modules/pkg', 'pkg', example.version);
          await fixture.saveLock();
          final selected = (await fixture.resolve(build, ['pkg']))['pkg']!;
          results.add(
            (await fixture.prove('pkg', selected)).proof.value != null,
          );
        }
        expect(results, [false, false, false, false, false, true]);
      });
      test('complete npm x-ranges retain valid suffixes', () async {
        final results = <String?>[];
        for (final constraint in ['1.2.x-beta', '1.2.*+foo', '1.x.x-beta']) {
          await fixture.prepare({'pkg': constraint});
          await fixture.install('node_modules/pkg', 'pkg', '1.2.3');
          await fixture.saveLock();
          final selected = (await fixture.resolve(build, ['pkg']))['pkg']!;
          results.add(
            (await fixture.prove('pkg', selected)).proof.value?.provenance,
          );
        }
        expect(results, List.filled(3, 'registry'));
      });
      test(
        'installed numeric versions obey strict npm spelling and bounds',
        () async {
          final results = <Object?>[];
          for (final version in ['01.2.3', '9007199254740992.0.0']) {
            await fixture.prepare({'pkg': '*'});
            await fixture.install('node_modules/pkg', 'pkg', version);
            await fixture.saveLock();
            final selected = (await fixture.resolve(build, ['pkg']))['pkg']!;
            final result = await fixture.prove('pkg', selected);
            results.add([result.proof.value, result.proof.causes]);
          }
          expect(results, [
            [
              null,
              ['version'],
            ],
            [
              null,
              ['version'],
            ],
          ]);
        },
      );
      test('malformed constraints never acquire provenance through a valid alternative', () async {
        final results = <Object?>[];
        for (final constraint in [
          '01.2.3',
          '1.x-beta',
          '^1.2.3 || bad',
          '999999999999999999999999',
          '1.999999999999999999999999',
          '1.x.999999999999999999999999',
          '>  = 1.2.3',
          '1.x.2',
          '*.2.3',
          '^1 || 9007199254740992',
          '<=9007199254740991',
          '^1 || ^9007199254740991.0.0',
        ]) {
          await fixture.prepare({'pkg': constraint});
          await fixture.install('node_modules/pkg', 'pkg', '1.2.3');
          await fixture.saveLock();
          final selected = (await fixture.resolve(build, ['pkg']))['pkg']!;
          final result = await fixture.prove('pkg', selected);
          results.add([result.proof.value, result.proof.causes]);
        }
        expect(
          results,
          List.filled(12, [
            null,
            ['constraint'],
          ]),
        );
      });
      test('a local link cannot borrow contradictory registry metadata', () async {
        await fixture.prepare({'alias': 'file:../local'});
        await fixture.install('packages/local', 'actual-local', '1.0.0');
        fixture.packages['node_modules/alias'] = {
          'link': true,
          'resolved': 'packages/local',
        };
        await Directory('${fixture.root.path}/node_modules').create();
        await Link('${fixture.root.path}/node_modules/alias')
            .create('../packages/local');
        await fixture.saveLock();
        final selected = (await fixture.resolve(build, ['alias']))['alias']!;
        final good = await fixture.prove('alias', selected);
        final target =
            fixture.packages['packages/local']! as Map<String, Object?>;
        target['resolved'] =
            'https://registry.npmjs.org/actual-local/-/actual-local-1.0.0.tgz';
        await fixture.saveLock();
        final conflicting = await fixture.prove('alias', selected);
        expect(
          [good.proof.value?.provenance, conflicting.proof.causes],
          [
            'path',
            ['target-manifest'],
          ],
        );
      });
      test(
        'subpath module scopes remain in the selected installed package',
        () async {
          await fixture.prepare({'pkg': '^1'});
          await fixture.install('node_modules/pkg', 'pkg', '1.0.0');
          await fixture.write('node_modules/pkg/feature/package.json', {
            'type': 'commonjs',
            'types': 'entry.d.ts',
          });
          await fixture.write(
            'node_modules/pkg/feature/entry.d.ts',
            'export {};',
          );
          await fixture.saveLock();
          final selected = (await fixture.resolve(build, [
            'pkg/feature',
          ]))['pkg/feature']!;
          final result = await fixture.prove(
            'pkg/feature',
            selected,
            entryFile: true,
          );
          expect(
            [result.proof.value?.provenance, result.proof.value?.entryFile],
            ['registry', 'feature/entry.d.ts'],
          );
        },
      );
      test('npm constraints reject prereleases outside explicitly admitted release tuples', () async {
        final results = <bool>[];
        for (final example
            in <({String constraint, String version, bool accepted})>[
              (constraint: '^1', version: '1.2.3', accepted: true),
              (constraint: '~1.2', version: '1.3.0', accepted: false),
              (constraint: '>=1.2 <2', version: '1.9.0', accepted: true),
              (constraint: '^0.2.1', version: '0.3.0', accepted: false),
              (constraint: '^0.0.2', version: '0.0.3', accepted: false),
              (constraint: '1.x', version: '1.4.0', accepted: true),
              (constraint: '^2 || ~1.2.0', version: '1.2.8', accepted: true),
              (
                constraint: '1.0.0 - 2',
                version: '1.3.0-beta.1',
                accepted: false,
              ),
              (
                constraint: '^1.2.3-beta.1',
                version: '1.2.3-beta.2',
                accepted: true,
              ),
              (
                constraint: '^1.2.3-beta.1',
                version: '1.3.0-beta.1',
                accepted: false,
              ),
              (
                constraint: '1.2.3+release',
                version: '1.2.3+installed',
                accepted: true,
              ),
              (constraint: 'latest', version: '1.2.3', accepted: false),
            ]) {
          await fixture.prepare({'pkg': example.constraint});
          await fixture.install('node_modules/pkg', 'pkg', example.version);
          await fixture.saveLock();
          final selected = (await fixture.resolve(build, ['pkg']))['pkg']!;
          results.add(
            (await fixture.prove('pkg', selected)).proof.value != null,
          );
        }
        expect(results, [
          true,
          false,
          true,
          false,
          false,
          true,
          true,
          false,
          true,
          false,
          true,
          false,
        ]);
      });

      test('unsupported registry evidence and different Git repositories remain unproved', () async {
        await fixture.prepare({'pkg': '^1'});
        await fixture.install('node_modules/pkg', 'pkg', '1.0.0');
        final row =
            fixture.packages['node_modules/pkg']! as Map<String, Object?>;
        row.remove('integrity');
        await fixture.saveLock();
        final selected = (await fixture.resolve(build, ['pkg']))['pkg']!;
        final registry = await fixture.prove('pkg', selected);
        const git =
            'git+https://example.com/repo.git#0123456789abcdef0123456789abcdef01234567';
        await fixture.prepare({'pkg': git});
        fixture.packages['node_modules/pkg'] = {
          'version': '1.0.0',
          'resolved': git.replaceFirst('example.com', 'example.com:8443'),
        };
        await fixture.saveLock();
        final gitPort = await fixture.prove('pkg', selected);
        expect(
          [registry.proof.causes, gitPort.proof.causes],
          [
            ['origin'],
            ['origin'],
          ],
        );
      });

      test('joins hoisted and nested versions in separate source contexts and subpaths', () async {
        await fixture.prepare({'pkg': '^2.0.0'});
        await fixture.install('node_modules/pkg', 'pkg', '1.3.0');
        await fixture.install('packages/app/node_modules/pkg', 'pkg', '2.1.0');
        await fixture.write('packages/other/package.json', {
          'name': 'other',
          'dependencies': {'pkg': '^1.0.0'},
        });
        fixture.packages['packages/other'] = {
          'name': 'other',
          'dependencies': {'pkg': '^1.0.0'},
        };
        await fixture.saveLock();
        final app = await fixture.resolve(build, ['pkg/sub']);
        final other = await fixture.resolve(build, [
          'pkg/sub',
        ], source: 'packages/other/main.ts');
        expect(
          app['pkg/sub']!.target,
          'packages/app/node_modules/pkg/sub.d.ts',
        );
        expect(other['pkg/sub']!.target, 'node_modules/pkg/sub.d.ts');
        final nested = await fixture.prove(
          'pkg/sub',
          app['pkg/sub']!,
          entryFile: true,
        );
        final hoisted = await fixture.prove(
          'pkg/sub',
          other['pkg/sub']!,
          packageRoot: 'packages/other/',
          entryFile: true,
        );
        expect(nested.proof.value?.origin, TypeScriptOrigin.external);
        expect(
          nested.proof.value?.packageRoot,
          p.join(fixture.root.path, 'packages', 'app', 'node_modules', 'pkg'),
        );
        expect(
          hoisted.proof.value?.packageRoot,
          p.join(fixture.root.path, 'node_modules', 'pkg'),
        );
        expect(nested.proof.value?.entryFile, 'sub.d.ts');
        expect(hoisted.proof.value?.dependencyKey, 'npm:pkg');
      });

      test('nested version cannot borrow the matching hoisted row', () async {
        await fixture.prepare({'pkg': '^2.0.0', 'kept': '^1.0.0'});
        await fixture.install('node_modules/pkg', 'pkg', '2.1.0');
        await fixture.install('packages/app/node_modules/pkg', 'pkg', '2.1.0');
        await fixture.install('node_modules/kept', 'kept', '1.0.0');
        await fixture.saveLock();
        final selected = await fixture.resolve(build, ['pkg', 'kept']);
        await fixture.write('packages/app/node_modules/pkg/package.json', {
          'name': 'pkg',
          'version': '9.0.0',
          'types': 'index.d.ts',
        });
        final result = await fixture.prove('pkg', selected['pkg']!);
        expect(result.proof.value, isNull);
        expect(result.proof.causes, contains('version'));
        expect(
          (await fixture.prove(
            'kept',
            selected['kept']!,
          )).proof.value?.provenance,
          'registry',
        );
        expect(result.source.mainNamePresence('pkg'), (
          present: true,
          complete: true,
        ));
      });

      test('registry aliases retain the declared key and check actual package name', () async {
        await fixture.prepare({'alias': 'npm:@scope/actual@^2.0.0'});
        await fixture.install('node_modules/alias', '@scope/actual', '2.1.0');
        await fixture.saveLock();
        final selected = (await fixture.resolve(build, [
          'alias/sub',
        ]))['alias/sub']!;
        final good = await fixture.prove(
          'alias/sub',
          selected,
          entryFile: true,
        );
        await fixture.write('node_modules/alias/package.json', {
          'name': 'alias',
          'version': '2.1.0',
          'types': 'index.d.ts',
        });
        final bad = await fixture.prove('alias/sub', selected);
        expect(
          [
            good.proof.value?.packageName,
            good.proof.value?.dependencyKey,
            good.proof.value?.entryFile,
            bad.proof.causes,
          ],
          [
            '@scope/actual',
            'npm:alias',
            'sub.d.ts',
            ['target-manifest'],
          ],
        );
      });

      test('effective overrides and original source constraints both bind the lock', () async {
        await fixture.prepare({'pkg': '^1.0.0'});
        await fixture.workspace(
          'npm',
          manifest: {
            'overrides': {'pkg': '^2.0.0'},
          },
        );
        await fixture.install('node_modules/pkg', 'pkg', '2.1.0');
        await fixture.saveLock();
        final selected = (await fixture.resolve(build, ['pkg']))['pkg']!;
        final good = await fixture.prove('pkg', selected);
        await fixture.install('node_modules/pkg', 'pkg', '1.2.0');
        await fixture.saveLock();
        final constraint = await fixture.prove('pkg', selected);
        await fixture.install('node_modules/pkg', 'pkg', '2.1.0');
        fixture.packages['packages/app'] = {
          'name': 'app',
          'dependencies': {'pkg': '^9'},
        };
        await fixture.saveLock();
        final source = await fixture.prove('pkg', selected);
        expect(
          [
            good.proof.value?.provenance,
            constraint.proof.causes,
            source.proof.causes,
          ],
          [
            'registry',
            ['constraint'],
            ['source-declaration'],
          ],
        );
      });

      test('immutable Git origin requires the same repository and revision', () async {
        const git =
            'git+https://github.com/example/pkg.git#0123456789abcdef0123456789abcdef01234567';
        await fixture.prepare({'pkg': git});
        await fixture.install(
          'node_modules/pkg',
          'pkg',
          '1.0.0',
          lock: {'version': '1.0.0', 'resolved': git},
        );
        await fixture.saveLock();
        final selected = (await fixture.resolve(build, ['pkg']))['pkg']!;
        final good = await fixture.prove('pkg', selected);
        fixture.packages['node_modules/pkg'] = {
          'version': '1.0.0',
          'resolved': git.replaceFirst('01234567', 'deadbeef'),
        };
        await fixture.saveLock();
        final bad = await fixture.prove('pkg', selected);
        expect(
          [good.proof.value?.provenance, bad.proof.causes],
          [
            'git',
            ['origin'],
          ],
        );
      });

      test('workspace and path aliases keep local ownership and exact link endpoints', () async {
        await fixture.prepare({'alias': 'file:../local', 'member': '^1.0.0'});
        await fixture.install('packages/local', 'actual-local', '1.0.0');
        await fixture.install('packages/member', 'member', '1.2.0');
        fixture.packages['node_modules/alias'] = {
          'link': true,
          'resolved': 'packages/local',
        };
        fixture.packages['node_modules/member'] = {
          'link': true,
          'resolved': 'packages/member',
        };
        await Directory('${fixture.root.path}/node_modules').create();
        await Link('${fixture.root.path}/node_modules/alias')
            .create('../packages/local');
        await Link('${fixture.root.path}/node_modules/member')
            .create('../packages/member');
        await fixture.saveLock();
        final selected = await fixture.resolve(build, ['alias/sub', 'member']);
        final local = await fixture.prove(
          'alias/sub',
          selected['alias/sub']!,
          entryFile: true,
        );
        final workspace = await fixture.prove('member', selected['member']!);
        await Link('${fixture.root.path}/node_modules/alias').delete();
        await Link('${fixture.root.path}/node_modules/alias')
            .create('../packages/member');
        final retargeted = await fixture.prove(
          'alias/sub',
          selected['alias/sub']!,
        );
        final kept = await fixture.prove('member', selected['member']!);
        expect(
          [
            local.proof.value?.origin,
            local.proof.value?.provenance,
            local.proof.value?.packageName,
            local.proof.value?.packageRoot,
            workspace.proof.value?.provenance,
            retargeted.proof.causes,
            kept.proof.value?.origin,
          ],
          [
            TypeScriptOrigin.local,
            'path',
            'actual-local',
            p.join(fixture.root.path, 'packages', 'local'),
            'workspace',
            ['route'],
            TypeScriptOrigin.local,
          ],
        );
      });

      test('missing entries, missing instance rows and undeclared imports stay unknown', () async {
        await fixture.prepare({'pkg': '^1.0.0'});
        await fixture.install('node_modules/pkg', 'pkg', '1.0.0');
        await fixture.saveLock();
        final selected = (await fixture.resolve(build, [
          'pkg/sub',
        ]))['pkg/sub']!;
        await File('${fixture.root.path}/node_modules/pkg/sub.d.ts').delete();
        final entry = await fixture.prove('pkg/sub', selected, entryFile: true);
        await fixture.write('node_modules/pkg/sub.d.ts', 'export {};');
        fixture.packages.remove('node_modules/pkg');
        await fixture.saveLock();
        final instance = await fixture.prove('pkg/sub', selected);
        await fixture.install('node_modules/pkg', 'pkg', '1.0.0');
        await fixture.write('packages/app/package.json', {
          'name': 'app',
          'overrides': {'pkg': '^1'},
        });
        fixture.packages['packages/app'] = {'name': 'app'};
        await fixture.saveLock();
        final declaration = await fixture.prove('pkg/sub', selected);
        expect(
          [entry.proof.causes, instance.proof.causes, declaration.proof.causes],
          [
            ['entry'],
            ['instance'],
            ['source-declaration'],
          ],
        );
      });

      test(
        'npm target manifest remains replayable independently of admission',
        () async {
          await fixture.prepare({'pkg': '^1.0.0'});
          await fixture.install('node_modules/pkg', 'pkg', '1.0.0');
          await fixture.saveLock();
          final selected = (await fixture.resolve(build, ['pkg']))['pkg']!;
          final result = await fixture.prove('pkg', selected);
          expect(result.proof.value, isNotNull);
          expect(result.proof.value?.entryFile, isNull);
          final journal = ObservedInputs(fixture.root.path);
          for (final observation in result.inputs.observations) {
            journal.add(observation);
          }
          await journal.recheck();
          expect(journal.changed, isEmpty);
          await fixture.write('node_modules/pkg/package.json', {
            'name': 'pkg',
            'version': '2.0.0',
            'types': 'index.d.ts',
          });
          await journal.recheck();
          expect(journal.changed, isNotEmpty);
        },
      );
    },
  );
}
