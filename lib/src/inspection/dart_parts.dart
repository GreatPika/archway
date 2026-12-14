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

import 'dart_project_format.dart';
import 'dart_context.dart';
import 'dart_resources.dart';

/// Detached membership proof; target resolution remains independently owned.
enum DartPartOwnerCause {
  admissionIncomplete,
  proofUnavailable,
  multipleCandidates,
  noCandidates,
  incompleteDiscovery,
  candidateExhausted,
  timeExhausted,
  reciprocalRejected,
  operationRefused,
}

class DartPartOwnership {
  final String? owner;
  final DartPartOwnerCause? cause;
  final String detail;
  const DartPartOwnership.proven(String this.owner) : cause = null, detail = '';
  const DartPartOwnership.unproven(DartPartOwnerCause this.cause, this.detail)
    : owner = null;

  static const admissionIncomplete = DartPartOwnership.unproven(
    DartPartOwnerCause.admissionIncomplete,
    'Own-project context admission is incomplete.',
  );

  static const reciprocalUnproven = DartPartOwnership.unproven(
    DartPartOwnerCause.reciprocalRejected,
    'The compiler did not establish a compatible reciprocal part include.',
  );

  factory DartPartOwnership.refused(Object error, String operation) =>
      DartPartOwnership.unproven(
        isDartInputReadFailure(error)
            ? DartPartOwnerCause.operationRefused
            : DartPartOwnerCause.proofUnavailable,
        safeDartFailure(error, operation),
      );

  factory DartPartOwnership.listing(DartListingFailure failure) =>
      DartPartOwnership.unproven(
        DartPartOwnerCause.operationRefused,
        '${failure.operation}: ${failure.description}',
      );

  bool get exhausted =>
      cause == DartPartOwnerCause.candidateExhausted ||
      cause == DartPartOwnerCause.timeExhausted;

  List<String> get recoveryHints => [
    if (cause == DartPartOwnerCause.admissionIncomplete) 'Repair the reported unsupported or incomplete project contexts, then rerun inspection.',
    if (cause == DartPartOwnerCause.multipleCandidates ||
        cause == DartPartOwnerCause.noCandidates ||
        cause == DartPartOwnerCause.reciprocalRejected)
      'Make the part declaration and reciprocal includes identify one compatible physical library.',
    if (cause == DartPartOwnerCause.proofUnavailable) 'Check the reported ownership proof and prepared analysis inputs, then rerun inspection.',
    if (cause == DartPartOwnerCause.incompleteDiscovery) 'Repair the reported owner-discovery input or inventory gap, then rerun inspection.',
    if (cause == DartPartOwnerCause.candidateExhausted) 'Reduce or partition the declared owner-discovery inputs, then rerun inspection within the candidate allowance.',
    if (cause == DartPartOwnerCause.operationRefused) 'Restore readable owner-discovery inputs for the reported operation, then rerun inspection.',
    if (cause == DartPartOwnerCause.timeExhausted) 'Reduce or partition the declared owner-discovery work, then rerun inspection within the elapsed-time allowance.',
  ];
}

class _DiscoveryExhausted implements Exception {
  final DartPartOwnership ownership;
  const _DiscoveryExhausted(this.ownership);
  @override
  String toString() => ownership.detail;
}

/// Uniqueness is over each declared context's analyzed files, prepared package
/// library folders, and compiler-reachable fixed point, never the whole disk.
/// This intentionally does not use discoverAvailableFiles (which can suppress
/// inventory errors and skip packages attributed to another context).
// Inventory traversal, compiler reachability and reciprocal owner extraction must
// spend one cumulative budget and share gaps before either uniqueness query runs.
// The phase and traversal methods stay on this index rather than forwarding or
// duplicating its admission, clock, candidate count or failure state.
// ignore: coupling-between-object-classes, number-of-methods, response-for-class, weighted-methods-per-class
class DartParts {
  static const _productionCandidateLimit = 100000;
  static const _elapsedLimit = Duration(seconds: 120);
  final int _candidateLimit;
  final _owners = <String, Set<String>>{};
  DartPartOwnership? _gap;
  final _clock = Stopwatch()..start();
  var _candidateCount = 0;
  String? get exhaustionCause => switch (_gap?.cause) {
    DartPartOwnerCause.candidateExhausted ||
    DartPartOwnerCause.timeExhausted => _gap?.detail,
    _ => null,
  };

