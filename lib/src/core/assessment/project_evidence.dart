import 'dart:collection';

import 'package:path/path.dart' as p;

import '../plan/policy_definition.dart';
import '../plan/project_format.dart';
import '../plan/repository_path.dart';
import 'input_observation.dart';

/// Frozen lexical paths admitted independently of compiler membership.
final class CanonicalCorpus {
  final List<String> files;
  final _CorpusMembership _membership;
  final List<String> completedScopes;
  final List<String> sourceGaps;
  // Only actual selected-source failures, keyed by the same NFC source gap.
  // Search-only work contributes no source refusal or synthetic observation.
  final Map<String, InputRefusal> sourceRefusals;
  final List<String> prunedSourceDirectories;
  final Map<String, PackageSearchEvidence> packageSearches;
  final bool traversalCancelled;
  CanonicalCorpus._(
    this.files,
    this.completedScopes,
    this.sourceGaps,
    this.sourceRefusals,
    this.prunedSourceDirectories,
    this.packageSearches,
    this.traversalCancelled,
  ) : _membership = _CorpusMembership(files);

  /// Freezes Stage A's admitted paths for every same-format consumer.
  factory CanonicalCorpus.fromAdmitted(
    Set<String> admitted, {
    Iterable<String> completedScopes = const [],
    Iterable<String> sourceGaps = const [],
    Map<String, InputRefusal> sourceRefusals = const {},
    Iterable<String> prunedSourceDirectories = const [],
    Map<String, PackageSearchEvidence> packageSearches = const {},
    bool traversalCancelled = false,
  }) {
    final files = admitted.toList()..sort(comparePlanText);
    return CanonicalCorpus._(
      UnmodifiableListView(files),
      List.unmodifiable(completedScopes),
      List.unmodifiable(sourceGaps),
      sourceRefusals.isEmpty ? const {} : Map.unmodifiable(sourceRefusals),
      List.unmodifiable(prunedSourceDirectories),
      Map.unmodifiable(packageSearches),
      traversalCancelled,
    );
  }

  /// Partitions the sorted corpus once, sharing each format's immutable list.
  Map<ProjectFormat, ProjectSourceView> sourceViews(
    Iterable<ProjectFormat> formats,
  ) {
    final active = formats.toSet();
    if (active.length == 1) {
      return Map.unmodifiable({
        active.single: ProjectSourceView._(files, active.single, _membership),
      });
    }
    final buckets = {for (final format in active) format: <String>[]};
    final byExtension = {
      for (final entry in buckets.entries)
        for (final extension in entry.key.sourceExtensions)
          extension: entry.value,
    };
    for (final file in files) {
      byExtension[p.extension(file)]?.add(file);
    }
    return Map.unmodifiable({
      for (final entry in buckets.entries)
        entry.key: ProjectSourceView._(
          UnmodifiableListView(entry.value),
          entry.key,
          _membership,
        ),
    });
  }
}

// Every view shares one index, built only when source membership is queried.
// No view retains the frozen corpus's other metadata.
final class _CorpusMembership {
  final List<String> _files;
  late final Set<String> paths = Set.unmodifiable(_files);

  _CorpusMembership(this._files);
}

/// Read-only source domain shared by projects of one active format.
final class ProjectSourceView {
  final List<String> files;
  final ProjectFormat _format;
  final _CorpusMembership _membership;

  ProjectSourceView._(this.files, this._format, this._membership);

  bool contains(String file) =>
      _format.isSourcePath(file) && _membership.paths.contains(file);
}

/// Compact immutable projection of actual bounded native work, never a registry.
class PackageSearchEvidence {
  final Map<String, DiscoveredPackage> packages;
  final List<String> completedScopes;
  final List<String> gaps;
  final List<String> prunedDirectories;
  // Keys retain native spelling; several refusals may share one NFC domain.
  final Map<String, InputRefusal> refusals;
  // Cache immutable exact NFC groups once over the immutable native map.
  // File/directory gap keys stay distinct; consumers decide scope overlap.
  late final Map<String, List<InputRefusal>> logicalRefusals = _groupRefusals();
  PackageSearchEvidence(
    Map<String, DiscoveredPackage> packages,
    List<String> completedScopes,
    Iterable<String> gaps, {
    Iterable<String> prunedDirectories = const [],
    Map<String, InputRefusal> refusals = const {},
  }) : refusals = Map.unmodifiable(refusals),
       packages = Map.unmodifiable(packages),
       completedScopes = List.unmodifiable(completedScopes),
       gaps = List.unmodifiable(gaps),
       prunedDirectories = List.unmodifiable(prunedDirectories);

