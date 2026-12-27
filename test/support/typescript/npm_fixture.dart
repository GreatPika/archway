import 'dart:convert';

import 'package:archway/src/adapters/typescript/manifest_inputs.dart';
import 'package:archway/src/adapters/typescript/manifests.dart';
import 'package:archway/src/adapters/typescript/npm_instances.dart';
import 'package:archway/src/inspection/origin_proof.dart';

import 'instance_fixture.dart';

/// Actual installed trees and lock inputs; the compiler issues all selections.
class TypeScriptNpmFixture extends TypeScriptInstanceFixture {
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