  DartParts(
    AnalysisContextCollection collection,
    DartResources resources, {
    Object? candidateLimitOverride,
  }) : _candidateLimit = _resolveCandidateLimit(candidateLimitOverride) {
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
          _gap ??= DartPartOwnership.refused(error, 'Part-owner discovery');
        }
        _budget();
      }
    } on _DiscoveryExhausted catch (error) {
      _gap = error.ownership;
    } finally {
      if (resources.failures.isNotEmpty) {
        _gap ??= DartPartOwnership.listing(resources.failures.first);
      }
    }
  }

  void _recordGap(String detail) {
    _gap ??= DartPartOwnership.unproven(
      DartPartOwnerCause.incompleteDiscovery,
      detail,
    );
  }

  // The optional witness value is internal; later discovery uses only the
  // limit admitted here, never the raw input.
  static int _resolveCandidateLimit(Object? value) {
    return value is int && value >= 1 && value <= _productionCandidateLimit
        ? value
        : _productionCandidateLimit;
  }

  void _budget() {
    if (_clock.elapsed > _elapsedLimit) {
      throw _DiscoveryExhausted(
        DartPartOwnership.unproven(
          DartPartOwnerCause.timeExhausted,
          'Part-owner discovery time budget exhausted (${_elapsedLimit.inSeconds} seconds).',
        ),
      );
    }
  }

  void _admit(Set<String> seeds, String path) {
    _budget();
    if (seeds.contains(path)) return;
    if (_candidateCount >= _candidateLimit) {
      throw _DiscoveryExhausted(
        DartPartOwnership.unproven(
          DartPartOwnerCause.candidateExhausted,
          'Part-owner discovery candidate budget exhausted ($_candidateLimit context-path candidates).',
        ),
      );
    }
    seeds.add(path);
    _candidateCount++;
  }

  void _discover(DriverBasedAnalysisContext context, DartResources resources) {
    final seeds = _inventory(context, resources);
    final visited = _reachable(context, seeds);
    _extractOwners(visited, seeds, resources);
  }

  Set<String> _inventory(
    DriverBasedAnalysisContext context,
    DartResources resources,
  ) {
    final seeds = <String>{};
    final seenFolders = <String>{};
    _budget();
    DartContextInventory(context).walk(
      resources,
      wantsFile: hasDartSourceSuffix,
      onFile: (file) => _admit(seeds, file),
      limits: (
        onPruned: (directory) => _recordGap(
          'Dart Analyzer skipped owner discovery under ${File(directory).uri}.',
        ),
        checkBudget: _budget,
      ),
    );
    _budget();
    for (final folder
        in context.driver.sourceFactory.packageMap?.values ?? <afs.Folder>[]) {
      _budget();
      _inventoryFolder(folder, resources, seeds, seenFolders);
    }
    _budget();
    return seeds;
  }

  void _inventoryFolder(
    afs.Folder folder,
    DartResources resources,
    Set<String> seeds,
    Set<String> seenFolders,
  ) {
    _budget();
    try {
      resources.record(folder.path);
      _budget();
      if (!seenFolders.add(Directory(folder.path).resolveSymbolicLinksSync())) {
        return;
      }
      _budget();
      for (final child in folder.getChildren()) {
        _budget();
        if (child is afs.Folder) {
          _inventoryFolder(child, resources, seeds, seenFolders);
        } else if (child is afs.File && hasDartSourceSuffix(child.path)) {
          _admit(seeds, child.path);
        }
        _budget();
      }
      _budget();
    } on _DiscoveryExhausted {
      rethrow;
    } on Object catch (error) {
      _gap ??= DartPartOwnership.refused(error, 'Package inventory');
    }
  }

  Set<state.FileState> _reachable(
    DriverBasedAnalysisContext context,
    Set<String> seeds,
  ) {
    for (final seed in seeds) {
      _budget();
      context.driver.fsState.getFileForPath(seed);
      _budget();
    }
    final visited = <state.FileState>{};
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
        _inspectReachable(file, context, seeds);
      }
    }
    return visited;
  }

  void _followDirectives(state.DirectiveUris uris, Set<String> seeds) {
    _budget();
    for (final uri in [uris.primary, ...uris.configurations]) {
      _budget();
      if (uri is state.DirectiveUriWithFile) {
        final path = uri.file.path;
        _admit(seeds, path);
        if (!uri.file.exists) {
          _recordGap(
            'Reachable physical owner source is unavailable at ${File(path).uri}.',
          );
        }
        _budget();
      } else {
        // Summary-only sources are not covered by this physical SDK route.
        _recordGap('A reachable owner source has no proven physical file.');
      }
    }
    _budget();
  }

  void _inspectReachable(
    state.FileState file,
    DriverBasedAnalysisContext context,
    Set<String> seeds,
  ) {
    if (!file.exists) {
      _recordGap(
        'Discovered physical owner source is unavailable at ${File(file.path).uri}.',
      );
      return;
    }
    _budget();
    final parsed = context.currentSession.getParsedUnit(file.path);
    _budget();
    if (parsed is! ParsedUnitResult || parsed.diagnostics.isNotEmpty) {
      _recordGap('Owner discovery could not parse ${File(file.path).uri}.');
    }
    final kind = file.kind;
    _budget();
    for (final directive in kind.libraryImports) {
      _budget();
      _followDirectives(directive.uris, seeds);
    }
    for (final directive in kind.libraryExports) {
      _budget();
      _followDirectives(directive.uris, seeds);
    }
    for (final directive in kind.partIncludes) {
      _budget();
      _followDirectives(directive.uris, seeds);
    }
    _budget();
  }

  void _extractOwners(
    Set<state.FileState> visited,
    Set<String> seeds,
    DartResources resources,
  ) {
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
          _recordGap(
            'Reciprocal inclusion is not established for ${File(file.path).uri}.',
          );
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

  bool hasUniqueOwner(String target) => ownership(target).owner != null;

  DartPartOwnership ownership(String target) {
    final gap = _gap;
    if (gap != null) return gap;
    final candidates = _owners[target];
    if (candidates == null || candidates.isEmpty) {
      return const DartPartOwnership.unproven(
        DartPartOwnerCause.noCandidates,
        'Complete owner discovery found no compatible reciprocal library.',
      );
    }
    if (candidates.length != 1) {
      return DartPartOwnership.unproven(
        DartPartOwnerCause.multipleCandidates,
        'Multiple compatible physical owners were discovered (${candidates.length}).',
      );
    }
    return DartPartOwnership.proven(candidates.single);
  }

  Future<DartPartOwnership> uniqueOwner(
    String path,
    DriverBasedAnalysisContext context,
  ) async {
    if (_gap != null) return ownership(path);
    final proof = ownership(File(path).resolveSymbolicLinksSync());
    if (proof.owner == null) return proof;
    final result = await context.currentSession.getResolvedLibraryContaining(
      path,
    );
    if (result is! ResolvedLibraryResult) {
      return DartPartOwnership.unproven(
        DartPartOwnerCause.proofUnavailable,
        'The resolved-library response did not prove a containing library (${result.runtimeType}).',
      );
    }
    final selected = File(result.element.firstFragment.source.fullName)
        .resolveSymbolicLinksSync();
    return proof.owner == selected
        ? proof
        : const DartPartOwnership.unproven(
            DartPartOwnerCause.reciprocalRejected,
            'The resolved containing library disagrees with the discovered compatible owner.',
          );
  }
}

