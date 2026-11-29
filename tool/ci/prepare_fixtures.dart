// Maintainer-only preparation of genuine fixtures, never called by inspection.
import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

import '../../test/prepare_package_process_pub.dart';
import 'source_identity.dart';
import 'fixture_pins.dart';
import 'preparation_process.dart';
import 'git_executable.dart';

export 'git_executable.dart' show preparationGit;

Map<String, Object?> flutterRecord(Map<String, Object?> index, String target) {
  final pin = fixtureFlutterPins[target];
  if (pin == null) throw ArgumentError('Unsupported fixture target: $target');
  final matches = (index['releases'] as List)
      .whereType<Map<String, Object?>>()
      .where(
        (r) =>
            r['version'] == fixtureFlutterVersion &&
            r['channel'] == 'stable' &&
            r['dart_sdk_arch'] == target.split('-')[1],
      )
      .toList();
  if (matches.length != 1) {
    throw const FormatException('Missing or ambiguous official Flutter pin');
  }
  final record = matches.single;
  if (record['archive'] != pin.archive ||
      record['sha256'] != pin.sha256 ||
      record['dart_sdk_version'] != fixtureDartVersion) {
    throw const FormatException(
      'Official Flutter metadata differs from reviewed pins',
    );
  }
  return record;
}

// All sandbox directories and inherited-variable decisions must produce one consistent
// isolated preparation environment.
// ignore: number-of-parameters, source-lines-of-code, halstead-volume
Map<String, String> preparationEnvironment(
  Directory root,
  String dart,
  String flutter, {
  required String git,
  Map<String, String>? inherited,
}) {
  final parent = inherited ?? Platform.environment;
  String fresh(String name) {
    final path = p.join(root.path, name);
    if (FileSystemEntity.typeSync(path, followLinks: false) !=
        FileSystemEntityType.notFound) {
      throw FileSystemException('Preparation directory already exists', path);
    }
    Directory(path).createSync();
    return path;
  }

  final home = fresh('home'),
      cache = fresh('pub-cache'),
      hooks = fresh('empty-hooks');
  final config = File(p.join(root.path, 'empty-gitconfig'))
    ..createSync(exclusive: true);
  const retained = {
    'systemroot',
    'windir',
    'comspec',
    'pathext',
    'temp',
    'tmp',
    'http_proxy',
    'https_proxy',
    'no_proxy',
  };
  final paths = [
    p.dirname(dart),
    p.dirname(git),
    if (Platform.isWindows)
      p.join(
        parent.entries
            .firstWhere((e) => e.key.toLowerCase() == 'systemroot')
            .value,
        'System32',
      )
    else ...[
      '/usr/bin',
      '/bin',
    ],
  ];
  return {
    for (final entry in parent.entries)
      if (retained.contains(entry.key.toLowerCase())) entry.key: entry.value,
    'HOME': home,
    'USERPROFILE': home,
    'XDG_CONFIG_HOME': p.join(home, '.config'),
    'XDG_CACHE_HOME': p.join(home, '.cache'),
    'PUB_CACHE': cache,
    'PUB_HOSTED_URL': 'https://pub.dev',
    'PATH': paths.join(Platform.isWindows ? ';' : ':'),
    'FLUTTER_ROOT': flutter,
    'FLUTTER_SDK': flutter,
    'DART_SUPPRESS_ANALYTICS': 'true',
    'DASH__SUPPRESS_ANALYTICS': 'true',
    'FLUTTER_SUPPRESS_ANALYTICS': 'true',
    'CI': 'true',
    'GIT_CONFIG_NOSYSTEM': '1',
    'GIT_CONFIG_GLOBAL': config.path,
    'GIT_CONFIG_COUNT': '1',
    'GIT_CONFIG_KEY_0': 'core.hooksPath',
    'GIT_CONFIG_VALUE_0': hooks,
    'GIT_TERMINAL_PROMPT': '0',
  };
}

Future<String> fixtureSha(File file) async =>
    (await sha256.bind(file.openRead()).first).toString();

