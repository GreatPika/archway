import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

const dartPolicy = '''
version: 1
projects:
  - id: app
    adapter: dart
    package_roots: [./]
scope: [lib/]
exclude: []
nodes:
  - id: app
    responsibility: Application
    owns: [lib/app/]
    allows: []
    public: []
  - id: core
    responsibility: Core
    owns: [lib/core/]
    allows: []
    public: []
''';

// Build policy, package metadata, and source files together before exposing the fixture.
// ignore: halstead-volume
Future<Directory> dartFixture({
  String? main,
  String? policy,
  String languageVersion = '3.13',
}) async {
  final temporary = await Directory.systemTemp.createTemp('archway-dart-');
  final root = Directory(await temporary.resolveSymbolicLinks());
  addTearDown(() => root.delete(recursive: true));
  await Directory('${root.path}/lib/app').create(recursive: true);
  await Directory('${root.path}/lib/core').create(recursive: true);
  await Directory('${root.path}/.dart_tool').create();
  await File('${root.path}/architecture.yaml')
      .writeAsString(policy ?? dartPolicy);
  await File('${root.path}/pubspec.yaml').writeAsString(
    'name: fixture\nenvironment:\n  sdk: ">=$languageVersion.0 <4.0.0"\n',
  );
  await File('${root.path}/.dart_tool/package_config.json').writeAsString(
    jsonEncode({
      'configVersion': 2,
      'packages': [
        {
          'name': 'fixture',
          'rootUri': '../',
          'packageUri': 'lib/',
          'languageVersion': languageVersion,
        },
      ],
      'generator': 'pub',
      'generatorVersion': '3.13.3',
    }),
  );
  await File('${root.path}/lib/app/main.dart')
      .writeAsString(main ?? "import '../core/private.dart';\n");
  await File('${root.path}/lib/core/private.dart')
      .writeAsString('class Thing {}\n');
  return root;
}

// Real acquisition and lifecycle cases share the same nested, unlayered policy.
final hierarchyPolicy = dartPolicy
    .replaceFirst('version: 1', 'version: 2')
    .replaceFirst(
      'nodes:',
      'subsystems: [{id: inner, responsibility: Inner, parent: outer}, {id: outer, responsibility: Outer}]\nnodes:',
    )
    .replaceFirst(
      'nodes:\n  - id: app',
      'nodes:\n  - id: app\n    parent: inner',
    );

// Direct grants exist; the outer local order takes precedence over publicity.
final layeredPolicy = hierarchyPolicy
    .replaceFirst('allows: []', 'allows: [core]')
    .replaceFirst(
      '    responsibility: Core',
      '    parent: outer\n    responsibility: Core',
    )
    .replaceFirst(
      '{id: outer, responsibility: Outer}',
      '{id: outer, responsibility: Outer, layers: [{id: first, members: [core]}, {id: last, members: [inner]}]}',
    );

// Three prepared ordinary packages produce two genuine sibling contexts in one
// declared project and an independent denial, without a resolver or installer.
Future<Directory> siblingContextFixture() async {
  final temporary = await Directory.systemTemp.createTemp('archway-siblings-');
  final root = Directory(await temporary.resolveSymbolicLinks());
  addTearDown(() => root.delete(recursive: true));
  for (final name in ['a', 'm', 'z']) {
    await _writeSiblingPackage(root, name);
  }
  await File('${root.path}/architecture.yaml').writeAsString('''version: 1
projects:
  - id: combined
    adapter: dart
    package_roots: [a/, z/]
  - id: independent
    adapter: dart
    package_roots: [m/]
scope: [a/lib/, m/lib/, z/lib/]
exclude: []
nodes:
  - id: owners
    responsibility: Owning libraries and parts
    owns: [a/lib/entry.dart, a/lib/helper.dart, m/lib/entry.dart, m/lib/helper.dart, z/lib/entry.dart, z/lib/helper.dart]
    allows: []
    public: []
  - id: values
    responsibility: Values
    owns: [a/lib/value.dart, m/lib/value.dart, z/lib/value.dart]
    allows: []
    public: []
''');
  return root;
}

// Materialize one ordinary package with its own analyzer inputs and part files.
Future<void> _writeSiblingPackage(Directory root, String name) async {
  await Directory('${root.path}/$name/lib').create(recursive: true);
  await Directory('${root.path}/$name/.dart_tool').create();
  await File('${root.path}/$name/pubspec.yaml').writeAsString(
    'name: fixture_$name\nenvironment:\n  sdk: ">=3.13.0 <4.0.0"\n',
  );
  await File('${root.path}/$name/.dart_tool/package_config.json').writeAsString(
    jsonEncode({
      'configVersion': 2,
      'packages': [
        {
          'name': 'fixture_$name',
          'rootUri': '../',
          'packageUri': 'lib/',
          'languageVersion': '3.13',
        },
      ],
      'generator': 'pub',
      'generatorVersion': '3.13.3',
    }),
  );
  await File('${root.path}/$name/analysis_options.yaml')
      .writeAsString('analyzer:\n  language:\n    strict-casts: true\n');
  await File('${root.path}/$name/lib/entry.dart').writeAsString(
    "import 'value.dart';\npart 'helper.dart';\nint entry() => value + offset;\n",
  );
  await File('${root.path}/$name/lib/helper.dart')
      .writeAsString("part of 'entry.dart';\nconst offset = 10;\n");
  await File('${root.path}/$name/lib/value.dart')
      .writeAsString('const value = 23;\n');
}
