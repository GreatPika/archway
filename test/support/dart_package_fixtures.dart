import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

import '../../tool/ci/fixture_pins.dart';
import 'dart_fixture.dart';
import 'json_values.dart';

Future<Directory> hostedFixture() async {
  final root = await dartFixture(
    main: "import 'package:collection/collection.dart';",
  );
  await _prepareHostedDependency(root, 'collection', fixtureCollectionVersion);
  await verifyHostedCollection(root);
  return root;
}

Future<void> _prepareHostedDependency(
  Directory root,
  String name,
  String version,
) async {
  final spec = File('${root.path}/pubspec.yaml');
  await spec.writeAsString(
    '${await spec.readAsString()}dependencies:\n  $name: $version\n',
  );
  await prepare(root);
}

Future<YamlMap> readLockedPackage(Directory root, String name) async {
  final lock = loadYaml(
    await File('${root.path}/pubspec.lock').readAsString(),
  ) as YamlMap;
  return (lock['packages'] as YamlMap)[name] as YamlMap;
}

Future<void> verifyHostedCollection(Directory root) async {
  final locked = await readLockedPackage(root, 'collection');
  expect(locked['source'], 'hosted');
  expect((locked['description'] as YamlMap)['name'], 'collection');
  expect(locked['version'], fixtureCollectionVersion);
  final config = File('${root.path}/.dart_tool/package_config.json');
  final package = jsonObjects(
    jsonObject(jsonDecode(await config.readAsString()))['packages'],
  ).singleWhere((entry) => entry['name'] == 'collection');
  final directory = Directory.fromUri(
    config.uri.resolve(package['rootUri'] as String),
  );
  final manifest = loadYaml(
    await File.fromUri(directory.uri.resolve('pubspec.yaml')).readAsString(),
  ) as Map;
  expect(manifest['name'], 'collection');
  expect(manifest['version'], fixtureCollectionVersion);
}

// Copy installed library and part evidence and redirect its prepared package mapping as one hosted-part fixture operation.
// ignore: halstead-volume
Future<Directory> hostedPartFixture() async {
  const package = '_fe_analyzer_shared';
  final locked = await readLockedPackage(Directory.current, package);
  final root = await dartFixture(
    main: "import 'package:$package/src/exhaustiveness/types.dart';",
  );
  await _prepareHostedDependency(root, package, locked['version'] as String);
  final configFile = File('${root.path}/.dart_tool/package_config.json');
  final config = jsonObject(jsonDecode(await configFile.readAsString()));
  final entry = jsonObjects(config['packages'])
      .singleWhere((e) => e['name'] == package);
  final installed = Directory(
    configFile.uri.resolve(entry['rootUri'] as String).toFilePath(),
  );
  final copied = Directory('${root.path}/lib/app/vendor/fe');
  // Preserve the installed library/part bytes and the installed manifest.
  await copyTree(
    Directory('${installed.path}/lib/src/exhaustiveness'),
    Directory('${copied.path}/lib/src/exhaustiveness'),
  );
  await File('${installed.path}/pubspec.yaml')
      .copy('${copied.path}/pubspec.yaml');
  entry['rootUri'] = '../lib/app/vendor/fe/';
  await configFile.writeAsString(jsonEncode(config));
  final policy = File('${root.path}/architecture.yaml');
  await policy.writeAsString(
    (await policy.readAsString())
        .replaceFirst(
          'package_roots: [./]',
          'package_roots: [./, lib/app/vendor/fe/]',
        )
        .replaceFirst(
          'exclude: []',
          'exclude: [lib/app/vendor/fe/lib/src/exhaustiveness/types.dart]',
        ),
  );
  return root;
}

Future<void> prepare(Directory root) async {
  final result = await Process.run(Platform.resolvedExecutable, [
    '--suppress-analytics',
    'pub',
    'get',
    '--offline',
  ], workingDirectory: root.path);
  expect(result.exitCode, 0, reason: '${result.stdout}\n${result.stderr}');
}

Future<void> copyTree(Directory source, Directory target) async {
  await target.create(recursive: true);
  for (final entity in source.listSync(followLinks: false)) {
    final name = entity.uri.pathSegments.where((p) => p.isNotEmpty).last;
    final destination = '${target.path}/$name';
    if (entity is Link) {
      await Link(destination).create(await entity.target());
    } else if (entity is Directory) {
      await copyTree(entity, Directory(destination));
    } else if (entity is File) {
      await entity.copy(destination);
    }
  }
}