// Preserve the public retry-delay and byte-limit controls at the download boundary.
// ignore: number-of-parameters
Future<void> downloadFixture(
  Uri url,
  File path, {
  String? expected,
  Future<void> Function(Duration) delay = Future<void>.delayed,
  int maxBytes = 4 * 1024 * 1024 * 1024,
}) async {
  for (var attempt = 0; attempt < 3; attempt++) {
    final status = await _downloadFixtureAttempt(url, path, expected, maxBytes);
    if (status == HttpStatus.ok) return;
    if (![502, 503, 504].contains(status) || attempt == 2) {
      throw HttpException('HTTP $status', uri: url);
    }
    await delay(Duration(seconds: attempt + 1));
  }
}

// One attempt owns the client, output handle, bounded bytes, checksum, and failure cleanup.
// ignore: halstead-volume
Future<int> _downloadFixtureAttempt(
  Uri url,
  File path,
  String? expected,
  int maxBytes,
) async {
  const timeout = Duration(seconds: 180);
  final client = HttpClient()..connectionTimeout = timeout;
  client.findProxy = (uri) => HttpClient.findProxyFromEnvironment(uri);
  var complete = false;
  try {
    final request = await client.getUrl(url).timeout(timeout);
    // All production URLs name official sources directly; fail closed on redirects.
    request.followRedirects = false;
    final response = await request.close().timeout(timeout);
    if (response.statusCode != HttpStatus.ok) return response.statusCode;
    if (response.contentLength > maxBytes) {
      throw const FormatException('Download exceeds byte limit');
    }
    final output = path.openSync(mode: FileMode.write);
    try {
      var size = 0;
      await for (final bytes in response.timeout(timeout)) {
        size += bytes.length;
        if (size > maxBytes) {
          throw const FormatException('Download exceeds byte limit');
        }
        output.writeFromSync(bytes);
      }
    } finally {
      output.closeSync();
    }
    if (expected != null && await fixtureSha(path) != expected) {
      throw FormatException(
        'Archive checksum mismatch: ${p.basename(path.path)}',
      );
    }
    complete = true;
    return HttpStatus.ok;
  } finally {
    client.close(force: true);
    if (!complete && path.existsSync()) path.deleteSync();
  }
}

Future<Map<String, Map<String, String>>> fixtureReadiness(
  Directory root,
) async {
  final evidence = <String, Map<String, String>>{};
  for (final name in [
    'pub/hosted',
    'pub/path',
    'pub/workspace',
    'git-fixture',
    'flutter-fixture',
  ]) {
    evidence[name] = {
      for (final file in [
        'pubspec.yaml',
        'pubspec.lock',
        '.dart_tool/package_config.json',
      ])
        file: await fixtureSha(File(p.join(root.path, name, file))),
    };
    final config = jsonDecode(
      File(p.join(root.path, name, '.dart_tool/package_config.json'))
          .readAsStringSync(),
    ) as Map<String, Object?>;
    if (config['configVersion'] != 2 ||
        config['generatorVersion'] != fixtureDartVersion) {
      throw FormatException('Invalid prepared package config: $name');
    }
  }
  return evidence;
}

const flutterBase =
    'https://storage.googleapis.com/flutter_infra_release/releases/';
// This projection emits the complete preparation receipt with its source, environment,
// reviewed pins, and readiness evidence.
// ignore: source-lines-of-code, number-of-parameters, halstead-volume
Map<String, Object?> fixtureManifest({
  required Directory root,
  required String target,
  required Map<String, Object?> source,
  required Map<String, String> environment,
  required Map<String, Object?> flutter,
  required String gitPubspecSha,
  required Map<String, Map<String, String>> readiness,
  p.Context? paths,
}) => {
  'schema_version': 1,
  'source': source,
  'target': target,
  'dart_sdk': (paths ?? p.context).join(
    root.path,
    'flutter',
    'bin',
    'cache',
    'dart-sdk',
  ),
  'pub_fixture': (paths ?? p.context).join(root.path, 'pub'),
  'git_fixture': (paths ?? p.context).join(root.path, 'git-fixture'),
  'flutter_sdk': (paths ?? p.context).join(root.path, 'flutter'),
  'flutter_fixture': (paths ?? p.context).join(root.path, 'flutter-fixture'),
  'environment': {
    for (final e in environment.entries)
      if (!{
        'http_proxy',
        'https_proxy',
        'no_proxy',
      }.contains(e.key.toLowerCase()))
        e.key: e.value,
  },
  'pins': {
    'flutter': {
      'index_url': '${flutterBase}releases_${target.split('-')[0]}.json',
      ...flutter,
    },
    'dart': fixtureDartVersion,
    'git': {
      'url': fixtureGitUrl,
      'ref': fixtureGitRef,
      'path': fixtureGitPackageSubpath,
      'cache_origin': fixtureGitUrl,
      'package_pubspec_sha256': gitPubspecSha,
    },
    'collection': fixtureCollectionVersion,
  },
  'readiness': readiness,
};