  Map<String, List<InputRefusal>> _groupRefusals() {
    final grouped = <String, List<InputRefusal>>{};
    final nativeGaps = refusals.keys.toList()..sort(comparePlanText);
    for (final gap in nativeGaps) {
      (grouped[normalizeRepositoryNfcSpelling(gap)] ??= []).add(refusals[gap]!);
    }
    return Map.unmodifiable({
      for (final entry in grouped.entries)
        entry.key: List<InputRefusal>.unmodifiable(entry.value),
    });
  }
}

class DiscoveredPackage {
  final bool mainFile;
  final bool mainInSearch;
  final String? mainPath;
  final Map<String, SourceRootFact> sourceRoots;
  // Refused demands carry no kind or absence proof; sourceRoots owns known facts.
  final Map<String, InputRefusal> sourceRootRefusals;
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
    Map<String, InputRefusal> sourceRootRefusals = const {},
  }) : sourceRoots = Map.unmodifiable(sourceRoots),
       sourceRootRefusals = Map.unmodifiable(sourceRootRefusals);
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

/// Owned by Inspection; adapters receive the complete relevant corpus.
class ProjectRequest {
  final String adapterLabel;
  final String repeatedEvidenceCode;
  final String contextDescriptorRecovery;
  final String contextMembershipRecovery;
  final RepositorySelection selection;
  final PlanProject project;
  final List<String> expectedFiles;
  final ProjectSourceView _sources;
  final List<PackageDeclarationDemand> declarationDemands;
  final String? option;
  final Set<String> entryFileKeys;
  ProjectRequest(
    this.selection,
    this.project,
    ProjectSourceView sources, {
    required this.adapterLabel,
    required this.repeatedEvidenceCode,
    required this.contextDescriptorRecovery,
    required this.contextMembershipRecovery,
    List<PackageDependencySelection> selectedDependencies = const [],
    Set<String> structuralPackageRoots = const {},
    Set<String> mainPresenceRoots = const {},
    Set<String> mainNameRoots = const {},
    this.option,
    this.entryFileKeys = const {},
  }) : expectedFiles = sources.files,
       _sources = sources,
       declarationDemands = _combineDeclarationDemands(
         selectedDependencies,
         structuralPackageRoots,
         mainPresenceRoots,
         mainNameRoots,
       );

  bool admitsSource(String file) => _sources.contains(file);
}

/// One ordered root request, retaining independent reasons for acquisition.
typedef PackageDeclarationDemand = ({
  PackageDependencySelection selection,
  bool structural,
  bool mainPresence,
});

List<PackageDeclarationDemand> _combineDeclarationDemands(
  List<PackageDependencySelection> selections,
  Set<String> structuralRoots,
  Set<String> presenceRoots,
  Set<String> nameRoots,
) {
  final selected = {
    for (final selection in selections) selection.root: selection,
  };
  for (final roots in [structuralRoots, presenceRoots, nameRoots]) {
    for (final root in roots) {
      selected.putIfAbsent(
        root,
        () => (root: root, sections: const {}, constraints: const {}),
      );
    }
  }
  return List.unmodifiable([
    for (final selection in selected.values)
      (
        selection: selection,
        structural: structuralRoots.contains(selection.root),
        mainPresence: presenceRoots.contains(selection.root),
      ),
  ]);
}

/// The primary declaration membership tree: binding root, native collection,
/// then exact name. Repeated occurrences retain their actual file and order.
typedef PackageDeclarationIndex = Map<String, PackageDeclarationRoot>;

