import 'dart:collection';

import 'package:path/path.dart' as p;

import '../plan/policy_definition.dart';
import '../plan/repository_path.dart';
import 'input_observation.dart';

/// Frozen lexical paths admitted independently of compiler membership.
final class CanonicalCorpus {
  final List<String> files;
  Map<String, List<String>>? _selections;
  final List<String> completedScopes;
  final List<String> sourceGaps;
  final List<String> prunedSourceDirectories;
  final Map<String, PackageSearchEvidence> packageSearches;
  final bool traversalCancelled;
  CanonicalCorpus._(
    this.files,
    this.completedScopes,
    this.sourceGaps,
    this.prunedSourceDirectories,
    this.packageSearches,
    this.traversalCancelled,
  );

  /// Trusts Stage A admission; classification remains request-specific.
  factory CanonicalCorpus.fromAdmitted(
    Set<String> admitted, {
    Iterable<String> completedScopes = const [],
    Iterable<String> sourceGaps = const [],
    Iterable<String> prunedSourceDirectories = const [],
    Map<String, PackageSearchEvidence> packageSearches = const {},
    bool traversalCancelled = false,
  }) {
    final files = admitted.toList()..sort(comparePlanText);
    return CanonicalCorpus._(
      UnmodifiableListView(files),
      List.unmodifiable(completedScopes),
      List.unmodifiable(sourceGaps),
      List.unmodifiable(prunedSourceDirectories),
      Map.unmodifiable(packageSearches),
      traversalCancelled,
    );
  }

  List<String> _forAdapter(String adapter) {
    final selections = _selections ??= <String, List<String>>{};
    return selections.putIfAbsent(adapter, () {
      if (files.every((file) => sourceLanguage(file) == adapter)) {
        return files;
      }
      return UnmodifiableListView(
        files.where((file) => sourceLanguage(file) == adapter).toList(),
      );
    });
  }
}

/// Compact immutable projection of actual bounded native work, never a registry.
class PackageSearchEvidence {
  final Map<String, DiscoveredPackage> packages;
  final List<String> completedScopes;
  final List<String> gaps;
  final List<String> prunedDirectories;
  PackageSearchEvidence(
    Map<String, DiscoveredPackage> packages,
    List<String> completedScopes,
    Iterable<String> gaps, {
    Iterable<String> prunedDirectories = const [],
  }) : packages = Map.unmodifiable(packages),
       completedScopes = List.unmodifiable(completedScopes),
       gaps = List.unmodifiable(gaps),
       prunedDirectories = List.unmodifiable(prunedDirectories);
}

class DiscoveredPackage {
  final bool mainFile;
  final bool mainInSearch;
  final String? mainPath;
  final Map<String, SourceRootFact> sourceRoots;
  bool get isCandidate =>
      mainFile &&
      mainInSearch &&
      sourceRoots.values.any(
        (fact) => fact.inSearch && fact.endpoint && fact.kind != 'absent',
      );
  DiscoveredPackage(
    this.mainFile,
    Map<String, SourceRootFact> sourceRoots, {
    required this.mainInSearch,
    this.mainPath,
  }) : sourceRoots = Map.unmodifiable(sourceRoots);
}

class SourceRootFact {
  final String path;
  final String kind;
  final String? canonical;
  final bool endpoint;
  final bool inSearch;
  const SourceRootFact(
    this.path,
    this.kind, {
    this.canonical,
    this.endpoint = true,
    this.inSearch = false,
  });

  /// Compare acquired native canonical facets without spelling repair or I/O.
  bool withinCanonicalDirectory(String directory) {
    final native = canonical;
    return native != null &&
        (native == directory || p.isWithin(directory, native));
  }
}

/// Invocation-local immutable relation; compiler context membership stays separate.
class PackageMembershipEvidence {
  final List<MembershipFileFact> files;
  final List<PackageMembershipFact> packages;
  PackageMembershipEvidence(
    List<MembershipFileFact> files,
    List<PackageMembershipFact> packages,
  ) : files = List.unmodifiable(files),
      packages = List.unmodifiable(packages);
}

