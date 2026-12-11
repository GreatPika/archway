import 'dart:io';

import 'package:test/test.dart';

// Prepare both peer packages, their shared policy, and the real offline workspace resolution as one disposable fixture.
// ignore: halstead-volume
Future<Directory> workspaceFixture() async {
  final root = await Directory(
    await Directory.systemTemp.resolveSymbolicLinks(),
  ).createTemp('archway-workspace-');
  addTearDown(() => root.delete(recursive: true));
  await File('${root.path}/pubspec.yaml').writeAsString('''
name: workspace_root
environment:
  sdk: ^3.13.0
workspace: [packages/app, packages/core]
''');
  for (final name in ['app', 'core']) {
    await Directory('${root.path}/packages/$name/lib').create(recursive: true);
    await File('${root.path}/packages/$name/pubspec.yaml').writeAsString('''
name: $name
resolution: workspace
environment:
  sdk: ^3.13.0
''');
  }
  await File('${root.path}/architecture.yaml').writeAsString('''
version: 2
subsystems: []
projects:
  - id: workspace
    adapter: dart
    package_roots: [packages/app, packages/core]
scope: [packages/]
exclude: []
nodes:
  - {id: app, responsibility: App, owns: [packages/app/], allows: [], public: []}
  - {id: core, responsibility: Core, owns: [packages/core/], allows: [], public: []}
''');
  await File('${root.path}/packages/app/lib/main.dart').writeAsString(
    "import '${File('${root.path}/packages/core/lib/value.g.dart').uri}';",
  );
  await File('${root.path}/packages/core/lib/value.g.dart')
      .writeAsString('class Value {}');
  final prepared = await Process.run(Platform.resolvedExecutable, [
    '--suppress-analytics',
    'pub',
    'get',
    '--offline',
  ], workingDirectory: root.path);
  expect(
    prepared.exitCode,
    0,
    reason: '${prepared.stdout}\n${prepared.stderr}',
  );
  return root;
}
