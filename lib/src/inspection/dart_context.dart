// The context descriptor joins analyzer option parsing with filesystem, YAML and package-config identity.
// ignore_for_file: number-of-external-imports, number-of-imports

import 'dart:convert';
import 'dart:io';

import 'package:analyzer/diagnostic/diagnostic.dart';
import 'package:analyzer/file_system/file_system.dart' as afs;
import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart' as yaml;
import 'package:package_config/package_config_types.dart' as package_config;
// Pinned analyzer internals supply physical context and SDK evidence.
// ignore: implementation_imports
import 'package:analyzer/src/dart/analysis/driver_based_analysis_context.dart';
// Pinned analyzer internals supply physical context and SDK evidence.
// ignore: implementation_imports
import 'package:analyzer/src/analysis_options/analysis_options_parser.dart';
// Match the diagnostic codes and include-warning format of the pinned parser.
// ignore: implementation_imports
import 'package:analyzer/src/diagnostic/diagnostic.dart' as analyzer_codes;

import '../plan/repository_path.dart';
import 'project_evidence.dart';
import 'dart_project_format.dart';
import 'dart_package_config_shape.dart';
import 'dart_resources.dart';
import 'dart_compatibility.dart';
import 'physical_paths.dart';

// Publish one canonical descriptor only after every independent admission stage.
// Keep its path normalization and complete public field projection together.
// ignore: halstead-volume
Map<String, Object?> describeDartContext(
  DriverBasedAnalysisContext context,
  ProjectRequest request,
  DartResources resources,
  String sdkVersion,
) {
  final options = _replayOptions(context, resources);
  final packages = context.contextRoot.packagesFile;
  if (packages == null) {
    throw const FormatException('Prepared package_config.json is required.');
  }
  final config = _preparedPackages(resources, packages.path, sdkVersion);
  _validateContextMapping(context.contextRoot.root.path, config);
  _validateManifestMappings(context, request, resources, config);
  String normalize(String path) {
    symlinkHops(path);
    final canonical = File(path).resolveSymbolicLinksSync();
    return repositoryRelativePath(request.selection.root, canonical) ??
        fileUri(canonical);
  }

  List<String> paths(Iterable<String> values) =>
      values.map(normalize).toSet().toList()..sort(comparePlanText);
  return {
    'excluded_paths': paths(context.contextRoot.excludedPaths),
    'included_paths': paths(context.contextRoot.includedPaths),
    'options_paths': paths(options),
    'package_config_path': normalize(packages.path),
    'root': normalize(context.contextRoot.root.path),
    'sdk_version': sdkVersion,
  };
}

Set<String> _replayOptions(
  DriverBasedAnalysisContext context,
  DartResources resources,
) {
  final options = <String>{};
  final root = context.contextRoot;
  for (final file in root.optionsFileMap.keys) {
    final session = AnalysisOptionsParseSession();
    AnalysisOptionsParseResult parse(afs.File source) => session.parse(
      sourceFactory: context.driver.sourceFactory,
      contextRoot: root.root,
      file: source,
    );
    final capture = resources.captureReadAttempts(() => parse(file));
    final sources = capture.paths.toSet();
    _validateOptionsDiagnostics(
      capture.value.diagnostics,
      sources,
      (path) => parse(resources.getFile(path)).diagnostics,
    );
    options.addAll(sources);
    for (final source in sources) {
      _validateOptionsCapabilities(
        source,
        resources.getFile(source).readAsStringSync(),
      );
    }
  }
  return options;
}

