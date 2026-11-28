// Exercise the real SDK-installed executable and its persisted Git identity.
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

import '../test/support/process_support.dart';

String sdkWindowsBundleTarget(String script) {
  final match = RegExp(
    r'^@ECHO OFF\r?\nREM target_file_path_marker\r?\n"([^"\r\n]+)" %\*\r?\nEXIT /B %ERRORLEVEL%\r?\n$',
  ).firstMatch(script);
  final target = match?.group(1);
  if (match == null ||
      match.end != script.length ||
      target == null ||
      !p.windows.isAbsolute(target)) {
    throw const FormatException('Unrecognized SDK Windows launcher');
  }
  return target;
}

String sdkExecutable(String path) {
  final file = File(path);
  return Platform.isWindows && p.extension(path).toLowerCase() == '.bat'
      ? sdkWindowsBundleTarget(file.readAsStringSync())
      : file.resolveSymbolicLinksSync();
}

String installedGitSource(String source) {
  final uri = Uri.tryParse(source);
  if (uri != null && uri.scheme == 'https' && uri.host.isNotEmpty) {
    return source;
  }
  if (source.contains('://')) {
    throw ArgumentError('Use an HTTPS Git URL or a local repository path');
  }
  return Directory(source).resolveSymbolicLinksSync();
}

// Launcher identity and persisted Git descriptor/version are validated together against the
// same installed SDK bundle.
// ignore: number-of-parameters, source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index
String verifyInstalledBundle(
  String launcher, {
  required String url,
  required String ref,
  required String commit,
  required String version,
}) {
  if (!RegExp(r'^[0-9a-f]{40}$').hasMatch(commit)) {
    throw ArgumentError('Expected a full Git commit SHA');
  }
  final executable = sdkExecutable(launcher);
  final distribution = p.join(
    File(launcher).parent.parent.path,
    'app-bundles',
    'archway',
    'git',
    commit,
  );
  final expected = p.join(
    distribution,
    'bundle',
    'bin',
    Platform.isWindows ? 'archway.exe' : 'archway',
  );
  if (!File(executable).existsSync() ||
      !File(expected).existsSync() ||
      !p.equals(
        File(executable).resolveSymbolicLinksSync(),
        File(expected).resolveSymbolicLinksSync(),
      )) {
    throw StateError(
      'SDK launcher target differs from the expected Git bundle',
    );
  }
  final lock = loadYaml(
    File(p.join(distribution, 'pubspec.lock')).readAsStringSync(),
  ) as YamlMap;
  final root = (lock['packages'] as YamlMap)['archway'];
  final description = root is Map ? root['description'] : null;
  final manifest = loadYaml(
    File(p.join(distribution, 'pubspec.yaml')).readAsStringSync(),
  ) as YamlMap;
  if (root is! Map ||
      description is! Map ||
      root['dependency'] != 'direct main' ||
      root['source'] != 'git' ||
      root['version'] != version ||
      description['url'] != url ||
      description['ref'] != ref ||
      description['path'] != '.' ||
      description['resolved-ref'] != commit ||
      manifest['name'] != 'archway' ||
      manifest['version'] != version ||
      manifest['executables'] is! Map ||
      !(manifest['executables'] as Map).containsKey('archway')) {
    throw StateError(
      'Installed root package does not match the expected Git descriptor, commit and version',
    );
  }
  stdout.writeln(
    jsonEncode({
      'installed_git': {
        'url': url,
        'ref': ref,
        'resolved_ref': commit,
        'version': version,
        'launcher': launcher,
        'bundle': distribution,
        'executable': executable,
      },
    }),
  );
  if (Platform.isWindows) {
    stdout.writeln(
      jsonEncode({
        'sdk_windows_launcher': {
          'path': launcher,
          'contents': File(launcher).readAsStringSync(),
          'sha256': sha256.convert(File(launcher).readAsBytesSync()).toString(),
          'verified_bundle_target': executable,
        },
      }),
    );
  }
  return executable;
}