List<String> officialExtractionCommand(
  String archive,
  String root,
  String target,
  Map<String, String> environment,
) {
  if (!archive.endsWith('.zip') &&
      !archive.endsWith('.tar.xz') &&
      !archive.endsWith('.tar.gz')) {
    throw ArgumentError('Unsupported official archive format');
  }
  if (target == 'windows-x64') {
    final systemRoot = environment.entries
        .firstWhere((e) => e.key.toLowerCase() == 'systemroot')
        .value;
    return [
      p.windows.join(systemRoot, 'System32', 'tar.exe'),
      '-xf',
      archive,
      '-C',
      root,
    ];
  }
  if (archive.endsWith('.zip')) {
    return ['/usr/bin/unzip', '-q', archive, '-d', root];
  }
  return ['/usr/bin/tar', '-xf', archive, '-C', root];
}

typedef _PreparedSdk = ({
  String dart,
  Map<String, String> environment,
  Map<String, Object?> flutterRelease,
});

typedef _PreparedPackages = ({
  Map<String, String> environment,
  String gitPubspecSha,
  Map<String, Map<String, String>> readiness,
});

// Publish an SDK receipt only after official archive, extraction, runtime, and metadata agree.
// ignore: source-lines-of-code, halstead-volume
Future<_PreparedSdk> _prepareSdk(
  Directory root,
  String target,
  String git,
  File? flutterArchive,
) async {
  String path(String name) => p.joinAll([root.path, ...name.split('/')]);
  final flutter = path('flutter'),
      dart = path(
        'flutter/bin/cache/dart-sdk/bin/${Platform.isWindows ? 'dart.exe' : 'dart'}',
      );
  final environment = preparationEnvironment(root, dart, flutter, git: git);
  final index = File(path('flutter-index.json'));
  await downloadFixture(
    Uri.parse('${flutterBase}releases_${target.split('-')[0]}.json'),
    index,
    maxBytes: 16 * 1024 * 1024,
  );
  final record = flutterRecord(
    jsonDecode(index.readAsStringSync()) as Map<String, Object?>,
    target,
  );
  final archive =
      flutterArchive?.absolute ??
      File(path(p.posix.basename(record['archive'] as String)));
  if (flutterArchive == null) {
    await downloadFixture(
      Uri.parse('$flutterBase${record['archive']}'),
      archive,
      expected: record['sha256'] as String,
    );
  }
  if (await fixtureSha(archive) != record['sha256']) {
    throw const FormatException('Official archive checksum mismatch');
  }
  await runPreparation(
    officialExtractionCommand(archive.path, root.path, target, environment),
    environment,
    File(path('logs/flutter-extraction.log')),
    cwd: root,
    timeout: const Duration(seconds: 300),
  );
  if (!(await runPreparation(
    [dart, '--version'],
    environment,
    File(path('logs/dart-version.log')),
    cwd: root,
  )).startsWith('Dart SDK version: $fixtureDartVersion ')) {
    throw const FormatException('Wrong embedded Dart runtime');
  }
  final sdk = jsonDecode(
    File(path('flutter/bin/cache/flutter.version.json')).readAsStringSync(),
  ) as Map<String, Object?>;
  if (sdk['frameworkVersion'] != fixtureFlutterVersion ||
      sdk['dartSdkVersion'] != fixtureDartVersion) {
    throw const FormatException(
      'Extracted Flutter SDK metadata differs from pins',
    );
  }
  return (
    dart: dart,
    environment: Map<String, String>.unmodifiable(environment),
    flutterRelease: Map<String, Object?>.unmodifiable(record),
  );
}

