import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart' as yaml;
// Pinned analyzer internals supply physical context and SDK evidence.
// ignore: implementation_imports
import 'package:analyzer/src/dart/analysis/driver_based_analysis_context.dart';

import 'dart_resources.dart';
import 'dart_provenance.dart';

class _FlutterInputFailure implements Exception {
  final ProvenanceCause cause;
  const _FlutterInputFailure(this.cause);
}

/// Flutter is selected by the external Dart runtime, never by an import's name
/// or an untrusted package-map claim. This checks prepared installation
/// consistency, not authenticity of downloaded bytes.
// The selected installation owns both SDK identity and builtin target provenance checks.
// ignore: coupling-between-object-classes, weighted-methods-per-class
class FlutterSdk {
  final String _root;
  FlutterSdk._(this._root);

  // The metadata checks jointly establish one selected prepared Flutter installation before it can be trusted.
  // ignore: cyclomatic-complexity, halstead-volume
  static FlutterSdk? selected(
    String dartSdk,
    String sdkVersion,
    DartResources resources,
  ) {
    if (p.basename(dartSdk) != 'dart-sdk' ||
        p.basename(p.dirname(dartSdk)) != 'cache' ||
        p.basename(p.dirname(p.dirname(dartSdk))) != 'bin') {
      return null;
    }
    final root = p.dirname(p.dirname(p.dirname(dartSdk)));
    final metadata = jsonDecode(
      resources
          .getFile(p.join(root, 'bin', 'cache', 'flutter.version.json'))
          .readAsStringSync(),
    );
    if (metadata is! Map<Object?, Object?> ||
        metadata['channel'] != 'stable' ||
        metadata['dartSdkVersion'] != sdkVersion ||
        metadata['frameworkVersion'] is! String ||
        !RegExp(r'^\d+\.\d+\.\d+$')
            .hasMatch(metadata['frameworkVersion'] as String) ||
        metadata['frameworkRevision'] is! String ||
        !RegExp(r'^[a-f0-9]{40}$')
            .hasMatch(metadata['frameworkRevision'] as String)) {
      throw FormatException(
        'A stable Flutter SDK embedding Dart $sdkVersion is required.',
      );
    }
    final engine = resources
        .getFile(p.join(root, 'bin', 'cache', 'engine.stamp'))
        .readAsStringSync()
        .trim();
    if (engine != metadata['engineRevision']) {
      throw const FormatException(
        'Flutter engine cache disagrees with its SDK manifest.',
      );
    }
    return FlutterSdk._(root);
  }