Future<Directory> pathFixture() async {
  final root = await dartFixture(
    main: "import 'package:outside_pkg/value.dart';",
  );
  final dependency = await Directory.systemTemp.createTemp('archway-pub-path-');
  addTearDown(() => dependency.delete(recursive: true));
  await Directory('${dependency.path}/lib').create();
  await File('${dependency.path}/pubspec.yaml').writeAsString(
    'name: outside_pkg\nversion: 1.2.3\nenvironment:\n  sdk: ^3.13.0\n',
  );
  await File('${dependency.path}/lib/value.dart')
      .writeAsString('class Value {}');
  final spec = File('${root.path}/pubspec.yaml');
  final basename = dependency.uri.pathSegments.where((p) => p.isNotEmpty).last;
  await spec.writeAsString(
    '${await spec.readAsString()}dependencies:\n  outside_pkg:\n    path: ../$basename\n',
  );
  await prepare(root);
  return root;
}

Future<Directory> gitFixture() async {
  final root = await dartFixture(main: "import 'package:path/path.dart';");
  final prepared = Platform.environment['ARCHWAY_PUB_GIT_FIXTURE']!;
  for (final name in [
    'pubspec.yaml',
    'pubspec.lock',
    '.dart_tool/package_config.json',
  ]) {
    await File('$prepared/$name').copy('${root.path}/$name');
  }
  return root;
}

Future<void> addPackageDeny(
  Directory root,
  List<String> selectors, {
  String module = 'app',
}) async {
  final file = File('${root.path}/architecture.yaml');
  await file.writeAsString(
    '${await file.readAsString()}\nexternal_dependencies:\n  modules:\n    $module:\n      deny: ${jsonEncode(selectors)}\n',
  );
}

Future<(Directory, Directory)> isolatedHosted() async {
  final root = await hostedFixture();
  final file = File('${root.path}/.dart_tool/package_config.json');
  final config = jsonObject(jsonDecode(await file.readAsString()));
  final entry = jsonObjects(config['packages'])
      .singleWhere((e) => e['name'] == 'collection');
  final dependency = await Directory(
    await Directory.systemTemp.resolveSymbolicLinks(),
  ).createTemp('archway-hosted-copy-');
  addTearDown(() => dependency.delete(recursive: true));
  await copyTree(
    Directory(Uri.parse(entry['rootUri'] as String).toFilePath()),
    dependency,
  );
  entry['rootUri'] = dependency.uri.toString();
  await file.writeAsString(jsonEncode(config));
  return (root, dependency);
}

// Prepare one isolated checkout and matching bare-cache origin together so Git provenance mutations cannot alter the maintainer cache.
// ignore: halstead-volume
Future<(Directory, Directory, Directory)> isolatedGit() async {
  final root = await gitFixture();
  final file = File('${root.path}/.dart_tool/package_config.json');
  final config = jsonObject(jsonDecode(await file.readAsString()));
  final entry = jsonObjects(config['packages'])
      .singleWhere((e) => e['name'] == fixtureGitPackageName);
  final original = Directory(Uri.parse(entry['rootUri'] as String).toFilePath())
      .resolveSymbolicLinksSync();
  final subpath = fixtureGitPackageSubpath.split('/');
  final components = p.split(original);
  final originalCheckout = p.joinAll(
    components.take(components.length - subpath.length),
  );
  expect(p.joinAll([originalCheckout, ...subpath]), original);
  final checkout = await Directory(
    await Directory.systemTemp.resolveSymbolicLinks(),
  ).createTemp('archway-git-copy-');
  addTearDown(() => checkout.delete(recursive: true));
  final cache = Directory('${checkout.path}/bare-cache');
  await cache.create();
  final selected = Directory(p.joinAll([checkout.path, ...subpath]));
  await copyTree(Directory(original), selected);
  final originalGit = p.join(originalCheckout, '.git');
  await Directory('${checkout.path}/.git').create();
  await File('$originalGit/HEAD').copy('${checkout.path}/.git/HEAD');
  final content = await File('$originalGit/config').readAsString();
  final match = RegExp(r'url = (.+)').firstMatch(content) as RegExpMatch;
  final origin = match[1] as String;
  await File('$origin/config').copy('${cache.path}/config');
  await File('${checkout.path}/.git/config')
      .writeAsString(content.replaceFirst(origin, cache.path));
  entry['rootUri'] = selected.uri.toString();
  await file.writeAsString(jsonEncode(config));
  return (root, checkout, cache);
}
