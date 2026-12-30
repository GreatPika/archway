// Exercise the real SDK-installed executable and its persisted Git identity.
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

import '../test/support/process_support.dart';
import 'validation/json_values.dart';
import 'ci/fixture_pins.dart';
import 'ci/git_executable.dart';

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

// URL, ref, full commit, and version are independent persisted identity inputs.
// ignore: number-of-parameters
String verifyInstalledBundle(
  String launcher, {
  required String url,
  required String ref,
  required String commit,
  required String version,
}) {
  final (:distribution, :executable) = _verifySdkBundleTarget(launcher, commit);
  _verifyPersistedGitIdentity(
    distribution,
    url: url,
    ref: ref,
    commit: commit,
    version: version,
  );
  _writeInstalledBundleEvidence(
    launcher,
    distribution,
    executable,
    url: url,
    ref: ref,
    commit: commit,
    version: version,
  );
  return executable;
}

({String distribution, String executable}) _verifySdkBundleTarget(
  String launcher,
  String commit,
) {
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
  return (distribution: distribution, executable: executable);
}

// One admission guard binds every expected descriptor field to the same persisted
// root lock record and executable manifest; each identity input remains explicit.
// ignore: number-of-parameters, cyclomatic-complexity
void _verifyPersistedGitIdentity(
  String distribution, {
  required String url,
  required String ref,
  required String commit,
  required String version,
}) {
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
}

// Bind four independent Git identity fields to the admitted launcher, bundle, and executable.
// ignore: number-of-parameters
void _writeInstalledBundleEvidence(
  String launcher,
  String distribution,
  String executable, {
  required String url,
  required String ref,
  required String commit,
  required String version,
}) {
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
}