/// Detached occurrences remain mutable only until all path demands resolve.
class DeclarationRootBuilder {
  final sourceCollections =
      <Map<String, Map<String, List<PackageDependencyOccurrence>>>>[];
  Set<String> mainNamesComplete = const {};
  Set<String> mainSourceNamesComplete = const {};
  Set<String> selectedSections = const {};
  Iterable<String>? mainPresenceSections;
  String? mainPath;
  ({String canonical, String? path})? mainManifest;
  PackageMainFact? mainFact;
  String? canonicalDirectory;
  bool selectedForDeclarations = false;

  // Freeze one primary index and reference its objects from the MAIN view.
  // ignore: halstead-volume
  PackageDeclarationRoot freeze() {
    final collections =
        <String, Map<String, List<PackageDependencyOccurrence>>>{};
    for (final file in sourceCollections) {
      for (final collection in file.entries) {
        final names = collections.putIfAbsent(collection.key, () => {});
        for (final name in collection.value.entries) {
          names.putIfAbsent(name.key, () => []).addAll(name.value);
        }
      }
    }
    final frozen = {
      for (final entry in collections.entries)
        entry.key: PackageDeclarationCollection(
          entry.value,
          mainNamesComplete: mainNamesComplete.contains(entry.key),
          mainSourceNamesComplete: mainSourceNamesComplete.contains(entry.key),
          selectedForDeclarations: selectedSections.contains(entry.key),
        ),
    };
    final presence = mainPresenceSections;
    return PackageDeclarationRoot(
      frozen,
      mainManifest: mainManifest,
      mainFact: mainFact,
      mainPath: mainPath,
      mainPresence: presence == null
          ? null
          : [
              for (final section in presence)
                frozen[section] ??
                    PackageDeclarationCollection(
                      const {},
                      mainNamesComplete: false,
                    ),
            ],
      canonicalDirectory: canonicalDirectory,
      selectedForDeclarations: selectedForDeclarations,
    );
  }
}

class PackageDependencyOccurrence {
  final String? pointer;
  final String? range;
  final String path;
  final DeclarationPathDetail? detail;
  final bool main;
  const PackageDependencyOccurrence(
    this.path, {
    this.pointer,
    this.range,
    this.detail,
    this.main = true,
  });
}

/// Detached acquisition evidence, reduced before bytes and exceptions are released.
class DeclarationInputRefusal {
  final String resource;
  final String operation;
  final String reason;
  final String recoveryHint;
  final Map<String, Object?>? sourceRange;
  const DeclarationInputRefusal(
    this.resource,
    this.operation,
    this.reason,
    this.recoveryHint, {
    this.sourceRange,
  });
}

/// Compact factual path proof. Native acquisition never decides permission.
class DeclarationPathDetail {
  final String stage;
  final String status;
  final List<(String, String)> targets;
  final ({String canonical, String? path})? manifest;
  final String? entry;
  final bool rootCandidatesComplete;
  final DeclarationInputRefusal? refusal;
  DeclarationPathDetail(
    this.stage,
    this.status, {
    List<(String, String)> targets = const [],
    this.manifest,
    this.entry,
    this.rootCandidatesComplete = true,
    this.refusal,
  }) : targets = List.unmodifiable(targets);
}

/// Completed main enumeration alone proves absence. Diagnostics are independent:
/// invalid native keys cannot equal an accepted required name.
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

/// MAIN identity belongs to its logical root, independently of document validity.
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

/// Supplier-selected diagnostic content, applied only to a qualified fact.
final class DependencyFinding {
  final String code;
  final String message;
  final String pointer;
  const DependencyFinding(this.code, this.message, this.pointer);
}

/// One actual append. Equality of directive evidence belongs to Assessment,
/// not to the identity of an individual acquisition.
final class DirectDependencyFact {
  final String contextId;
  final String source;
  final DirectSpan span;
  final DependencyRelation kind;
  final String specifier;
  final bool typeOnly;
  final DependencyFinding? finding;
  final DirectTarget target;
  final int? branch;

  DirectDependencyFact({
    required this.contextId,
    required this.source,
    required this.span,
    required this.kind,
    required this.specifier,
    required this.typeOnly,
    required this.target,
    required this.branch,
    this.finding,
  });
}