void verifyVersionOutput(CapturedProcess result, String expected) {
  if (result.exitCode != 0 ||
      result.stderr.isNotEmpty ||
      utf8.decode(result.stdout).replaceAll('\r\n', '\n') !=
          'archway $expected\n') {
    throw StateError('Installed version mismatch: expected $expected; $result');
  }
}

String findGitExecutable(Map<String, String> environment) {
  final path = environment.entries
      .where((entry) => entry.key.toUpperCase() == 'PATH')
      .map((entry) => entry.value)
      .firstOrNull;
  for (final directory in (path ?? '').split(Platform.isWindows ? ';' : ':')) {
    if (directory.isEmpty) continue;
    final file = File(
      p.join(directory, Platform.isWindows ? 'git.exe' : 'git'),
    );
    if (file.existsSync()) return file.resolveSymbolicLinksSync();
  }
  throw StateError('Git executable is not available on the preparation PATH');
}

void copyDirectory(Directory source, Directory destination) {
  destination.createSync(recursive: true);
  for (final entry in source.listSync(followLinks: false)) {
    final target = p.join(destination.path, p.basename(entry.path));
    if (entry is Directory) {
      copyDirectory(entry, Directory(target));
    } else if (entry is File) {
      entry.copySync(target);
    } else {
      throw StateError(
        'Hosted dependency contains a non-ordinary entry: ${entry.path}',
      );
    }
  }
}

/// Disposable installation state. Source snapshots belong to this run; the
/// maintainer's live checkout is never moved or used by the hidden-source probe.
// One sandbox owns staging, SDK installation, source hiding/restoration, and disposal across
// the complete maintenance lifecycle.
// ignore: response-for-class, weighted-methods-per-class
final class InstallationSandbox {
  // Construct the full isolated home/cache and process environment together before any
  // maintenance command can run.
  // ignore: halstead-volume
  InstallationSandbox(String prefix)
    : base = Directory(
        Directory.systemTemp.createTempSync(prefix).resolveSymbolicLinksSync(),
      ) {
    home.createSync();
    cache.createSync();
    environment = {
      for (final entry in Platform.environment.entries)
        if (!entry.key.toUpperCase().startsWith('GIT_') &&
            !{
              'HOME',
              'USERPROFILE',
              'PUB_CACHE',
              'XDG_CACHE_HOME',
              'XDG_CONFIG_HOME',
              'XDG_DATA_HOME',
              'XDG_STATE_HOME',
              'APPDATA',
              'LOCALAPPDATA',
            }.contains(entry.key.toUpperCase()))
          entry.key: entry.value,
      'HOME': home.path,
      'USERPROFILE': home.path,
      'PUB_CACHE': cache.path,
      'XDG_CACHE_HOME': p.join(home.path, '.cache'),
      'XDG_CONFIG_HOME': p.join(home.path, '.config'),
      'XDG_DATA_HOME': p.join(home.path, '.local', 'share'),
      'XDG_STATE_HOME': p.join(home.path, '.local', 'state'),
      'APPDATA': p.join(home.path, 'AppData', 'Roaming'),
      'LOCALAPPDATA': p.join(home.path, 'AppData', 'Local'),
      'GIT_CONFIG_GLOBAL': p.join(home.path, 'empty-gitconfig'),
      'GIT_CONFIG_NOSYSTEM': '1',
      'GIT_TERMINAL_PROMPT': '0',
      'DASH__SUPPRESS_ANALYTICS': 'true',
    };
  }
  final Directory base;
  late final home = Directory(p.join(base.path, 'home'));
  late final cache = Directory(p.join(base.path, 'pub-cache'));
  late final original = Directory(p.join(base.path, 'original'));
  late final fixture = Directory(p.join(base.path, 'source'));
  late final harness = Directory(p.join(base.path, 'harness'));
  late final Map<String, String> environment;
  late final String gitExecutable;
  late final String driverCache;
  String? launcher;

