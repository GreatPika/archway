import 'dart:convert';
import 'dart:io';

import 'package:archway/src/adapters/typescript/compiler_channel.dart';
import 'package:archway/src/adapters/typescript/compiler_host.dart';
import 'package:archway/src/adapters/typescript/package_identity.dart';
import 'package:archway/src/runtime/runtime_process.dart';

import 'manifest_fixture.dart';

/// Native compiler selection shared by prepared npm and pnpm trees.
class TypeScriptInstanceFixture extends TypeScriptManifestFixture {
  TypeScriptInstanceFixture(super.root);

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
          invocation: 'instance-fixture',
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
}
