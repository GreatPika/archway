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

sealed class _FlutterStage<T> {
  const _FlutterStage();
}

final class _FlutterEvidence<T> extends _FlutterStage<T> {
  final T value;
  const _FlutterEvidence(this.value);
}

final class _FlutterDecision<T> extends _FlutterStage<T> {
  final DartProvenance provenance;
  const _FlutterDecision(this.provenance);
}

typedef _BuiltinCandidate = ({
  String name,
  Uri identity,
  String target,
  String configPath,
});

typedef _SelectedBuiltin = ({
  String name,
  String lib,
  String manifestPath,
  Object version,
});

/// Flutter is selected by the external Dart runtime, never by an import's name
/// or an untrusted package-map claim. This checks prepared installation
/// consistency, not authenticity of downloaded bytes.
// One selected installation root binds SDK identity, package mappings and
// embedder proof through the same observed resource provider.
// ignore: coupling-between-object-classes, number-of-methods, weighted-methods-per-class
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

  // Keep applicability, selected-package proof, optional lock and required
  // embedder proof ordered; the compiler supplies both logical URIs and target.
  // ignore: halstead-volume, number-of-parameters
  DartProvenance builtin(
    Uri actualUri,
    Uri sourceUri,
    String target,
    DriverBasedAnalysisContext context,
    DartResources resources,
  ) {
    // Only physical containment in this selected installation permits SDK proof.
    final name = _candidateName(target);
    if (name == null) return const DartProvenance.notApplicable();
    final configPath = context.contextRoot.packagesFile?.path;
    if (configPath == null) {
      return _failure(
        ProvenanceOwner.packageConfig,
        ProvenanceFailure.mappingConflict,
      );
    }
    final candidate = (
      name: name,
      identity: actualUri.scheme == 'dart' ? actualUri : sourceUri,
      target: target,
      configPath: configPath,
    );
    try {
      final _SelectedBuiltin package;
      switch (_selectedPackage(candidate, context, resources)) {
        case _FlutterDecision(:final provenance):
          return provenance;
        case _FlutterEvidence(:final value):
          package = value;
      }
      final lockConflict = _lockConflict(candidate, package, resources);
      if (lockConflict != null) return lockConflict;
      return candidate.identity.scheme == 'dart'
          ? _embedder(candidate, package.lib, resources)
          : const DartProvenance.proven(DartOrigin.builtin);
    } on _FlutterInputFailure catch (error) {
      return DartProvenance.unresolved([error.cause]);
    } on Object catch (_) {
      return _failure(
        ProvenanceOwner.packageConfig,
        ProvenanceFailure.parseFailure,
        configPath,
      );
    }
  }

  String? _candidateName(String target) {
    for (final base in [
      p.join(_root, 'packages'),
      p.join(_root, 'bin', 'cache', 'pkg'),
    ]) {
      if (!p.isWithin(base, target)) continue;
      final segments = p.split(p.relative(target, from: base));
      if (segments.length >= 3 && segments[1] == 'lib') return segments.first;
    }
    return null;
  }

  DartProvenance _failure(
    ProvenanceOwner owner,
    ProvenanceFailure kind, [
    String? path,
  ]) => DartProvenance.unresolved([ProvenanceCause(owner, kind, path)]);

  String _read(String path, ProvenanceOwner owner, DartResources resources) {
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

  Object? _yaml(String path, ProvenanceOwner owner, DartResources resources) {
    final text = _read(path, owner, resources);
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

  String _canonical(
    String path,
    ProvenanceOwner owner,
    DartResources resources,
  ) {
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

  String _nativeFilePath(Uri uri, String configPath) {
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

  // The optional declared flutterRoot must resolve to this installation before
  // any package row can contribute builtin evidence.
  // ignore: halstead-volume, source-lines-of-code
  _FlutterStage<List<Object?>> _configuration(
    String configPath,
    DartResources resources,
  ) {
    _FlutterStage<List<Object?>> failure(
      ProvenanceOwner owner,
      ProvenanceFailure kind, [
      String? path,
    ]) => _FlutterDecision(_failure(owner, kind, path));
    final Object? config;
    try {
      config = jsonDecode(
        _read(configPath, ProvenanceOwner.packageConfig, resources),
      );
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
      if (_canonical(
            _nativeFilePath(rootUri, configPath),
            ProvenanceOwner.packageConfig,
            resources,
          ) !=
          _root) {
        return failure(
          ProvenanceOwner.packageConfig,
          ProvenanceFailure.mappingConflict,
          configPath,
        );
      }
    }
    return _FlutterEvidence(
      List.unmodifiable(config['packages'] as List<Object?>),
    );
  }

  // Select only the physical candidate (sky_engine for Dart identities), then
  // join its SourceFactory mapping and installed manifest before lock proof.
  // ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code
  _FlutterStage<_SelectedBuiltin> _selectedPackage(
    _BuiltinCandidate candidate,
    DriverBasedAnalysisContext context,
    DartResources resources,
  ) {
    final configPath = candidate.configPath;
    _FlutterStage<_SelectedBuiltin> failure(
      ProvenanceOwner owner,
      ProvenanceFailure kind, [
      String? path,
    ]) => _FlutterDecision(_failure(owner, kind, path));
    final List<Object?> entries;
    switch (_configuration(configPath, resources)) {
      case _FlutterDecision(:final provenance):
        return _FlutterDecision(provenance);
      case _FlutterEvidence(:final value):
        entries = value;
    }
    final identity = candidate.identity;
    final isDart = identity.scheme == 'dart';
    for (final entry in entries) {
      if (entry is! Map<Object?, Object?> || entry['name'] != candidate.name) {
        continue;
      }
      final name = candidate.name;
      if (isDart && name != 'sky_engine') continue;
      final String packageRoot;
      switch (_mappedPackage(candidate, entry, context, resources)) {
        case _FlutterDecision(:final provenance):
          return _FlutterDecision(provenance);
        case _FlutterEvidence(:final value):
          packageRoot = value;
      }
      final lib = p.join(packageRoot, 'lib');
      final manifestPath = p.join(packageRoot, 'pubspec.yaml');
      final pubspec = _yaml(
        manifestPath,
        ProvenanceOwner.flutterManifest,
        resources,
      );
      if (pubspec is! Map<Object?, Object?> || pubspec['name'] != name) {
        return failure(
          ProvenanceOwner.flutterManifest,
          ProvenanceFailure.mappingConflict,
          manifestPath,
        );
      }
      return _FlutterEvidence((
        name: name,
        lib: lib,
        manifestPath: manifestPath,
        version: pubspec['version'] ?? '0.0.0',
      ));
    }
    return failure(
      ProvenanceOwner.packageConfig,
      ProvenanceFailure.mappingConflict,
      configPath,
    );
  }

  // Join rootUri/packageUri, trusted installation containment and SourceFactory
  // to one physical package root before reading its manifest.
  // ignore: halstead-volume, source-lines-of-code
  _FlutterStage<String> _mappedPackage(
    _BuiltinCandidate candidate,
    Map<Object?, Object?> entry,
    DriverBasedAnalysisContext context,
    DartResources resources,
  ) {
    final configPath = candidate.configPath;
    final name = candidate.name;
    _FlutterStage<String> failure(
      ProvenanceOwner owner,
      ProvenanceFailure kind, [
      String? path,
    ]) => _FlutterDecision(_failure(owner, kind, path));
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
    final packageRoot = _canonical(
      _nativeFilePath(mapped, configPath),
      ProvenanceOwner.packageConfig,
      resources,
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
    if (!p.isWithin(lib, candidate.target)) {
      return failure(
        ProvenanceOwner.packageConfig,
        ProvenanceFailure.mappingConflict,
        configPath,
      );
    }
    final mappedLib = context.driver.sourceFactory.packageMap?[name]?.path;
    if (mappedLib == null ||
        _canonical(mappedLib, ProvenanceOwner.packageConfig, resources) !=
            lib) {
      return failure(
        ProvenanceOwner.packageConfig,
        ProvenanceFailure.mappingConflict,
        configPath,
      );
    }
    return _FlutterEvidence(packageRoot);
  }

  // Lock absence is permitted; an existing SDK row must agree with the selected
  // manifest, attributing a version conflict to both concrete inputs.
  // ignore: halstead-volume, source-lines-of-code
  DartProvenance? _lockConflict(
    _BuiltinCandidate candidate,
    _SelectedBuiltin package,
    DartResources resources,
  ) {
    final configPath = candidate.configPath;
    DartProvenance failure(
      ProvenanceOwner owner,
      ProvenanceFailure kind, [
      String? path,
    ]) => _failure(owner, kind, path);
    final lockPath = p.join(p.dirname(p.dirname(configPath)), 'pubspec.lock');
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
      final content = _yaml(lockPath, ProvenanceOwner.lock, resources);
      final rows = content is Map<Object?, Object?>
          ? content['packages']
          : null;
      final row = rows is Map<Object?, Object?> ? rows[package.name] : null;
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
        if (row['version'] != package.version) {
          return DartProvenance.unresolved([
            ProvenanceCause(
              ProvenanceOwner.lock,
              ProvenanceFailure.versionConflict,
              lockPath,
            ),
            ProvenanceCause(
              ProvenanceOwner.flutterManifest,
              ProvenanceFailure.versionConflict,
              package.manifestPath,
            ),
          ]);
        }
      }
    }
    return null;
  }

  // The selected embedder identity must resolve to the actual canonical target
  // inside this package library; mapping and path failures have distinct inputs.
  // ignore: halstead-volume, source-lines-of-code
  DartProvenance _embedder(
    _BuiltinCandidate candidate,
    String lib,
    DartResources resources,
  ) {
    DartProvenance failure(
      ProvenanceOwner owner,
      ProvenanceFailure kind, [
      String? path,
    ]) => _failure(owner, kind, path);
    final embedderPath = p.join(lib, '_embedder.yaml');
    final embedder = _yaml(
      embedderPath,
      ProvenanceOwner.flutterEmbedder,
      resources,
    );
    final libraries = embedder is Map<Object?, Object?>
        ? embedder['embedded_libs']
        : null;
    final path = libraries is Map<Object?, Object?>
        ? libraries[candidate.identity.toString()]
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
    return expected == candidate.target && p.isWithin(lib, expected)
        ? const DartProvenance.proven(DartOrigin.builtin)
        : failure(
            ProvenanceOwner.flutterEmbedder,
            ProvenanceFailure.mappingConflict,
            embedderPath,
          );
  }
}
