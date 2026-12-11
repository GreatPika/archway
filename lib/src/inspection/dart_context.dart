// The context descriptor joins analyzer option parsing with filesystem, YAML and package-config identity.
// ignore_for_file: number-of-external-imports, number-of-imports

import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart' as yaml;
import 'package:package_config/package_config_types.dart' as package_config;
// Pinned analyzer internals supply physical context and SDK evidence.
// ignore: implementation_imports
import 'package:analyzer/src/dart/analysis/driver_based_analysis_context.dart';
// Pinned analyzer internals supply physical context and SDK evidence.
// ignore: implementation_imports
import 'package:analyzer/src/analysis_options/analysis_options_parser.dart';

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
  for (final entry in context.contextRoot.optionsFileMap.entries) {
    final capture = resources.captureReadAttempts(
      () => AnalysisOptionsParseSession().parse(
        sourceFactory: context.driver.sourceFactory,
        contextRoot: context.contextRoot.root,
        file: entry.key,
      ),
    );
    if (capture.value.diagnostics.isNotEmpty) {
      throw const FormatException('Dart options graph is incomplete.');
    }
    final sources = capture.paths.toSet();
    options.addAll(sources);
    for (final source in sources) {
      _validateOptionsCapabilities(
        resources.getFile(source).readAsStringSync(),
      );
    }
  }
  return options;
}

void _validateOptionsCapabilities(String contents) {
  final content = yaml.loadYaml(contents);
  final analyzer = content is Map<Object?, Object?>
      ? content['analyzer']
      : null;
  final experiments = analyzer is Map<Object?, Object?>
      ? analyzer['enable-experiment']
      : null;
  if ((content is Map<Object?, Object?> && content['plugins'] != null) ||
      (analyzer is Map<Object?, Object?> && analyzer['plugins'] != null)) {
    throw const FormatException(
      'Plugin-dependent Dart analysis is unsupported.',
    );
  }
  if (experiments is List && experiments.isNotEmpty) {
    throw const FormatException(
      'Experimental Dart analysis flags are unsupported.',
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