void _validateOptionsDiagnostics(
  List<Diagnostic> diagnostics,
  Set<String> sources,
  List<Diagnostic> Function(String) diagnosticsFor,
) {
  // The parse session already owns the YAML and include graph. Cache only the
  // direct causes returned when a reported file is used as the root.
  final directCauses = <String, Map<String, Diagnostic>>{};
  for (final diagnostic in diagnostics) {
    if (_affectsOnlyDiagnosticReporting(diagnostic)) continue;
    var blocking = diagnostic;
    if (diagnostic.diagnosticCode == analyzer_codes.includedFileWarning) {
      final cause = _includedOptionsCause(diagnostic.message, sources, (path) {
        return directCauses.putIfAbsent(
          path,
          () => _directOptionsCauses(diagnosticsFor(path)),
        );
      });
      if (cause != null && _affectsOnlyDiagnosticReporting(cause)) continue;
      blocking = cause ?? diagnostic;
    }
    final code = blocking.diagnosticCode.lowerCaseName.toUpperCase();
    throw FormatException(
      'Dart analysis options ${blocking.source.fullName} [$code]: '
      '${blocking.message}',
    );
  }
}

Map<String, Diagnostic> _directOptionsCauses(List<Diagnostic> diagnostics) {
  final causes = <String, Diagnostic>{};
  for (final diagnostic in diagnostics) {
    if (diagnostic.diagnosticCode == analyzer_codes.includedFileWarning) {
      continue;
    }
    final message = _includedWarningMessage(diagnostic);
    // A blocking cause takes precedence if two codes render the same message.
    if (_affectsOnlyDiagnosticReporting(diagnostic)) {
      causes.putIfAbsent(message, () => diagnostic);
    } else {
      causes[message] = diagnostic;
    }
  }
  return causes;
}

bool _affectsOnlyDiagnosticReporting(Diagnostic diagnostic) =>
    diagnostic.diagnosticCode == analyzer_codes.undefinedLint ||
    // Unknown names in analyzer.errors and cannot-ignore only affect reporting.
    diagnostic.diagnosticCode == analyzer_codes.unrecognizedErrorCode;

final _includedWarningPrefix = analyzer_codes.includedFileWarning.problemMessage
    .split('{0}')
    .first;
final _includedWarningOffsets = RegExp(r'\([0-9]+\.\.-?[0-9]+\): ');

Diagnostic? _includedOptionsCause(
  String message,
  Set<String> sources,
  Map<String, Diagnostic> Function(String) directCausesFor,
) {
  if (!message.startsWith(_includedWarningPrefix)) return null;
  Diagnostic? cause;
  final pathStart = _includedWarningPrefix.length;
  for (final offsets in _includedWarningOffsets.allMatches(
    message,
    pathStart,
  )) {
    // File names may contain the delimiter. These indices are UTF-16 boundaries
    // of the ASCII framing found by the matcher, even for non-ASCII file names.
    // ignore: avoid-substring
    final path = message.substring(pathStart, offsets.start);
    if (!sources.contains(path)) continue;
    final match = directCausesFor(path)[message];
    if (match == null) continue;
    if (cause != null) return null;
    cause = match;
  }
  return cause;
}

// The pinned Analyzer discards the original code when it wraps a diagnostic.
// Only an exact native rewrap establishes the cause, including its source span.
String _includedWarningMessage(Diagnostic cause) => Diagnostic.tmp(
  source: cause.source,
  offset: 0,
  length: 0,
  diagnosticCode: analyzer_codes.includedFileWarning,
  arguments: [
    cause.source.fullName,
    cause.offset,
    cause.offset + cause.length - 1,
    cause.message,
  ],
).message;

void _validateOptionsCapabilities(String source, String contents) {
  final content = yaml.loadYaml(contents, sourceUrl: File(source).uri);
  if (content == null) return;
  if (content is! Map<Object?, Object?>) {
    throw FormatException('Dart analysis options $source must be a mapping.');
  }
  switch (content['include']) {
    case null || String():
    case final List<Object?> includes
        when includes.every((uri) => uri is String):
      break;
    default:
      throw FormatException(
        'Dart analysis options $source has an invalid include; '
        'expected a URI or a list of URIs.',
      );
  }
  final analyzer = content['analyzer'];
  if (content['plugins'] != null ||
      (analyzer is Map<Object?, Object?> && analyzer['plugins'] != null)) {
    throw FormatException(
      'Plugin-dependent Dart analysis is unsupported in $source.',
    );
  }
  if (analyzer case {'enable-experiment': final List<Object?> flags}
      when flags.isNotEmpty) {
    throw FormatException(
      'Experimental Dart analysis flags are unsupported in $source.',
    );
  }
}