void verifyVersionOutput(CapturedProcess result, String expected) {
  if (result.exitCode != 0 ||
      result.stderr.isNotEmpty ||
      utf8.decode(result.stdout).replaceAll('\r\n', '\n') !=
          'archway $expected\n') {
    throw StateError('Installed version mismatch: expected $expected; $result');
  }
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
// the complete maintenance lifecycle; splitting state would divide cleanup responsibility.
// ignore: number-of-methods, response-for-class, weighted-methods-per-class
final class InstallationSandbox {
  // Construct the full isolated home/cache and process environment together before any
  // maintenance command can run, with all inherited Git and user/cache overrides removed.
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

  Future<void> prepare(String repository, String commit) async {
    gitExecutable = preparationGit(environment: environment);
    await _stageCandidate(repository, commit);
    _stageHarness(repository);
  }

  Future<void> _stageCandidate(String repository, String commit) async {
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
  }

  // Keep source-free package mapping, hosted-only dependency admission, and staged
  // harness files together so no product source mapping enters the probe.
  // Required fixture-pin source belongs to this same minimal staging transaction.
  // ignore: halstead-volume, source-lines-of-code
  void _stageHarness(String repository) {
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
        _copyHostedDependency(source);
      }
    }
    config['packages'] = dependencies;
    for (final name in [
      'tool/installation_lifecycle.dart',
      'tool/installed_package_smoke.dart',
      'tool/ci/fixture_pins.dart',
      'tool/ci/git_executable.dart',
      'tool/validation/json_values.dart',
      'contracts/json/public-result.schema.json',
      'test/support/process_support.dart',
    ]) {
      final target = File(p.join(harness.path, name));
      target.parent.createSync(recursive: true);
      File(p.join(original.path, name)).copySync(target.path);
    }
    File(p.join(harness.path, 'package_config.json'))
        .writeAsStringSync(jsonEncode(config));
  }

  void _copyHostedDependency(Directory source) {
    copyDirectory(
      source,
      Directory(p.join(cache.path, p.relative(source.path, from: driverCache))),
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

  // One immutable inventory drives hiding and both absence checks; only completed
  // renames enter the reverse-order restoration journal in this exception-safe lifetime.
  // ignore: halstead-volume
  Future<void> verify(String version, String stage) async {
    final sources = List<Directory>.unmodifiable([original, fixture, cache]);
    final hidden = <(Directory, Directory)>[];
    try {
      for (final source in sources) {
        final target = source.renameSync('${source.path}-hidden');
        hidden.add((source, target));
      }
      if (sources.any((directory) => directory.existsSync())) {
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
      if (sources.any((directory) => directory.existsSync())) {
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

// Admit one CLI descriptor and candidate, bracket installation/probes with remote
// tag checks, and dispose the sandbox through one finally block.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity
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
      final git = preparationGit(environment: Platform.environment);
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
      await _verifyInstalledProcessSuites(repository, bundle);
      if (Platform.environment.containsKey('ARCHWAY_OLD_NODE')) {
        await _verifyMixedCheck(repository, bundle);
      }
      if (remote) await sandbox.verifyRemoteTag(url, args[3], commit);
    } finally {
      await sandbox.dispose();
    }
    return;
  }
  await probe(args);
}

Future<void> _verifyMixedCheck(String repository, String bundle) async {
  final result = await runProcess(
    [
      Platform.resolvedExecutable,
      'test',
      'test/self_check_test.dart',
      '--name',
      '^installed ',
      '-r',
      'expanded',
    ],
    environment: {...Platform.environment, 'ARCHWAY_INSTALLED': bundle},
    workingDirectory: repository,
    timeout: const Duration(minutes: 6),
  );
  stdout.add(result.stdout);
  stderr.add(result.stderr);
  if (result.exitCode != 0) throw StateError('Installed mixed check failed.');
}

Future<void> _verifyInstalledProcessSuites(
  String repository,
  String bundle,
) async {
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
        if (['physical_path', 'dart_check', 'dart_resource'].contains(suite))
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
}

// One temporary-directory lifetime owns init, policy aliasing and corpus preparation.
// The local run callback admits each transport result before semantic proof uses it.
// DCM includes the mandatory local run admission in this resource lifetime.
// Command context and the single counter remain lexical captures of its owner.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index
Future<void> probe(List<String> args, {String? expectedVersion}) async {
  if (args.length != 1) {
    throw ArgumentError('Pass the actual dart-install executable path.');
  }
  final schema = jsonDecode(
    File.fromUri(
      Platform.script.resolve('../contracts/json/public-result.schema.json'),
    ).readAsStringSync(),
  ) as Map<String, Object?>;
  final responseSchemaVersion =
      (((schema['properties'] as Map<String, Object?>)['schema_version']
              as Map<String, Object?>)['const'])
          as int;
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
    Future<CapturedProcess> invoke(List<String> command, Duration timeout) =>
        runProcess(
          [binary, '--root', project.path, ...command],
          workingDirectory: cwd.path,
          environment: environment,
          timeout: timeout,
        );
    // Validate exit, streams, JSON framing, and public envelope before accepting each
    // installed-command result, using this probe's cwd, environment, and version.
    // Selected policy identity belongs to that same admission boundary. Only
    // after every check passes may this invocation increment the probe count.
    // ignore: halstead-volume, cyclomatic-complexity, source-lines-of-code
    Future<Map<String, Object?>> run(List<String> command, int expected) async {
      final result = await invoke(command, const Duration(seconds: 45));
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
      final versions = resultJson['tool_versions'] as Map<String, Object?>;
      if (!sameJson(versions, {
        'archway': expectedVersion ?? versions['archway'],
        'projects': command.first == 'check'
            ? [
                {
                  'project_id': 'app',
                  'adapter_version': '0.1.0',
                  'runtime_version': File(p.join(p.dirname(sdkBin), 'version'))
                      .readAsStringSync()
                      .trim(),
                },
              ]
            : <Map<String, Object?>>[],
      })) {
        throw StateError('Incorrect installed version metadata: $command');
      }
      if (resultJson['exit_code'] != expected ||
          resultJson['schema_version'] != responseSchemaVersion ||
          (expectedVersion != null &&
              (resultJson['tool_versions']
                      as Map<String, Object?>)['archway'] !=
                  expectedVersion)) {
        throw StateError('Incorrect public envelope: $command');
      }
      if (command.first != 'init' &&
          (resultJson['resolved_root'] != project.resolveSymbolicLinksSync() ||
              resultJson['policy_path'] != 'architecture.yaml' ||
              resultJson['policy_hash'] !=
                  'sha256:${sha256.convert(File(p.join(project.path, 'architecture.yaml')).readAsBytesSync())}')) {
        throw StateError('Incorrect selected policy identity: $command');
      }
      count++;
      return resultJson;
    }

    final init = await run(['init'], 0);
    if ((init['payload'] as Map<String, Object?>)['outcome'] != 'created' ||
        (init['payload'] as Map<String, Object?>)['template'] != 'dart') {
      throw StateError('Default Dart init did not create the policy.');
    }
    await run(['init'], 2); // Existing user files must remain untouched.
    final policy = File(p.join(project.path, 'architecture.yaml'));
    final starter = loadYaml(policy.readAsStringSync()) as Map;
    final subsystems = starter['subsystems'];
    if (starter['version'] != 5 ||
        subsystems is! List ||
        subsystems.isNotEmpty) {
      throw StateError(
        'Installed init must create an explicit Dart project under policy version 5.',
      );
    }
    final actualPolicy = await policy.rename(
      p.join(project.path, 'policy.actual.yaml'),
    );
    await Link(policy.path).create(p.basename(actualPolicy.path));
    await run(['validate'], 0);
    await _prepareLinkedDartCorpus(project);
    await _verifyInstalledPolicies(run, actualPolicy, project, (layered) async {
      await _verifyInstalledExport(
        project,
        (command) => invoke(command, const Duration(seconds: 10)),
        layered: layered,
      );
      count += 2;
    });
    final basePolicy = await _verifyInstalledPackageDeclarations(
      run,
      actualPolicy,
      project,
    );
    await _verifyInstalledExternalEntrypoints(
      run,
      actualPolicy,
      project,
      basePolicy,
    );
    stdout.writeln(
      '$count installed-package checks passed; Dart-only PATH, '
      'Unicode/spaced cwd, one prepared linked Dart corpus, flat and layered policy context/export.',
    );
  } finally {
    await base.delete(recursive: true);
  }
}

typedef _InstalledRun = Future<Map<String, Object?>> Function(
  List<String> command,
  int expected,
);

// The declaration scenarios replace the same package and policy files in
// order. Keep each command and its independent diagnostics and counts
// beside the mutation that produced them.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index
Future<String> _verifyInstalledPackageDeclarations(
  _InstalledRun run,
  File actualPolicy,
  Directory project,
) async {
  Directory(p.join(project.path, 'selected')).createSync();
  File(p.join(project.path, 'selected', 'pubspec.yaml'))
      .writeAsStringSync('dependency_overrides: {raw_replacement: null}\n');
  File(p.join(project.path, 'selected', 'pubspec_overrides.yaml'))
      .writeAsStringSync(
        'dependency_overrides: {raw_replacement: {path: ../unused}}\n',
      );
  actualPolicy.writeAsStringSync(
    '${actualPolicy.readAsStringSync()}\nexternal_dependencies:\n'
    '  packages: [{project: app, root: selected/, owner: app, dependencies: {required: [needed, needed]}, dependency_overrides: {allow: []}}]\n',
  );
  final overrides = await run(['check', '--detail', 'full'], 1);
  final overridePayload = overrides['payload'] as Map<String, Object?>;
  final requiredRow = (overridePayload['violations'] as List<Object?>)
      .cast<Map<String, Object?>>()
      .singleWhere(
        (row) => row['code'] == 'PACKAGE_DEPENDENCY_REQUIRED_MISSING',
      );
  if (requiredRow['project_id'] != 'app' ||
      requiredRow['path'] != 'selected/pubspec.yaml' ||
      requiredRow['source_range'] != null ||
      requiredRow['rule_pointer'] !=
          '/external_dependencies/packages/0/dependencies/required/0' ||
      requiredRow['message'] !=
          'Dependency needed in dependencies at selected/ is required but missing.') {
    throw StateError('Installed required missing attribution differs.');
  }
  final overrideRows = (overridePayload['violations'] as List<Object?>)
      .cast<Map<String, Object?>>()
      .where((row) => row['code'] == 'PACKAGE_DEPENDENCY_NOT_ALLOWED')
      .toList();
  if (overrideRows.length != 2 ||
      !sameJson(overrideRows.map((row) => row['path']).toList()..sort(), [
        'selected/pubspec.yaml',
        'selected/pubspec_overrides.yaml',
      ]) ||
      overrideRows.any(
        (row) =>
            row['project_id'] != 'app' ||
            row['source_range'] != null ||
            row['rule_pointer'] !=
                '/external_dependencies/packages/0/dependency_overrides/allow' ||
            row['message'] != 'Dependency raw_replacement in dependency_overrides at selected/ is denied.',
      ) ||
      !sameJson(overridePayload['observed'], {
        'files': 2,
        'analyzed_files': 2,
        'edges': 1,
      })) {
    throw StateError(
      'Installed raw override attribution or source counts differ.',
    );
  }

  Directory(p.join(project.path, 'utility')).createSync();
  File(p.join(project.path, 'utility', 'pubspec.yaml'))
      .writeAsStringSync('dev_dependencies: {foreign: any}\n');
  actualPolicy.writeAsStringSync(
    actualPolicy
        .readAsStringSync()
        .replaceFirst(
          'external_dependencies:\n',
          'external_dependencies:\n  declarations: {package:raw_replacement: [], package:foreign: []}\n',
        )
        .replaceFirst(
          '  packages: [',
          '  packages: [{project: app, root: utility/}, ',
        ),
  );
  final central = await run(['check', '--detail', 'full'], 1);
  final centralPayload = central['payload'] as Map<String, Object?>;
  final placements = (centralPayload['violations'] as List<Object?>)
      .cast<Map<String, Object?>>()
      .where((row) => row['code'] == 'PACKAGE_DEPENDENCY_WRONG_ROOT')
      .toList();
  if (placements.length != 3 ||
      !sameJson(placements.map((row) => row['path']).toList()..sort(), [
        'selected/pubspec.yaml',
        'selected/pubspec_overrides.yaml',
        'utility/pubspec.yaml',
      ]) ||
      placements.any(
        (row) =>
            row['project_id'] != 'app' ||
            row['source_range'] != null ||
            row['rule_pointer'] !=
                (row['path'] == 'utility/pubspec.yaml'
                    ? '/external_dependencies/declarations/package:foreign'
                    : '/external_dependencies/declarations/package:raw_replacement'),
      ) ||
      !sameJson(centralPayload['observed'], {
        'files': 2,
        'analyzed_files': 2,
        'edges': 1,
      })) {
    throw StateError(
      'Installed central placement registry attribution differs.',
    );
  }

  Directory(p.join(project.path, 'local_target', 'lib'))
      .createSync(recursive: true);
  File(p.join(project.path, 'local_target', 'lib', 'api.entry'))
      .writeAsStringSync('local entry');
  File(
    p.join(project.path, 'selected', 'pubspec.yaml'),
  ).writeAsStringSync('dependencies: {local_core: {path: ../local_target}}\n');
  final basePolicy = actualPolicy
      .readAsStringSync()
      .split('\nexternal_dependencies:')
      .first;
  actualPolicy.writeAsStringSync(
    '$basePolicy\nexternal_dependencies:\n  packages:\n'
    '    - {project: app, root: selected/, owner: app, dependencies: {constraints: {local_core: {source: path, roots: [{project: app, root: local_target/}], entrypoint: lib/api.entry}}}}\n'
    '    - {project: app, root: local_target/, owner: core}\n',
  );
  for (final validName in [false, true]) {
    File(p.join(project.path, 'local_target', 'pubspec.yaml'))
        .writeAsStringSync('name: ${validName ? 'local_core' : 'wrong'}\n');
    final pathResult = await run(['check', '--detail', 'full'], 1);
    final payload = pathResult['payload'] as Map<String, Object?>;
    final row = (payload['violations'] as List<Object?>)
        .cast<Map<String, Object?>>()
        .singleWhere((row) => row['path'] == 'selected/pubspec.yaml');
    if (row['code'] !=
            (validName
                ? 'LOCAL_TARGET_OUTSIDE_SCOPE'
                : 'PACKAGE_DEPENDENCY_CONSTRAINT_VIOLATION') ||
        row['rule_pointer'] !=
            (validName
                ? null
                : '/external_dependencies/packages/0/dependencies/constraints/local_core') ||
        row['project_id'] != 'app' ||
        row['source_range'] != null ||
        (payload['unknowns'] as List<Object?>).isNotEmpty ||
        !sameJson(payload['observed'], {
          'files': 2,
          'analyzed_files': 2,
          'edges': 1,
        })) {
      throw StateError(
        'Installed constrained local target attribution or counts differ.',
      );
    }
  }
  return basePolicy;
}

// The package import shifts the existing SDK import to the second line.
// Keep the linked mutations beside the independent source ranges,
// resolutions and counts each command must return.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index
Future<void> _verifyInstalledExternalEntrypoints(
  _InstalledRun run,
  File actualPolicy,
  Directory project,
  String basePolicy,
) async {
  actualPolicy.writeAsStringSync(
    '$basePolicy\nexternal_dependencies: {modules: {app: {entrypoints: {dart:io: {specifiers: {allow: ["dart:io"]}}}}}}\n',
  );
  final source = File(p.join(project.path, 'lib/app/main.dart'));
  source.writeAsStringSync(
    "import 'dart:io/io.dart';\n${source.readAsStringSync()}",
  );
  final literalResult = await run(['check', '--detail', 'full'], 1);
  final literalPayload = literalResult['payload'] as Map<String, Object?>;
  final literal = (literalPayload['violations'] as List<Object?>)
      .cast<Map<String, Object?>>()
      .singleWhere((row) => row['code'] == 'EXTERNAL_DEPENDENCY_NOT_ALLOWED');
  if (literal['rule_pointer'] !=
          '/external_dependencies/modules/app/entrypoints/dart:io/specifiers/allow' ||
      literal['project_id'] != 'app' ||
      literal['path'] != 'lib/app/main.dart' ||
      !sameJson(literal['source_range'], {
        'path': 'lib/app/main.dart',
        'start': {'line': 1, 'column': 1},
        'end': {'line': 1, 'column': 26},
      }) ||
      (literalPayload['unknowns'] as List<Object?>).isNotEmpty ||
      !sameJson(literalPayload['observed'], {
        'files': 2,
        'analyzed_files': 2,
        'edges': 2,
      })) {
    throw StateError(
      'Installed literal entry attribution or counts differ: $literalPayload',
    );
  }

  // One package-target representative uses the same genuine offline preparation.
  actualPolicy.writeAsStringSync(
    '$basePolicy\nexternal_dependencies: {modules: {app: {entrypoints: {package:collection: {targets: {deny: ["lib/../collection.dart", "collection.dart"]}}}}}}\n',
  );
  source.writeAsStringSync(
    "import 'package:collection/collection.dart';\n${source.readAsStringSync()}",
  );
  final packageResult = await run(['check', '--detail', 'full'], 1);
  final packagePayload = packageResult['payload'] as Map<String, Object?>;
  final packageViolations = (packagePayload['violations'] as List<Object?>)
      .cast<Map<String, Object?>>();
  final packageFinding = packageViolations.singleWhere(
    (row) => row['code'] == 'EXTERNAL_DEPENDENCY_NOT_ALLOWED',
  );
  final packageEdges =
      ((packagePayload['facts'] as Map<String, Object?>)['edges']
              as List<Object?>)
          .cast<Map<String, Object?>>();
  final packageEdge = packageEdges.singleWhere(
    (edge) => edge['specifier'] == 'package:collection/collection.dart',
  );
  const packageRange = {
    'path': 'lib/app/main.dart',
    'start': {'line': 1, 'column': 1},
    'end': {'line': 1, 'column': 45},
  };
  if (packageResult['status'] != 'negative' ||
      packagePayload['analysis_complete'] != true ||
      packageFinding['rule_pointer'] !=
          '/external_dependencies/modules/app/entrypoints/package:collection/targets/deny/0' ||
      packageFinding['project_id'] != 'app' ||
      packageFinding['path'] != 'lib/app/main.dart' ||
      !sameJson(packageFinding['source_range'], packageRange) ||
      !sameJson(packageEdge['source_range'], packageRange) ||
      packageEdge['project_id'] != 'app' ||
      packageEdge['source'] != 'lib/app/main.dart' ||
      !sameJson(packageEdge['resolution'], {
        'kind': 'external',
        'identity': 'package:collection/collection.dart',
      }) ||
      packageViolations.length != 2 ||
      packageViolations
              .where((row) => row['code'] == 'DEPENDENCY_NOT_ALLOWED')
              .length !=
          1 ||
      (packagePayload['unknowns'] as List<Object?>).isNotEmpty ||
      !sameJson(packagePayload['observed'], {
        'files': 2,
        'analyzed_files': 2,
        'edges': 3,
      })) {
    throw StateError(
      'Installed package target attribution, base proof or counts differ: $packagePayload',
    );
  }

  // SDK suffix mapping uses the verified SDK root, not a library dirname.
  actualPolicy.writeAsStringSync(
    '$basePolicy\nexternal_dependencies: {modules: {app: {entrypoints: {dart:io: {targets: {deny: ["lib/io/../io/io.dart", "lib/io/io.dart"]}}}}}}\n',
  );
  final sdkResult = await run(['check', '--detail', 'full'], 1);
  final sdkPayload = sdkResult['payload'] as Map<String, Object?>;
  final sdkViolations = (sdkPayload['violations'] as List<Object?>)
      .cast<Map<String, Object?>>();
  final sdkFinding = sdkViolations.singleWhere(
    (row) => row['code'] == 'EXTERNAL_DEPENDENCY_NOT_ALLOWED',
  );
  final sdkEdge =
      ((sdkPayload['facts'] as Map<String, Object?>)['edges'] as List<Object?>)
          .cast<Map<String, Object?>>()
          .singleWhere((edge) => edge['specifier'] == 'dart:io/io.dart');
  const sdkRange = {
    'path': 'lib/app/main.dart',
    'start': {'line': 2, 'column': 1},
    'end': {'line': 2, 'column': 26},
  };
  if (sdkResult['status'] != 'negative' ||
      sdkPayload['analysis_complete'] != true ||
      sdkFinding['rule_pointer'] !=
          '/external_dependencies/modules/app/entrypoints/dart:io/targets/deny/0' ||
      sdkFinding['project_id'] != 'app' ||
      sdkFinding['path'] != 'lib/app/main.dart' ||
      !(sdkFinding['message'] as String).contains('dart:io') ||
      !sameJson(sdkFinding['source_range'], sdkRange) ||
      !sameJson(sdkEdge['source_range'], sdkRange) ||
      sdkEdge['project_id'] != 'app' ||
      sdkEdge['source'] != 'lib/app/main.dart' ||
      !sameJson(sdkEdge['resolution'], {
        'kind': 'builtin',
        'identity': 'dart:io/io.dart',
      }) ||
      sdkViolations.length != 2 ||
      sdkViolations
              .where((row) => row['code'] == 'DEPENDENCY_NOT_ALLOWED')
              .length !=
          1 ||
      (sdkPayload['unknowns'] as List<Object?>).isNotEmpty ||
      !sameJson(sdkPayload['observed'], {
        'files': 2,
        'analyzed_files': 2,
        'edges': 3,
      })) {
    throw StateError(
      'Installed SDK target attribution, base proof or counts differ: $sdkPayload',
    );
  }
}

// The independent flat and layered scenarios check complete query projections through
// admitted commands, then compiler evidence and both raw export transports.
// The two query modes share one admitted run for each scenario, which
// retains complete compiler/export qualification for each selected policy.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index
Future<void> _verifyInstalledPolicies(
  _InstalledRun run,
  File actualPolicy,
  Directory project,
  Future<void> Function(bool layered) verifyExport,
) async {
  for (final layered in [false, true]) {
    if (layered) actualPolicy.writeAsStringSync(_layeredPolicy);
    _verifyPayload(await run(['validate'], 0), {
      'policy_valid': true,
      'projects': 1,
      'nodes': 2,
    });
    _verifyPayload(await run(['owner', 'lib/app/main.dart'], 0), {
      'path': 'lib/app/main.dart',
      'ownership': 'owned',
      'owner_id': 'app',
    });
    _verifyPayload(await run(['node', 'app'], 0), {
      'mode': 'id',
      'node': {
        'id': 'app',
        'responsibility': 'Application',
        'parent_id': layered ? 'appArea' : null,
        'ancestor_ids': layered ? ['system', 'appArea'] : <String>[],
        'owns': ['lib/app/'],
        'public': <String>[],
        'contracts': <Object?>[],
        'allows': <Object?>[],
        'allowed_dependents': layered
            ? [
                {'id': 'core', 'responsibility': 'Core'},
              ]
            : <Object?>[],
      },
    });
    _verifyPayload(await run(['subsystem'], 0), {
      'mode': 'catalogue',
      'root_layers': null,
      'subsystems': layered
          ? [
              {
                'id': 'appArea',
                'responsibility': 'Application area',
                'parent_id': 'system',
              },
              {
                'id': 'coreArea',
                'responsibility': 'Core area',
                'parent_id': 'system',
              },
              {'id': 'system', 'responsibility': 'System', 'parent_id': null},
            ]
          : <Object?>[],
      'total': layered ? 3 : 0,
    });
    if (layered) {
      _verifyPayload(await run(['subsystem', 'system'], 0), {
        'mode': 'id',
        'subsystem': {
          'id': 'system',
          'responsibility': 'System',
          'parent_id': null,
          'ancestor_ids': <String>[],
          'children': [
            {
              'id': 'appArea',
              'kind': 'subsystem',
              'responsibility': 'Application area',
            },
            {
              'id': 'coreArea',
              'kind': 'subsystem',
              'responsibility': 'Core area',
            },
          ],
          'layers': [
            {
              'id': 'foundation',
              'members': ['coreArea'],
            },
            {
              'id': 'application',
              'members': ['appArea'],
            },
          ],
        },
      });
      _verifyPayload(await run(['subsystem', 'appArea'], 0), {
        'mode': 'id',
        'subsystem': {
          'id': 'appArea',
          'responsibility': 'Application area',
          'parent_id': 'system',
          'ancestor_ids': ['system'],
          'children': [
            {'id': 'app', 'kind': 'module', 'responsibility': 'Application'},
          ],
          'layers': null,
        },
      });
    }
    const pointer = '/nodes/0/allows';
    for (final paths in [false, true]) {
      _verifyPayload(
        await run([
          'allows',
          if (paths) ...[
            '--paths',
            'lib/app/main.dart',
            'lib/core/private.dart',
          ] else ...[
            'app',
            'core',
          ],
        ], 1),
        {
          'mode': paths ? 'paths' : 'ids',
          'policy_only': true,
          'decision_scope': paths ? 'file' : 'module',
          if (paths) ...{
            'priority_unknown': false,
            'from': {
              'path': 'lib/app/main.dart',
              'ownership': 'owned',
              'owner_id': 'app',
            },
            'to': {
              'path': 'lib/core/private.dart',
              'ownership': 'owned',
              'owner_id': 'core',
            },
          } else ...{
            'from_id': 'app',
            'to_id': 'core',
          },
          'policy_decision': 'denied',
          'reason': 'not_allowed',
          'rule_pointer': pointer,
        },
      );
    }
    final check = await run(['check', '--detail', 'full'], 1);
    _verifyLinkedDartEvidence(
      check,
      code: 'DEPENDENCY_NOT_ALLOWED',
      pointer: pointer,
      project: project,
    );
    await verifyExport(layered);
  }
}

// The two export transports independently admit the same declared bytes.
// Their common invocation keeps this workflow under one verification boundary.
// ignore: cyclomatic-complexity
Future<void> _verifyInstalledExport(
  Directory project,
  Future<CapturedProcess> Function(List<String>) invoke, {
  required bool layered,
}) async {
  final policy = File(p.join(project.path, 'architecture.yaml'));
  if (layered) await _verifyInstalledHtml(project, invoke);
  final output = layered ? 'graph-layered.mmd' : 'graph.mmd';
  final expected = utf8.encode(
    '%% Declared module dependencies\n'
    '%% Policy hash: sha256:${sha256.convert(policy.readAsBytesSync())}\n'
    'flowchart LR\n'
    '  n0["app: Application"]\n'
    '  n1["core: Core"]\n'
    '${layered ? '  n1 --> n0\n' : ''}',
  );
  for (final file in [false, true]) {
    final export = await invoke([
      'export',
      '--format',
      'mermaid',
      if (file) ...['--out', output],
    ]);
    if (export.exitCode != 0 ||
        export.stderr.isNotEmpty ||
        !sameJson(
          file
              ? File(p.join(project.path, output)).readAsBytesSync()
              : export.stdout,
          expected,
        ) ||
        (file && export.stdout.isNotEmpty)) {
      throw StateError('Installed declared Mermaid export failed: $export');
    }
  }
}

Future<void> _verifyInstalledHtml(
  Directory project,
  Future<CapturedProcess> Function(List<String>) invoke,
) async {
  const output = 'architecture.html';
  final result = await invoke(['export', '--format=html', '--out', output]);
  if (result.exitCode != 0 ||
      result.stderr.isNotEmpty ||
      result.stdout.isNotEmpty) {
    throw StateError('Installed HTML export failed: $result');
  }
  final page = await File(p.join(project.path, output)).readAsString();
  final data = jsonDecode(
    page.split('id="archway-data">').last.split('</script>').first,
  );
  if (data is! Map ||
      !sameJson(data['links'], [
        {'from': 'core', 'to': 'app'},
      ])) {
    throw StateError('Installed HTML lost the layered edge');
  }
}

// The policy/source literals, physical alias, and offline pub preparation form one
// linked Dart corpus; inspection starts only after this preparation completes.
// ignore: halstead-volume
Future<void> _prepareLinkedDartCorpus(Directory project) async {
  File file(String relative) => File(p.join(project.path, relative));
  file('architecture.yaml').writeAsStringSync('''
version: 5
subsystems: []
projects:
  - {id: app, adapter: dart, package_roots: [./]}
scope: [lib/]
exclude: [lib/core/alias.dart, lib/core/alias.dart/]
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
  file('lib/build.js').writeAsStringSync('throw new Error("Never execute");\n');
  file('pubspec.yaml').writeAsStringSync(
    'name: fixture\nenvironment:\n  sdk: ">=3.13.3 <4.0.0"\ndependencies:\n  collection: $fixtureCollectionVersion\n',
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
}

// Flat and layered policies retain the same physical compiler evidence; only the governing
// policy denial changes. Expectations are independent of Plan and its predicate.
void _verifyLinkedDartEvidence(
  Map<String, Object?> check, {
  required String code,
  required String pointer,
  required Directory project,
}) {
  _verifyLinkedDartCompleteness(check);
  final root = project.resolveSymbolicLinksSync();
  _verifyLinkedDartIdentity(check, root);
  _verifyLinkedDartViolation(check, code, pointer);
  _verifyLinkedDartEdge(check['payload'] as Map<String, Object?>, root);
}

// The policy violation and compiler fact identify the same independent source span.
const _linkedDartImportRange = {
  'path': 'lib/app/main.dart',
  'start': {'line': 1, 'column': 1},
  'end': {'line': 1, 'column': 29},
};

void _verifyLinkedDartCompleteness(Map<String, Object?> check) {
  final payload = check['payload'] as Map<String, Object?>;
  if (payload['analysis_complete'] != true ||
      jsonEncode(payload['observed']) !=
          jsonEncode({'files': 2, 'analyzed_files': 2, 'edges': 1})) {
    throw StateError(
      'Installed linked Dart inspection lost evidence: $payload',
    );
  }
  if (check['status'] != 'negative' ||
      payload['policy_valid'] != true ||
      (payload['unknowns'] as List).isNotEmpty ||
      (check['diagnostics'] as List).isNotEmpty) {
    throw StateError('Installed linked Dart context differs: $check');
  }
}

// Final recheck and exactly two physical alias witnesses qualify one ledger.
// Keep the independent policy/source link pairs beside its unchanged-input guard.
// ignore: halstead-volume
void _verifyLinkedDartIdentity(Map<String, Object?> check, String root) {
  final payload = check['payload'] as Map<String, Object?>;
  final identity = payload['input_identity'] as Map;
  final aliases = (identity['aliases'] as List).cast<Map<String, Object?>>();
  if (identity['rechecked'] != true ||
      aliases.length != 2 ||
      (identity['changed_inputs'] as List).isNotEmpty ||
      !aliases.any(
        (alias) =>
            alias['observed_file_uri'] ==
                File(p.join(root, 'lib/core/alias.dart')).uri.toString() &&
            alias['canonical_file_uri'] ==
                File(p.join(root, 'lib/core/private.dart')).uri.toString(),
      ) ||
      !aliases.any(
        (alias) =>
            alias['observed_file_uri'] ==
                File(p.join(root, 'architecture.yaml')).uri.toString() &&
            alias['canonical_file_uri'] ==
                File(p.join(root, 'policy.actual.yaml')).uri.toString(),
      )) {
    throw StateError('Installed linked Dart context differs: $check');
  }
}

void _verifyLinkedDartViolation(
  Map<String, Object?> check,
  String code,
  String pointer,
) {
  final payload = check['payload'] as Map<String, Object?>;
  final violation = (payload['violations'] as List<Object?>)
      .cast<Map<String, Object?>>()
      .single;
  if (violation['code'] != code) {
    throw StateError(
      'Installed linked Dart inspection lost evidence: $payload',
    );
  }
  if (violation['rule_pointer'] != pointer ||
      violation['path'] != 'lib/app/main.dart' ||
      violation['project_id'] != 'app' ||
      !sameJson(violation['source_range'], _linkedDartImportRange)) {
    throw StateError('Installed linked Dart context differs: $check');
  }
}

void _verifyLinkedDartEdge(Map<String, Object?> payload, String root) {
  final edges = (payload['facts'] as Map)['edges'] as List;
  final edge = Map<String, Object?>.from(edges.single as Map);
  final context = edge.remove('context_id');
  if (edges.length != 1 ||
      context is! String ||
      !RegExp(r'^dart:app:[0-9a-f]{64}$').hasMatch(context) ||
      !sameJson(edge, {
        'project_id': 'app',
        'source': 'lib/app/main.dart',
        'source_range': _linkedDartImportRange,
        'kind': 'import',
        'specifier': '../core/alias.dart',
        'type_only': false,
        'resolution': {
          'kind': 'local',
          'path': 'lib/core/private.dart',
          'canonical_file_uri': File(p.join(root, 'lib/core/private.dart')).uri
              .toString(),
          'via_path': File(p.join(root, 'lib/core/alias.dart')).uri.toString(),
        },
      })) {
    throw StateError('Installed linked Dart physical edge differs: $edges');
  }
}

void _verifyPayload(
  Map<String, Object?> result,
  Map<String, Object?> expected,
) {
  if (!sameJson(result['payload'], expected)) {
    throw StateError('Installed ${result['command']} payload differs: $result');
  }
}

// The first-declared subsystem sorts last. A direct
// grant follows the order, while the observed reverse import has no grant.
const _layeredPolicy = '''
version: 5
projects:
  - {id: app, adapter: dart, package_roots: [./]}
scope: [lib/]
exclude: [lib/core/alias.dart, lib/core/alias.dart/]
subsystems:
  - id: system
    responsibility: System
    layers:
      - {id: foundation, members: [coreArea]}
      - {id: application, members: [appArea]}
  - {id: appArea, responsibility: Application area, parent: system}
  - {id: coreArea, responsibility: Core area, parent: system}
nodes:
  - {id: app, responsibility: Application, parent: appArea, owns: [lib/app/], allows: [], public: []}
  - {id: core, responsibility: Core, parent: coreArea, owns: [lib/core/], allows: [app], public: [lib/core/private.dart]}
''';