  Future<String> run(
    List<String> command, {
    String? cwd,
    Map<String, String>? env,
  }) async {
    final result = await runProcess(
      command,
      timeout: const Duration(minutes: 8),
      workingDirectory: cwd ?? base.path,
      environment: env ?? environment,
    );
    stdout.add(result.stdout);
    stderr.add(result.stderr);
    if (result.exitCode != 0) {
      throw StateError(
        'Installation command failed (${result.exitCode}): $command',
      );
    }
    return utf8.decode(result.stdout).trim();
  }

  Future<String> git(List<String> args, {String? cwd}) => run([
    gitExecutable,
    '-c',
    'core.autocrlf=false',
    '-c',
    'commit.gpgsign=false',
    '-c',
    'user.name=Archway installation fixture',
    '-c',
    'user.email=fixture@invalid.example',
    ...args,
  ], cwd: cwd ?? fixture.path);

  // Clone the exact candidate and stage its hosted harness dependencies under the same
  // source/cache isolation checks.
  // ignore: source-lines-of-code, halstead-volume, maintainability-index
  Future<void> prepare(String repository, String commit) async {
    gitExecutable = findGitExecutable(environment);
    await git(['diff', '--quiet', 'HEAD', '--'], cwd: repository);
    if (await git(['rev-parse', 'HEAD'], cwd: repository) != commit) {
      throw StateError(
        'Expected commit differs from the clean driver checkout',
      );
    }
    await git([
      'clone',
      '--no-hardlinks',
      '--no-checkout',
      repository,
      original.path,
    ], cwd: base.path);
    await git(['checkout', '--detach', commit], cwd: original.path);
    await git([
      'clone',
      '--no-hardlinks',
      '--no-checkout',
      original.path,
      fixture.path,
    ], cwd: base.path);
    await git(['checkout', '--detach', commit]);

    driverCache =
        Platform.environment['PUB_CACHE'] ??
        (throw StateError('Set PUB_CACHE to the prepared driver cache'));
    final configFile = File(
      p.join(repository, '.dart_tool', 'package_config.json'),
    );
    final config =
        jsonDecode(configFile.readAsStringSync()) as Map<String, Object?>;
    final dependencies = (config['packages'] as List)
        .cast<Map<String, Object?>>()
        .where((entry) => entry['name'] != 'archway')
        .toList();
    final copied = <String>{};
    for (final entry in dependencies) {
      final uri = configFile.uri.resolve(entry['rootUri'] as String);
      final source = Directory.fromUri(uri);
      if (uri.scheme != 'file' ||
          !p.isWithin(p.join(driverCache, 'hosted'), source.path)) {
        throw StateError(
          'Staged harness dependencies must be prepared hosted packages',
        );
      }
      entry['rootUri'] = uri.toString();
      if (copied.add(source.path)) {
        copyDirectory(
          source,
          Directory(
            p.join(cache.path, p.relative(source.path, from: driverCache)),
          ),
        );
        final host = p.basename(source.parent.path);
        final hash = File(
          p.join(
            driverCache,
            'hosted-hashes',
            host,
            '${p.basename(source.path)}.sha256',
          ),
        );
        if (hash.existsSync()) {
          final target = File(
            p.join(cache.path, 'hosted-hashes', host, p.basename(hash.path)),
          );
          target.parent.createSync(recursive: true);
          hash.copySync(target.path);
        }
      }
    }
    config['packages'] = dependencies;
    for (final name in [
      'tool/installation_lifecycle.dart',
      'tool/installed_package_smoke.dart',
      'test/support/process_support.dart',
    ]) {
      final target = File(p.join(harness.path, name));
      target.parent.createSync(recursive: true);
      File(p.join(original.path, name)).copySync(target.path);
    }
    File(p.join(harness.path, 'package_config.json'))
        .writeAsStringSync(jsonEncode(config));
  }