// Resolve all package families and prove their readiness before returning a complete receipt.
// ignore: source-lines-of-code, halstead-volume
Future<_PreparedPackages> _preparePackageFixtures(
  Directory root,
  _PreparedSdk sdk,
  String git,
) async {
  String path(String name) => p.joinAll([root.path, ...name.split('/')]);
  final environment = sdk.environment;
  await runPreparation(
    [
      sdk.dart,
      '--suppress-analytics',
      'pub',
      'cache',
      'add',
      'collection',
      '--version',
      fixtureCollectionVersion,
    ],
    environment,
    File(path('logs/collection-cache.log')),
    cwd: root,
  );
  await preparePubFixtures(Directory(path('pub')), sdk.dart, environment);
  const spec = 'name: fixture\nenvironment:\n  sdk: ">=3.13.0 <4.0.0"\n';
  writePreparation(
    File(path('git-fixture/pubspec.yaml')),
    '${spec}dependencies:\n  path:\n    git:\n      url: $fixtureGitUrl\n      ref: $fixtureGitRef\n      path: $fixtureGitPackageSubpath\n',
  );
  writePreparation(
    File(path('flutter-fixture/pubspec.yaml')),
    '${spec.replaceFirst('name: fixture', 'name: flutter_fixture')}dependencies:\n  flutter:\n    sdk: flutter\ndev_dependencies:\n  flutter_test:\n    sdk: flutter\n',
  );
  for (final name in ['git-fixture', 'flutter-fixture']) {
    await runPreparation(
      [sdk.dart, '--suppress-analytics', 'pub', 'get'],
      environment,
      File(path('logs/$name.log')),
      cwd: Directory(path(name)),
    );
  }
  final gitPubspecSha = await _verifyGitFixture(root, environment, git);
  final readiness = await fixtureReadiness(root);
  return (
    environment: Map<String, String>.unmodifiable({
      ...environment,
      'ARCHWAY_PUB_GIT_FIXTURE': path('git-fixture'),
      'ARCHWAY_FLUTTER_FIXTURE': path('flutter-fixture'),
    }),
    gitPubspecSha: gitPubspecSha,
    readiness: Map<String, Map<String, String>>.unmodifiable({
      for (final entry in readiness.entries)
        entry.key: Map<String, String>.unmodifiable(entry.value),
    }),
  );
}

// The selected package, checkout, bare-cache origin, and lock form one provenance proof.
// ignore: source-lines-of-code, halstead-volume
Future<String> _verifyGitFixture(
  Directory root,
  Map<String, String> environment,
  String git,
) async {
  String path(String name) => p.joinAll([root.path, ...name.split('/')]);
  Future<String> run(List<String> command, String log) => runPreparation(
    command,
    environment,
    File(path('logs/$log.log')),
    cwd: root,
  );
  final config = jsonDecode(
    File(path('git-fixture/.dart_tool/package_config.json')).readAsStringSync(),
  ) as Map<String, Object?>;
  final uri = Uri.parse(
    (config['packages'] as List<Object?>)
            .cast<Map<String, Object?>>()
            .singleWhere((package) => package['name'] == 'path')['rootUri']
        as String,
  );
  if (uri.scheme != 'file' || !uri.hasAbsolutePath) {
    throw const FormatException('Git package cache origin must be absolute');
  }
  final package = Directory.fromUri(uri).resolveSymbolicLinksSync();
  final cache = path('pub-cache/git');
  final repository = Uri.parse(fixtureGitUrl).pathSegments.last;
  final basename = repository.endsWith('.git')
      ? repository.substring(0, repository.length - '.git'.length)
      : repository;
  final checkoutPath = p.join(cache, '$basename-$fixtureGitRef');
  final components = fixtureGitPackageSubpath.split('/');
  if (!p.equals(package, p.joinAll([checkoutPath, ...components]))) {
    throw const FormatException(
      'Git package resolved outside pinned isolated cache',
    );
  }
  final head = await run([
    git,
    '-C',
    checkoutPath,
    'rev-parse',
    'HEAD',
  ], 'git-head');
  final origin = await run([
    git,
    '-C',
    checkoutPath,
    'remote',
    'get-url',
    'origin',
  ], 'git-origin');
  final bareCache = p.join(cache, 'cache');
  if (!p.isAbsolute(origin) ||
      !p.equals(
        p.dirname(Directory(origin).resolveSymbolicLinksSync()),
        bareCache,
      )) {
    throw const FormatException(
      'Git checkout origin escaped isolated bare cache',
    );
  }
  final upstream = await run([
    git,
    '-C',
    origin,
    'remote',
    'get-url',
    'origin',
  ], 'git-cache-origin');
  if (head != fixtureGitRef || upstream != fixtureGitUrl) {
    throw const FormatException('Git checkout or upstream differs from pin');
  }
  final lock = loadYaml(
    File(path('git-fixture/pubspec.lock')).readAsStringSync(),
  ) as YamlMap;
  final entry = (lock['packages'] as YamlMap)['path'] as YamlMap;
  final description = entry['description'] as YamlMap;
  if (entry['source'] != 'git' ||
      description['url'] != fixtureGitUrl ||
      description['ref'] != fixtureGitRef ||
      description['resolved-ref'] != fixtureGitRef ||
      description['path'] != fixtureGitPackageSubpath) {
    throw const FormatException('Git lock does not preserve pinned provenance');
  }
  return fixtureSha(File(p.join(package, 'pubspec.yaml')));
}