class MembershipRootFact {
  final PackageDiscoveryProfile profile;
  final PackageDependencyBinding binding;
  final String sourceRoot;
  final SourceRootFact? source;
  final PackageDeclarationRoot? nativePackage;
  final String path;
  final bool available;
  const MembershipRootFact(
    this.profile,
    this.binding,
    this.sourceRoot,
    this.source,
    this.nativePackage,
    this.path,
    this.available,
  );
}

class MembershipFileFact {
  final PackageDiscoveryProfile profile;
  final Ownership ownership;
  final List<MembershipRootFact> roots;
  final List<MembershipRootFact> unfinishedRoots;
  final bool sourceAvailable;
  bool get unique =>
      sourceAvailable && roots.length == 1 && unfinishedRoots.isEmpty;
  MembershipFileFact(
    this.profile,
    this.ownership,
    List<MembershipRootFact> roots,
    List<MembershipRootFact> unfinishedRoots,
    this.sourceAvailable,
  ) : roots = List.unmodifiable(roots),
      unfinishedRoots = List.unmodifiable(unfinishedRoots);
}

/// Qualified native identity, independent of manifest syntax or compiler contexts.
/// This compact immutable projection is built once per package for rendering;
/// native syntax facets remain separate on the original root facts.
class PackageIdentityFact {
  final String canonicalDirectory;
  final String? name;
  final String? canonicalManifest;
  final String nameStatus;
  const PackageIdentityFact(
    this.canonicalDirectory,
    this.name,
    this.nameStatus, {
    this.canonicalManifest,
  });
  String? get qualifiedName => nameStatus == 'valid' ? name : null;
}

class PackageMembershipFact {
  final PackageDiscoveryProfile profile;
  final PackageDependencyBinding binding;
  final List<MembershipRootFact> roots;
  final List<MembershipFileFact> files;
  final bool complete;
  final Set<String> owners;
  final PackageIdentityFact? identity;

  /// A unique actual member proves presence even when another domain is unfinished.
  bool? hasCurrentOwner(String owner) => owners.contains(owner)
      ? true
      : complete
      ? false
      : null;

  PackageMembershipFact(
    this.profile,
    this.binding,
    List<MembershipRootFact> roots,
    List<MembershipFileFact> files,
    bool complete, {
    this.identity,
  }) : roots = List.unmodifiable(roots),
       files = List.unmodifiable(files),
       complete = complete && files.every((file) => file.unique),
       owners = Set.unmodifiable({
         for (final file in files)
           if (file.ownership.ownerId case final owner? when file.unique) owner,
       });
}

/// Sole rendered declaration authority, retaining original immutable policy rows.
class RenderedFilePlacement {
  final PackageMembershipFact? package;
  final PackageDiscoveryProfile profile;
  final FilePlacementGroup group;
  final FilePlacementRule original;
  final PlacementAddressResult address;
  String? get effectiveAddress => address.value;
  const RenderedFilePlacement(
    this.profile,
    this.package,
    this.group,
    this.original,
    this.address,
  );
}

class FilePlacementEvidence {
  final List<RenderedFilePlacement> declarations;
  final List<FilePlacementFact> files;

  /// Selected rows whose current candidates lack unique native membership.
  /// References reuse this invocation's declarations and never prove presence.
  final Set<RenderedFilePlacement> occupancyBlockers;
  FilePlacementEvidence(
    List<RenderedFilePlacement> declarations,
    List<FilePlacementFact> files, {
    Set<RenderedFilePlacement> occupancyBlockers = const {},
  }) : declarations = List.unmodifiable(declarations),
       files = List.unmodifiable(files),
       occupancyBlockers = Set.unmodifiable(occupancyBlockers);
}

/// Current files reference the rendered authority and the sole membership row.
class FilePlacementFact {
  final FilePlacementGroup group;
  final MembershipFileFact file;
  final MembershipRootFact root;
  final List<RenderedFilePlacement> renderedMatches;

  /// Pending rows that can be the unique owner-correct selection for some name.
  final List<RenderedFilePlacement> unavailable;
  final RenderedFilePlacement? nameDependency;
  List<FilePlacementRule> get matches =>
      List.unmodifiable(renderedMatches.map((row) => row.original));