  Future<String> install({
    required String url,
    required String ref,
    required String commit,
    required String version,
  }) async {
    final output = await run([
      Platform.resolvedExecutable,
      'install',
      'archway@${jsonEncode({
        'git': {'url': url, 'ref': ref},
      })}',
    ]);
    final matches = RegExp(
      r'^Installed: (.+)$',
      multiLine: true,
    ).allMatches(output).toList();
    if (matches.length != 1) {
      throw StateError('Expected exactly one installed launcher');
    }
    final next = p.normalize(p.absolute((matches.single[1] as String).trim()));
    if (!p.isWithin(base.path, next) ||
        (launcher != null && launcher != next)) {
      throw StateError(
        'SDK launcher escaped isolation or changed identity: $next',
      );
    }
    launcher = next;
    return verifyInstalledBundle(
      next,
      url: url,
      ref: ref,
      commit: commit,
      version: version,
    );
  }

  // Hide all source/cache paths, execute the harness, and restore those same paths in one
  // exception-safe verification lifetime.
  // ignore: source-lines-of-code, halstead-volume
  Future<void> verify(String version, String stage) async {
    final hidden = <(Directory, Directory)>[];
    try {
      for (final source in [original, fixture, cache]) {
        final target = source.renameSync('${source.path}-hidden');
        hidden.add((source, target));
      }
      if ([
        original,
        fixture,
        cache,
      ].any((directory) => directory.existsSync())) {
        throw StateError('Installation source remains available');
      }
      await run(
        [
          Platform.resolvedExecutable,
          '--packages=${p.join(harness.path, 'package_config.json')}',
          p.join(harness.path, 'tool', 'installation_lifecycle.dart'),
          '--probe',
          launcher as String,
          version,
        ],
        cwd: harness.path,
        env: {
          ...environment,
          'PUB_CACHE': driverCache,
          'PATH': p.dirname(Platform.resolvedExecutable),
        },
      );
      if ([
        original,
        fixture,
        cache,
      ].any((directory) => directory.existsSync())) {
        throw StateError('Probe recreated an installation source path');
      }
      stdout.writeln('Source-unavailable passed: $stage ($version)');
    } finally {
      for (final (source, target) in hidden.reversed) {
        target.renameSync(source.path);
      }
    }
  }

  Future<void> uninstall() async {
    if (launcher == null) return;
    await run([Platform.resolvedExecutable, 'uninstall', 'archway']);
    if (FileSystemEntity.typeSync(launcher as String, followLinks: false) !=
        FileSystemEntityType.notFound) {
      throw StateError('Uninstall left the installed command');
    }
  }

  Future<void> dispose() async {
    try {
      if (launcher != null &&
          FileSystemEntity.typeSync(launcher as String, followLinks: false) !=
              FileSystemEntityType.notFound) {
        await uninstall();
      }
    } finally {
      if (base.existsSync()) base.deleteSync(recursive: true);
    }
  }

  Future<void> verifyRemoteTag(String url, String ref, String commit) async {
    if (ref == commit) return;
    final output = await git([
      'ls-remote',
      '--exit-code',
      url,
      'refs/tags/$ref',
      'refs/tags/$ref^{}',
    ], cwd: base.path);
    final refs = <String, String>{};
    for (final line in output.split('\n')) {
      final fields = line.split(RegExp(r'\s+'));
      if (fields.length == 2) refs[fields[1]] = fields[0];
    }
    if ((refs['refs/tags/$ref^{}'] ?? refs['refs/tags/$ref']) != commit) {
      throw StateError(
        'Remote tag does not resolve to the expected commit: $ref',
      );
    }
  }
}