// Admission and source revalidation guard the completed phase receipts and final publication.
// Keep the caller-observed ABI explicit alongside the existing preparation inputs.
// ignore: halstead-volume, number-of-parameters
Future<Map<String, Object?>> prepareFixtures({
  required String target,
  required Abi executionAbi,
  required Directory output,
  required Directory repository,
  File? flutterArchive,
}) async {
  if (fixtureFlutterPins[target]?.abi != executionAbi) {
    throw ArgumentError(
      'Fixture target does not match execution ABI: $target ($executionAbi)',
    );
  }
  final source = await sourceIdentity(repository);
  final root = output.absolute;
  if (FileSystemEntity.typeSync(root.path, followLinks: false) !=
      FileSystemEntityType.notFound) {
    throw FileSystemException('Fixture output already exists', root.path);
  }
  root.createSync(recursive: true);
  final canonical = Directory(root.resolveSymbolicLinksSync());
  final git = preparationGit();
  final sdk = await _prepareSdk(canonical, target, git, flutterArchive);
  final packages = await _preparePackageFixtures(canonical, sdk, git);
  if (jsonEncode(await sourceIdentity(repository)) != jsonEncode(source)) {
    throw StateError('Source changed during fixture preparation');
  }
  final manifest = fixtureManifest(
    root: canonical,
    target: target,
    source: source,
    environment: packages.environment,
    flutter: sdk.flutterRelease,
    gitPubspecSha: packages.gitPubspecSha,
    readiness: packages.readiness,
  );
  writePreparation(
    File(p.join(canonical.path, 'acceptance-fixtures.json')),
    '${const JsonEncoder.withIndent('  ').convert(manifest)}\n',
  );
  return manifest;
}

// Keep strict argument admission and the fixture-preparation result in the same CLI entrypoint.
// ignore: halstead-volume
Future<void> main(List<String> args) async {
  try {
    final options = <String, String>{};
    for (var i = 0; i < args.length; i += 2) {
      if (!['--target', '--output', '--flutter-archive'].contains(args[i]) ||
          i + 1 == args.length ||
          options.containsKey(args[i])) {
        throw ArgumentError(
          'Usage: --target TARGET --output NEW_DIRECTORY [--flutter-archive OFFICIAL_ARCHIVE]',
        );
      }
      options[args[i]] = args[i + 1];
    }
    if (!options.containsKey('--target') || !options.containsKey('--output')) {
      throw ArgumentError('--target and --output are required');
    }
    final manifest = await prepareFixtures(
      target: options['--target'] as String,
      executionAbi: Abi.current(),
      output: Directory(options['--output'] as String),
      repository: File.fromUri(Platform.script).parent.parent.parent,
      flutterArchive: options['--flutter-archive'] == null
          ? null
          : File(options['--flutter-archive'] as String),
    );
    stdout.writeln(
      p.join(
        p.dirname(manifest['pub_fixture'] as String),
        'acceptance-fixtures.json',
      ),
    );
  } on Object catch (error) {
    stderr.writeln('Fixture preparation failed: $error');
    exitCode = 1;
  }
}
