// Real native facts are judged by the existing shared Inspection boundary.
// ignore_for_file: number-of-imports
import 'dart:convert';
import 'dart:io';

import 'package:archway/src/adapters/typescript/compiler_channel.dart';
import 'package:archway/src/adapters/typescript/compiler_host.dart';
import 'package:archway/src/adapters/typescript/typescript_adapter.dart';
import 'package:archway/src/adapters/typescript/project_format.dart';
import 'package:archway/src/core/assessment/project_evidence.dart';
import 'package:archway/src/core/plan/policy_definition.dart';
import 'package:archway/src/inspection/inspection.dart';
import 'package:archway/src/inspection/inspection_adapter_binding.dart';
import 'package:archway/src/runtime/runtime_process.dart';
import 'package:test/test.dart';

import 'support/json_values.dart';
import 'support/typescript/manifest_fixture.dart';
import 'support/typescript/npm_fixture.dart';
import 'support/typescript/pnpm_fixture.dart';
import 'support/typescript/frame_process.dart';

// Each table case owns its complete prepared project and expected report. Keep
// the native lifecycle fixtures together instead of sharing mutable test state.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maximum-nesting-level, maintainability-index
void main() {
  final buildPath = Platform.environment['ARCHWAY_TYPESCRIPT_BUILD'];
  group(
    'complete private TypeScript supplier',
    skip: buildPath == null ? 'Requires authenticated native build' : false,
    () {
      late Directory root;
      late CompilerBuild build;
      late TypeScriptManifestFixture fixture;
      setUp(() async {
        final temporary = await Directory.systemTemp.createTemp(
          'archway-ts-integration-',
        );
        root = Directory(await temporary.resolveSymbolicLinks());
        addTearDown(() => temporary.delete(recursive: true));
        fixture = TypeScriptManifestFixture(root);
        final receipt = jsonObject(
          jsonDecode(await File('$buildPath/build.json').readAsString()),
        );
        build = CompilerBuild.development(
          buildPath ?? (throw StateError('Native build was not selected')),
          receipt['sha256']! as String,
          receipt['target']! as String,
        );
      });

      // One authored policy and compiler configuration define every local case.
      // ignore: source-lines-of-code, halstead-volume
      Future<void> prepare(
        Map<String, String> files, {
        bool strict = false,
        Map<String, Object?>? extra,
      }) async {
        for (final entry in files.entries) {
          await fixture.write(entry.key, entry.value);
        }
        await fixture.write('tsconfig.json', {
          'compilerOptions': {
            'noLib': true,
            'module': 'nodenext',
            'moduleDetection': 'legacy',
          },
          'files': files.keys.toList(),
        });
        await fixture.write('architecture.yaml', {
          'version': 5,
          'projects': [
            {
              'id': 'ts',
              'adapter': 'typescript',
              'package_roots': ['./'],
              'tsconfig': 'tsconfig.json',
            },
          ],
          'scope': ['src/'],
          'exclude': <String>[],
          'subsystems': <Object?>[],
          'nodes': [
            {
              'id': 'app',
              'responsibility': 'Application',
              'owns': ['src/app/'],
              'allows': <String>[],
              'public': 'all',
            },
            {
              'id': 'db',
              'responsibility': 'Database',
              'owns': ['src/db/'],
              'allows': <String>[],
              'public': 'all',
            },
          ],
          'structure': {'strict_modules': strict},
          ...?extra,
        });
      }

      Inspection inspection() => Inspection(
        bindings: InspectionBindings([typescriptAdapterBinding(build)]),
      );

      test('unsupported declaration ranges remain unknown beside proved mismatch and sibling controls', () async {
        final reports = <Object?>[];
        for (final demand in [
          '<1.2.3-9007199254740993',
          '<1.2.3-9007199254740991',
          '=1.2.3-9007199254740991',
        ]) {
          final installed = TypeScriptNpmFixture(root);
          await installed.prepare({'pkg': demand, 'kept': '^1'});
          await installed.install(
            'packages/member',
            'pkg',
            '1.2.3-9007199254740991',
          );
          await installed.install('packages/kept', 'kept', '1.0.0');
          await Directory('${root.path}/node_modules').create(recursive: true);
          for (final member in ['pkg', 'kept']) {
            final destination = member == 'pkg' ? 'member' : 'kept';
            installed.packages['node_modules/$member'] = {
              'link': true,
              'resolved': 'packages/$destination',
            };
            final link = Link('${root.path}/node_modules/$member');
            if (!await link.exists()) {
              await link.create('../packages/$destination');
            }
          }
          await installed.saveLock();
          await prepare(
            {
              'packages/app/main.ts': 'export {};',
              'packages/member/index.d.ts': 'export {};',
              'packages/kept/index.d.ts': 'export {};',
              'packages/member/sub.d.ts': 'export {};',
              'packages/kept/sub.d.ts': 'export {};',
            },
            extra: {
              'projects': [
                {
                  'id': 'ts',
                  'adapter': 'typescript',
                  'package_roots': [
                    'packages/app/',
                    'packages/member/',
                    'packages/kept/',
                  ],
                  'tsconfig': 'tsconfig.json',
                },
              ],
              'scope': ['packages/'],
              'nodes': [
                for (final owner in ['app', 'member', 'kept'])
                  {
                    'id': owner,
                    'responsibility': owner,
                    'owns': ['packages/$owner/'],
                    'allows': owner == 'app' ? ['member', 'kept'] : <String>[],
                    'public': 'all',
                  },
              ],
              'external_dependencies': {
                'packages': [
                  {
                    'project': 'ts',
                    'root': 'packages/app/',
                    'owner': 'app',
                    'dependencies': {
                      'constraints': {
                        for (final name in ['pkg', 'kept'])
                          name: {
                            'source': 'path',
                            'roots': [
                              {
                                'project': 'ts',
                                'root': name == 'pkg'
                                    ? 'packages/member/'
                                    : 'packages/kept/',
                              },
                            ],
                            'entrypoint': 'index.d.ts',
                          },
                      },
                    },
                  },
                  {
                    'project': 'ts',
                    'root': 'packages/member/',
                    'owner': 'member',
                  },
                  {'project': 'ts', 'root': 'packages/kept/', 'owner': 'kept'},
                ],
              },
            },
          );
          final report = await inspection().check(
            RepositorySelection(root.path),
          );
          final violations = jsonObjects(report.payload['violations']);
          final unknowns = jsonObjects(report.payload['unknowns']);
          expect(
            [
              ...violations,
              ...unknowns,
            ].where((row) => (row['rule_pointer']?.toString().contains('/kept') ?? false)),
            isEmpty,
          );
          reports.add([
            report.status,
            violations.map((row) => row['code']).toList(),
            unknowns.map((row) => row['rule_pointer']).toList(),
          ]);
        }
        expect(reports, [
          [
            'incomplete',
            <String>[],
            ['/external_dependencies/packages/0/dependencies/constraints/pkg'],
          ],
          [
            'negative',
            ['PACKAGE_DEPENDENCY_CONSTRAINT_VIOLATION'],
            <String>[],
          ],
          ['ok', <String>[], <String>[]],
        ]);
      });


      test(
        'batch channel returns ordered cells and repeat positions in one child',
        () async {
          await prepare({
            'src/app/main.ts': 'import "../db/value"; import "../db/value";',
            'src/db/value.ts': 'export {};',
          });
          final host = CompilerHost(root.path, 'ts');
          addTearDown(host.release);
          final channel = CompilerChannel(build, RuntimeProcesses(null, null));
          final admission = await channel.request(
            const CompilerExchange(
              invocation: 'batch-red',
              project: 'ts',
              phase: 'admission',
            ),
            const {'operation': 'config', 'config': '/project/tsconfig.json'},
            inspectedRoots: [root.path],
            host: host.call,
          );
          host.beginComparison();
          final result = await channel.request(
            const CompilerExchange(
              invocation: 'batch-red',
              project: 'ts',
              phase: 'acquisition',
            ),
            const {
              'operation': 'acquisition',
              'config': '/project/tsconfig.json',
              'cells': [
                {
                  'context': 'context',
                  'config': '/project/tsconfig.json',
                  'source': '/project/src/app/main.ts',
                },
                {
                  'context': 'context',
                  'config': '/project/tsconfig.json',
                  'source': '/project/src/db/value.ts',
                },
              ],
            },
            inspectedRoots: [root.path],
            host: (operation) async {
              if (operation['operation'] == 'reconstruction') {
                expect(operation['expansion'], admission);
                host.finishComparison();
                return const {'status': 'ok', 'value': true};
              }
              return host.call(operation);
            },
          );
          expect(result['refusals'], isEmpty, reason: result.toString());
          expect(jsonObjects(result['cells']).map((c) => c['source']), [
            '/project/src/app/main.ts',
            '/project/src/db/value.ts',
          ]);
          expect(jsonObjects(result['positions']).map((s) => s['target']), [
            '/project/src/db/value.ts',
            '/project/src/db/value.ts',
          ]);
        },
      );

      test(
        'ordered repeated local facts retain exact loci and permission denials',
        () async {
          await prepare({
            'src/app/main.ts':
                '/* 😀 */ import "../db/value";\nimport "../db/value";',
            'src/db/value.ts': 'export {};',
          });
          final report = await inspection().check(
            RepositorySelection(root.path),
          );
          expect(report.diagnostics, isEmpty);
          final facts = jsonObjects(
            jsonObject(report.payload['facts'])['edges'],
          );
          expect(facts.map((f) => f['specifier']), [
            '../db/value',
            '../db/value',
          ]);
          expect(facts.map((f) => jsonObject(f['resolution'])['path']), [
            'src/db/value.ts',
            'src/db/value.ts',
          ]);
          expect(
            facts.map(
              (f) =>
                  jsonObject(jsonObject(f['source_range'])['start'])['column'],
            ),
            [17, 8],
          );
          expect(
            jsonObjects(report.payload['violations']).map((v) => v['code']),
            ['DEPENDENCY_NOT_ALLOWED', 'DEPENDENCY_NOT_ALLOWED'],
          );
          expect(report.status, 'negative', reason: report.payload.toString());
        },
      );

      test('symlink-only roots retain original resolution and canonical source facts', () async {
        await prepare({
          'src/app/main.ts':
              '/* 😀 */ import "./dep";\nconst m = require("./dep");',
          'src/app/dep.ts': 'export {};',
          'src/db/value.ts': 'export {};',
        });
        await Directory('${root.path}/links').create();
        await Link('${root.path}/links/main.ts').create('../src/app/main.ts');
        await Link('${root.path}/links/dep.ts').create('../src/db/value.ts');
        for (final (source, target) in [
          ('src/app/main.ts', 'src/app/dep.ts'),
          ('links/main.ts', 'src/db/value.ts'),
        ]) {
          await fixture.write('tsconfig.json', {
            'compilerOptions': {'noLib': true, 'module': 'nodenext'},
            'files': [source, 'src/app/dep.ts', 'src/db/value.ts'],
          });
          final report = await inspection().check(RepositorySelection(root.path));
          expect(report.payload['analysis_complete'], true,
              reason: '$source: ${report.payload}');
          expect(jsonObject(report.payload['observed'])['analyzed_files'], 3);
          final facts = jsonObjects(jsonObject(report.payload['facts'])['edges']);
          expect(facts.map((f) => f['source']), [
            'src/app/main.ts',
            'src/app/main.ts',
          ]);
          expect(facts.map((f) => f['kind']), ['import', 'require']);
          expect(facts.map((f) => jsonObject(f['resolution'])['path']), [
            target,
            target,
          ]);
          expect(
            facts.map((f) => jsonObject(jsonObject(f['source_range'])['start'])),
            [
              {'line': 1, 'column': 17},
              {'line': 2, 'column': 19},
            ],
          );
          expect(report.status, source == 'links/main.ts' ? 'negative' : 'ok');
        }
      });

      test('builtin spelling and selected paths alias preserve their own identities', () async {
        await prepare({
          'src/app/main.ts': 'import "fs"; import "node:fs"; import "fs/promises"; import "node:test"; import "node:invented"; import "test";',
          'src/db/value.ts': 'export {};',
        });
        final report = await inspection().check(RepositorySelection(root.path));
        final facts = jsonObjects(jsonObject(report.payload['facts'])['edges']);
        expect(facts.map((f) => jsonObject(f['resolution'])['kind']), [
          'builtin',
          'builtin',
          'builtin',
          'builtin',
          'unresolved',
          'unresolved',
        ]);
        expect(
          facts.take(4).map((f) => jsonObject(f['resolution'])['identity']),
          ['fs', 'fs', 'fs/promises', 'test'],
        );
        await fixture.write('tsconfig.json', {
          'compilerOptions': {
            'noLib': true,
            'module': 'nodenext',
            'paths': {
              'fs': ['./src/db/value.ts'],
            },
          },
          'files': ['src/app/main.ts', 'src/db/value.ts'],
        });
        final redirected = await inspection().check(
          RepositorySelection(root.path),
        );
        expect(
          jsonObject(
            jsonObjects(jsonObject(redirected.payload['facts'])['edges'])
                .first['resolution'],
          )['kind'],
          'local',
        );
      });

      test('strict modules distinguishes scripts ambient declarations and redundant segments', () async {
        for (final strict in [true, false]) {
          await prepare({
            'src/app/script.ts': 'const value = 1;',
            'src/app/ambient.d.ts': 'declare const ambient: number;',
            'src/app/main.ts': 'import "./../db/./value";',
            'src/db/value.ts': 'export {};',
          }, strict: strict);
          final report = await inspection().check(
            RepositorySelection(root.path),
          );
          final strictFindings = jsonObjects(report.payload['violations'])
              .where((v) => v['rule_pointer'] == '/structure/strict_modules');
          expect(
            strictFindings.map((v) => (v['code'], v['path'])).toSet(),
            strict
                ? {
                    ('MODULE_IDENTITY_MISSING', 'src/app/script.ts'),
                    ('NONCANONICAL_DEPENDENCY_URI', 'src/app/main.ts'),
                  }
                : <(Object?, Object?)>{},
            reason: report.payload.toString(),
          );
          expect(
            report.payload['analysis_complete'],
            true,
            reason: report.payload.toString(),
          );
        }
      });

      for (final manager in ['npm', 'pnpm']) {
        test(
          '$manager origin joins real uses and keeps uncertainty local',
          () async {
            final installed = manager == 'npm'
                ? TypeScriptNpmFixture(root)
                : TypeScriptPnpmFixture(root);
            if (installed is TypeScriptNpmFixture) {
              await installed.prepare({'kept': '^1', 'broken': '^1'});
              await installed.install('node_modules/kept', 'kept', '1.2.3');
              await installed.install('node_modules/broken', 'broken', '1.2.3');
              await installed.saveLock();
            } else if (installed is TypeScriptPnpmFixture) {
              await installed.prepare({'kept': '^1', 'broken': '^1'});
              installed.importers['packages/app'] = {
                'dependencies': {
                  for (final name in ['kept', 'broken'])
                    name: {'specifier': '^1', 'version': '1.2.3'},
                },
              };
              for (final name in ['kept', 'broken']) {
                installed.packages['$name@1.2.3'] = {
                  'resolution': {
                    'integrity': 'sha512-${base64Encode(List.filled(64, 7))}',
                  },
                };
                installed.snapshots['$name@1.2.3'] = <String, Object?>{};
                final directory =
                    'node_modules/.pnpm/$name@1.2.3/node_modules/$name';
                await installed.install(directory, name, '1.2.3');
                await installed.link(
                  'packages/app/node_modules/$name',
                  directory,
                );
              }
              await installed.saveLock();
            }
            await fixture.write(
              'packages/app/main.ts',
              'import "kept"; import "broken"; import "./private";',
            );
            await fixture.write('packages/app/private.ts', 'export {};');
            await fixture.write('tsconfig.json', {
              'compilerOptions': {'noLib': true, 'module': 'nodenext'},
              'files': ['packages/app/main.ts', 'packages/app/private.ts'],
            });
            await fixture.write('architecture.yaml', {
              'version': 5,
              'projects': [
                {
                  'id': 'ts',
                  'adapter': 'typescript',
                  'package_roots': ['packages/app/'],
                  'tsconfig': 'tsconfig.json',
                },
              ],
              'scope': ['packages/app/'],
              'exclude': ['packages/app/node_modules/'],
              'subsystems': <Object?>[],
              'nodes': [
                {
                  'id': 'app',
                  'responsibility': 'Application',
                  'owns': ['packages/app/'],
                  'allows': <String>[],
                  'public': 'all',
                },
              ],
              'forbidden_dependencies': {
                'local': {
                  'from': [
                    {'path': 'packages/app/main.ts'},
                  ],
                  'to': [
                    {'path': 'packages/app/private.ts'},
                  ],
                },
              },
            });
            final report = await inspection().check(
              RepositorySelection(root.path),
            );
            expect(
              jsonObjects(jsonObject(report.payload['facts'])['edges'])
                  .map((f) => jsonObject(f['resolution'])['kind']),
              ['external', 'external', 'local'],
            );
            expect(
              report.payload['analysis_complete'],
              true,
              reason: report.payload.toString(),
            );
            final directory = manager == 'npm'
                ? 'node_modules/broken'
                : 'node_modules/.pnpm/broken@1.2.3/node_modules/broken';
            final lockfile = manager == 'npm'
                ? 'package-lock.json'
                : 'pnpm-lock.yaml';
            final lock = await File('${root.path}/$lockfile').readAsString();
            final source = await File('${root.path}/packages/app/package.json')
                .readAsString();
            final workspace = await File('${root.path}/package.json')
                .readAsString();
            final target = await File('${root.path}/$directory/package.json')
                .readAsString();
            for (final mutation in [
              'version',
              'name',
              'constraint',
              'entry',
              'instance',
              'origin',
              'missing-lock',
              'yarn',
            ]) {
              await fixture.write(lockfile, lock);
              await fixture.write('packages/app/package.json', source);
              await fixture.write('package.json', workspace);
              await fixture.write('$directory/package.json', target);
              await fixture.write(
                '$directory/index.d.ts',
                'export declare const value: number;',
              );
              if (mutation == 'version' || mutation == 'name') {
                final manifest = jsonObject(jsonDecode(target));
                manifest[mutation] = mutation == 'version'
                    ? '9.0.0'
                    : 'different';
                await fixture.write('$directory/package.json', manifest);
              } else if (mutation == 'constraint') {
                final manifest = jsonObject(jsonDecode(source));
                jsonObject(manifest['dependencies'])['broken'] = '^9';
                await fixture.write('packages/app/package.json', manifest);
              } else if (mutation == 'entry') {
                await File('${root.path}/$directory/index.d.ts').delete();
              } else if (mutation == 'missing-lock') {
                await File('${root.path}/$lockfile').delete();
              } else if (mutation == 'yarn') {
                final manifest = jsonObject(jsonDecode(workspace));
                manifest['packageManager'] = 'yarn@4.0.0';
                await fixture.write('package.json', manifest);
              } else {
                final changed = jsonObject(jsonDecode(lock));
                if (manager == 'npm') {
                  final packages = jsonObject(changed['packages']);
                  final row = jsonObject(packages['node_modules/broken']);
                  if (mutation == 'instance') {
                    packages.remove('node_modules/broken');
                    packages['node_modules/other/node_modules/broken'] = row;
                  } else {
                    row['resolved'] = 'file:../other';
                  }
                } else if (mutation == 'instance') {
                  final importer = jsonObject(
                    jsonObject(changed['importers'])['packages/app'],
                  );
                  jsonObject(
                    jsonObject(importer['dependencies'])['broken'],
                  )['version'] = '1.2.3(peer@9.0.0)';
                } else {
                  jsonObject(
                    jsonObject(changed['packages'])['broken@1.2.3'],
                  )['resolution'] = {
                    'tarball': 'file:../other',
                  };
                }
                await fixture.write(lockfile, changed);
              }
              final partial = await inspection().check(
                RepositorySelection(root.path),
              );
              final globallyUnproved =
                  mutation == 'missing-lock' || mutation == 'yarn';
              expect(
                jsonObjects(jsonObject(partial.payload['facts'])['edges'])
                    .map((f) => jsonObject(f['resolution'])['kind']),
                [
                  globallyUnproved ? 'unresolved' : 'external',
                  'unresolved',
                  'local',
                ],
                reason: mutation,
              );
              expect(partial.status, 'incomplete', reason: mutation);
              expect(
                jsonObjects(partial.payload['violations'])
                    .map((v) => (v['code'], v['rule_pointer'])),
                contains((
                  'DEPENDENCY_FORBIDDEN',
                  '/forbidden_dependencies/local',
                )),
                reason: mutation,
              );
            }
            // A native use can be allowed while every enforcing declaration
            // section still applies independently, including unused names.
            await fixture.write(lockfile, lock);
            await fixture.write('package.json', workspace);
            await fixture.write('$directory/package.json', target);
            await fixture.write(
              '$directory/index.d.ts',
              'export declare const value: number;',
            );
            final declared = jsonObject(jsonDecode(source));
            jsonObject(declared['dependencies'])['undeclared'] = '^1';
            declared['devDependencies'] = {'devonly': '^1'};
            declared['peerDependencies'] = {'peeronly': '^1'};
            declared['optionalDependencies'] = {'optionalonly': '^1'};
            final workspaceManifest = jsonObject(jsonDecode(workspace));
            if (manager == 'npm') {
              workspaceManifest['overrides'] = {'undeclared': '^1'};
            } else {
              workspaceManifest['pnpm'] = {
                'overrides': {'undeclared': '^1'},
              };
            }
            await fixture.write('package.json', workspaceManifest);
            await fixture.write('packages/app/package.json', declared);
            if (installed is TypeScriptNpmFixture) {
              jsonObject(installed.packages['packages/app'])['dependencies'] =
                  jsonObject(declared['dependencies']);
              await installed.install(
                'node_modules/undeclared',
                'undeclared',
                '1.2.3',
              );
              await installed.saveLock();
            } else if (installed is TypeScriptPnpmFixture) {
              final importer = jsonObject(installed.importers['packages/app']);
              jsonObject(importer['dependencies'])['undeclared'] = {
                'specifier': '^1',
                'version': '1.2.3',
              };
              installed.packages['undeclared@1.2.3'] = {
                'resolution': {
                  'integrity': 'sha512-${base64Encode(List.filled(64, 7))}',
                },
              };
              installed.snapshots['undeclared@1.2.3'] = <String, Object?>{};
              await installed.install(
                'node_modules/.pnpm/undeclared@1.2.3/node_modules/undeclared',
                'undeclared',
                '1.2.3',
              );
              await installed.link(
                'packages/app/node_modules/undeclared',
                'node_modules/.pnpm/undeclared@1.2.3/node_modules/undeclared',
              );
              await installed.saveLock();
            }
            await fixture.write(
              'packages/app/main.ts',
              'import "kept"; import "broken"; import "undeclared"; import "./private";',
            );
            final demandedPolicy = jsonObject(
              jsonDecode(
                await File('${root.path}/architecture.yaml').readAsString(),
              ),
            );
            demandedPolicy['external_dependencies'] = {
              'modules': {
                'app': {
                  'allow': ['npm:kept', 'npm:broken', 'npm:undeclared'],
                },
              },
              'packages': [
                {
                  'project': 'ts',
                  'root': 'packages/app/',
                  'dependencies': {
                    'deny': ['broken'],
                    'required': ['undeclared'],
                  },
                  'dev_dependencies': {
                    'deny': ['devonly'],
                    'required': ['missing_dev'],
                  },
                  'peer_dependencies': {
                    'deny': ['peeronly'],
                    'required': ['missing_peer'],
                  },
                  'optional_dependencies': {
                    'deny': ['optionalonly'],
                    'required': ['missing_optional'],
                  },
                },
              ],
            };
            await fixture.write('architecture.yaml', demandedPolicy);
            final declaredControl = await inspection().check(
              RepositorySelection(root.path),
            );
            expect(
              declaredControl.payload['analysis_complete'],
              true,
              reason: declaredControl.payload.toString(),
            );
            expect(
              jsonObjects(jsonObject(declaredControl.payload['facts'])['edges'])
                  .map((f) => jsonObject(f['resolution'])['kind']),
              ['external', 'external', 'external', 'local'],
            );
            jsonObject(declared['dependencies']).remove('undeclared');
            await fixture.write('packages/app/package.json', declared);
            final missingDeclaration = await inspection().check(
              RepositorySelection(root.path),
            );
            final expected = {
              for (final section in [
                'dependencies',
                'dev_dependencies',
                'peer_dependencies',
                'optional_dependencies',
              ])
                (
                  'PACKAGE_DEPENDENCY_NOT_ALLOWED',
                  'packages/app/package.json',
                  '/external_dependencies/packages/0/$section/deny/0',
                ),
              for (final section in [
                'dependencies',
                'dev_dependencies',
                'peer_dependencies',
                'optional_dependencies',
              ])
                (
                  'PACKAGE_DEPENDENCY_REQUIRED_MISSING',
                  'packages/app/package.json',
                  '/external_dependencies/packages/0/$section/required/0',
                ),
              (
                'DEPENDENCY_FORBIDDEN',
                'packages/app/main.ts',
                '/forbidden_dependencies/local',
              ),
            };
            expect(
              jsonObjects(missingDeclaration.payload['violations'])
                  .map((v) => (v['code'], v['path'], v['rule_pointer']))
                  .toSet(),
              expected,
            );
            expect(
              jsonObjects(
                jsonObject(missingDeclaration.payload['facts'])['edges'],
              ).map((f) => jsonObject(f['resolution'])['kind']),
              ['external', 'external', 'unresolved', 'local'],
            );
            expect(missingDeclaration.status, 'incomplete');
            await File('${root.path}/$lockfile').delete();
            final irrelevantLock = await inspection().check(
              RepositorySelection(root.path),
            );
            expect(
              jsonObjects(irrelevantLock.payload['violations'])
                  .map((v) => (v['code'], v['path'], v['rule_pointer']))
                  .toSet(),
              expected,
            );
          },
        );
      }

      for (final manager in ['npm', 'pnpm']) {
        test(
          '$manager two contexts cannot borrow a shared declaration from another installed version',
          () async {
            final installed = manager == 'npm'
                ? TypeScriptNpmFixture(root)
                : TypeScriptPnpmFixture(root);
            String oldDirectory, newDirectory;
            if (installed is TypeScriptNpmFixture) {
              await installed.prepare({'pkg': '^2'});
              await installed.install('node_modules/pkg', 'pkg', '1.3.0');
              await installed.install(
                'packages/app/node_modules/pkg',
                'pkg',
                '2.1.0',
              );
              await installed.write('packages/other/package.json', {
                'name': 'other',
                'dependencies': {'pkg': '^1'},
              });
              installed.packages['packages/other'] = {
                'name': 'other',
                'dependencies': {'pkg': '^1'},
              };
              await installed.saveLock();
              oldDirectory = 'node_modules/pkg';
              newDirectory = 'packages/app/node_modules/pkg';
            } else if (installed is TypeScriptPnpmFixture) {
              await installed.prepare({'pkg': '^2'});
              await installed.write('packages/other/package.json', {
                'name': 'other',
                'dependencies': {'pkg': '^1'},
              });
              for (final (member, version, constraint) in [
                ('app', '2.1.0', '^2'),
                ('other', '1.3.0', '^1'),
              ]) {
                installed.importers['packages/$member'] = {
                  'dependencies': {
                    'pkg': {'specifier': constraint, 'version': version},
                  },
                };
                installed.packages['pkg@$version'] = {
                  'resolution': {
                    'integrity': 'sha512-${base64Encode(List.filled(64, 7))}',
                  },
                };
                installed.snapshots['pkg@$version'] = <String, Object?>{};
                final directory =
                    'node_modules/.pnpm/pkg@$version/node_modules/pkg';
                await installed.install(directory, 'pkg', version);
                await installed.link(
                  'packages/$member/node_modules/pkg',
                  directory,
                );
              }
              await installed.saveLock();
              oldDirectory = 'node_modules/.pnpm/pkg@1.3.0/node_modules/pkg';
              newDirectory = 'node_modules/.pnpm/pkg@2.1.0/node_modules/pkg';
            } else {
              throw StateError('Missing prepared manager');
            }
            for (final member in ['app', 'other']) {
              await fixture.write(
                'packages/$member/main.ts',
                'import "pkg/sub";',
              );
              await fixture.write('packages/$member/tsconfig.json', {
                'compilerOptions': {'noLib': true, 'module': 'nodenext'},
                'files': ['main.ts'],
              });
            }
            await fixture.write('tsconfig.json', {
              'files': <String>[],
              'references': [
                {'path': 'packages/app'},
                {'path': 'packages/other'},
              ],
            });
            await fixture.write('architecture.yaml', {
              'version': 5,
              'projects': [
                {
                  'id': 'ts',
                  'adapter': 'typescript',
                  'package_roots': ['packages/app/', 'packages/other/'],
                  'tsconfig': 'tsconfig.json',
                },
              ],
              'scope': ['packages/app/', 'packages/other/'],
              'exclude': [
                'packages/app/node_modules/',
                'packages/other/node_modules/',
              ],
              'subsystems': <Object?>[],
              'nodes': [
                for (final member in ['app', 'other'])
                  {
                    'id': member,
                    'responsibility': 'Consumer $member',
                    'owns': ['packages/$member/'],
                    'allows': <String>[],
                    'public': 'all',
                  },
              ],
              'external_dependencies': {
                'modules': {
                  'app': {'allow': <String>[]},
                  'other': {'allow': <String>[]},
                },
              },
            });
            final control = await inspection().check(
              RepositorySelection(root.path),
            );
            expect(
              control.payload['analysis_complete'],
              true,
              reason: control.payload.toString(),
            );
            expect(
              jsonObjects(jsonObject(control.payload['facts'])['edges'])
                  .map((f) => jsonObject(f['resolution'])['kind']),
              ['external', 'external'],
            );
            final newEntry = File('${root.path}/$newDirectory/sub.d.ts');
            await newEntry.delete();
            // Both compiler contexts now select this one physical file. The newer
            // instance must not borrow the older instance's manifest or lock proof.
            await Link(
              newEntry.path,
            ).create(File('${root.path}/$oldDirectory/sub.d.ts').absolute.path);
            final selected = <String>[];
            final report = await Inspection(
              bindings: InspectionBindings([typescriptAdapterBinding(build)]),
              startProcess:
                  (
                    executable,
                    arguments, {
                    required workingDirectory,
                    required environment,
                  }) async {
                    final child = await Process.start(
                      executable,
                      arguments,
                      workingDirectory: workingDirectory,
                      environment: environment,
                      includeParentEnvironment: false,
                    );
                    return TypeScriptFrameProcess(child, (frame) {
                      if (frame['phase'] == 'acquisition' &&
                          frame['kind'] == 'result') {
                        selected.addAll(
                          jsonObjects(jsonObject(frame['payload'])['positions'])
                              .map((p) => p['target']! as String),
                        );
                      }
                    });
                  },
            ).check(RepositorySelection(root.path));
            expect(selected, [
              '/project/$oldDirectory/sub.d.ts',
              '/project/$oldDirectory/sub.d.ts',
            ]);
            final facts = jsonObjects(
              jsonObject(report.payload['facts'])['edges'],
            );
            expect(facts.map((f) => jsonObject(f['resolution'])['kind']), [
              'unresolved',
              'external',
            ]);
            expect(facts.map((f) => f['context_id']).toSet(), hasLength(2));
            expect(
              jsonObjects(report.payload['violations'])
                  .map((v) => (v['code'], v['path'])),
              [('EXTERNAL_DEPENDENCY_NOT_ALLOWED', 'packages/other/main.ts')],
            );
            expect(report.status, 'incomplete');
          },
        );
      }

      test('conflicting module contexts keep source identity uncertain without a script false positive', () async {
        await prepare({'src/app/main.ts': 'const value = 1;'}, strict: true);
        await fixture.write('tsconfig.json', {
          'files': <String>[],
          'references': [
            {'path': 'legacy'},
            {'path': 'forced'},
          ],
        });
        for (final (directory, detection) in [
          ('legacy', 'legacy'),
          ('forced', 'force'),
        ]) {
          await fixture.write('$directory/tsconfig.json', {
            'compilerOptions': {
              'noLib': true,
              'module': 'nodenext',
              'moduleDetection': detection,
            },
            'files': ['../src/app/main.ts'],
          });
        }
        final report = await inspection().check(RepositorySelection(root.path));
        expect(report.payload['violations'], isEmpty);
        expect(
          jsonObjects(report.payload['unknowns']).map((v) => v['code']),
          contains('SOURCE_IDENTITY_CONFLICT'),
        );
        expect(
          {
            'analysis': jsonObjects(
              jsonObject(report.payload['coverage'])['files'],
            ).single['analysis'],
            'pointer': jsonObjects(report.payload['unknowns']).singleWhere(
              (v) => v['code'] == 'SOURCE_IDENTITY_CONFLICT',
            )['rule_pointer'],
          },
          {'analysis': 'partial', 'pointer': '/structure/strict_modules'},
        );
        expect(report.status, 'incomplete');
      });

      test('local paths aliases preserve the selected symlink route beside the physical target', () async {
        await prepare({
          'src/app/main.ts': 'import "mapped";',
          'src/db/value.ts': 'export {};',
        });
        final alias = Link('${root.path}/links/shared.ts');
        await alias.parent.create(recursive: true);
        await alias.create('../src/db/value.ts');
        await fixture.write('tsconfig.json', {
          'compilerOptions': {
            'noLib': true,
            'module': 'nodenext',
            'paths': {
              'mapped': ['./links/shared.ts'],
            },
          },
          'files': ['src/app/main.ts', 'src/db/value.ts'],
        });
        final report = await inspection().check(RepositorySelection(root.path));
        final fact = jsonObjects(jsonObject(report.payload['facts'])['edges'])
            .single;
        expect(fact['resolution'], {
          'kind': 'local',
          'path': 'src/db/value.ts',
          'canonical_file_uri': File('${root.path}/src/db/value.ts').uri
              .toString(),
          'via_path': File(alias.path).uri.toString(),
        });
        expect(
          report.payload['analysis_complete'],
          true,
          reason: report.payload.toString(),
        );
      });

      for (final strict in [false, true]) {
        test(
          'a selected real fs package keeps npm identity and no builtin strict finding strict=$strict',
          () async {
            final installed = TypeScriptNpmFixture(root);
            await installed.prepare({'fs': '^1'});
            await installed.install('node_modules/fs', 'fs', '1.2.3');
            final manifest = jsonObject(
              jsonDecode(
                await File('${root.path}/package.json').readAsString(),
              ),
            );
            manifest['dependencies'] = {'fs': '^1'};
            await fixture.write('package.json', manifest);
            installed.packages[''] = {
              'name': 'workspace',
              'dependencies': {'fs': '^1'},
            };
            await installed.saveLock();
            await prepare({
              'src/app/main.ts': 'import "fs"; import "../db/value";',
              'src/db/value.ts': 'export {};',
            }, strict: strict);
            final report = await inspection().check(
              RepositorySelection(root.path),
            );
            final facts = jsonObjects(
              jsonObject(report.payload['facts'])['edges'],
            );
            expect(facts, hasLength(2));
            expect(jsonObject(facts.first['resolution'])['kind'], 'external');
            expect(jsonObject(facts.first['resolution'])['identity'], 'fs');
            expect(
              jsonObjects(report.payload['violations']).map((v) => v['code']),
              ['DEPENDENCY_NOT_ALLOWED'],
            );
            expect(report.payload['analysis_complete'], true);
          },
        );

        test(
          'ambient builtin declaration supplies no physical package or builtin proof strict=$strict',
          () async {
            await prepare({
              'src/app/main.ts': 'import "fs"; import "../db/value";',
              'src/app/ambient.d.ts':
                  'declare module "fs" { export interface Value {} }',
              'src/db/value.ts': 'export {};',
            }, strict: strict);
            final report = await inspection().check(
              RepositorySelection(root.path),
            );
            final facts = jsonObjects(
              jsonObject(report.payload['facts'])['edges'],
            );
            expect(jsonObject(facts.first['resolution'])['kind'], 'unresolved');
            expect(
              jsonObject(facts.last['resolution'])['path'],
              'src/db/value.ts',
            );
            expect(
              jsonObjects(report.payload['violations']).map((v) => v['code']),
              ['DEPENDENCY_NOT_ALLOWED'],
            );
            expect(report.status, 'incomplete');
          },
        );
      }

      for (final strict in [false, true]) {
        for (final mapped in [false, true]) {
          test(
            'builtin type shim route stays uncertain when strategy is not proved mapped=$mapped strict=$strict',
            () async {
              final installed = TypeScriptNpmFixture(root);
              await installed.prepare({'@types/fs': '^1'});
              await installed.install(
                'node_modules/@types/fs',
                '@types/fs',
                '1.2.3',
              );
              await installed.saveLock();
              await fixture.write(
                'packages/app/main.ts',
                'import "fs"; import "./private";',
              );
              await fixture.write('packages/app/private.ts', 'export {};');
              await fixture.write('tsconfig.json', {
                'compilerOptions': {
                  'noLib': true,
                  'module': 'nodenext',
                  if (mapped)
                    'paths': {
                      'fs': ['./node_modules/@types/fs/index.d.ts'],
                    },
                },
                'files': ['packages/app/main.ts', 'packages/app/private.ts'],
              });
              await fixture.write('architecture.yaml', {
                'version': 5,
                'projects': [
                  {
                    'id': 'ts',
                    'adapter': 'typescript',
                    'package_roots': ['packages/app/'],
                    'tsconfig': 'tsconfig.json',
                  },
                ],
                'scope': ['packages/app/'],
                'exclude': ['packages/app/node_modules/'],
                'subsystems': <Object?>[],
                'nodes': [
                  {
                    'id': 'app',
                    'responsibility': 'Consumer',
                    'owns': ['packages/app/main.ts'],
                    'allows': <String>[],
                    'public': 'all',
                  },
                  {
                    'id': 'db',
                    'responsibility': 'Target',
                    'owns': ['packages/app/private.ts'],
                    'allows': <String>[],
                    'public': 'all',
                  },
                ],
                'structure': {'strict_modules': strict},
              });
              final report = await inspection().check(
                RepositorySelection(root.path),
              );
              final facts = jsonObjects(
                jsonObject(report.payload['facts'])['edges'],
              );
              expect(facts.first['resolution'], {'kind': 'unresolved'});
              expect(
                jsonObjects(report.payload['violations']).map((v) => v['code']),
                ['DEPENDENCY_NOT_ALLOWED'],
              );
              expect(report.status, 'incomplete');
            },
          );
        }
      }

      test('all native relation classes keep literal order and ignore locally bound require', () async {
        await prepare({
          'src/app/main.ts': '''/// <reference path="../db/value.ts" />
import "../db/value";
export type {T} from "../db/value";
import E = require("../db/value");
type Q = import("../db/value").T;
import("../db/value.js");
const value = require("../db/value");
function local(require: any) { require("ignored"); }
''',
          'src/db/value.ts': 'export interface T {}',
        });
        final report = await inspection().check(RepositorySelection(root.path));
        final facts = jsonObjects(jsonObject(report.payload['facts'])['edges']);
        expect(facts.map((f) => f['kind']), [
          'reference',
          'import',
          'export',
          'require',
          'import_type',
          'dynamic_import',
          'require',
        ]);
        expect(facts.map((f) => f['type_only']), [
          false,
          false,
          true,
          false,
          true,
          false,
          false,
        ]);
        expect(
          facts.map((f) => jsonObject(f['resolution'])['path']),
          everyElement('src/db/value.ts'),
        );
        expect(
          report.payload['analysis_complete'],
          true,
          reason: report.payload.toString(),
        );
      });

      test('explicit embedded library references have no implicit or package occurrences', () async {
        await prepare({
          'src/app/main.ts': '/// <reference lib="es2022" />\nexport {};',
        });
        await fixture.write('tsconfig.json', {
          'compilerOptions': {'module': 'nodenext'},
          'files': ['src/app/main.ts'],
        });
        final report = await inspection().check(RepositorySelection(root.path));
        final facts = jsonObjects(jsonObject(report.payload['facts'])['edges']);
        expect(facts, hasLength(1));
        expect(facts.single['kind'], 'reference');
        expect(facts.single['type_only'], true);
        expect(facts.single['resolution'], {
          'kind': 'builtin',
          'identity': 'es2022',
        });
        await fixture.write('src/app/main.ts', 'export {};');
        final implicit = await inspection().check(
          RepositorySelection(root.path),
        );
        expect(
          jsonObjects(jsonObject(implicit.payload['facts'])['edges']),
          isEmpty,
        );
        expect(
          implicit.payload['analysis_complete'],
          true,
          reason: implicit.payload.toString(),
        );
        await fixture.write(
          'src/app/main.ts',
          '/// <reference lib="not_a_lib" />\n/// <reference lib="es2022" />\nexport {};',
        );
        final missing = await inspection().check(
          RepositorySelection(root.path),
        );
        final explicit = jsonObjects(
          jsonObject(missing.payload['facts'])['edges'],
        );
        expect(explicit, hasLength(2));
        expect(jsonObject(explicit.first['resolution'])['kind'], 'unresolved');
        expect(explicit.last['resolution'], {
          'kind': 'builtin',
          'identity': 'es2022',
        });
        expect(missing.payload['analysis_complete'], false);
      });

      for (final mutation in [
        'range',
        'missing-branch',
        'unknown-mode',
        'unknown-reference',
        'unknown-gap',
        'unknown-binding',
        'gap-with-target',
        'missing-original',
        'context',
        'terminal',
      ]) {
        test(
          'ordered committed prefix survives invalid $mutation metadata',
          () async {
            await prepare({
              'src/app/main.ts': 'import "../db/value"; import "../db/value";',
              'src/db/value.ts': 'import "../app/main";',
            });
            var changed = false;
            var notifications = 0;
            final report = await Inspection(
              bindings: InspectionBindings([typescriptAdapterBinding(build)]),
              onCheckedInputs: (_) => notifications++,
              startProcess:
                  (
                    executable,
                    arguments, {
                    required workingDirectory,
                    required environment,
                  }) async {
                    final child = await Process.start(
                      executable,
                      arguments,
                      workingDirectory: workingDirectory,
                      environment: environment,
                      includeParentEnvironment: false,
                    );
                    return TypeScriptFrameProcess(child, (frame) {
                      if (frame['phase'] != 'acquisition') return;
                      final payload = jsonObject(frame['payload']);
                      if (mutation == 'terminal' &&
                          frame['kind'] == 'terminal') {
                        payload['positions'] = -1;
                        changed = true;
                      } else if (mutation != 'terminal' &&
                          frame['kind'] == 'result') {
                        final positions = jsonObjects(payload['positions']);
                        if (mutation == 'range') positions[1]['start'] = 999999;
                        if (mutation == 'missing-branch') {
                          positions[1].remove('branch');
                        }
                        if (mutation == 'unknown-mode') {
                          positions[1]['mode'] = 'invented';
                        }
                        if (mutation == 'unknown-reference') {
                          positions[1]['reference'] = 'invented';
                        }
                        if (mutation == 'unknown-gap') {
                          positions[1]['gap'] = 'invented';
                        }
                        if (mutation == 'unknown-binding') {
                          positions[1]['binding'] = 'invented';
                        }
                        if (mutation == 'gap-with-target') {
                          positions[1]['gap'] = 'unresolved';
                        }
                        if (mutation == 'missing-original') {
                          positions[1].remove('original_path');
                        }
                        if (mutation == 'context') {
                          jsonObjects(payload['cells'])[1]['context'] =
                              'foreign';
                        }
                        changed = true;
                      }
                    });
                  },
            ).check(RepositorySelection(root.path));
            expect(changed, true);
            final facts = jsonObjects(
              jsonObject(report.payload['facts'])['edges'],
            );
            final prefix = mutation == 'terminal'
                ? 0
                : mutation == 'context'
                ? 2
                : 1;
            expect(facts, hasLength(prefix));
            expect(
              facts.map((f) => f['source']),
              everyElement('src/app/main.ts'),
            );
            expect(
              facts.map(
                (f) => jsonObject(
                  jsonObject(f['source_range'])['start'],
                )['column'],
              ),
              [if (prefix > 0) 8, if (prefix > 1) 30],
            );
            expect(
              jsonObjects(report.payload['violations']).map((v) => v['code']),
              List.filled(prefix, 'DEPENDENCY_NOT_ALLOWED'),
            );
            expect(report.status, 'incomplete');
            expect(notifications, 0);
          },
        );
      }

      test(
        'explicit types and replacement libraries retain package provenance',
        () async {
          final installed = TypeScriptNpmFixture(root);
          await installed.prepare({
            '@types/node': '^1',
            '@typescript/lib-es2022': '^1',
          });
          await installed.install(
            'node_modules/@types/node',
            '@types/node',
            '1.2.3',
          );
          await installed.install(
            'node_modules/@typescript/lib-es2022',
            '@typescript/lib-es2022',
            '1.2.3',
          );
          await installed.saveLock();
          await fixture.write(
            'packages/app/main.ts',
            '/// <reference types="node" />\n/// <reference lib="es2022" />\nexport {};',
          );
          await fixture.write('tsconfig.json', {
            'compilerOptions': {'module': 'nodenext', 'libReplacement': true},
            'files': ['packages/app/main.ts'],
          });
          await fixture.write('architecture.yaml', {
            'version': 5,
            'projects': [
              {
                'id': 'ts',
                'adapter': 'typescript',
                'package_roots': ['packages/app/'],
                'tsconfig': 'tsconfig.json',
              },
            ],
            'scope': ['packages/app/'],
            'exclude': ['packages/app/node_modules/'],
            'subsystems': <Object?>[],
            'nodes': [
              {
                'id': 'app',
                'responsibility': 'Application',
                'owns': ['packages/app/'],
                'allows': <String>[],
                'public': 'all',
              },
            ],
            'external_dependencies': {
              'modules': {
                'app': {
                  'allow': ['npm:@types/node', 'ts_lib:es2022'],
                },
              },
            },
          });
          final report = await inspection().check(
            RepositorySelection(root.path),
          );
          expect(report.diagnostics, isEmpty);
          final facts = jsonObjects(
            jsonObject(report.payload['facts'])['edges'],
          );
          expect(facts.map((f) => f['resolution']), [
            {'kind': 'external', 'identity': '@types/node'},
            {'kind': 'external', 'identity': '@typescript/lib-es2022'},
          ]);
          expect(
            jsonObjects(report.payload['violations']).map((v) => v['code']),
            ['EXTERNAL_DEPENDENCY_NOT_ALLOWED'],
          );
          expect(
            report.payload['analysis_complete'],
            true,
            reason: report.payload.toString(),
          );
        },
      );

      test('refused competing builtin selection stays unresolved without a strict finding', () async {
        await prepare({'src/app/main.ts': 'import "fs";'}, strict: true);
        final outside = await Directory.systemTemp.createTemp(
          'archway-ts-builtin-outside-',
        );
        addTearDown(() => outside.delete(recursive: true));
        await File(
          '${outside.path}/package.json',
        ).writeAsString('{"name":"fs","version":"1.0.0","types":"index.d.ts"}');
        await File('${outside.path}/index.d.ts').writeAsString('export {};');
        final link = Link('${root.path}/node_modules/fs');
        await link.parent.create(recursive: true);
        await link.create(await outside.resolveSymbolicLinks());
        final report = await inspection().check(RepositorySelection(root.path));
        final facts = jsonObjects(jsonObject(report.payload['facts'])['edges']);
        expect(facts.single['resolution'], {'kind': 'unresolved'});
        expect(
          jsonObjects(report.payload['violations'])
              .where((v) => v['code'] == 'NONCANONICAL_DEPENDENCY_URI'),
          isEmpty,
        );
        expect(report.status, 'incomplete');
      });

      test(
        'retirement drains acquisition without launching after detach',
        () async {
          await prepare({'src/app/main.ts': 'export {};'});
          var detached = false;
          final lateLaunches = <String>[];
          final runtime = RuntimeProcesses((
            executable,
            arguments, {
            required workingDirectory,
            required environment,
          }) async {
            if (detached) lateLaunches.add(executable);
            return Process.start(
              executable,
              arguments,
              workingDirectory: workingDirectory,
              environment: environment,
              includeParentEnvironment: false,
            );
          }, null);
          final binding = typescriptAdapterBinding(build);
          final adapter = binding.open(runtime, null);
          final request = ProjectRequest(
            RepositorySelection(root.path),
            PlanProject(
              'ts',
              typescriptProjectFormat,
              ['./'],
              0,
              configFile: 'tsconfig.json',
            ),
            CanonicalCorpus.fromAdmitted({
              'src/app/main.ts',
            }).sourceViews([typescriptProjectFormat])[typescriptProjectFormat]!,
            adapterLabel: 'TypeScript',
            repeatedEvidenceCode: 'TYPESCRIPT_ANALYSIS_FAILED',
            contextDescriptorRecovery: 'Restore configurations.',
            contextMembershipRecovery: 'Restore membership.',
          );
          final session = await adapter.admit(request);
          final acquiring = session.acquire();
          await session.retire();
          detached = true;
          final facts = session.evidence.facts.toList();
          final observations = session.evidence.observations.toList();
          await acquiring;
          expect(lateLaunches, isEmpty);
          expect(session.evidence.facts, facts);
          expect(session.evidence.observations, observations);
        },
      );
    },
  );
}