// The installation CLI validates one descriptor and candidate, then runs every required
// installed-command acceptance suite before disposal.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index
Future<void> main(List<String> args) async {
  if (args.length == 4 || args.length == 6) {
    if (args[0] != '--install-git' ||
        args[2] != '--ref' ||
        (args.length == 6 && args[4] != '--expected-commit')) {
      throw ArgumentError(
        'Use --install-git REPOSITORY --ref REF [--expected-commit SHA]',
      );
    }
    final repository = File.fromUri(Platform.script).parent.parent
        .resolveSymbolicLinksSync();
    final sandbox = InstallationSandbox('archway-installed-');
    try {
      final git = findGitExecutable(Platform.environment);
      final current = await sandbox.run([
        git,
        '-C',
        repository,
        'rev-parse',
        'HEAD',
      ]);
      final commit = args.length == 6 ? args[5] : current;
      await sandbox.prepare(repository, commit);
      final version =
          (loadYaml(
                File(p.join(sandbox.original.path, 'pubspec.yaml'))
                    .readAsStringSync(),
              ) as Map)['version']
              as String;
      final requested = installedGitSource(args[1]);
      final remote = requested.startsWith('https://');
      final url = remote ? requested : sandbox.fixture.path;
      if (!remote && requested != repository) {
        throw ArgumentError('Local acceptance must use the driver repository');
      }
      if (remote) await sandbox.verifyRemoteTag(url, args[3], commit);
      final bundle = await sandbox.install(
        url: url,
        ref: args[3],
        commit: commit,
        version: version,
      );
      await sandbox.verify(version, 'installed Git descriptor');
      final sdk = p.dirname(p.dirname(Platform.resolvedExecutable));
      for (final suite in [
        'cli',
        'plan_query',
        'catalogue_export',
        'physical_path',
        'dart_check',
        'dart_resource',
      ]) {
        final result = await runProcess(
          [
            Platform.resolvedExecutable,
            'run',
            p.join(repository, 'test', '${suite}_process_smoke.dart'),
            bundle,
            if ([
              'physical_path',
              'dart_check',
              'dart_resource',
            ].contains(suite))
              sdk,
          ],
          timeout: const Duration(minutes: 5),
          workingDirectory: repository,
        );
        stdout.add(result.stdout);
        stderr.add(result.stderr);
        if (result.exitCode != 0) {
          throw StateError('$suite failed: ${result.exitCode}');
        }
      }
      if (remote) await sandbox.verifyRemoteTag(url, args[3], commit);
    } finally {
      await sandbox.dispose();
    }
    return;
  }
  await probe(args);
}