  bool get _knownOwnerMatch =>
      renderedMatches.length == 1 &&
      renderedMatches.single.original.owner.id == file.ownership.ownerId;

  bool get unique => nameDependency == null && _knownOwnerMatch;

  bool get dependsOnName => nameDependency != null;

  /// Rows that can be selected with the available placement and name evidence.
  Iterable<RenderedFilePlacement> get possibleMatches sync* {
    if (_knownOwnerMatch) yield renderedMatches.single;
    yield* unavailable;
  }

  bool get special => unique && renderedMatches.single.original.special;
  FilePlacementFact(
    this.group,
    this.file,
    this.root,
    List<RenderedFilePlacement> matches,
    List<RenderedFilePlacement> unavailable, {
    this.nameDependency,
  }) : renderedMatches = List.unmodifiable(matches),
       unavailable = List.unmodifiable(unavailable);
}

/// Owned by Inspection; adapters receive the complete relevant corpus.
class ProjectRequest {
  final RepositorySelection selection;
  final PlanProject project;
  final List<String> expectedFiles;
  final List<PackageDependencySelection> selectedDependencies;
  final Set<String> structuralPackageRoots;
  final Set<String> mainPresenceRoots;
  final Set<String> mainNameRoots;
  final Set<String> entryFileKeys;
  ProjectRequest(
    this.selection,
    this.project,
    CanonicalCorpus corpus, {
    List<PackageDependencySelection> selectedDependencies = const [],
    Set<String> structuralPackageRoots = const {},
    Set<String> mainPresenceRoots = const {},
    Set<String> mainNameRoots = const {},
    this.entryFileKeys = const {},
  }) : expectedFiles = corpus._forAdapter(project.adapter),
       selectedDependencies = List.unmodifiable(selectedDependencies),
       structuralPackageRoots = Set.unmodifiable(structuralPackageRoots),
       mainPresenceRoots = Set.unmodifiable(mainPresenceRoots),
       mainNameRoots = Set.unmodifiable(mainNameRoots);
}

/// The primary declaration membership tree: binding root, native collection,
/// then exact name. Repeated occurrences retain their actual file and order.
typedef PackageDeclarationIndex = Map<String, PackageDeclarationRoot>;

class PackageDependencyOccurrence {
  final String path;
  final DeclarationPathDetail? detail;
  final bool main;
  const PackageDependencyOccurrence(this.path, {this.detail, this.main = true});
}

/// Compact factual path proof. Native acquisition never decides permission.
class DeclarationPathDetail {
  final String stage;
  final String status;
  final List<(String, String)> targets;
  final ({String canonical, String? path})? manifest;
  final String? entry;
  final bool rootCandidatesComplete;
  DeclarationPathDetail(
    this.stage,
    this.status, {
    List<(String, String)> targets = const [],
    this.manifest,
    this.entry,
    this.rootCandidatesComplete = true,
  }) : targets = List.unmodifiable(targets);
}

/// Completed main enumeration alone proves absence. Diagnostics are independent:
/// invalid Pub keys cannot equal an accepted required ASCII name.
class PackageDeclarationCollection {
  final Map<String, List<PackageDependencyOccurrence>> names;
  final bool mainNamesComplete;
  final bool mainSourceNamesComplete;
  final bool selectedForDeclarations;
  PackageDeclarationCollection(
    Map<String, List<PackageDependencyOccurrence>> names, {
    required this.mainNamesComplete,
    bool? mainSourceNamesComplete,
    this.selectedForDeclarations = true,
  }) : mainSourceNamesComplete = mainSourceNamesComplete ?? mainNamesComplete,
       names = Map.unmodifiable({
         for (final entry in names.entries)
           entry.key: List<PackageDependencyOccurrence>.unmodifiable(
             entry.value,
           ),
       });
}

