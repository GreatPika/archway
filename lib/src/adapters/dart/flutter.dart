// Explicit dependencies keep selected SDK metadata checks connected to the same
// native provider used for package and embedder proof.

import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
// Pinned analyzer internals supply physical context and SDK evidence.
// ignore: implementation_imports
import 'package:analyzer/src/dart/analysis/driver_based_analysis_context.dart';

import 'project_format.dart';
import 'package_config_shape.dart';
import 'resources.dart';
import 'sdk_metadata.dart';
import 'provenance.dart';
import 'provenance_inputs.dart';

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

typedef FlutterBuiltinDecoders = ({
  Object? Function(String text, String path) json,
  Object? Function(String text, String path, ProvenanceOwner owner) yaml,
});

Object? _readBuiltinYaml(
  String path,
  ProvenanceOwner owner,
  DartResources resources,
  FlutterBuiltinDecoders decoders, {
  bool packageMain = false,
}) {
  final text = readProvenanceText(
    path,
    owner,
    resources,
    packageMain: packageMain,
  );
  return decoders.yaml(text, path, owner);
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

// Strict manifest decoding establishes one selected stable installation before
// its engine stamp can be checked. The original read and guards stay together.
Map<Object?, Object?> _readFlutterManifest(
  DartResources resources,
  String metadataPath,
  String sdkVersion,
) {
  final Object? metadata;
  try {
    metadata = jsonDecode(
      readSdkMetadata(
        resources,
        metadataPath,
        flutter: true,
        sdkVersion: sdkVersion,
      ),
    );
  } on FormatException catch (error, stack) {
    if (error is DartOperationalFailure) rethrow;
    Error.throwWithStackTrace(
      sdkMetadataFailure(
        metadataPath,
        'Flutter SDK manifest is invalid for Dart $sdkVersion.',
        flutter: true,
      ),
      stack,
    );
  }
  if (metadata is! Map<Object?, Object?> ||
      metadata['channel'] != 'stable' ||
      metadata['dartSdkVersion'] != sdkVersion ||
      metadata['frameworkVersion'] is! String ||
      !RegExp(r'^\d+\.\d+\.\d+$')
          .hasMatch(metadata['frameworkVersion'] as String) ||
      metadata['frameworkRevision'] is! String ||
      !RegExp(r'^[a-f0-9]{40}$')
          .hasMatch(metadata['frameworkRevision'] as String)) {
    throw sdkMetadataFailure(
      metadataPath,
      'A stable Flutter SDK embedding Dart $sdkVersion with valid framework metadata is required.',
      flutter: true,
    );
  }
  return metadata;
}

/// Flutter is selected by the external Dart runtime, never by an import's name
/// or an untrusted package-map claim. This checks prepared installation
/// consistency, not authenticity of downloaded bytes.
// One selected installation root binds SDK identity, package mappings and
// embedder proof through the same observed resource provider.
// Cache admission and package, lock and embedder proof must share one selected
// installation identity. Typed metadata refusals add responses to that same join.
// ignore: coupling-between-object-classes, number-of-methods, weighted-methods-per-class, response-for-class
class FlutterSdk {
  static const _binDirectory = 'bin';
  static const _cacheDirectory = 'cache';
  static const _dartSdkDirectory = 'dart-sdk';

  final String _root;
  FlutterSdk._(this._root);

  /// Locate the embedded Dart candidate relative to the actual launcher directory.
  static String embeddedDartExecutable(String canonicalLauncher) => p.join(
    p.dirname(canonicalLauncher),
    _cacheDirectory,
    _dartSdkDirectory,
    _binDirectory,
    Platform.isWindows ? 'dart.exe' : 'dart',
  );

  /// Reuse the selected embedded layout; this performs no additional probe.
  static String? installationRoot(String dartSdk) {
    if (p.basename(dartSdk) != _dartSdkDirectory ||
        p.basename(p.dirname(dartSdk)) != _cacheDirectory ||
        p.basename(p.dirname(p.dirname(dartSdk))) != _binDirectory) {
      return null;
    }
    return p.dirname(p.dirname(p.dirname(dartSdk)));
  }

  static FlutterSdk? selected(
    String dartSdk,
    String sdkVersion,
    DartResources resources,
  ) {
    final root = installationRoot(dartSdk);
    if (root == null) return null;
    final metadataPath = p.join(
      root,
      _binDirectory,
      _cacheDirectory,
      'flutter.version.json',
    );
    final metadata = _readFlutterManifest(resources, metadataPath, sdkVersion);
    final enginePath = p.join(
      root,
      _binDirectory,
      _cacheDirectory,
      'engine.stamp',
    );
    final engine = readSdkMetadata(
      resources,
      enginePath,
      flutter: true,
      sdkVersion: sdkVersion,
    ).trim();
    if (engine != metadata['engineRevision']) {
      throw sdkMetadataFailure(
        enginePath,
        'Flutter engine cache disagrees with its SDK manifest for Dart $sdkVersion.',
        flutter: true,
      );
    }
    return FlutterSdk._(root);
  }

  // Keep applicability, selected-package proof, optional lock and required
  // embedder proof ordered; the compiler supplies both logical URIs and target.
  // Requested short-file projection belongs to the same successful trust join.
  // ignore: halstead-volume, number-of-parameters, source-lines-of-code, cyclomatic-complexity
  DartProvenance builtin(
    Uri actualUri,
    Uri sourceUri,
    String target,
    DriverBasedAnalysisContext context,
    DartResources resources, {
    required FlutterBuiltinDecoders decoders,
    Set<String> entryFileKeys = const {},
  }) {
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
      switch (_selectedPackage(candidate, context, resources, decoders)) {
        case _FlutterDecision(:final provenance):
          return provenance;
        case _FlutterEvidence(:final value):
          package = value;
      }
      final lockConflict = _lockConflict(
        candidate,
        package,
        resources,
        decoders,
      );
      if (lockConflict != null) return lockConflict;
      if (candidate.identity.scheme == 'dart') {
        return _embedder(
          candidate,
          package.lib,
          resources,
          entryFileKeys,
          decoders,
        );
      }
      final key = dartProjectFormat.packageKey(name);
      final entry = demandedEntryFile(
        entryFileKeys,
        key,
        package.lib,
        candidate.target,
      );
      return DartProvenance.proven(
        DartOrigin.builtin,
        key,
        entry?.file,
        entry?.failure,
      );
    } on ProvenanceInputFailure catch (error) {
      return DartProvenance.unresolved([error.cause]);
    } on Object catch (error) {
      return DartProvenance.unresolved([
        ProvenanceCause(
          ProvenanceOwner.origin,
          ProvenanceFailure.unexpectedFailure,
          null,
          'Flutter built-in origin',
          safeDartFailure(error, 'Flutter built-in origin'),
        ),
      ]);
    }
  }

  String? _candidateName(String target) {
    for (final base in [
      p.join(_root, 'packages'),
      p.join(_root, _binDirectory, _cacheDirectory, 'pkg'),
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

  _FlutterStage<T> _refusal<T>(
    ProvenanceOwner owner,
    ProvenanceFailure kind, [
    String? path,
  ]) => _FlutterDecision(_failure(owner, kind, path));

  String _nativeFilePath(Uri uri, String configPath) {
    if (uri.scheme != 'file' || uri.host.isNotEmpty) {
      throw ProvenanceInputFailure(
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
        ProvenanceInputFailure(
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
  // Selected config decoding, shape and physical Flutter-root agreement retain
  // the original single input transaction and structured refusal boundary.
  // ignore: halstead-volume, source-lines-of-code, cyclomatic-complexity
  _FlutterStage<List<Object?>> _configuration(
    String configPath,
    DartResources resources,
    FlutterBuiltinDecoders decoders,
  ) {
    final Object? config;
    try {
      final text = readProvenanceText(
        configPath,
        ProvenanceOwner.packageConfig,
        resources,
      );
      config = decoders.json(text, configPath);
    } on Object catch (error) {
      if (error is ProvenanceInputFailure) rethrow;
      return _FlutterDecision(
        DartProvenance.unresolved([
          ProvenanceCause(
            ProvenanceOwner.packageConfig,
            error is FormatException
                ? ProvenanceFailure.parseFailure
                : ProvenanceFailure.unexpectedFailure,
            configPath,
            'jsonDecode',
          ),
        ]),
      );
    }
    final mapping = packageConfigMap(config);
    final entries = mapping == null ? null : packageConfigEntries(mapping);
    if (mapping == null || entries == null) {
      return _refusal(
        ProvenanceOwner.packageConfig,
        ProvenanceFailure.parseFailure,
        configPath,
      );
    }
    final declaredRoot = mapping['flutterRoot'];
    if (declaredRoot != null) {
      if (declaredRoot is! String) {
        return _refusal(
          ProvenanceOwner.packageConfig,
          ProvenanceFailure.mappingConflict,
          configPath,
        );
      }
      Uri rootUri;
      try {
        rootUri = Uri.parse(declaredRoot);
      } on Object catch (_) {
        return _refusal(
          ProvenanceOwner.packageConfig,
          ProvenanceFailure.mappingConflict,
          configPath,
        );
      }
      if (canonicalProvenanceFolder(
            _nativeFilePath(rootUri, configPath),
            ProvenanceOwner.packageConfig,
            resources,
          ) !=
          _root) {
        return _refusal(
          ProvenanceOwner.packageConfig,
          ProvenanceFailure.mappingConflict,
          configPath,
        );
      }
    }
    return _FlutterEvidence(List.unmodifiable(entries));
  }

  // Select only the physical candidate (sky_engine for Dart identities), then
  // join its SourceFactory mapping and installed manifest before lock proof.
  // ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code
  _FlutterStage<_SelectedBuiltin> _selectedPackage(
    _BuiltinCandidate candidate,
    DriverBasedAnalysisContext context,
    DartResources resources,
    FlutterBuiltinDecoders decoders,
  ) {
    final configPath = candidate.configPath;
    final List<Object?> entries;
    switch (_configuration(configPath, resources, decoders)) {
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
      final manifestPath = p.join(
        packageRoot,
        dartProjectFormat.mainManifestBasename,
      );
      final pubspec = _readBuiltinYaml(
        manifestPath,
        ProvenanceOwner.flutterManifest,
        resources,
        decoders,
        packageMain: true,
      );
      if (pubspec is! Map<Object?, Object?> || pubspec['name'] != name) {
        return _refusal(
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
    return _refusal(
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
    if (entry['rootUri'] is! String || entry['packageUri'] != 'lib/') {
      return _refusal(
        ProvenanceOwner.packageConfig,
        ProvenanceFailure.mappingConflict,
        configPath,
      );
    }
    final Uri mapped;
    try {
      mapped = File(configPath).uri.resolve(entry['rootUri'] as String);
    } on Object catch (_) {
      return _refusal(
        ProvenanceOwner.packageConfig,
        ProvenanceFailure.mappingConflict,
        configPath,
      );
    }
    final packageRoot = canonicalProvenanceFolder(
      _nativeFilePath(mapped, configPath),
      ProvenanceOwner.packageConfig,
      resources,
    );
    final trusted = [
      p.join(_root, 'packages', name),
      p.join(_root, _binDirectory, _cacheDirectory, 'pkg', name),
    ];
    if (!trusted.contains(packageRoot)) {
      return _refusal(
        ProvenanceOwner.packageConfig,
        ProvenanceFailure.mappingConflict,
        configPath,
      );
    }
    final lib = p.join(packageRoot, 'lib');
    if (!p.isWithin(lib, candidate.target)) {
      return _refusal(
        ProvenanceOwner.packageConfig,
        ProvenanceFailure.mappingConflict,
        configPath,
      );
    }
    final mappedLib = context.driver.sourceFactory.packageMap?[name]?.path;
    if (mappedLib == null ||
        canonicalProvenanceFolder(
              mappedLib,
              ProvenanceOwner.packageConfig,
              resources,
            ) !=
            lib) {
      return _refusal(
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
    FlutterBuiltinDecoders decoders,
  ) {
    final configPath = candidate.configPath;
    final lockPath = p.join(p.dirname(p.dirname(configPath)), 'pubspec.lock');
    final lock = resources.getFile(lockPath);
    bool lockExists;
    try {
      lockExists = lock.exists;
    } on Object catch (error) {
      return DartProvenance.unresolved([
        ProvenanceCause(
          ProvenanceOwner.lock,
          ProvenanceFailure.readFailure,
          lockPath,
          'File.exists',
          safeDartFailure(error, 'File.exists'),
        ),
      ]);
    }
    if (lockExists) {
      final content = _readBuiltinYaml(
        lockPath,
        ProvenanceOwner.lock,
        resources,
        decoders,
      );
      final rows = content is Map<Object?, Object?>
          ? content['packages']
          : null;
      final row = rows is Map<Object?, Object?> ? rows[package.name] : null;
      if (row != null) {
        if (row is! Map<Object?, Object?> ||
            row['source'] != 'sdk' ||
            row['description'] != 'flutter') {
          return _failure(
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
  // Keep the selected embedder read, exact lookup, canonical target/containment
  // checks and proved key publication in one indivisible mapping transaction.
  // The one selected embedder lookup, canonical proof and optional lexical facet
  // share their actual input and preserve the original fallback transaction.
  // ignore: halstead-volume, source-lines-of-code
  DartProvenance _embedder(
    _BuiltinCandidate candidate,
    String lib,
    DartResources resources,
    Set<String> entryFileKeys,
    FlutterBuiltinDecoders decoders,
  ) {
    final embedderPath = p.join(lib, '_embedder.yaml');
    final embedder = _readBuiltinYaml(
      embedderPath,
      ProvenanceOwner.flutterEmbedder,
      resources,
      decoders,
    );
    final libraries = embedder is Map<Object?, Object?>
        ? embedder['embedded_libs']
        : null;
    final path = libraries is Map<Object?, Object?>
        ? libraries[candidate.identity.toString()]
        : null;
    if (path is! String) {
      return _failure(
        ProvenanceOwner.flutterEmbedder,
        ProvenanceFailure.mappingConflict,
        embedderPath,
      );
    }
    final expectedPath = p.join(lib, path);
    final String expected;
    try {
      expected = resources.canonicalPath(expectedPath, expectedKind: 'file');
    } on Object catch (error) {
      return DartProvenance.unresolved([
        ProvenanceCause(
          ProvenanceOwner.flutterEmbedder,
          error is NativeInputKindMismatch
              ? nativeKindFailure(error.observedKind)
              : ProvenanceFailure.pathFailure,
          expectedPath,
          'DartResources.canonicalPath(file)',
          safeDartFailure(error, 'DartResources.canonicalPath(file)'),
        ),
      ]);
    }
    if (expected == candidate.target && p.isWithin(lib, expected)) {
      final key = candidate.identity.toString();
      final entry = demandedEntryFile(entryFileKeys, key, lib, expected);
      return DartProvenance.proven(
        DartOrigin.builtin,
        key,
        entry?.file,
        entry?.failure,
      );
    }
    return _failure(
      ProvenanceOwner.flutterEmbedder,
      ProvenanceFailure.mappingConflict,
      embedderPath,
    );
  }
}