// One prepared linked Dart project exercises the installed command envelope, init,
// inspection, and export under a source-free PATH.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index
Future<void> probe(List<String> args, {String? expectedVersion}) async {
  if (args.length != 1) {
    throw ArgumentError('Pass the actual dart-install executable path.');
  }
  final binary = sdkExecutable(args.single);
  if (expectedVersion != null) {
    verifyVersionOutput(
      await runProcess([
        binary,
        '--version',
      ], timeout: const Duration(seconds: 45)),
      expectedVersion,
    );
  }
  final sdkBin = p.dirname(Platform.resolvedExecutable);
  final base = await Directory.systemTemp.createTemp('archway-installed-café-');
  var count = 0;
  try {
    final cwd = Directory(p.join(base.path, 'чужая папка'))..createSync();
    final project = Directory(p.join(base.path, 'prepared project'))
      ..createSync();
    final environment = {
      for (final entry in Platform.environment.entries)
        if (entry.key.toUpperCase() != 'PATH') entry.key: entry.value,
      // No Node, C compiler, shell or project executable on PATH.
      'PATH': sdkBin,
    };
    // Validate exit, streams, JSON framing, and public envelope before accepting each
    // installed-command result.
    // ignore: halstead-volume
    Future<Map<String, Object?>> run(List<String> command, int expected) async {
      final arguments = [binary, '--root', project.path, ...command];
      final result = await runProcess(
        arguments,
        workingDirectory: cwd.path,
        environment: environment,
        timeout: const Duration(seconds: 45),
      );
      if (result.exitCode != expected || result.stderr.isNotEmpty) {
        throw StateError(
          '$command: exit ${result.exitCode}; '
          '${utf8.decode(result.stderr)} ${utf8.decode(result.stdout)}',
        );
      }
      final text = utf8.decode(result.stdout);
      if (!text.endsWith('\n') || '\n'.allMatches(text).length != 1) {
        throw StateError('Expected exactly one JSON output line: $command');
      }
      final resultJson = jsonDecode(text) as Map<String, Object?>;
      if (resultJson['exit_code'] != expected ||
          resultJson['schema_version'] != 1 ||
          (expectedVersion != null &&
              (resultJson['tool_versions']
                      as Map<String, Object?>)['archway'] !=
                  expectedVersion)) {
        throw StateError('Incorrect public envelope: $command');
      }
      count++;
      return resultJson;
    }

    final init = await run(['init'], 0);
    if ((init['payload'] as Map<String, Object?>)['outcome'] != 'created' ||
        (init['payload'] as Map<String, Object?>)['template'] != 'dart') {
      throw StateError('Default Dart init did not create its files.');
    }
    await run(['init'], 2); // Existing user files must remain untouched.
    final policy = File(p.join(project.path, 'architecture.yaml'));
    final actualPolicy = await policy.rename(
      p.join(project.path, 'policy.actual.yaml'),
    );
    await Link(policy.path).create(p.basename(actualPolicy.path));
    await run(['validate'], 0);
    File file(String relative) => File(p.join(project.path, relative));
    file('architecture.yaml').writeAsStringSync('''
version: 1
projects:
  - {id: app, adapter: dart, package_roots: [./]}
scope: [lib/]
exclude: [lib/core/alias.dart]
nodes:
  - {id: app, responsibility: Application, owns: [lib/app/], allows: [], public: []}
  - {id: core, responsibility: Core, owns: [lib/core/], allows: [], public: []}
''');
    Directory(p.join(project.path, 'lib/app')).createSync(recursive: true);
    Directory(p.join(project.path, 'lib/core')).createSync(recursive: true);
    file('lib/core/private.dart').writeAsStringSync('class Thing {}\n');
    final alias = Link(p.join(project.path, 'lib/core/alias.dart'));
    // Creating Windows symlinks requires Developer Mode or the relevant right.
    // This is an explicit platform acceptance prerequisite, never a silent skip.
    alias.createSync('private.dart');
    file('lib/app/main.dart').writeAsStringSync(
      "import '../core/alias.dart';\nThing make() => Thing();\n",
    );
    file('lib/build.js')
        .writeAsStringSync('throw new Error("Never execute");\n');
    file('pubspec.yaml').writeAsStringSync(
      'name: fixture\nenvironment:\n  sdk: ">=3.13.3 <4.0.0"\n',
    );
    // Preparation is separate from inspection, using the actual package manager.
    final prep = await Process.run(Platform.resolvedExecutable, [
      'pub',
      'get',
      '--offline',
    ], workingDirectory: project.path);
    if (prep.exitCode != 0) {
      throw StateError('Fixture preparation: ${prep.stderr}');
    }
    await run(['validate'], 0);
    await run(['owner', 'lib/app/main.dart'], 0);
    final check = await run(['check'], 1);
    final payload = check['payload'] as Map<String, Object?>;
    if (payload['analysis_complete'] != true ||
        jsonEncode(payload['observed']) !=
            jsonEncode({'files': 2, 'analyzed_files': 2, 'edges': 1}) ||
        ((payload['input_identity'] as Map<String, Object?>)['aliases'] as List)
            .isEmpty ||
        (payload['violations'] as List<Object?>)
                .cast<Map<String, Object?>>()
                .single['code'] !=
            'DEPENDENCY_NOT_ALLOWED') {
      throw StateError(
        'Installed linked Dart inspection lost evidence: $payload',
      );
    }
    for (final key in ['typescript_adapter', 'node', 'typescript']) {
      if ((check['tool_versions'] as Map<String, Object?>)[key] != null) {
        throw StateError('Unexpected $key');
      }
    }
    final exportArguments = [
      binary,
      '--root',
      project.path,
      'export',
      '--format',
      'mermaid',
      '--out',
      'graph.mmd',
    ];
    final export = await runProcess(
      exportArguments,
      workingDirectory: cwd.path,
      environment: environment,
      timeout: const Duration(seconds: 10),
    );
    if (export.exitCode != 0 ||
        export.stderr.isNotEmpty ||
        !file('graph.mmd').readAsStringSync().contains('flowchart')) {
      throw StateError('Installed Mermaid export failed: $export');
    }
    count++;
    stdout.writeln(
      '$count installed-package checks passed; Dart-only PATH, '
      'Unicode/spaced cwd, prepared linked Dart corpus, init/query/export.',
    );
  } finally {
    await base.delete(recursive: true);
  }
}