/// Supplier-defined relation semantics, with one meaning per label per format.
final class DependencyRelation {
  final String label;
  final bool participatesInGraph;

  DependencyRelation(this.label, {required this.participatesInGraph}) {
    if (label.isEmpty) {
      throw ArgumentError.value(label, 'label', 'Must not be empty.');
    }
  }

  @override
  // Final scalar fields make equality immutable without an annotation dependency.
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  bool operator ==(Object other) =>
      other is DependencyRelation &&
      label == other.label &&
      participatesInGraph == other.participatesInGraph;

  @override
  // The same final scalar fields determine equality and hashing.
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  int get hashCode => Object.hash(label, participatesInGraph);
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

/// Report view over admitted wire fields, without retaining assessment-only data.
/// Original facts and targets remain untouched through recording and judgment.
final class InspectionFactRow extends UnmodifiableMapBase<String, Object?> {
  InspectionFactRow(this.projectId, DirectDependencyFact fact, {String? entry})
    : _contextId = fact.contextId,
      _source = fact.source,
      span = fact.span,
      _kind = fact.kind.label,
      _specifier = fact.specifier,
      _typeOnly = fact.typeOnly,
      _localTarget = fact.target is DirectLocalTarget
          ? fact.target as DirectLocalTarget
          : null,
      namedTarget = switch (fact.target) {
        DirectNamedTarget(:final kind, :final identity, :final dependencyKey) =>
          (
            kind: kind.name,
            identity: identity,
            dependencyKey: dependencyKey,
            entryFile: entry,
          ),
        _ => null,
      };

  final String projectId;
  final DirectSpan span;
  final String _contextId;
  final String _source;
  final String _kind;
  final String _specifier;
  final bool _typeOnly;
  final DirectLocalTarget? _localTarget;
  final NamedResolution? namedTarget;

  @override
  Iterable<String> get keys => const [
    'project_id',
    'context_id',
    'source',
    'source_range',
    'kind',
    'specifier',
    'type_only',
    'resolution',
  ];

  @override
  Object? operator [](Object? key) => switch (key) {
    'project_id' => projectId,
    'context_id' => _contextId,
    'source' => _source,
    'source_range' => directRangeWire(_source, span),
    'kind' => _kind,
    'specifier' => _specifier,
    'type_only' => _typeOnly,
    'resolution' => _targetWire(_localTarget, namedTarget),
    _ => null,
  };
}

typedef NamedResolution = ({
  String kind,
  String identity,
  String dependencyKey,
  String? entryFile,
});

Map<String, Object?> _targetWire(
  DirectLocalTarget? local,
  NamedResolution? named,
) {
  if (local != null) {
    return {
      'kind': 'local',
      'path': local.path,
      'canonical_file_uri': local.canonicalFileUri,
      'via_path': local.viaPath,
    };
  }
  return named == null
      ? {'kind': 'unresolved'}
      : {'kind': named.kind, 'identity': named.identity};
}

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

/// Why a demanded entry path could not be represented, independent of its base.
enum DirectEntryFileFailure { outsideNamespace, nonportablePath }

/// Validate a relative projection from an already verified physical namespace.
/// An unavailable projection retains the independently proven named identity.
({String? file, DirectEntryFileFailure? failure}) projectEntryFile(
  String? relative,
) {
  if (relative == null) {
    return (file: null, failure: DirectEntryFileFailure.outsideNamespace);
  }
  try {
    if (normalizeRepositoryPath(relative, file: true) == relative) {
      return (file: relative, failure: null);
    }
  } on FormatException {
    // Physical names need not be portable policy operands.
  }
  return (file: null, failure: DirectEntryFileFailure.nonportablePath);
}

final class DirectNamedTarget extends DirectTarget {
  final DirectNamedTargetKind kind;
  final String identity;

  final String dependencyKey;
  final String? entryFile;
  final DirectEntryFileFailure? entryFileFailure;

