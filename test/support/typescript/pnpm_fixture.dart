import 'dart:convert';
import 'dart:io';

import 'package:archway/src/adapters/typescript/manifest_inputs.dart';
import 'package:archway/src/adapters/typescript/manifests.dart';
import 'package:archway/src/adapters/typescript/package_identity.dart';
import 'package:archway/src/adapters/typescript/pnpm_instances.dart';
import 'package:archway/src/inspection/origin_proof.dart';
import 'package:path/path.dart' as p;

import 'instance_fixture.dart';

/// Independently supplied importer edges, snapshots and actual symlink trees.
class TypeScriptPnpmFixture extends TypeScriptInstanceFixture {
  final importers = <String, Object?>{'.': <String, Object?>{}};
  final packages = <String, Object?>{};
  final snapshots = <String, Object?>{};
  TypeScriptPnpmFixture(super.root);

  Future<void> prepare(Map<String, String> dependencies) async {
    await workspace('pnpm');
    await write('packages/app/package.json', {
      'name': 'app',
      'dependencies': dependencies,
    });
  }

  Future<void> saveLock() => write('pnpm-lock.yaml', {
    'lockfileVersion': '9.0',
    'importers': importers,
    'packages': packages,
    'snapshots': snapshots,
  });

  Future<void> install(String directory, String name, String version) async {
    await write('$directory/package.json', {
      'name': name,
      'version': version,
      'types': 'index.d.ts',
    });
    await write('$directory/index.d.ts', 'export declare const value: number;');
    await write('$directory/sub.d.ts', 'export declare const sub: number;');
  }

  Future<void> link(String route, String directory) async {
    final link = Link('${root.path}/$route');
    await link.parent.create(recursive: true);
    if (await link.exists()) await link.delete();
    await link.create(
      p.posix.relative(directory, from: p.posix.dirname(route)),
    );
  }

  // One authored dual-peer topology keeps lock edges and physical setup visible.
  // ignore: source-lines-of-code, halstead-volume
  Future<void> registry() async {
    await prepare({'pkg': '^1', 'kept': '^1'});
    importers['packages/app'] = {
      'dependencies': {
        'pkg': {'specifier': '^1', 'version': '1.0.0(peer@2.0.0)'},
        'kept': {'specifier': '^1', 'version': '1.0.0'},
      },
    };
    packages['pkg@1.0.0'] = {
      'resolution': {'integrity': 'sha512-${base64Encode(List.filled(64, 7))}'},
      'peerDependencies': {'peer': '^2 || ^3'},
    };
    packages['kept@1.0.0'] = {
      'resolution': {'integrity': 'sha512-${base64Encode(List.filled(64, 8))}'},
    };
    snapshots['pkg@1.0.0(peer@2.0.0)'] = {
      'dependencies': {'peer': '2.0.0'},
    };
    snapshots['pkg@1.0.0(peer@3.0.0)'] = {
      'dependencies': {'peer': '3.0.0'},
    };
    snapshots['kept@1.0.0'] = <String, Object?>{};
    await install(
      'node_modules/.pnpm/pkg@1.0.0_peer@2.0.0/node_modules/pkg',
      'pkg',
      '1.0.0',
    );
    await install(
      'node_modules/.pnpm/pkg@1.0.0_peer@3.0.0/node_modules/pkg',
      'pkg',
      '1.0.0',
    );
    await install(
      'node_modules/.pnpm/peer@2.0.0/node_modules/peer',
      'peer',
      '2.0.0',
    );
    await install(
      'node_modules/.pnpm/peer@3.0.0/node_modules/peer',
      'peer',
      '3.0.0',
    );
    await install(
      'node_modules/.pnpm/kept@1.0.0/node_modules/kept',
      'kept',
      '1.0.0',
    );
    await link(
      'packages/app/node_modules/pkg',
      'node_modules/.pnpm/pkg@1.0.0_peer@2.0.0/node_modules/pkg',
    );
    await link(
      'packages/app/node_modules/kept',
      'node_modules/.pnpm/kept@1.0.0/node_modules/kept',
    );
    await link(
      'node_modules/.pnpm/pkg@1.0.0_peer@2.0.0/node_modules/peer',
      'node_modules/.pnpm/peer@2.0.0/node_modules/peer',
    );
    await link(
      'node_modules/.pnpm/pkg@1.0.0_peer@3.0.0/node_modules/peer',
      'node_modules/.pnpm/peer@3.0.0/node_modules/peer',
    );
    await saveLock();
  }

  Future<
    ({
      OriginProof<TypeScriptPackage, String> proof,
      TypeScriptManifestInputs inputs,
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
    return (
      proof: await TypeScriptPnpmInstances(inputs)
          .prove(source, specifier, selected, entryFile: entryFile),
      inputs: inputs,
    );
  }
}