/// MAIN identity belongs to its logical root, independently of YAML validity.
class PackageDeclarationRoot {
  final Map<String, PackageDeclarationCollection> collections;
  final ({String canonical, String? path})? mainManifest;
  final PackageMainFact? mainFact;
  final String? mainPath;
  final List<PackageDeclarationCollection>? mainPresence;
  final String? canonicalDirectory;
  // Original acquisition reason survives document faults; structural facts
  // alone cannot establish a declaration source/physical-role obligation.
  final bool selectedForDeclarations;
  PackageDeclarationRoot(
    Map<String, PackageDeclarationCollection> collections, {
    this.mainManifest,
    this.mainFact,
    this.mainPath,
    List<PackageDeclarationCollection>? mainPresence,
    this.canonicalDirectory,
    this.selectedForDeclarations = true,
  }) : collections = Map.unmodifiable(collections),
       mainPresence = mainPresence == null
           ? null
           : List.unmodifiable(mainPresence);

  /// Look up selected names in the primary collection index without a flat copy.
  Iterable<PackageDependencyOccurrence> occurrencesOf(String name) =>
      collections.values.expand(
        (collection) =>
            collection.names[name] ?? const <PackageDependencyOccurrence>[],
      );

  /// Native acquisition selects the MAIN collection view; no filename inference.
  ({bool present, bool complete}) mainNamePresence(String name) => (
    present:
        mainPresence?.any(
          (collection) =>
              collection.names[name]?.any((occurrence) => occurrence.main) ??
              false,
        ) ??
        false,
    complete:
        mainPresence?.every(
          (collection) => collection.mainSourceNamesComplete,
        ) ??
        false,
  );
}

/// Compact strict MAIN facts; unavailable acquisition never proves invalidity.
class PackageMainFact {
  final String documentStatus;
  final String? name;
  final String nameStatus;
  const PackageMainFact(this.documentStatus, this.name, this.nameStatus);
  String? get qualifiedName => nameStatus == 'valid' ? name : null;
}

/// One actual append. Equality of directive evidence belongs to Assessment,
/// not to the identity of an individual acquisition.
final class DirectDependencyFact {
  final String contextId;
  final String source;
  final DirectSpan span;
  final DirectDirectiveKind kind;
  final String specifier;
  final bool typeOnly;
  final DirectTarget target;

  DirectDependencyFact({
    required this.contextId,
    required this.source,
    required this.span,
    required this.kind,
    required this.specifier,
    required this.typeOnly,
    required this.target,
  });
}

enum DirectDirectiveKind {
  importDirective('import'),
  exportDirective('export'),
  part('part'),
  partOf('part_of');

  const DirectDirectiveKind(this.wireName);
  final String wireName;
}

typedef DirectSpan = ({
  int startLine,
  int startColumn,
  int endLine,
  int endColumn,
});

/// A span has no independent path; its wire path is the directive source.
Map<String, Object?> directRangeWire(String source, DirectSpan span) => {
  'path': source,
  'start': {'line': span.startLine, 'column': span.startColumn},
  'end': {'line': span.endLine, 'column': span.endColumn},
};

sealed class DirectTarget {
  const DirectTarget();
}

final class DirectLocalTarget extends DirectTarget {
  final String canonicalFileUri;
  final String? path;
  final String? viaPath;

  const DirectLocalTarget({
    required this.canonicalFileUri,
    required this.path,
    required this.viaPath,
  });
}

enum DirectNamedTargetKind { external, builtin }

final class DirectNamedTarget extends DirectTarget {
  final DirectNamedTargetKind kind;
  final String identity;

  final String dependencyKey;
  final String? entryFile;

  const DirectNamedTarget(
    this.kind,
    this.identity,
    this.dependencyKey, {
    this.entryFile,
  });
}

final class DirectUnresolvedTarget extends DirectTarget {
  const DirectUnresolvedTarget();
}

typedef DartOperand = ({int locus, int ordinal, DirectDependencyFact fact});

enum WorkCoverage { notAttempted, failed, partial, complete }

/// One compiler-proved positive. Identity never changes after admission;
/// acquisition records only the work actually performed on this same cell.
class SourceCell {
  final String file;
  final String contextId;
  WorkCoverage coverage = WorkCoverage.notAttempted;
  List<DartOperand>? _operands;
  // Ordinary cells have no recorder, so attribution is a no-op. Repeated
  // recorders are consumed only at terminal F, after extraction and retirement.
  void recordOperand(DirectDependencyFact fact, int locus, int ordinal) =>
      _operands?.add((fact: fact, locus: locus, ordinal: ordinal));
  List<DartOperand> takeOperands() {
    final result = _operands ?? const <DartOperand>[];
    _operands = null;
    return result;
  }