  const DirectNamedTarget(
    this.kind,
    this.identity,
    this.dependencyKey, {
    this.entryFile,
    this.entryFileFailure,
  });
}

base class DirectUnresolvedTarget extends DirectTarget {
  const DirectUnresolvedTarget();
}

typedef DirectiveOperand = ({int locus, DirectDependencyFact fact});

enum WorkCoverage { notAttempted, failed, partial, complete }

/// One compiler-proved positive. Identity never changes after admission;
/// acquisition records only the work actually performed on this same cell.
class SourceCell {
  final String file;
  final String contextId;
  WorkCoverage coverage = WorkCoverage.notAttempted;
  int _factCount = 0;
  List<DirectiveOperand>? _operands;
  // Only repeats retain attribution until terminal assessment after retirement.
  List<DirectiveOperand> takeOperands() {
    final result = _operands ?? const <DirectiveOperand>[];
    _operands = null;
    return result;
  }

  /// A pending acquisition records operands only when its admitted cell does.
  SourceCell _stage() =>
      SourceCell(file, contextId)
        .._operands = _operands == null ? null : <DirectiveOperand>[];

  SourceCell(this.file, this.contextId);
}

/// A supplier-classified diagnostic, detached from native failures and handles.
final class EvidenceDiagnostic {
  final String code;
  final String message;
  final String? path;
  final Object? range;
  final List<String> recoveryHints;

  const EvidenceDiagnostic(
    this.code,
    this.message, {
    this.path,
    this.range,
    this.recoveryHints = const [],
  });

  Map<String, Object?> _wire() => {
    'code': code,
    'message': message,
    'path': path,
    'source_range': range,
    'recovery_hints': recoveryHints,
  };
}

/// Publishes to one original cell or buffers privately until ordered settlement.
final class CellRecorder {
  final SourceCell cell;
  final List<DirectDependencyFact> _facts;
  final List<Map<String, Object?>> _unknowns;
  final List<Map<String, Object?>> _toolErrors;
  CellRecorder? _destination;

  CellRecorder(ProjectEvidence evidence, this.cell)
    : _facts = evidence.facts,
      _unknowns = evidence.unknowns,
      _toolErrors = evidence.toolErrors;

  CellRecorder._(this.cell, this._facts, this._unknowns, this._toolErrors);

  CellRecorder stage() =>
      CellRecorder._(cell._stage(), [], [], []).._destination = this;

  void begin() => cell.coverage = WorkCoverage.complete;
  void incomplete() => cell.coverage = WorkCoverage.partial;

  /// All fallible operand work, including the locus, precedes this joint append.
  void record(DirectDependencyFact fact, int locus) {
    _facts.add(fact);
    cell._operands?.add((fact: fact, locus: locus));
    cell._factCount++;
  }

  void unknown(EvidenceDiagnostic diagnostic) =>
      _unknowns.add(diagnostic._wire());

  void unavailable(EvidenceDiagnostic diagnostic) {
    cell.coverage = WorkCoverage.failed;
    unknown(diagnostic);
  }

  void failure(EvidenceDiagnostic diagnostic) {
    cell.coverage = cell._factCount == 0
        ? WorkCoverage.failed
        : WorkCoverage.partial;
    _toolErrors.add(diagnostic._wire());
  }

  /// Transfers original references once; cleared buffers retain no settled data.
  void publish() {
    final destination = _destination;
    if (destination == null) throw StateError('No unpublished cell stage.');
    destination._facts.addAll(_facts);
    destination._unknowns.addAll(_unknowns);
    destination._toolErrors.addAll(_toolErrors);
    destination.cell.coverage = cell.coverage;
    destination.cell._factCount += cell._factCount;
    destination.cell._operands?.addAll(cell.takeOperands());
    _facts.clear();
    _unknowns.clear();
    _toolErrors.clear();
    _destination = null;
  }
}

/// An atomic admission: descriptor and every membership are published together.
/// No compiler object crosses this compiler-neutral evidence boundary.
class ContextAdmission {
  final String contextId;
  final Map<String, Object?> descriptor;
  final List<SourceCell> cells;
  ContextAdmission(
    this.contextId,
    Map<String, Object?> descriptor,
    List<SourceCell> cells,
  ) : descriptor = Map.unmodifiable({
        for (final entry in descriptor.entries)
          entry.key: entry.value is List<Object?>
              ? List<Object?>.unmodifiable(entry.value as List<Object?>)
              : entry.value,
      }),
      cells = List.unmodifiable(cells);
}

/// Factual evidence with native work bound to one original project session.
/// Terminal entry detaches both operations before awaiting native retirement.
final class ProjectSession {
  final ProjectEvidence evidence;
  ({Future<void> Function() acquire, Future<void> Function() retire})?
  _operations;