typedef _PreparedPackages = ({String path, List<Object?> entries});

// The selected config's format and every package language version are admitted
// from the same observed bytes before any context or manifest mapping can use it.
// ignore: halstead-volume
_PreparedPackages _preparedPackages(
  DartResources resources,
  String configPath,
  String sdkVersion,
) {
  final contents = resources.getFile(configPath).readAsStringSync();
  package_config.PackageConfig.parseString(contents, File(configPath).uri);
  final config = version2PackageConfigMap(jsonDecode(contents));
  if (config == null) {
    throw const FormatException(
      'Prepared package config version 2 is required.',
    );
  }
  final entries = packageConfigEntries(config);
  if (entries == null) {
    throw const FormatException(
      'Declared context lacks a prepared package mapping.',
    );
  }
  for (final entry in entries) {
    final version = entry is Map<Object?, Object?>
        ? entry['languageVersion']
        : null;
    final match = version is String
        ? RegExp(r'^(2|3)\.([0-9]+)$').firstMatch(version)
        : null;
    if (match == null ||
        !supportsDartLanguageVersion(
          int.parse(match[1] as String),
          int.parse(match[2] as String),
          sdkVersion,
        )) {
      throw const FormatException(
        'Unsupported prepared package language version.',
      );
    }
  }
  return (path: configPath, entries: entries);
}

void _validateContextMapping(String contextRoot, _PreparedPackages config) {
  if (!config.entries.any((entry) {
    if (entry is! Map<Object?, Object?> || entry['rootUri'] is! String) {
      return false;
    }
    final uri = File(config.path).uri.resolve(entry['rootUri'] as String);
    if (uri.scheme != 'file') return false;
    final root = p.normalize(uri.toFilePath());
    return root == contextRoot || p.isWithin(root, contextRoot);
  })) {
    throw const FormatException(
      'Declared context lacks a prepared package mapping.',
    );
  }
}

// The ancestor walk shares one checked-folder set across declared and analyzed
// paths, stops at the selected context root, and validates the first manifest.
// ignore: halstead-volume
void _validateManifestMappings(
  DriverBasedAnalysisContext context,
  ProjectRequest request,
  DartResources resources,
  _PreparedPackages config,
) {
  final checkedFolders = <String>{};
  for (final path in [
    ...context.contextRoot.includedPaths,
    ...request.expectedFiles
        .map((file) => p.joinAll([request.selection.root, ...file.split('/')]))
        .where(context.contextRoot.isAnalyzed)
        .map(p.dirname),
  ]) {
    var folder = path;
    while (checkedFolders.add(folder)) {
      final manifest = resources.getFile(
        p.join(folder, dartProjectFormat.mainManifestBasename),
      );
      if (manifest.exists) {
        final pubspec = yaml.loadYaml(
          resources.readTextInput(manifest.path, packageMain: true).text,
        );
        final name = pubspec is Map<Object?, Object?> ? pubspec['name'] : null;
        if (name is! String ||
            !_matchesManifest(name, folder, resources, config)) {
          throw const FormatException(
            'Package manifest disagrees with the selected prepared mapping.',
          );
        }
        break;
      }
      if (folder == context.contextRoot.root.path) break;
      final parent = p.dirname(folder);
      if (parent == folder) break;
      folder = parent;
    }
  }
}

bool _matchesManifest(
  String name,
  String folder,
  DartResources resources,
  _PreparedPackages config,
) => config.entries.any((entry) {
  if (entry is! Map<Object?, Object?> ||
      entry['name'] != name ||
      entry['rootUri'] is! String) {
    return false;
  }
  final uri = File(config.path).uri.resolve(entry['rootUri'] as String);
  return uri.scheme == 'file' &&
      resources
              .getFolder(p.normalize(uri.toFilePath()))
              .resolveSymbolicLinksSync()
              .path ==
          resources.getFolder(folder).resolveSymbolicLinksSync().path;
});