  // Builtin proof reconciles mapping, installed manifest, lock and embedder evidence before returning one origin.
  // ignore: cyclomatic-complexity, halstead-volume, maintainability-index, maximum-nesting-level, number-of-parameters, source-lines-of-code
  DartProvenance builtin(
    Uri actualUri,
    Uri sourceUri,
    String target,
    DriverBasedAnalysisContext context,
    DartResources resources,
  ) {
    DartProvenance failure(
      ProvenanceOwner owner,
      ProvenanceFailure kind, [
      String? path,
    ]) => DartProvenance.unresolved([ProvenanceCause(owner, kind, path)]);
    // The selected verified installation alone defines applicability. Names or
    // package metadata cannot turn an arbitrary physical target into an SDK one.
    String? candidateName;
    for (final base in [
      p.join(_root, 'packages'),
      p.join(_root, 'bin', 'cache', 'pkg'),
    ]) {
      if (!p.isWithin(base, target)) continue;
      final segments = p.split(p.relative(target, from: base));
      if (segments.length >= 3 && segments[1] == 'lib') {
        candidateName = segments.first;
        break;
      }
    }
    if (candidateName == null) return const DartProvenance.notApplicable();
    final packages = context.contextRoot.packagesFile;
    if (packages == null) {
      return failure(
        ProvenanceOwner.packageConfig,
        ProvenanceFailure.mappingConflict,
      );
    }
    final configPath = packages.path;
    String read(String path, ProvenanceOwner owner) {
      try {
        return resources.getFile(path).readAsStringSync();
      } on Object catch (_, stackTrace) {
        Error.throwWithStackTrace(
          _FlutterInputFailure(
            ProvenanceCause(owner, ProvenanceFailure.readFailure, path),
          ),
          stackTrace,
        );
      }
    }

    Object? parseYaml(String path, ProvenanceOwner owner) {
      final text = read(path, owner);
      try {
        return yaml.loadYaml(text);
      } on Object catch (_, stackTrace) {
        Error.throwWithStackTrace(
          _FlutterInputFailure(
            ProvenanceCause(owner, ProvenanceFailure.parseFailure, path),
          ),
          stackTrace,
        );
      }
    }

    String canonical(String path, ProvenanceOwner owner) {
      try {
        return resources.getFolder(path).resolveSymbolicLinksSync().path;
      } on Object catch (_, stackTrace) {
        Error.throwWithStackTrace(
          _FlutterInputFailure(
            ProvenanceCause(owner, ProvenanceFailure.pathFailure, path),
          ),
          stackTrace,
        );
      }
    }

    String nativeFilePath(Uri uri) {
      if (uri.scheme != 'file' || uri.host.isNotEmpty) {
        throw _FlutterInputFailure(
          ProvenanceCause(
            ProvenanceOwner.packageConfig,
            ProvenanceFailure.mappingConflict,
            configPath,
          ),
        );
      }
      try {
        return p.normalize(uri.toFilePath());
      } on Object catch (_, stackTrace) {
        Error.throwWithStackTrace(
          _FlutterInputFailure(
            ProvenanceCause(
              ProvenanceOwner.packageConfig,
              ProvenanceFailure.mappingConflict,
              configPath,
            ),
          ),
          stackTrace,
        );
      }
    }

    try {
      final Object? config;
      try {
        config = jsonDecode(read(configPath, ProvenanceOwner.packageConfig));
      } on Object catch (error) {
        if (error is _FlutterInputFailure) rethrow;
        return failure(
          ProvenanceOwner.packageConfig,
          ProvenanceFailure.parseFailure,
          configPath,
        );
      }
      if (config is! Map<Object?, Object?> ||
          config['packages'] is! List<Object?>) {
        return failure(
          ProvenanceOwner.packageConfig,
          ProvenanceFailure.parseFailure,
          configPath,
        );
      }
      final declaredRoot = config['flutterRoot'];
      if (declaredRoot != null) {
        if (declaredRoot is! String) {
          return failure(
            ProvenanceOwner.packageConfig,
            ProvenanceFailure.mappingConflict,
            configPath,
          );
        }
        Uri rootUri;
        try {
          rootUri = Uri.parse(declaredRoot);
        } on Object catch (_) {
          return failure(
            ProvenanceOwner.packageConfig,
            ProvenanceFailure.mappingConflict,
            configPath,
          );
        }
        if (canonical(nativeFilePath(rootUri), ProvenanceOwner.packageConfig) !=
            _root) {
          return failure(
            ProvenanceOwner.packageConfig,
            ProvenanceFailure.mappingConflict,
            configPath,
          );
        }
      }
      final identity = actualUri.scheme == 'dart' ? actualUri : sourceUri;
      final isDart = identity.scheme == 'dart';
      for (final entry in config['packages'] as List<Object?>) {
        if (entry is! Map<Object?, Object?> || entry['name'] != candidateName) {
          continue;
        }
        final name = candidateName;
        if (isDart && name != 'sky_engine') continue;
        if (entry['rootUri'] is! String || entry['packageUri'] != 'lib/') {
          return failure(
            ProvenanceOwner.packageConfig,
            ProvenanceFailure.mappingConflict,
            configPath,
          );
        }
        final Uri mapped;
        try {
          mapped = File(configPath).uri.resolve(entry['rootUri'] as String);
        } on Object catch (_) {
          return failure(
            ProvenanceOwner.packageConfig,
            ProvenanceFailure.mappingConflict,
            configPath,
          );
        }
        final packageRoot = canonical(
          nativeFilePath(mapped),
          ProvenanceOwner.packageConfig,
        );
        final trusted = [
          p.join(_root, 'packages', name),
          p.join(_root, 'bin', 'cache', 'pkg', name),
        ];
        if (!trusted.contains(packageRoot)) {
          return failure(
            ProvenanceOwner.packageConfig,
            ProvenanceFailure.mappingConflict,
            configPath,
          );
        }
        final lib = p.join(packageRoot, 'lib');
        if (!p.isWithin(lib, target)) {
          return failure(
            ProvenanceOwner.packageConfig,
            ProvenanceFailure.mappingConflict,
            configPath,
          );
        }
        final mappedLib = context.driver.sourceFactory.packageMap?[name]?.path;
        if (mappedLib == null ||
            canonical(mappedLib, ProvenanceOwner.packageConfig) != lib) {
          return failure(
            ProvenanceOwner.packageConfig,
            ProvenanceFailure.mappingConflict,
            configPath,
          );
        }
        final manifestPath = p.join(packageRoot, 'pubspec.yaml');
        final pubspec = parseYaml(
          manifestPath,
          ProvenanceOwner.flutterManifest,
        );
        if (pubspec is! Map<Object?, Object?> || pubspec['name'] != name) {
          return failure(
            ProvenanceOwner.flutterManifest,
            ProvenanceFailure.mappingConflict,
            manifestPath,
          );
        }
        final lockPath = p.join(
          p.dirname(p.dirname(configPath)),
          'pubspec.lock',
        );
        final lock = resources.getFile(lockPath);
        bool lockExists;
        try {
          lockExists = lock.exists;
        } on Object catch (_) {
          return failure(
            ProvenanceOwner.lock,
            ProvenanceFailure.readFailure,
            lockPath,
          );
        }
        if (lockExists) {
          final content = parseYaml(lockPath, ProvenanceOwner.lock);
          final rows = content is Map<Object?, Object?>
              ? content['packages']
              : null;
          final row = rows is Map<Object?, Object?> ? rows[name] : null;
          if (row != null) {
            if (row is! Map<Object?, Object?> ||
                row['source'] != 'sdk' ||
                row['description'] != 'flutter') {
              return failure(
                ProvenanceOwner.lock,
                ProvenanceFailure.mappingConflict,
                lockPath,
              );
            }
            if (row['version'] != (pubspec['version'] ?? '0.0.0')) {
              return DartProvenance.unresolved([
                ProvenanceCause(
                  ProvenanceOwner.lock,
                  ProvenanceFailure.versionConflict,
                  lockPath,
                ),
                ProvenanceCause(
                  ProvenanceOwner.flutterManifest,
                  ProvenanceFailure.versionConflict,
                  manifestPath,
                ),
              ]);
            }
          }
        }
        if (isDart) {
          final embedderPath = p.join(lib, '_embedder.yaml');
          final embedder = parseYaml(
            embedderPath,
            ProvenanceOwner.flutterEmbedder,
          );
          final libraries = embedder is Map<Object?, Object?>
              ? embedder['embedded_libs']
              : null;
          final path = libraries is Map<Object?, Object?>
              ? libraries[identity.toString()]
              : null;
          if (path is! String) {
            return failure(
              ProvenanceOwner.flutterEmbedder,
              ProvenanceFailure.mappingConflict,
              embedderPath,
            );
          }
          final expectedPath = p.normalize(p.join(lib, path));
          final String expected;
          try {
            expected = resources
                .getFile(expectedPath)
                .resolveSymbolicLinksSync()
                .path;
          } on Object catch (_) {
            return failure(
              ProvenanceOwner.flutterEmbedder,
              ProvenanceFailure.pathFailure,
              expectedPath,
            );
          }
          return expected == target && p.isWithin(lib, expected)
              ? const DartProvenance.proven(DartOrigin.builtin)
              : failure(
                  ProvenanceOwner.flutterEmbedder,
                  ProvenanceFailure.mappingConflict,
                  embedderPath,
                );
        }
        return const DartProvenance.proven(DartOrigin.builtin);
      }
      return failure(
        ProvenanceOwner.packageConfig,
        ProvenanceFailure.mappingConflict,
        configPath,
      );
    } on _FlutterInputFailure catch (error) {
      return DartProvenance.unresolved([error.cause]);
    } on Object catch (_) {
      return failure(
        ProvenanceOwner.packageConfig,
        ProvenanceFailure.parseFailure,
        configPath,
      );
    }
  }
}
