// Part ownership discovery requires collection, parsed-library, resource and pinned compiler-state interfaces.
// ignore_for_file: number-of-external-imports

import 'dart:io';

import 'package:analyzer/dart/analysis/analysis_context_collection.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/file_system/file_system.dart' as afs;
// Pinned analyzer internals supply physical context and SDK evidence.
// ignore: implementation_imports
import 'package:analyzer/src/dart/analysis/driver_based_analysis_context.dart';
// Pinned analyzer internals supply physical context and SDK evidence.
// ignore: implementation_imports
import 'package:analyzer/src/dart/analysis/file_state.dart' as state;

import 'dart_resources.dart';

class _DiscoveryExhausted implements Exception {
  final String cause;
  const _DiscoveryExhausted(this.cause);
  @override
  String toString() => cause;
}

/// Uniqueness is over each declared context's analyzed files, prepared package
/// library folders, and compiler-reachable fixed point, never the whole disk.
/// This intentionally does not use discoverAvailableFiles (which can suppress
/// inventory errors and skip packages attributed to another context).
// One index owns cumulative discovery budgets, physical owner candidates and the gap state that gates uniqueness.
// ignore: coupling-between-object-classes, weighted-methods-per-class
class DartParts {
  final _owners = <String, Set<String>>{};
  final _gaps = <String>[];
  final _clock = Stopwatch()..start();
  var _candidateCount = 0;
  String? _exhaustionCause;

  String? get exhaustionCause => _exhaustionCause;

  DartParts(AnalysisContextCollection collection, DartResources resources) {
    try {
      _budget();
      for (final context
          in collection.contexts.cast<DriverBasedAnalysisContext>()) {
        _budget();
        try {
          _discover(context, resources);
        } on _DiscoveryExhausted {
          rethrow;
        } on Object catch (error) {
          _gaps.add(error.toString());
        }
        _budget();
      }
    } on _DiscoveryExhausted catch (error) {
      _exhaustionCause = error.cause;
      _gaps.add(error.cause);
    } finally {
      _gaps.addAll(resources.failures);
    }
  }

  void _budget() {
    if (_clock.elapsed > const Duration(seconds: 120)) {
      throw const _DiscoveryExhausted(
        'Part-owner discovery time budget exhausted (120 seconds).',
      );
    }
  }

  void _admit(Set<String> seeds, String path) {
    _budget();
    if (seeds.contains(path)) return;
    if (_candidateCount >= 100000) {
      throw const _DiscoveryExhausted(
        'Part-owner discovery candidate budget exhausted (100000 context-path candidates).',
      );
    }
    seeds.add(path);
    _candidateCount++;
  }