/// A URI part fixes its owner by compiler URI semantics, unlike a named part.
/// Prove the reciprocal direct-library include in every declared context and
/// deduplicate physical identities; do not trust the first selected owner.
// Keep native parse, kind, reciprocal and physical checks in their original
// short-circuit order; each returned failure describes that exact boundary.
// Splitting the loop would obscure the all-context uniqueness requirement.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity
DartPartOwnership dartUriPartOwner(
  String path,
  AnalysisContextCollection collection,
  DartResources resources,
) {
  final owners = <String>{};
  for (final context
      in collection.contexts.cast<DriverBasedAnalysisContext>()) {
    final parsed = context.currentSession.getParsedUnit(path);
    if (parsed is! ParsedUnitResult || parsed.diagnostics.isNotEmpty) {
      return DartPartOwnership.unproven(
        DartPartOwnerCause.incompleteDiscovery,
        'The URI part could not be parsed at ${File(path).uri}.',
      );
    }
    final kind = context.driver.fsState.getFileForPath(path).kind;
    if (kind is! state.PartOfUriKnownFileKind) {
      return const DartPartOwnership.unproven(
        DartPartOwnerCause.proofUnavailable,
        'The compiler did not establish a physical URI owner.',
      );
    }
    if (kind.includingContainer is! state.LibraryFileKind) {
      return const DartPartOwnership.unproven(
        DartPartOwnerCause.reciprocalRejected,
        'The URI part has no reciprocal direct-library include.',
      );
    }
    if (!kind.uriFile.exists) {
      return DartPartOwnership.unproven(
        DartPartOwnerCause.reciprocalRejected,
        'The compiler-referenced physical owner is absent at ${File(kind.uriFile.path).uri}.',
      );
    }
    final owner = kind.uriFile.path;
    final library = context.currentSession.getParsedUnit(owner);
    if (library is! ParsedUnitResult || library.diagnostics.isNotEmpty) {
      return DartPartOwnership.unproven(
        DartPartOwnerCause.incompleteDiscovery,
        'The reciprocal URI owner could not be parsed at ${File(owner).uri}.',
      );
    }
    resources.record(owner);
    owners.add(File(owner).resolveSymbolicLinksSync());
  }
  if (owners.length == 1) return DartPartOwnership.proven(owners.single);
  if (owners.isEmpty) {
    return const DartPartOwnership.unproven(
      DartPartOwnerCause.noCandidates,
      'No declared context established a compatible URI owner.',
    );
  }
  return DartPartOwnership.unproven(
    DartPartOwnerCause.multipleCandidates,
    'Multiple compatible physical owners were discovered (${owners.length}).',
  );
}