  SourceCell(this.file, this.contextId);
}

/// An atomic admission: descriptor and every membership are published together.
/// No compiler object crosses this compiler-neutral evidence boundary.
class ContextAdmission {
  final String contextId;
  final Map<String, Object?> descriptor;
  final List<SourceCell> cells;
  final List<String> nonmembers;
  ContextAdmission(
    this.contextId,
    Map<String, Object?> descriptor,
    List<SourceCell> cells,
    List<String> nonmembers,
  ) : descriptor = Map.unmodifiable({
        for (final entry in descriptor.entries)
          entry.key: entry.value is List<Object?>
              ? List<Object?>.unmodifiable(entry.value as List<Object?>)
              : entry.value,
      }),
      cells = List.unmodifiable(cells),
      nonmembers = List.unmodifiable(nonmembers);
}

/// Frozen factual admission, followed by independently recorded acquisition.
// Admission reconciliation, immutable membership indexes and repeated-cell
// attribution share one lifetime and retain the same original eligible cells.
// ignore: number-of-methods
class ProjectEvidence {
  final ProjectRequest request;
  late final bool discoveryComplete;
  final List<ContextAdmission> admission;
  late final Map<String, List<SourceCell>> _byFile;
  late final List<Map<String, Object?>> _contexts;
  late final Map<String, List<String>> _candidates;
  late final Set<String> _quarantined;
  late List<List<SourceCell>> _repeatedGroups;
  final List<DirectDependencyFact> facts = [];
  final PackageDeclarationIndex declarations;
  final List<InputObservation> observations;
  // Native B/E owns this read-only live projection until handles retire. F
  // consumes only eager original-route facts; later acquisition is not lost.
  final Iterable<SelectedPackageMain> selectedMains;
  final List<Map<String, Object?>> unknowns = [];
  final List<Map<String, Object?>> toolErrors;
  ProjectEvidence(
    this.request,
    List<ContextAdmission> admission,
    this.observations,
    this.toolErrors, {
    required bool discoveryComplete,
    PackageDeclarationIndex declarations = const {},
    this.selectedMains = const [],
  }) : declarations = Map.unmodifiable(declarations),
       admission = List.unmodifiable(admission) {
    _admitContexts(discoveryComplete);
    _indexMemberships();
    _attributeRepeatedCells();
  }

  // Descriptor collisions dominate membership gaps for each full context ID.
  // This single pass keeps discovery sticky and emits exactly one diagnostic per ID.
  // ignore: halstead-volume
  void _admitContexts(bool admissionComplete) {
    final unique = <String, ContextAdmission>{};
    final gaps = <String>{};
    final collisions = <String>{};
    for (final context in admission) {
      final first = unique.putIfAbsent(context.contextId, () => context);
      if (!_equalValues(first.descriptor, context.descriptor)) {
        collisions.add(context.contextId);
      }
      if (!_equalValues(
        first.cells.map((c) => c.file).toList(),
        context.cells.map((c) => c.file).toList(),
      )) {
        gaps.add(context.contextId);
      }
    }
    _quarantined = Set.unmodifiable(collisions);
    gaps.addAll(collisions);
    discoveryComplete = admissionComplete && gaps.isEmpty;
    for (final id in gaps.toList()..sort(comparePlanText)) {
      unknowns.add({
        'code': 'ANALYSIS_CONTEXT_DISCOVERY_FAILED',
        'message': collisions.contains(id)
            ? 'Dart context $id has conflicting admitted descriptors.'
            : 'Dart context $id has inconsistent admitted membership.',
      });
    }
    _contexts = _contextRows(unique.values.where(isEligible));
  }

  void _indexMemberships() {
    final index = <String, List<SourceCell>>{};
    for (final cell in cells) {
      index.putIfAbsent(cell.file, () => []).add(cell);
    }
    _candidates = Map.unmodifiable({
      for (final entry in index.entries)
        entry.key: List<String>.unmodifiable(
          entry.value.map((cell) => cell.contextId).toSet(),
        ),
    });
    _byFile = Map.unmodifiable({
      for (final entry in index.entries)
        entry.key: List<SourceCell>.unmodifiable(entry.value),
    });
  }