  // Inventory, fixed-point reachability and owner extraction spend the same cumulative budget before uniqueness is exposed.
  // ignore: cyclomatic-complexity, halstead-volume, maintainability-index, source-lines-of-code
  void _discover(DriverBasedAnalysisContext context, DartResources resources) {
    final seeds = <String>{};
    final seenFolders = <String>{};
    void walk(afs.Folder folder) {
      _budget();
      try {
        resources.record(folder.path);
        _budget();
        if (!seenFolders.add(
          Directory(folder.path).resolveSymbolicLinksSync(),
        )) {
          return;
        }
        _budget();
        for (final child in folder.getChildren()) {
          _budget();
          if (child is afs.Folder) {
            walk(child);
          } else if (child is afs.File && child.path.endsWith('.dart')) {
            _admit(seeds, child.path);
          }
          _budget();
        }
        _budget();
      } on _DiscoveryExhausted {
        rethrow;
      } on Object catch (error) {
        _gaps.add('Package inventory ${folder.path}: $error');
      }
    }

    _budget();
    for (final file in context.contextRoot.analyzedFiles()) {
      _budget();
      if (file.endsWith('.dart')) _admit(seeds, file);
    }
    _budget();
    for (final folder
        in context.driver.sourceFactory.packageMap?.values ?? <afs.Folder>[]) {
      _budget();
      walk(folder);
    }
    _budget();
    for (final seed in seeds) {
      _budget();
      context.driver.fsState.getFileForPath(seed);
      _budget();
    }
    final visited = <state.FileState>{};
    void follow(state.DirectiveUris uris) {
      _budget();
      for (final uri in [uris.primary, ...uris.configurations]) {
        _budget();
        if (uri is state.DirectiveUriWithFile) {
          final path = uri.file.path;
          _admit(seeds, path);
          if (!uri.file.exists) _gaps.add('Missing reachable source $path');
          _budget();
        } else {
          // Summary-only sources are not covered by this physical SDK route.
          _gaps.add('Unproven reachable physical source $uri');
        }
      }
      _budget();
    }

    while (true) {
      _budget();
      final pending = <state.FileState>[];
      for (final file in context.driver.knownFiles) {
        _budget();
        if (!visited.contains(file)) {
          _admit(seeds, file.path);
          pending.add(file);
        }
      }
      _budget();
      if (pending.isEmpty) break;
      for (final file in pending) {
        _admit(seeds, file.path);
        visited.add(file);
        if (!file.exists) {
          _gaps.add('Missing discovered source ${file.path}');
          continue;
        }
        _budget();
        final parsed = context.currentSession.getParsedUnit(file.path);
        _budget();
        if (parsed is! ParsedUnitResult || parsed.diagnostics.isNotEmpty) {
          _gaps.add('Incomplete parse ${file.path}');
        }
        final kind = file.kind;
        _budget();
        for (final directive in kind.libraryImports) {
          _budget();
          follow(directive.uris);
        }
        for (final directive in kind.libraryExports) {
          _budget();
          follow(directive.uris);
        }
        for (final directive in kind.partIncludes) {
          _budget();
          follow(directive.uris);
        }
        _budget();
      }
    }
    for (final file in visited) {
      _budget();
      if (!file.exists || file.kind is! state.LibraryFileKind) continue;
      _budget();
      for (final part
          in file.kind.partIncludes.whereType<state.PartIncludeWithFile>()) {
        _budget();
        final targetPath = part.includedFile.path;
        _admit(seeds, targetPath);
        if (!part.includedFile.exists) continue;
        _budget();
        if (part.includedPart == null) {
          _gaps.add('Invalid containing library ${file.path}');
          continue;
        }
        resources.record(targetPath);
        _budget();
        final target = File(targetPath).resolveSymbolicLinksSync();
        _budget();
        _owners
            .putIfAbsent(target, () => {})
            .add(File(file.path).resolveSymbolicLinksSync());
        _budget();
      }
    }
    _budget();
  }

  bool hasUniqueOwner(String target) =>
      _gaps.isEmpty && _owners[target]?.length == 1;

  Future<String?> uniqueOwner(
    String path,
    DriverBasedAnalysisContext context,
  ) async {
    if (_gaps.isNotEmpty) return null;
    final candidates = _owners[File(path).resolveSymbolicLinksSync()];
    if (candidates == null || candidates.length != 1) return null;
    final result = await context.currentSession.getResolvedLibraryContaining(
      path,
    );
    if (result is! ResolvedLibraryResult) return null;
    final selected = File(result.element.firstFragment.source.fullName)
        .resolveSymbolicLinksSync();
    return candidates.single == selected ? selected : null;
  }
}

/// A URI part fixes its owner by compiler URI semantics, unlike a named part.
/// Prove the reciprocal direct-library include in every declared context and
/// deduplicate physical identities; do not trust the first selected owner.
String? dartUriPartOwner(
  String path,
  AnalysisContextCollection collection,
  DartResources resources,
) {
  final owners = <String>{};
  for (final context
      in collection.contexts.cast<DriverBasedAnalysisContext>()) {
    final parsed = context.currentSession.getParsedUnit(path);
    if (parsed is! ParsedUnitResult || parsed.diagnostics.isNotEmpty) {
      return null;
    }
    final kind = context.driver.fsState.getFileForPath(path).kind;
    if (kind is! state.PartOfUriKnownFileKind ||
        kind.includingContainer is! state.LibraryFileKind ||
        !kind.uriFile.exists) {
      return null;
    }
    final owner = kind.uriFile.path;
    final library = context.currentSession.getParsedUnit(owner);
    if (library is! ParsedUnitResult || library.diagnostics.isNotEmpty) {
      return null;
    }
    resources.record(owner);
    owners.add(File(owner).resolveSymbolicLinksSync());
  }
  return owners.length == 1 ? owners.single : null;
}