  ProjectSession(
    this.evidence, {
    required Future<void> Function() acquire,
    required Future<void> Function() retire,
  }) : _operations = (acquire: acquire, retire: retire);

  factory ProjectSession.forRequest(
    ProjectRequest issuingRequest,
    ProjectSession returnedSession,
  ) {
    final returned = returnedSession.evidence;
    if (identical(issuingRequest, returned.request)) return returnedSession;
    final rejected =
        ProjectEvidence(
            issuingRequest,
            const [],
            returned.observations,
            returned.toolErrors,
            discoveryComplete: false,
          )
          ..unknowns.addAll([
            ...returned.unknowns,
            {
              'code': 'ANALYSIS_CONTEXT_DISCOVERY_FAILED',
              'message':
                  '${issuingRequest.adapterLabel} returned evidence for a different project request.',
              'recovery_hints': const [
                'Return the session belonging to the issued project request, then rerun check.',
              ],
            },
          ]);
    return ProjectSession(
      rejected,
      acquire: () => Future<void>.value(),
      retire: returnedSession.takeRetirement() ?? () => Future<void>.value(),
    );
  }

  Future<void> acquire() => _operations?.acquire() ?? Future<void>.value();

  /// Transfer release ownership while disabling all native operations.
  Future<void> Function()? takeRetirement() {
    final operations = _operations;
    _operations = null;
    return operations?.retire;
  }

  Future<void> retire() => takeRetirement()?.call() ?? Future<void>.value();
}

/// Frozen factual admission, followed by independently recorded acquisition.
// Admission reconciliation, immutable membership indexes and repeated-cell
// attribution share one lifetime and retain the same original eligible cells.
// Request-bound cell validation belongs here, rather than in raw context data.
// ignore: number-of-methods, weighted-methods-per-class
class ProjectEvidence {
  final ProjectRequest request;
  // Validated runtime identity from this project's own preparation, if known.
  final String? runtimeVersion;
  late final bool discoveryComplete;
  final List<ContextAdmission> admission;
  late final Map<String, List<SourceCell>> _byFile;
  late final List<Map<String, Object?>> _contexts;
  late final Map<String, Set<String>> _candidates;
  late final Set<String> _quarantined;
  late List<List<SourceCell>> _repeatedGroups;
  final List<DirectDependencyFact> facts = [];
  final PackageDeclarationIndex declarations;
  final List<InputObservation> observations;
  // Native B/E owns this read-only live projection until sessions retire. F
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
    this.runtimeVersion,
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
      if (context.cells.any((cell) => !_admitsCell(context, cell))) {
        gaps.add(context.contextId);
      }
    }
    _quarantined = Set.unmodifiable({
      ...collisions,
      if (unique.containsKey('')) '',
    });
    gaps.addAll(_quarantined);
    discoveryComplete = admissionComplete && gaps.isEmpty;
    for (final id in gaps.toList()..sort(comparePlanText)) {
      unknowns.add({
        'code': 'ANALYSIS_CONTEXT_DISCOVERY_FAILED',
        'message': collisions.contains(id)
            ? '${request.adapterLabel} context $id has conflicting admitted descriptors.'
            : '${request.adapterLabel} context $id has inconsistent admitted membership.',
        'recovery_hints': collisions.contains(id)
            ? [request.contextDescriptorRecovery]
            : [request.contextMembershipRecovery],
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
        entry.key: Set<String>.unmodifiable(
          entry.value.map((cell) => cell.contextId),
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

  Iterable<SourceCell> get cells => admission
      .where(isEligible)
      .expand(
        (context) => context.cells.where((cell) => _admitsCell(context, cell)),
      );
  bool _admitsCell(ContextAdmission context, SourceCell cell) =>
      cell.contextId == context.contextId && request.admitsSource(cell.file);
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
