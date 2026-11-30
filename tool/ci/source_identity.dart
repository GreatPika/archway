// Build provenance for clean tracked preparation sources.
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

import 'git_executable.dart';
import 'process_capture.dart';

const _gitCommandTimeout = Duration(seconds: 30);

// Git environment sanitization, clean-tree admission, and the commit/tree/lock receipt
// describe one source identity observation.
// ignore: halstead-volume
Future<Map<String, Object>> sourceIdentity(
  Directory repo, {
  Map<String, String>? environment,
  Duration gitTimeout = _gitCommandTimeout,
}) async {
  // Tooling tests may tighten this budget, but callers cannot extend it.
  if (gitTimeout <= Duration.zero || gitTimeout > _gitCommandTimeout) {
    throw ArgumentError.value(
      gitTimeout,
      'gitTimeout',
      'must be > 0 and <= ${_gitCommandTimeout.inSeconds}s',
    );
  }
  // Git environment controls can redirect -C or replace repository config.
  // Copy the selected environment rather than merging ambient variables back in.
  final gitEnvironment = Map<String, String>.from(
    environment ?? Platform.environment,
  )..removeWhere((key, _) => key.toUpperCase().startsWith('GIT_'));
  final gitExecutable = preparationGit(environment: gitEnvironment);
  Future<String> git(List<String> arguments) async {
    final command = ['-C', repo.path, ...arguments];
    final (output, _) = await _capture(
      gitExecutable,
      command,
      environment: gitEnvironment,
      timeout: gitTimeout,
    );
    return utf8.decode(output).trim();
  }

  if ((await git(['status', '--porcelain', '--untracked-files=no']))
      .isNotEmpty) {
    throw StateError('Fixture preparation requires clean tracked sources');
  }
  return {
    'commit': await git(['rev-parse', 'HEAD']),
    'tree': await git(['rev-parse', 'HEAD^{tree}']),
    'lockfile_sha256': {
      for (final name in ['pubspec.lock'])
        name:
            (await sha256.bind(File(p.join(repo.path, name)).openRead()).first)
                .toString(),
    },
  };
}

// Git retains its existing byte buffers and nonzero diagnostic; capture owns the child.
Future<(List<int>, List<int>)> _capture(
  String executable,
  List<String> arguments, {
  required Map<String, String> environment,
  required Duration timeout,
}) async {
  final output = <int>[], errors = <int>[];
  final code = await captureMaintainerProcess(
    () => Process.start(
      executable,
      arguments,
      environment: environment,
      includeParentEnvironment: false,
    ),
    output.addAll,
    errors.addAll,
    timeout,
  );
  if (code != 0) {
    throw ProcessException(
      executable,
      arguments,
      utf8.decode(errors, allowMalformed: true),
      code,
    );
  }
  return (output, errors);
}