  void _attributeRepeatedCells() {
    final groups = <(String, String), List<SourceCell>>{};
    for (final cell in cells) {
      groups.putIfAbsent((cell.contextId, cell.file), () => []).add(cell);
    }
    _repeatedGroups = List.unmodifiable([
      for (final group in groups.values)
        if (group.length > 1) List<SourceCell>.unmodifiable(group),
    ]);
    for (final group in _repeatedGroups) {
      for (final cell in group) {
        cell._operands = [];
      }
    }
  }

  /// Terminal Assessment consumes or discards attribution once, before G.
  List<List<SourceCell>> takeRepeatedGroups() {
    final groups = _repeatedGroups;
    _repeatedGroups = const [];
    return groups;
  }

  Iterable<SourceCell> get cells =>
      admission.where(isEligible).expand((context) => context.cells);
  bool isEligible(ContextAdmission context) =>
      !_quarantined.contains(context.contextId);
  Iterable<SourceCell> memberships(String file) =>
      _byFile[file] ?? const <SourceCell>[];
  Iterable<String> candidates(String file) =>
      _candidates[file] ?? const <String>[];
  List<Map<String, Object?>> get contexts => _contexts;
  String get status {
    if (discoveryComplete &&
        toolErrors.isEmpty &&
        unknowns.isEmpty &&
        cells.every((cell) => cell.coverage == WorkCoverage.complete)) {
      return 'complete';
    }
    if (admission.isNotEmpty || discoveryComplete) return 'partial';
    return 'failed';
  }
}

List<Map<String, Object?>> _contextRows(Iterable<ContextAdmission> contexts) {
  return List<Map<String, Object?>>.unmodifiable(
    <Map<String, Object?>>[
      for (final context in contexts)
        Map<String, Object?>.unmodifiable({
          'context_id': context.contextId,
          'descriptor': context.descriptor,
        }),
    ]..sort(
      (a, b) =>
          comparePlanText(a['context_id'] as String, b['context_id'] as String),
    ),
  );
}

const _sourceLanguages = {'.dart': 'dart'};

Iterable<String> get sourceFileExtensions => _sourceLanguages.keys;

String? sourceLanguage(String file) => _sourceLanguages[p.extension(file)];

/// A suffix and a recognized extension must agree over their common ending.
/// This is a possibility check for unread source domains, not file admission.
bool sourceSuffixMayMatch(String suffix) => _sourceLanguages.keys.any(
  (extension) => suffix.endsWith(extension) || extension.endsWith(suffix),
);

// Frozen canonical descriptor fields and ordered corpus projections contain
// only scalar values, lists and maps, never a compiler or provider capability.
bool _equalValues(Object? a, Object? b) {
  if (a is List<Object?> && b is List<Object?>) {
    return a.length == b.length &&
        Iterable<int>.generate(a.length).every((i) => _equalValues(a[i], b[i]));
  }
  if (a is Map<String, Object?> && b is Map<String, Object?>) {
    return a.length == b.length &&
        a.keys.every((k) => b.containsKey(k) && _equalValues(a[k], b[k]));
  }
  return a == b;
}

// An observed inventory/route can qualify every descendant of its native path.
// Scope and owns retain exact/prefix semantics in their own admission checks.
bool sourceDomainsOverlap(String left, String right) {
  String prefix(String path) => path.endsWith('/') ? path : '$path/';
  return left == './' ||
      right == './' ||
      left == right ||
      prefix(left).startsWith(prefix(right)) ||
      prefix(right).startsWith(prefix(left));
}

/// Exact assertion result references its original row and sole acquired proof.
class RequiredFileFact {
  final RequiredFileObligation rule;
  final PlacementAddressResult address;
  final bool? active;
  final PackageDeclarationRoot? nameSource;
  const RequiredFileFact(
    this.rule,
    this.address,
    this.active, {
    this.nameSource,
  });
}
