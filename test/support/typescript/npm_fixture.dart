// Native selection and physical metadata are exercised together.
// ignore_for_file: number-of-external-imports
import 'dart:convert';
import 'dart:io';

import 'package:archway/src/adapters/typescript/compiler_channel.dart';
import 'package:archway/src/adapters/typescript/compiler_host.dart';
import 'package:archway/src/adapters/typescript/manifest_inputs.dart';
import 'package:archway/src/adapters/typescript/manifests.dart';
import 'package:archway/src/adapters/typescript/npm_instances.dart';
import 'package:archway/src/inspection/origin_proof.dart';
import 'package:archway/src/runtime/runtime_process.dart';

import 'manifest_fixture.dart';

/// Actual installed trees and lock inputs; the compiler issues all selections.
class TypeScriptNpmFixture extends TypeScriptManifestFixture {
  final packages = <String, Object?>{
    '': {'name': 'workspace'},
    'packages/app': {'name': 'app'},
  };
  TypeScriptNpmFixture(super.root);

  Future<void> prepare(Map<String, String> dependencies) async {
    await workspace('npm');
    await write('packages/app/package.json', {
      'name': 'app',
      'dependencies': dependencies,
    });
    packages['packages/app'] = {'name': 'app', 'dependencies': dependencies};
  }

  Future<void> saveLock() => write('package-lock.json', {
    'name': 'workspace',
    'lockfileVersion': 3,
    'packages': packages,
  });

  // One installed directory and its independently specified lock row are setup,
  // never a substitute for native resolution or the proof result.
  Future<void> install(
    String path,
    String name,
    String version, {
    Map<String, Object?>? lock,
  }) async {
    await write('$path/package.json', {
      'name': name,
      'version': version,
      'types': 'index.d.ts',
    });
    await write('$path/index.d.ts', 'export declare const value: number;');
    await write('$path/sub.d.ts', 'export declare const sub: number;');
    packages[path] =
        lock ??
        (path.split('/').contains('node_modules')
            ? {
                'name': name,
                'version': version,
                'resolved':
                    'https://registry.npmjs.org/$name/-/package-$version.tgz',
                'integrity': 'sha512-${base64Encode(List.filled(64, 7))}',
              }
            : {'name': name, 'version': version});
  }

  // The real authenticated child owns target selection; this helper only projects
  // the compiler's virtual paths back to the repository-relative proof boundary.
  // ignore: source-lines-of-code, halstead-volume
  Future<Map<String, TypeScriptPackageSelection>> resolve(
    String? build,
    List<String> specifiers, {
    String source = 'packages/app/main.ts',
  }) async {
    await write('tsconfig.json', {
      'compilerOptions': {'noLib': true, 'module': 'nodenext'},
      'files': [source],
    });
    await write(source, specifiers.map((s) => 'import "$s";').join('\n'));
    final buildPath =
        build ?? (throw StateError('Missing authenticated native build'));
    final receipt = jsonDecode(
      await File('$buildPath/build.json').readAsString(),
    ) as Map<String, dynamic>;
    final host = CompilerHost(root.path, 'app');
    try {
      final channel = CompilerChannel(
        CompilerBuild.development(
          buildPath,
          receipt['sha256'] as String,
          receipt['target'] as String,
        ),
        RuntimeProcesses(null, null),
      );
      final result = await channel.request(
        CompilerExchange(
          invocation: 'npm-fixture',
          project: 'app',
          phase: 'acquisition',
          context: 'main',
          source: '/project/$source',
        ),
        {
          'operation': 'resolution',
          'config': '/project/tsconfig.json',
          'name': '/project/$source',
        },
        inspectedRoots: [root.path],
        host: host.call,
      );
      final selections = <String, TypeScriptPackageSelection>{};
      for (final raw in result['positions']! as List<Object?>) {
        final site = raw as Map<String, Object?>;
        final target = site['target'];
        final original = site['original_path'];
        if (target is! String || original is! String || site['gap'] != null) {
          throw StateError('Native selection failed: $site');
        }
        selections[site['specifier']! as String] = (
          target: target.replaceFirst('/project/', ''),
          originalPath: original.replaceFirst('/project/', ''),
        );
      }
      return selections;
    } finally {
      await host.drain();
      host.release();
    }
  }

  Future<
    ({
      OriginProof<TypeScriptPackage, String> proof,
      TypeScriptManifestInputs inputs,
      TypeScriptManifestRoot source,
    })
  >
  prove(
    String specifier,
    TypeScriptPackageSelection selected, {
    String packageRoot = 'packages/app/',
    bool entryFile = false,
  }) async {
    final admission = await read(packageRoot: packageRoot);
    final source = admission.index[packageRoot]! as TypeScriptManifestRoot;
    final inputs = TypeScriptManifestInputs(root.path, 'app', () => false);
    inputs.observations.addAll(admission.observations);
    final proof = await TypeScriptNpmInstances(inputs)
        .prove(source, specifier, selected, entryFile: entryFile);
    return (proof: proof, inputs: inputs, source: source);
  }
}
