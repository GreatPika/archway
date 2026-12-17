import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import 'resources.dart';
import 'sdk_metadata.dart';
import 'compatibility.dart';
import 'flutter.dart';
import '../../inspection/runtime_process.dart';
import '../../core/assessment/input_observation.dart';
import '../../inspection/physical_paths.dart';

class DartRuntime {
  final RuntimeProcesses _runtime;
  DartRuntime(this._runtime);
  String? _sdkVersion;
  String? get sdkVersion => _sdkVersion;
  String? _sdkPath;
  String? get sdkPath => _sdkPath;
  FlutterSdk? _flutterSdk;
  FlutterSdk? get flutterSdk => _flutterSdk;

  bool _prepared = false;
  Object? _preparationError;
  List<InputObservation> _preparationInputs = [];

  Future<void> prepare(String root, DartResources resources) async {
    if (_prepared) {
      resources.replayInputs(_preparationInputs);
      final error = _preparationError;
      if (error != null) Error.throwWithStackTrace(error, StackTrace.current);
      return;
    }
    _prepared = true;
    // A project may already own the same declaration inputs. Capture actual
    // preparation use before journal deduplication, without unrelated suppliers.
    resources.beginInputCapture();
    try {
      await _prepareRuntime(root, resources);
    } on Object catch (error) {
      _preparationError = error;
      rethrow;
    } finally {
      _preparationInputs = resources.endInputCapture();
    }
  }

  // Select and verify one external runtime in order. The selected SDK path is
  // retained before verification, while sdkVersion is published only on success.
  // Failure and partial preparation observations remain cached for this invocation.
  // ignore: cyclomatic-complexity, halstead-volume, maintainability-index, source-lines-of-code
  Future<void> _prepareRuntime(String root, DartResources resources) async {
    final cwd = await Directory.current.resolveSymbolicLinks();
    String? executable;
    for (final entry in (Platform.environment['PATH'] ?? '').split(
      Platform.isWindows ? ';' : ':',
    )) {
      if (entry.isEmpty || !p.isAbsolute(entry)) continue;
      final directory = p.normalize(entry);
      if (directory == cwd ||
          directory == root ||
          p.isWithin(root, directory)) {
        continue;
      }
      final candidate = File(
        p.join(directory, Platform.isWindows ? 'dart.exe' : 'dart'),
      );
      if (!await candidate.exists()) continue;
      symlinkHops(candidate.path);
      final canonical = await candidate.resolveSymbolicLinks();
      if (canonical == root ||
          p.isWithin(root, canonical) ||
          p.dirname(canonical) == cwd) {
        continue;
      }
      // A Flutter bin/dart entry is a launcher. Select its prepared embedded
      // binary directly: never run Flutter CLI or let it populate the cache.
      final embedded = resources.getFile(
        FlutterSdk.embeddedDartExecutable(canonical),
      );
      final selected = embedded.exists
          ? embedded.resolveSymbolicLinksSync().path
          : canonical;
      if (selected == root ||
          p.isWithin(root, selected) ||
          p.dirname(selected) == cwd) {
        continue;
      }
      executable = selected;
      break;
    }
    if (executable == null) {
      throw const DartOperationalFailure(
        'DART_SDK_NOT_FOUND',
        'Dart runtime preparation: no external Dart SDK on PATH.',
        [
          'Install a supported stable Dart SDK outside the project and add its bin directory to PATH before running check.',
        ],
      );
    }
    final sdkPath = p.dirname(p.dirname(executable));
    _sdkPath = sdkPath;
    final flutter = FlutterSdk.installationRoot(sdkPath) != null;
    final versionPath = p.join(sdkPath, 'version');
    final version = readSdkMetadata(
      resources,
      versionPath,
      flutter: flutter,
    ).trim();
    final bool supported;
    try {
      supported = supportsDartSdkVersion(version);
    } on FormatException catch (_, stack) {
      Error.throwWithStackTrace(
        sdkMetadataFailure(
          versionPath,
          'Dart SDK version metadata is invalid.',
          flutter: flutter,
        ),
        stack,
      );
    }
    if (!supported) {
      final displayVersion =
          RegExp(r'^\d+\.\d+\.\d+(?:-[0-9A-Za-z.-]+)?(?:\+[0-9A-Za-z.-]+)?$')
              .hasMatch(version)
          ? version
          : '(invalid version metadata)';
      throw DartOperationalFailure(
        'DART_SDK_VERSION_UNSUPPORTED',
        'Dart runtime preparation: SDK version $displayVersion is unsupported. '
            'Supported: $dartSdkSupportDescription. '
            'Resource: ${observedFileUri(p.join(sdkPath, 'version'))}.',
        [
          flutter
              ? 'Select or prepare a stable Flutter SDK embedding a supported Dart version outside check before running check.'
              : 'Select a supported stable Dart SDK outside the project on PATH before running check.',
        ],
      );
    }
    final output = utf8.decode(
      await _runtime.run(
        executable,
        _runtime.environment,
        ['--suppress-analytics', '--version'],
        const [],
        timeout: const Duration(seconds: 5),
        stdoutLimit: 65536,
        stderrLimit: 65536,
        totalLimit: 65536,
      ),
    );
    if (!output.startsWith('Dart SDK version: $version ')) {
      final detected = RegExp(
        r'^Dart SDK version: (\d+\.\d+\.\d+(?:[-+][0-9A-Za-z.-]+)?) ',
      ).firstMatch(output)?.group(1);
      throw sdkMetadataFailure(
        executable,
        'Dart SDK executable${detected == null ? '' : ' version $detected'} '
        'and metadata version $version disagree. '
        'Metadata: ${observedFileUri(versionPath)}. '
        'Supported: $dartSdkSupportDescription.',
        flutter: flutter,
      );
    }
    readSdkMetadata(
      resources,
      p.join(sdkPath, 'lib', 'libraries.json'),
      flutter: flutter,
      sdkVersion: version,
    );
    readSdkMetadata(
      resources,
      p.join(sdkPath, 'lib', 'core', 'core.dart'),
      flutter: flutter,
      sdkVersion: version,
    );
    _flutterSdk = FlutterSdk.selected(sdkPath, version, resources);
    _sdkVersion = version;
  }
}
