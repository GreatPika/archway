// Explicit composition and direct owning seams require these imports; a barrel would obscure dependency direction.
// ignore_for_file: number-of-imports

import 'input_observation.dart';
import 'code_dependency_cycles.dart';
import 'code_file_dependencies.dart';
import 'dependency_reachability.dart';
import '../plan/plan.dart';
import '../plan/direct_dependency_rules.dart';
import '../plan/policy_definition.dart';
import '../plan/project_format.dart';
import '../plan/repository_path.dart';
import 'forbidden_paths.dart' as forbidden;
import 'project_evidence.dart';
import 'membership.dart';
import 'placement.dart';
import 'report.dart';
import 'required_files.dart';
import 'source_coverage.dart';

typedef _FileCandidate = ({String projectId, String contextId});

typedef _RepeatedAdmission = ({
  Map<SourceCell, WorkCoverage> groupCoverage,
  Set<DirectDependencyFact> withheld,
  Set<DirectDependencyFact> disputedFileFacets,
  Set<String> partialProjects,
});

typedef _ManifestRoleRefusal = ({String message, String recoveryHint});

enum _Assignment { assigned, missing, ambiguous, failed }

class _FileAssessment {
  _FileAssessment(
    this.ownership,
    this.candidates,
    this.assignment,
    this.unresolved,
  );

  // One D row combines positive candidates with discovery gaps before applying
  // assignment precedence. Its sorted candidate list is transferred once.
  // ignore: halstead-volume, cyclomatic-complexity
  factory _FileAssessment.discover(
    Plan plan,
    String file,
    Map<String, ProjectEvidence> evidence,
  ) {
    final candidates = <_FileCandidate>[];
    final unresolved = <String>[];
    for (final project in plan.eligibleProjects(file)) {
      final result = evidence[project.id];
      if (result == null || !result.discoveryComplete) {
        unresolved.add(project.id);
      }
      for (final contextId in result?.candidates(file) ?? <String>[]) {
        candidates.add((projectId: project.id, contextId: contextId));
      }
    }
    unresolved.sort(comparePlanText);
    candidates.sort((a, b) {
      final project = comparePlanText(a.projectId, b.projectId);
      return project != 0 ? project : comparePlanText(a.contextId, b.contextId);
    });
    final coherentContexts =
        candidates.length > 1 &&
        candidates.first.projectId == candidates.last.projectId &&
        evidence[candidates.first.projectId]!
            .request
            .project
            .format
            .allowsMultipleContextsPerSource;
    final assignment = unresolved.isNotEmpty
        ? _Assignment.failed
        : candidates.isEmpty
        ? _Assignment.missing
        : candidates.length > 1 && !coherentContexts
        ? _Assignment.ambiguous
        : _Assignment.assigned;
    return _FileAssessment(
      plan.owner(file),
      candidates,
      assignment,
      unresolved,
    );
  }

  final Ownership ownership;
  String get path => ownership.path;
  // D sorts and transfers the only backing list; later phases only iterate.
  final Iterable<_FileCandidate> candidates;
  _Assignment assignment;
  List<String> unresolved;
  WorkCoverage analysis = WorkCoverage.notAttempted;

  bool projectCoverage(
    Plan plan,
    Map<String, ProjectEvidence> evidence,
    Set<String> conflictedProjects,
    Map<SourceCell, WorkCoverage> groupCoverage,
  ) {
    _applyDiscoveryConflicts(plan, conflictedProjects);
    final acquiredCoverage = _workCoverage(
      plan
          .eligibleProjects(path)
          .expand(
            (project) =>
                evidence[project.id]?.memberships(path) ?? const <SourceCell>[],
          )
          .map((cell) => groupCoverage[cell] ?? cell.coverage),
    );
    analysis =
        acquiredCoverage == WorkCoverage.complete &&
            assignment != _Assignment.assigned
        ? WorkCoverage.partial
        : acquiredCoverage;
    return analysis == WorkCoverage.complete ||
        analysis == WorkCoverage.partial;
  }

  void _applyDiscoveryConflicts(Plan plan, Set<String> conflictedProjects) {
    final unresolvedProjects = unresolved.toSet();
    if (conflictedProjects.isNotEmpty) {
      for (final project in plan.eligibleProjects(path)) {
        if (conflictedProjects.contains(project.id)) {
          unresolvedProjects.add(project.id);
        }
      }
    }
    unresolved = unresolvedProjects.toList()..sort(comparePlanText);
    if (unresolvedProjects.isNotEmpty) assignment = _Assignment.failed;
  }

  void recordFailedAssignments(Map<String, int> counts) {
    if (assignment != _Assignment.failed) return;
    for (final projectId in unresolved) {
      counts.update(projectId, (count) => count + 1, ifAbsent: () => 1);
    }
  }

  Map<String, Object?>? assignmentDiagnostic(Plan plan) {
    final diagnostic = switch (assignment) {
      _Assignment.assigned => null,
      _Assignment.failed => (
        code: failedAssignmentCode,
        message: failedAssignmentMessage,
        hints: <String>[],
      ),
      _Assignment.missing => (
        code: 'ANALYSIS_CONTEXT_MISSING',
        message: 'Completed context discovery found no admitted project/context candidate for this source.',
        hints: [
          plan.projects.isNotEmpty
              ? 'Check the declared project roots and prepared analysis configuration for this source, then rerun check.'
              : 'Declare an analysis project covering this source, prepare its prerequisites outside check, then rerun check.',
        ],
      ),
      _Assignment.ambiguous => (
        code: 'ANALYSIS_CONTEXT_AMBIGUOUS',
        message:
            'Source assignment is ambiguous. Admitted candidates: ${candidates.map((pair) => 'project "${pair.projectId}", context "${pair.contextId}"').join('; ')}.',
        hints: [
          'Make the declared project/context coverage unique for this source, then rerun check.',
        ],
      ),
    };
    return diagnostic == null
        ? null
        : inspectionDiagnostic(
            diagnostic.code,
            diagnostic.message,
            path: path,
            recoveryHints: diagnostic.hints,
          );
  }

  Map<String, Object?> toWire() {
    final selected = assignment == _Assignment.assigned
        ? candidates.first
        : null;
    return {
      'path': path,
      'project_id': selected?.projectId,
      'context_id': candidates.length == 1 ? selected?.contextId : null,
      'candidates': List<Map<String, Object?>>.unmodifiable(
        candidates.map(
          (pair) => Map<String, Object?>.unmodifiable({
            'project_id': pair.projectId,
            'context_id': pair.contextId,
          }),
        ),
      ),
      'assignment': assignment.name,
      'analysis': switch (analysis) {
        WorkCoverage.notAttempted => 'not_attempted',
        WorkCoverage.failed => 'failed',
        WorkCoverage.partial => 'partial',
        WorkCoverage.complete => 'complete',
      },
      'discovery_complete': unresolved.isEmpty,
      'unresolved_project_ids': unresolved.toList(),
    };
  }
}

/// One pure pre-extraction assignment, then evidence and conflict projection.
/// Late input changes do not erase independently retained facts.
// These phases append to one aggregate: coverage includes conflicted projects,
// while fact admission suppresses only their evidence without reassigning files.
// Frozen assignment, coverage/conflict projection and final evidence admission
// share these ordered rows. The named ownership join reuses that primary state
// until appendFilesTo publishes and clears it as one terminal handoff.
// The required and occurrence consumers share the same admitted project state.
// ignore: weighted-methods-per-class, response-for-class, number-of-methods, coupling-between-object-classes
class InspectionAssessment {
  final _files = <String, _FileAssessment>{};
  late final PackageMembershipEvidence? membership;
  SourceCoverage? _sourceCoverage;
  late final List<FilePlacementFact> placements;
  late final List<RenderedFilePlacement> placementDeclarations;
  final _occupiedPlacements = <RenderedFilePlacement>{};
  final _uncertainPlacements = <RenderedFilePlacement>{};

  /// Build once after the sole raw ledger gate, sharing existing ownership rows.
  // Ledger project and original-route gates qualify different native dependencies.
  // ignore: number-of-parameters
  void assessPackageMembership(
    Plan plan,
    CanonicalCorpus corpus,
    Map<String, ProjectEvidence> evidence,
    Set<String> conflictedProjects,
    Iterable<String> conflictedPaths, {
    PackageMembershipEvidence? prepared,
  }) {
    final relation =
        prepared ??
        preparePackageMembership(
          plan,
          corpus,
          evidence,
          conflictedProjects,
          conflictedPaths,
        );
    membership = relation;
    if (relation == null) return;
    _assessContainsMembership(plan, relation);
    for (final file in relation.files) {
      _assessFileMembership(file);
    }
  }

  /// Pure producer can prepare conditional activation before optional probes.
  /// The terminal phase reuses it unless the sole ledger changes qualification.
  // Policy, source/native facts and both ledger qualifications are distinct inputs.
  // ignore: number-of-parameters
  PackageMembershipEvidence? preparePackageMembership(
    Plan plan,
    CanonicalCorpus corpus,
    Map<String, ProjectEvidence> evidence,
    Set<String> conflictedProjects,
    Iterable<String> conflictedPaths,
  ) {
    if (!plan.structure.discovery.values.any(
      (profile) => profile.membership != null,
    )) {
      return null;
    }
    _sourceCoverage = null;
    return PackageMembershipJoin(
      plan,
      corpus,
      evidence,
      conflictedProjects,
      conflictedPaths,
      sourceCoverage: () => _coverageFor(plan, corpus, conflictedPaths),
    ).build(_files.values.map((row) => row.ownership));
  }

  SourceCoverage _coverageFor(
    Plan plan,
    CanonicalCorpus corpus,
    Iterable<String> conflictedPaths,
  ) => _sourceCoverage ??= SourceCoverage.forCorpus(
    corpus,
    plan.exclude,
    conflictedPaths,
  );

  // Delegate the independent policy, proof, corpus and ledger inputs while
  // supplying exact C lookups and diagnostic lists inside this boundary.
  // ignore: number-of-parameters
  void assessRequiredFiles(
    Plan plan,
    List<RequiredFileFact> required,
    Map<String, InputObservation> proofs,
    List<String> conflictedPaths,
    CanonicalCorpus corpus,
    Set<String> conflictedProjects, {
    Map<String, InputRefusal> refusals = const {},
  }) {
    final assessment = RequiredFileAssessment(
      (path) => _files[path]?.ownership,
      _files.containsKey,
      violations,
      unknowns,
    );
    assessment.assess(
      plan,
      required,
      proofs,
      conflictedPaths,
      corpus,
      conflictedProjects,
      refusals: refusals,
    );
  }

  void assessFilePlacements(Plan plan) {
    final relation = membership;
    final evidence = relation == null
        ? FilePlacementEvidence(const [], const [])
        : joinFilePlacements(plan.structure.discovery.values, relation);
    placements = evidence.files;
    placementDeclarations = evidence.declarations;
    _uncertainPlacements.addAll(evidence.occupancyBlockers);
    _assessPlacementDeclarations();
    for (final fact in placements) {
      if (fact.unique) {
        final row = fact.renderedMatches.single;
        if (row.original.occupied) _occupiedPlacements.add(row);
      } else {
        _uncertainPlacements.addAll([
          for (final row in [...fact.renderedMatches, ...fact.unavailable])
            if (row.original.occupied &&
                row.original.owner.id == fact.file.ownership.ownerId)
              row,
        ]);
      }
      _assessFilePlacement(fact);
    }
  }

  // The principal unknown/negative projection keeps its exact file attribution.
  void _assessFilePlacement(FilePlacementFact fact) {
    if (fact.unique) return;
    final owner = fact.file.ownership.ownerId;
    final dependency = fact.nameDependency;
    if (dependency != null) {
      final failure = packageNameFailure(
        fact.root.nativePackage,
        fact.root.binding.root,
      );
      unknowns.add(
        inspectionDiagnostic(
          'STRUCTURE_PLACEMENT_UNAVAILABLE',
          failure.explain(
            'Current placement depends on unavailable package.name.',
          ),
          recoveryHints: failure.recoveryHints,
          path: fact.file.ownership.path,
          pointer: dependency.original.pointer,
          project: fact.file.profile.project.id,
        ),
      );
      return;
    }
    violations.add(
      inspectionDiagnostic(
        owner == null
            ? 'STRUCTURE_PLACEMENT_UNOWNED'
            : fact.renderedMatches.length > 1
            ? 'STRUCTURE_PLACEMENT_AMBIGUOUS'
            : 'STRUCTURE_PLACEMENT_UNMAPPED',
        'Current source requires exactly one placement of its unique owner.',
        path: fact.file.ownership.path,
        pointer: fact.group.pointer,
        project: fact.file.profile.project.id,
      ),
    );
  }

  // One declaration progression projects invalid rows and maintains collision keys.
  // ignore: halstead-volume
  void _assessPlacementDeclarations() {
    final addresses = <Object, RenderedFilePlacement>{};
    final reported = <RenderedFilePlacement>{};
    for (final declaration in placementDeclarations) {
      if (declaration.address.status == PlacementAddressStatus.invalid) {
        violations.add(
          inspectionDiagnostic(
            'STRUCTURE_PLACEMENT_INVALID',
            'Placement address is not portable: ${declaration.address.reason}',
            path: declaration.group.binding.root,
            pointer: declaration.original.pointer,
            project: declaration.profile.project.id,
          ),
        );
        continue;
      }
      final address = declaration.effectiveAddress;
      if (address == null) continue;
      final keys = _placementCollisionKeys(declaration, address);
      for (final key in keys) {
        final other = addresses[key];
        addresses[key] = declaration;
        if (other == null) continue;
        for (final conflict in [other, declaration]) {
          if (!reported.add(conflict)) continue;
          violations.add(
            inspectionDiagnostic(
              'STRUCTURE_PLACEMENT_COLLISION',
              'Placements claim the same effective address.',
              path: conflict.effectiveAddress,
              pointer: conflict.original.pointer,
              project: conflict.profile.project.id,
            ),
          );
        }
      }
    }
  }

  // Original obligations share one binding index and each package's owner set.
  // Original contains obligations and singular attribution reuse this sole binding join; cause projection does not add another package pass.
  // ignore: halstead-volume, cyclomatic-complexity, source-lines-of-code
  void _assessContainsMembership(
    Plan plan,
    PackageMembershipEvidence relation,
  ) {
    final obligations =
        <
          PackageDiscoveryProfile,
          Map<PackageDependencyBinding, List<ContainsOwnerObligation>>
        >{};
    for (final profile in plan.structure.discovery.values) {
      for (final obligation
          in profile.membership?.containsOwners ??
              <ContainsOwnerObligation>[]) {
        obligations
            .putIfAbsent(profile, () => {})
            .putIfAbsent(obligation.binding, () => [])
            .add(obligation);
      }
    }
    final unowned = _knownUnownedBindings(plan, relation.files);
    for (final package in relation.packages) {
      _assessSingularMembership(
        package,
        unowned.contains((package.profile, package.binding)),
      );
      for (final obligation
          in obligations[package.profile]?[package.binding] ??
              <ContainsOwnerObligation>[]) {
        if (package.owners.contains(obligation.owner)) continue;
        final failure = package.failure;
        (package.complete ? violations : unknowns).add(
          inspectionDiagnostic(
            package.complete
                ? 'STRUCTURE_OWNER_MISSING'
                : 'STRUCTURE_UNAVAILABLE',
            failure.explain(
              'Selected package requires a uniquely owned current source of ${obligation.owner}.',
            ),
            recoveryHints: failure.recoveryHints,
            path: package.binding.root,
            project: package.profile.project.id,
            pointer: obligation.pointer,
          ),
        );
      }
    }
  }

  void _assessFileMembership(MembershipFileFact file) {
    final String? code;
    if (!file.sourceAvailable) {
      code = 'STRUCTURE_UNAVAILABLE';
    } else if (file.roots.length > 1) {
      code = 'STRUCTURE_MEMBERSHIP_AMBIGUOUS';
    } else if (file.unfinishedRoots.isNotEmpty) {
      code = 'STRUCTURE_UNAVAILABLE';
    } else if (file.roots.isEmpty) {
      code = 'STRUCTURE_MEMBERSHIP_UNMAPPED';
    } else {
      code = null;
    }
    if (code == null) return;
    final failure = code == 'STRUCTURE_UNAVAILABLE' ? file.failure : null;
    (code == 'STRUCTURE_UNAVAILABLE' ? unknowns : violations).add(
      inspectionDiagnostic(
        code,
        failure.explain(
          'Source requires one proved package/source-root relation.',
        ),
        recoveryHints: failure.recoveryHints,
        path: file.ownership.path,
        pointer: '${file.profile.pointer}/membership',
        project: file.profile.project.id,
      ),
    );
  }

  // Ordered prerequisites retain independent negatives before any exemption.
  // Preserve the ordered owner-invalid, completeness, emptiness and exemption guards with their original diagnostic; splitting would duplicate attribution precedence.
  // ignore: halstead-volume, cyclomatic-complexity
  void _assessSingularMembership(
    PackageMembershipFact package,
    bool hasUnownedSource,
  ) {
    final selection = package.profile.membership;
    if (selection == null) return;
    if (!selection.singular) return;
    final String? code;
    if (hasUnownedSource) {
      code = 'STRUCTURE_ATTRIBUTION_OWNER_INVALID';
    } else if (!package.complete) {
      code = 'STRUCTURE_UNAVAILABLE';
    } else if (package.owners.isEmpty) {
      code = 'STRUCTURE_ATTRIBUTION_UNMAPPED';
    } else if (selection.nonRole.contains(package.binding)) {
      code = null;
    } else if (package.owners.length != 1) {
      code = 'STRUCTURE_ATTRIBUTION_AMBIGUOUS';
    } else {
      code = null;
    }
    if (code == null) return;
    final failure = code == 'STRUCTURE_UNAVAILABLE' ? package.failure : null;
    (code == 'STRUCTURE_UNAVAILABLE' ? unknowns : violations).add(
      inspectionDiagnostic(
        code,
        failure.explain(
          'Selected package requires complete singular owner attribution.',
        ),
        recoveryHints: failure.recoveryHints,
        path: package.binding.root,
        project: package.profile.project.id,
        pointer: '${selection.pointer}/singular',
      ),
    );
  }

  Iterable<Map<String, Object?>> get files =>
      _files.values.map((row) => row.toWire());

  // Publish at the terminal handoff, then release the private rows before G.
  void appendFilesTo(List<Map<String, Object?>> destination) {
    destination.addAll(files);
    _files.clear();
  }

  final projects = <Map<String, Object?>>[];
  final facts = <Map<String, Object?>>[];
  final missingDependencies = <Map<String, Object?>>[];
  final _usersByRoot = <String, Map<String, Set<String>>>{};
  final unmatchedReachability = <UnmatchedReachabilityException>[];
  final violations = <Map<String, Object?>>[];
  final unknowns = <Map<String, Object?>>[];

  void _assignFiles(
    Plan plan,
    List<String> corpus,
    Map<String, ProjectEvidence> evidence,
  ) {
    for (final file in corpus) {
      final row = _FileAssessment.discover(plan, file, evidence);
      _files[file] = row;
      if (row.ownership.ownerId == null) {
        violations.add(
          inspectionDiagnostic(
            'SOURCE_UNOWNED',
            'Source has no declared owner.',
            path: file,
          ),
        );
      }
    }
  }

  void assessForbiddenPaths(
    Plan plan,
    CanonicalCorpus corpus,
    ({List<String> paths, bool Function(String) originalChanged}) conflicts,
    Map<String, ProjectEvidence> evidence,
  ) {
    if (plan.structure.forbiddenPaths.isEmpty) return;
    forbidden.assessForbiddenPaths(
      plan,
      corpus,
      conflicts,
      evidence: evidence,
      violations: violations,
      unknowns: unknowns,
      membership: membership,
      placements: placements,
      placementDeclarations: placementDeclarations,
      ownership: _files.values.map((row) => row.ownership),
      currentOwnership: (path) => _files[path]?.ownership,
    );
  }

  /// Compare actual bounded candidates, independently of compiler admission.
  // Completion, both set differences and their original attribution must agree.
  // Per-domain native causes share expected/summary attribution; nesting avoids
  // another cause list or passing their qualification and deduplication state.
  // ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index, maximum-nesting-level
  void assessPackageDiscovery(
    Plan plan,
    CanonicalCorpus corpus,
    List<String> conflictedPaths,
  ) {
    final conflicts = conflictedPaths;
    for (final entry in plan.structure.discovery.entries) {
      final profile = entry.value;
      final search = corpus.packageSearches[entry.key]!;
      final refusals = <String, List<InputRefusal>>{};
      for (final entry in search.logicalRefusals.entries) {
        final domain = entry.key == './' || entry.key.endsWith('/')
            ? entry.key
            : '${entry.key}/';
        (refusals[domain] ??= []).addAll(entry.value);
      }
      final refusalIndex = SourcePathIndex(refusals.keys);
      final pruned = discoveryPrunes(search, conflicts);
      final prunedIndex = pruned.isEmpty ? null : SourcePathIndex(pruned);
      late final selected = SourcePathIndex(profile.scope);
      final completed = SourcePathIndex([
        ...search.completedScopes,
        ...pruned,
        // Intentional discovery exclusion closes an empty search region. It
        // cannot close ordinary full-source occupancy, which uses source facts.
        ...profile.exclude.where(
          (path) => repositoryPathKind(path) != RepositoryPathKind.exact,
        ),
      ]);
      final searchConflicts = conflicts
          .where(
            (path) =>
                _discoveryConflictRelevant(profile, selected, path) &&
                prunedIndex?.covers(path) != true,
          )
          .toList(growable: false);
      final gaps = SourcePathIndex(search.gaps.followedBy(searchConflicts));
      late final conflictIndex = SourcePathIndex(searchConflicts);
      final unfinished = profile.scope
          .where((domain) => !sourceDomainComplete(domain, completed, gaps))
          .toList(growable: false);
      final observed = {
        for (final package in search.packages.entries)
          if (_packageCandidate(
            package.key,
            package.value,
            conflicts,
            profile.project.format,
          ))
            package.key,
      };
      final expected = {for (final binding in profile.bindings) binding.root};
      final missing = {
        for (final root in expected.difference(observed))
          root:
              !selected.covers(root) ||
              sourceDomainComplete(root, completed, gaps),
      };
      if (unfinished.isNotEmpty) {
        final unfinishedIndex = SourcePathIndex(unfinished);
        final unresolvedExpected = SourcePathIndex([
          for (final root in missing.entries)
            if (!root.value) root.key,
        ]);
        final represented = <(String, String, String, String)>{};
        final details =
            <
              (String, String, String, String),
              ({String path, InputRefusal refusal})
            >{};
        final refusalPaths = refusals.keys.toList()..sort(comparePlanText);
        for (final path in refusalPaths) {
          for (final refusal in refusals[path]!) {
            final key = (
              refusal.operation,
              refusal.resource,
              refusal.reason,
              refusal.recoveryHint,
            );
            if (unresolvedExpected.hasPhysicalOverlap(path)) {
              represented.add(key);
            }
            if (unfinishedIndex.hasPhysicalOverlap(path) &&
                gaps.hasPhysicalOverlap(path)) {
              details.putIfAbsent(key, () => (path: path, refusal: refusal));
            }
          }
        }
        details.removeWhere((key, _) => represented.contains(key));
        late final independentGaps = search.gaps
            .followedBy(searchConflicts)
            .where((path) => !unresolvedExpected.hasPhysicalOverlap(path))
            .toList(growable: false);
        late final independentPaths = SourcePathIndex(independentGaps);
        late final detailedPaths = SourcePathIndex(
          details.values.map((detail) => detail.path),
        );
        late final unexplainedPaths = SourcePathIndex(
          independentGaps.where(
            (path) => !detailedPaths.hasPhysicalOverlap(path),
          ),
        );
        final allMissingKnown = missing.values.every((known) => known);
        final summaryScopes = allMissingKnown
            ? unfinished
            : unfinished.where(independentPaths.hasPhysicalOverlap).toList();
        if (summaryScopes.isNotEmpty) {
          final gap = (allMissingKnown ? gaps : independentPaths)
              .overlapping(
                summaryScopes.first,
                includeEndpoint: true,
                physical: true,
              )
              .firstOrNull;
          unknowns.add(
            inspectionDiagnostic(
              'STRUCTURE_UNAVAILABLE',
              [
                for (final domain in summaryScopes)
                  conflictIndex.hasPhysicalOverlap(domain)
                      ? 'Conflicting observations leave package discovery for $domain unproved.'
                      : 'Package discovery for $domain is unfinished.',
                ...details.values.map((detail) => detail.refusal.message),
              ].join(' '),
              recoveryHints: [
                ...details.values
                    .map((detail) => detail.refusal.recoveryHint)
                    .toSet(),
                for (final domain in summaryScopes)
                  if (details.isEmpty ||
                      unexplainedPaths.hasPhysicalOverlap(domain))
                    'Restore complete stable package search in $domain, then rerun check.',
              ],
              path: structuralDiagnosticPath(
                gap == './'
                    ? gap
                    : gap?.replaceFirst(RegExp(r'/$'), '') ??
                          profile.scope.firstOrNull,
              ),
              project: profile.project.id,
              pointer: profile.pointer,
            ),
          );
        }
      }
      _assessSourceRootKinds(profile, search, (
        expected: expected,
        excludes: (path) =>
            prunedIndex?.covers(path) == true ||
            profile.exclude.any(
              (exclude) => repositoryPathMatches(exclude, path),
            ),
      ), conflicts);
      for (final root in missing.entries) {
        final details = <(String, String, String, String), InputRefusal>{
          if (!root.value)
            for (final gap in refusalIndex.overlapping(
              root.key,
              includeEndpoint: true,
            ))
              for (final refusal in refusals[gap]!)
                (
                  refusal.operation,
                  refusal.resource,
                  refusal.reason,
                  refusal.recoveryHint,
                ): refusal,
        }.values;
        (root.value ? violations : unknowns).add(
          inspectionDiagnostic(
            root.value ? 'STRUCTURE_PACKAGE_MISSING' : 'STRUCTURE_UNAVAILABLE',
            root.value
                ? 'Expected package was not observed.'
                : [
                    conflictIndex.hasPhysicalOverlap(root.key)
                        ? 'Conflicting observations leave package discovery for ${root.key} unproved.'
                        : 'Package discovery for ${root.key} is unfinished.',
                    ...details.map((detail) => detail.message),
                  ].join(' '),
            recoveryHints: root.value
                ? const []
                : details.isEmpty
                ? ['Restore complete stable package search for ${root.key}, then rerun check.']
                : details.map((detail) => detail.recoveryHint).toSet().toList(),
            path: root.key,
            project: profile.project.id,
            pointer: profile.pointer,
          ),
        );
      }
      for (final root in observed.difference(expected)) {
        violations.add(
          inspectionDiagnostic(
            'STRUCTURE_PACKAGE_UNEXPECTED',
            'Observed package is not in the selected bindings.',
            path: root,
            project: profile.project.id,
            pointer: profile.pointer,
          ),
        );
      }
    }
  }

  // Unknown proof and independently known invalid kinds share one original
  // root obligation; splitting the classification could discard either result.
  // One original root obligation joins expected membership, physical kind and conflict evidence without dropping independent outcomes.
  // One original root may retain both unavailable proof and a confirmed invalid kind; keep both projections beside that classification.
  // Missing-endpoint refusal belongs to this same kind/conflict decision; splitting would duplicate its precedence.
  // ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code, maintainability-index
  void _assessSourceRootKinds(
    PackageDiscoveryProfile profile,
    PackageSearchEvidence search,
    ({Set<String> expected, bool Function(String) excludes}) selection,
    List<String> conflicts,
  ) {
    final format = profile.project.format;
    for (final package in search.packages.entries) {
      final expected = selection.expected.contains(package.key);
      if (!expected &&
          !_packageCandidate(package.key, package.value, conflicts, format)) {
        continue;
      }
      final prefix = package.key == './' ? '' : package.key;
      for (final root in profile.sourceRoots.entries) {
        final fact = package.value.sourceRoots[root.key];
        final refusal = fact == null
            ? package.value.sourceRootRefusals[root.key]
            : null;
        final requested = root.key == './' ? package.key : '$prefix${root.key}';
        final disputed =
            fact != null &&
            structuralDependencyConflicted(fact.path, conflicts);
        if (fact == null
            ? expected || !selection.excludes(requested)
            : fact.kind == 'symlink' || disputed) {
          unknowns.add(
            inspectionDiagnostic(
              'STRUCTURE_UNAVAILABLE',
              disputed
                  ? 'Conflicting observations of source root ${fact.path} prevent endpoint proof.'
                  : fact?.kind == 'symlink'
                  ? 'Source root ${fact?.path ?? requested} is a symbolic link; no real directory endpoint is proved.'
                  : refusal?.message ??
                        'Source-root endpoint $requested was not observed.',
              recoveryHints: [
                disputed
                    ? 'Stabilize this source-root route, then rerun check.'
                    : fact?.kind == 'symlink'
                    ? 'Configure a real no-follow source-root directory instead of this linked route, then rerun check.'
                    : refusal?.recoveryHint ??
                          'Restore observation of source-root endpoint $requested, then rerun check.',
              ],
              path: fact?.path ?? requested,
              project: profile.project.id,
              pointer: root.value,
            ),
          );
        }
        if (fact == null || fact.kind == 'directory' || disputed) {
          continue;
        }
        violations.add(
          inspectionDiagnostic(
            'STRUCTURE_SOURCE_ROOT_INVALID',
            'Configured source root must be a real directory.',
            path: fact.path,
            project: profile.project.id,
            pointer: root.value,
          ),
        );
      }
    }
  }

  /// Names belong to each selected profile namespace, never to registration.
  // Native validity and independent name constraints consume the same admitted
  // profile roots after conflicts; keep their one namespace reduction together.
  // ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index
  void assessPackageMains(
    Plan plan,
    CanonicalCorpus corpus,
    Map<String, ProjectEvidence> evidence,
    List<String> conflictedPaths,
  ) {
    final conflicts = conflictedPaths;
    for (final entry in plan.structure.discovery.entries) {
      final profile = entry.value;
      final search = corpus.packageSearches[entry.key]!;
      final roots = {
        ...profile.bindings.map((binding) => binding.root),
        ...search.packages.entries
            .where((package) => package.value.isCandidate)
            .map((package) => package.key),
      };
      final names = <String>{};
      final identities = <(String, String)>{};
      for (final root in roots) {
        final declaration = evidence[profile.project.id]?.declarations[root];
        final path =
            declaration?.mainPath ??
            search.packages[root]?.mainPath ??
            declaration?.mainManifest?.path ??
            '${root == './' ? '' : root}${profile.project.format.mainManifestBasename}';
        _assessPackageIdentity(
          profile,
          root,
          declaration,
          identities,
          conflicts,
          path,
        );
        final fact = declaration?.mainFact;
        final String? code;
        if (fact == null ||
            fact.documentStatus == 'unknown' ||
            structuralDependencyConflicted(path, conflicts)) {
          code = 'STRUCTURE_UNAVAILABLE';
        } else if (fact.documentStatus == 'invalid') {
          code = 'STRUCTURE_PACKAGE_DOCUMENT_INVALID';
        } else if (fact.nameStatus != 'valid') {
          code = 'STRUCTURE_PACKAGE_NAME_INVALID';
        } else {
          code = null;
        }
        if (code != null) {
          (code == 'STRUCTURE_UNAVAILABLE' ? unknowns : violations).add(
            inspectionDiagnostic(
              code,
              code == 'STRUCTURE_UNAVAILABLE'
                  ? structuralDependencyConflicted(path, conflicts)
                        ? 'Conflicting observations of MAIN $path prevent native document/name proof.'
                        : 'MAIN document/name proof at $path is ${fact?.documentStatus ?? 'unavailable'}.'
                  : 'Package MAIN must supply a valid distinct native name.',
              recoveryHints: [
                if (code == 'STRUCTURE_UNAVAILABLE')
                  'Restore stable readable MAIN document/name proof at $path, then rerun check.',
              ],
              path: path,
              project: profile.project.id,
              pointer: profile.pointer,
            ),
          );
          continue;
        }
        final name = fact?.name;
        if (name == null) continue;
        final findings = <(String, String)>[
          if (!names.add(name))
            ('STRUCTURE_PACKAGE_NAME_DUPLICATE', profile.pointer),
          if (profile.nameFormat case final format? when !format.accepts(name))
            ('STRUCTURE_PACKAGE_NAME_FORMAT', '${profile.pointer}/name_format'),
          if (profile.forbiddenNames[name] case final pointer?)
            ('STRUCTURE_PACKAGE_NAME_FORBIDDEN', pointer),
        ];
        for (final (code, pointer) in findings) {
          violations.add(
            inspectionDiagnostic(
              code,
              'Package name $name violates the selected namespace.',
              path: path,
              project: profile.project.id,
              pointer: pointer,
            ),
          );
        }
      }
    }
  }

  // The canonical pair and both original route dependencies form one obligation.
  // ignore: number-of-parameters, cyclomatic-complexity
  void _assessPackageIdentity(
    PackageDiscoveryProfile profile,
    String root,
    PackageDeclarationRoot? declaration,
    Set<(String, String)> identities,
    List<String> conflicts,
    String path,
  ) {
    final directory = declaration?.canonicalDirectory;
    final main = declaration?.mainManifest?.canonical;
    final unavailable =
        directory == null ||
        main == null ||
        structuralDependencyConflicted(root, conflicts) ||
        structuralDependencyConflicted(path, conflicts);
    if (unavailable || !identities.add((directory, main))) {
      (unavailable ? unknowns : violations).add(
        inspectionDiagnostic(
          unavailable
              ? 'STRUCTURE_UNAVAILABLE'
              : 'STRUCTURE_PACKAGE_IDENTITY_DUPLICATE',
          unavailable
              ? structuralDependencyConflicted(path, conflicts)
                    ? 'Conflicting observations of MAIN $path prevent native package identity proof.'
                    : structuralDependencyConflicted(root, conflicts)
                    ? 'Conflicting observations of package route $root prevent native identity proof.'
                    : 'Native ${directory == null ? 'package directory at $root' : 'MAIN identity at $path'} is unproved.'
              : 'Distinct logical packages claim the same native directory and MAIN.',
          recoveryHints: [
            if (unavailable)
              'Restore stable native package-directory and MAIN identity proof for $root ($path), then rerun check.',
          ],
          path: root,
          project: profile.project.id,
          pointer: profile.pointer,
        ),
      );
    }
  }

  /// Reuse D's sole ownership assignment; compiler membership is irrelevant.
  void assessOccupancy(
    Plan plan,
    CanonicalCorpus corpus,
    List<String> conflictedPaths,
  ) {
    if (plan.occupiedNodes.isEmpty &&
        plan.structure.occupiedOwns.isEmpty &&
        !placementDeclarations.any(
          (declaration) => declaration.original.occupied,
        )) {
      return;
    }
    final conflicts = conflictedPaths;
    final isSourcePath = plan.isSourcePath;
    SourceCoverage coverage() => _coverageFor(plan, corpus, conflicts);
    _assessPlacementOccupancy(coverage);
    if (plan.occupiedNodes.isEmpty && plan.structure.occupiedOwns.isEmpty) {
      return;
    }
    final originals = {
      for (final node in plan.nodes)
        if (plan.structure.occupiedOwns.contains(node.id))
          node.id: _OwnsOccupancyIndex(node.originalOwns),
    };
    final witnessed = _occupiedOwners(conflicts, originals);
    _assessOccupiedNodes(plan, witnessed, coverage, isSourcePath);
    _assessOriginalOwns(originals.values, coverage, isSourcePath);
  }

  void _assessOccupiedNodes(
    Plan plan,
    Set<String> witnessed,
    SourceCoverage Function() coverage,
    bool Function(String) isSourcePath,
  ) {
    for (final node in plan.nodes) {
      final pointer = plan.occupiedNodes[node.id];
      if (pointer == null || witnessed.contains(node.id)) continue;
      final failure = node.owns
          .map((path) => coverage().failure(path, isSourcePath: isSourcePath))
          .whereType<StructuralProofFailure>()
          .firstOrNull;
      final complete = failure == null;
      (complete ? violations : unknowns).add(
        inspectionDiagnostic(
          complete ? 'STRUCTURE_NODE_EMPTY' : 'STRUCTURE_UNAVAILABLE',
          complete
              ? 'Selected node ${node.id} has no current owned source.'
              : failure.explain(
                  'Cannot establish current source occupancy for node ${node.id}.',
                ),
          recoveryHints: failure.recoveryHints,
          pointer: pointer,
        ),
      );
    }
  }

  void _assessOriginalOwns(
    Iterable<_OwnsOccupancyIndex> originals,
    SourceCoverage Function() coverage,
    bool Function(String) isSourcePath,
  ) {
    for (final selected in originals) {
      for (final obligation in selected.obligations.values) {
        if (obligation.witnessed) continue;
        final failure = coverage().failure(
          obligation.path,
          isSourcePath: isSourcePath,
        );
        final complete = failure == null;
        for (final original in obligation.originals) {
          (complete ? violations : unknowns).add(
            inspectionDiagnostic(
              complete ? 'STRUCTURE_OWNS_EMPTY' : 'STRUCTURE_UNAVAILABLE',
              complete
                  ? 'Selected owns declaration has no current owned source.'
                  : failure.explain(
                      'Cannot establish current source occupancy for this owns declaration.',
                    ),
              recoveryHints: failure.recoveryHints,
              path: original.path,
              pointer: original.pointer,
            ),
          );
        }
      }
    }
  }

  // This terminal row pass combines existing occupancy blockers, selected coverage and original pointers once; causes cannot be projected from whole-package coverage.
  // ignore: halstead-volume, cyclomatic-complexity
  void _assessPlacementOccupancy(SourceCoverage Function() coverage) {
    final selections = <PackageDiscoveryProfile, _PlacementSourceSelection?>{};
    for (final declaration in placementDeclarations) {
      final row = declaration.original;
      if (!row.occupied ||
          _occupiedPlacements.contains(declaration) ||
          declaration.address.status == PlacementAddressStatus.invalid) {
        continue;
      }
      final selection = selections.putIfAbsent(
        declaration.profile,
        () => _PlacementSourceSelection.forProfile(declaration.profile),
      );
      final failure =
          selection?.failure(declaration, coverage) ??
          (_uncertainPlacements.contains(declaration) || selection == null
              ? StructuralProofFailure(
                  'Current membership or placement matching at ${declaration.effectiveAddress ?? declaration.group.binding.root} is unproved.',
                  'Restore unique current source membership and placement matching for this row, then rerun check.',
                )
              : null);
      final complete = failure == null;
      (complete ? violations : unknowns).add(
        inspectionDiagnostic(
          complete ? 'STRUCTURE_PLACEMENT_EMPTY' : 'STRUCTURE_UNAVAILABLE',
          complete
              ? 'Selected placement has no uniquely matched current owned source.'
              : failure.explain(
                  'Cannot establish current source occupancy for this placement.',
                ),
          recoveryHints: failure.recoveryHints,
          path: declaration.effectiveAddress,
          pointer: row.pointer,
          project: declaration.profile.project.id,
        ),
      );
    }
    _occupiedPlacements.clear();
    _uncertainPlacements.clear();
  }

  Set<String> _occupiedOwners(
    List<String> conflicts,
    Map<String, _OwnsOccupancyIndex> originals,
  ) {
    final witnessed = <String>{};
    for (final row in _files.values) {
      final owner = row.ownership.ownerId;
      if (owner != null &&
          !conflicts.any((path) => sourceDomainsOverlap(path, row.path))) {
        witnessed.add(owner);
        originals[owner]?.witness(row.path);
      }
    }
    return witnessed;
  }

  /// F consumes the once-decided D rows. Contradictions only downgrade them;
  /// progress never discovers candidates or promotes an assignment.
  // Source and declaration evidence pass through the same raw eligibility check.
  // Dependent uncertainty is prepared before the single coverage projection.
  // Once-only eligible policy evaluation prepares uncertainty before coverage.
  // ignore: halstead-volume, source-lines-of-code, cyclomatic-complexity, maintainability-index
  ({int analyzedFiles, Map<String, int> failedAssignmentsByProject})
  projectEvidence(
    Plan plan,
    Map<String, ProjectEvidence> evidence,
    Set<String> conflictedProjects,
  ) {
    // Repeated evidence is consumed after raw dissent and before the independent
    // recheck. These projections remain local to this terminal assessment.
    final roleAdmission = _admitManifestRoles(
      plan,
      evidence,
      conflictedProjects,
    );
    _admitConditionalDeclarations(
      plan,
      evidence,
      conflictedProjects,
      roleAdmission.unavailable,
    );
    final declarationPartial = <String>{};
    for (final project in evidence.entries) {
      if (conflictedProjects.contains(project.key)) continue;
      if (_admitDeclarations(
        plan,
        project.key,
        project.value.declarations,
        roleAdmission.unavailable,
      )) {
        declarationPartial.add(project.key);
      }
    }
    final repeated = _reconcileRepeatedEvidence(evidence, conflictedProjects);
    _admitQualifiedFacts(plan, evidence, conflictedProjects, repeated);
    final coverage = _projectFileCoverage(
      plan,
      evidence,
      conflictedProjects,
      repeated.groupCoverage,
    );
    final ordered = plan.projects.toList()
      ..sort((a, b) => comparePlanText(a.id, b.id));
    for (final project in ordered) {
      final acquired = evidence[project.id];
      final conflict = conflictedProjects.contains(project.id);
      _recordProjectCoverage(
        project,
        acquired,
        conflict ||
            repeated.partialProjects.contains(project.id) ||
            roleAdmission.partial.contains(project.id) ||
            declarationPartial.contains(project.id),
        coverage.projects[project.id] ?? (files: 0, analyzedFiles: 0),
      );
      if (acquired != null && !conflict) {
        _admitRequiredDeclarations(plan, project, acquired.declarations);
      }
    }
    return (
      analyzedFiles: coverage.analyzedFiles,
      failedAssignmentsByProject: coverage.failedAssignmentsByProject,
    );
  }

  // One terminal group admission preserves base and optional facet dispositions.
  // Keep eligibility, coverage and the exact per-context diagnostic in this same
  // terminal pass; its literal recovery adds no separate reconciliation stage.
  // ignore: halstead-volume, source-lines-of-code
  _RepeatedAdmission _reconcileRepeatedEvidence(
    Map<String, ProjectEvidence> evidence,
    Set<String> conflictedProjects,
  ) {
    final admitted = (
      groupCoverage: <SourceCell, WorkCoverage>{},
      withheld: Set<DirectDependencyFact>.identity(),
      partialProjects: <String>{},
      disputedFileFacets: Set<DirectDependencyFact>.identity(),
    );
    for (final entry in evidence.entries) {
      if (!conflictedProjects.contains(entry.key)) {
        _admitFactPairs(entry.key, entry.value, admitted);
      }
      for (final group in entry.value.takeRepeatedGroups()) {
        if (conflictedProjects.contains(entry.key)) {
          for (final cell in group) {
            cell.takeOperands();
          }
          continue;
        }
        final verdict = _reconcile(group, admitted.disputedFileFacets);
        admitted.withheld.addAll(verdict.withheld);
        for (final cell in group) {
          if (admitted.groupCoverage[cell] != WorkCoverage.partial) {
            admitted.groupCoverage[cell] = verdict.coverage;
          }
        }
        if (verdict.coverage != WorkCoverage.complete) {
          admitted.partialProjects.add(entry.key);
        }
        if (verdict.disagreement) {
          unknowns.add(
            inspectionDiagnostic(
              entry.value.request.repeatedEvidenceCode,
              '${entry.value.request.adapterLabel} context ${group.first.contextId} has inconsistent repeated evidence.',
              project: entry.key,
              path: group.first.file,
              recoveryHints: const [
                'Rerun check against stable source inputs and a consistent analysis context so repeated directive evidence agrees.',
              ],
            ),
          );
        }
      }
    }
    return admitted;
  }

  // One rejection pass retains fact identity, incomplete coverage and its
  // diagnostic, while downgrading each source's memberships only once.
  // ignore: halstead-volume
  void _admitFactPairs(
    String projectId,
    ProjectEvidence evidence,
    _RepeatedAdmission admitted,
  ) {
    // Partial coverage is idempotent per source. Remember only rejected sources
    // in this call so repeated invalid facts do not rescan their memberships.
    Set<String>? downgradedSources;
    for (final fact in evidence.facts) {
      if (evidence.candidates(fact.source).contains(fact.contextId)) continue;
      admitted.withheld.add(fact);
      admitted.partialProjects.add(projectId);
      if ((downgradedSources ??= <String>{}).add(fact.source)) {
        for (final cell in evidence.memberships(fact.source)) {
          admitted.groupCoverage[cell] = WorkCoverage.partial;
        }
      }
      final path = portableDiagnosticPath(fact.source);
      var message =
          '${evidence.request.adapterLabel} dependency fact has no admitted source/context pair.';
      if (path == null) {
        final identity = fact.source
            .split('/')
            .map(Uri.encodeComponent)
            .join('/');
        message = '$message Resource: $identity.';
      }
      unknowns.add(
        inspectionDiagnostic(
          evidence.request.repeatedEvidenceCode,
          message,
          project: projectId,
          path: path,
          recoveryHints: const [
            'Return dependency facts only for admitted source/context pairs, then rerun check.',
          ],
        ),
      );
    }
  }

  ({
    Map<String, ({int files, int analyzedFiles})> projects,
    int analyzedFiles,
    Map<String, int> failedAssignmentsByProject,
  })
  _projectFileCoverage(
    Plan plan,
    Map<String, ProjectEvidence> evidence,
    Set<String> conflictedProjects,
    Map<SourceCell, WorkCoverage> groupCoverage,
  ) {
    final coverage = <String, ({int files, int analyzedFiles})>{};
    final failedAssignmentsByProject = <String, int>{};
    var analyzedFiles = 0;
    for (final row in _files.values) {
      final analyzed = row.projectCoverage(
        plan,
        evidence,
        conflictedProjects,
        groupCoverage,
      );
      if (analyzed) analyzedFiles++;
      row.recordFailedAssignments(failedAssignmentsByProject);
      String? previousProjectId;
      for (final candidate in row.candidates) {
        final projectId = candidate.projectId;
        if (projectId == previousProjectId) continue;
        previousProjectId = projectId;
        final current = coverage[projectId] ?? (files: 0, analyzedFiles: 0);
        coverage[projectId] = (
          files: current.files + 1,
          analyzedFiles: current.analyzedFiles + (analyzed ? 1 : 0),
        );
      }
      final diagnostic = row.assignmentDiagnostic(plan);
      if (diagnostic != null) unknowns.add(diagnostic);
    }
    return (
      projects: coverage,
      analyzedFiles: analyzedFiles,
      failedAssignmentsByProject: Map.unmodifiable(failedAssignmentsByProject),
    );
  }

  void _recordProjectCoverage(
    PlanProject project,
    ProjectEvidence? result,
    bool conflict,
    ({int files, int analyzedFiles}) coverage,
  ) {
    final status = conflict ? 'partial' : result?.status ?? 'failed';
    projects.add({
      'project_id': project.id,
      'adapter': project.adapter,
      'status': status,
      'contexts': result?.contexts ?? [],
      'files': coverage.files,
      'analyzed_files': coverage.analyzedFiles,
    });
  }

  // Admit only eligible suppliers after the raw gate. Associate every actual
  // MAIN before publishing dependent uncertainty, so no alias can win by order.
  // Keep supplier association and the complete D-008 table in one terminal gate.
  // The primary declaration index is traversed directly.
  // Retaining a flat mirror would duplicate factual membership.
  // ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index, maximum-nesting-level
  ({
    Set<String> partial,
    Map<(String, String, String?), _ManifestRoleRefusal> unavailable,
  })
  _admitManifestRoles(
    Plan plan,
    Map<String, ProjectEvidence> evidence,
    Set<String> conflictedProjects,
  ) {
    final suppliers =
        <
          (String, String, String?),
          ({
            PackageDependencyBinding binding,
            bool admitted,
            bool source,
            ({String canonical, String? path})? manifest,
            String? refusal,
          })
        >{};
    final roles = <String, Set<String>>{};
    // One D-008 role table serves source and demanded endpoint suppliers.
    // Source provenance and reused association must be updated atomically.
    // Association and its captured refusal must update atomically for source/demand reuse.
    // ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code
    void associate(
      String project,
      PackageDependencyBinding binding,
      ({String canonical, String? path})? manifest, {
      bool source = false,
    }) {
      final role = binding.owner;
      if (role == null) return;
      final canonical = manifest?.canonical;
      final key = (project, binding.root, canonical);
      final previous = suppliers[key];
      if (previous != null) {
        // A demand can establish association first. Only real source acquisition
        // adds the independent Unit7 obligation, even when association is reused.
        if (source && !previous.source) {
          suppliers[key] = (
            binding: previous.binding,
            admitted: previous.admitted,
            source: true,
            manifest: previous.manifest,
            refusal: previous.refusal,
          );
        }
        return;
      }
      final format =
          plan.projectsById[project]?.format ??
          (throw StateError(
            'Manifest binding references undeclared project $project.',
          ));
      final physical = manifest?.path;
      final prefix = binding.root == './' ? '' : binding.root;
      final lexical = plan
          .owner('$prefix${format.mainManifestBasename}')
          .ownerId;
      final owner = physical == null ? null : plan.owner(physical);
      final admitted =
          owner != null &&
          (lexical != null
              ? owner.ownerId == lexical
              : owner.ownerId == null || owner.ownerId == role);
      final refusal = admitted
          ? null
          : physical == null
          ? 'portable physical manifest path is unavailable'
          : owner?.ownership != 'owned'
          ? switch (owner?.ownership) {
              'outside_scope' =>
                'physical manifest is outside inspection scope',
              'excluded' => 'physical manifest is excluded from inspection',
              'unowned' => 'physical manifest has no owner in inspection scope',
              _ => 'physical owner evidence is unavailable',
            }
          : 'physical owner ${owner?.ownerId} disagrees with ${lexical == null ? 'binding role $role' : 'lexical owner $lexical'}';
      suppliers[key] = (
        binding: binding,
        admitted: admitted,
        source: source,
        manifest: manifest,
        refusal: refusal,
      );
      if (canonical != null) roles.putIfAbsent(canonical, () => {}).add(role);
    }

    for (final project in evidence.entries) {
      if (conflictedProjects.contains(project.key)) continue;
      for (final root in project.value.declarations.entries) {
        final binding = plan.manifestBinding(project.key, root.key);
        if (binding != null && root.value.selectedForDeclarations) {
          associate(
            project.key,
            binding,
            root.value.mainManifest,
            source: true,
          );
        }
        for (final collection in root.value.collections.values) {
          for (final occurrences in collection.names.values) {
            for (final occurrence in occurrences) {
              final detail = occurrence.detail;
              if (detail == null || detail.manifest == null) continue;
              for (final ref in detail.targets) {
                final target = plan.manifestBinding(ref.$1, ref.$2);
                if (target != null) associate(ref.$1, target, detail.manifest);
              }
            }
          }
        }
      }
    }
    final partial = <String>{};
    final unavailable = <(String, String, String?), _ManifestRoleRefusal>{};
    for (final entry in suppliers.entries) {
      final supplier = entry.value;
      final (project, _, canonical) = entry.key;
      if (supplier.admitted && (roles[canonical]?.length ?? 0) <= 1) {
        continue;
      }
      final binding = supplier.binding;
      final prefix = binding.root == './' ? '' : binding.root;
      final resource =
          supplier.manifest?.path ??
          (canonical == null
              ? 'binding ${binding.root}'
              : Uri.file(canonical).toString());
      final competing = (roles[canonical]?.length ?? 0) > 1;
      final registered = roles[canonical]?.toList() ?? <String>[];
      registered.sort();
      final refusal = (
        message: competing
            ? 'Manifest role at ${binding.root}: physical manifest $resource has competing roles ${registered.join(', ')}.'
            : 'Manifest role at ${binding.root} for $resource: ${supplier.refusal}.',
        recoveryHint: competing
            ? 'Align the registered roles for the same physical manifest $resource and rerun check.'
            : 'Provide portable physical owner evidence compatible with binding ${binding.root} and role ${binding.owner} for $resource, then rerun check.',
      );
      unavailable[entry.key] = refusal;
      if (!supplier.source || !binding.requiresRole) continue;
      partial.add(project);
      // Native failure already carries its attributed issue.
      if (canonical == null) continue;
      final format =
          plan.projectsById[project]?.format ??
          (throw StateError(
            'Manifest binding references undeclared project $project.',
          ));
      unknowns.add(
        inspectionDiagnostic(
          'PACKAGE_DEPENDENCY_ANALYSIS_FAILED',
          refusal.message,
          project: project,
          path: '$prefix${format.mainManifestBasename}',
          pointer: binding.pointer,
          recoveryHints: [refusal.recoveryHint],
        ),
      );
    }
    return (partial: partial, unavailable: unavailable);
  }

  // This traversal preserves one principal finding for every occurrence.
  // Dependent uncertainty is emitted after placement and name admission.
  // ignore: source-lines-of-code, halstead-volume, maximum-nesting-level, cyclomatic-complexity
  bool _admitDeclarations(
    Plan plan,
    String project,
    PackageDeclarationIndex index,
    Map<(String, String, String?), _ManifestRoleRefusal> unavailableRoles,
  ) {
    var partial = false;
    for (final root in index.entries) {
      for (final collection in root.value.collections.entries) {
        if (!collection.value.selectedForDeclarations) continue;
        for (final name in collection.value.names.entries) {
          final decision = plan.declarationPermission(
            project,
            root.key,
            collection.key,
            name.key,
          );
          if (decision.decision == 'allowed') {
            final constraint = plan.declarationConstraint(
              project,
              root.key,
              collection.key,
              name.key,
            );
            if (constraint != null) {
              for (final occurrence in name.value) {
                final finding = _declarationConstraint(
                  plan,
                  project,
                  root.key,
                  root.value.mainManifest?.canonical,
                  collection.key,
                  name.key,
                  occurrence,
                  constraint,
                  unavailableRoles,
                );
                if (finding == null) continue;
                if (finding['code'] == 'PACKAGE_DEPENDENCY_ANALYSIS_FAILED') {
                  unknowns.add(finding);
                  partial = true;
                } else {
                  violations.add(finding);
                }
              }
            }
            continue;
          }
          final destination = decision.decision == 'denied'
              ? violations
              : unknowns;
          for (final occurrence in name.value) {
            destination.add(
              inspectionDiagnostic(
                decision.decision == 'denied'
                    ? decision.reason == 'declaration_wrong_root'
                          ? 'PACKAGE_DEPENDENCY_WRONG_ROOT'
                          : 'PACKAGE_DEPENDENCY_NOT_ALLOWED'
                    : 'PACKAGE_DEPENDENCY_ANALYSIS_FAILED',
                'Dependency ${name.key} in ${collection.key} at ${root.key} is ${decision.decision}.',
                project: project,
                path: occurrence.path,
                pointer: decision.rulePointer,
              ),
            );
          }
        }
      }
    }
    return partial;
  }

  // Group original selections once, then reuse membership and primary-index lookups.
  // Keep this local projection with its sole consuming pass, without a second registry.
  // ignore: cyclomatic-complexity, halstead-volume
  void _admitConditionalDeclarations(
    Plan plan,
    Map<String, ProjectEvidence> evidence,
    Set<String> conflictedProjects,
    Map<(String, String, String?), _ManifestRoleRefusal> unavailableRoles,
  ) {
    final rules =
        <
          PackageDiscoveryProfile,
          Map<PackageDependencyBinding, List<DeclarationPresenceObligation>>
        >{};
    for (final profile in plan.structure.discovery.values) {
      for (final rule
          in profile.membership?.declarationPresence ??
              <DeclarationPresenceObligation>[]) {
        if (rule.mainRequired.isEmpty) continue;
        rules
            .putIfAbsent(profile, () => {})
            .putIfAbsent(rule.binding, () => [])
            .add(rule);
      }
    }
    if (rules.isEmpty) return;
    for (final package in membership?.packages ?? <PackageMembershipFact>[]) {
      final project = package.profile.project.id;
      final original = evidence[project]?.declarations[package.binding.root];
      final native = conflictedProjects.contains(project) ? null : original;
      for (final rule
          in rules[package.profile]?[package.binding] ??
              <DeclarationPresenceObligation>[]) {
        _admitConditionalDeclaration(
          plan,
          package,
          rule,
          native,
          mainPath: original?.mainPath,
          roleFailure:
              unavailableRoles[(
                project,
                package.binding.root,
                native?.mainManifest?.canonical,
              )],
        );
      }
    }
  }

  // Attribution and conditional absence consume the same original rule and native
  // facets, preserving their independent negative/unknown decisions together.
  // Occurrence violations and required absence share one owner condition and lazy MAIN/role cause; separating them would duplicate conditional precedence.
  // ignore: number-of-parameters, source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index
  void _admitConditionalDeclaration(
    Plan plan,
    PackageMembershipFact package,
    DeclarationPresenceObligation rule,
    PackageDeclarationRoot? native, {
    required String? mainPath,
    required _ManifestRoleRefusal? roleFailure,
  }) {
    final active = package.hasCurrentOwner(rule.owner);
    final project = package.profile.project.id;
    late final failure = active == null
        ? StructuralProofFailure(
            'Owner condition ${rule.owner} in ${package.binding.root} is unproved. ${package.failure?.message ?? 'Current source membership is unavailable.'}',
            package.failure?.recoveryHint ?? 'Restore complete source membership for this owner condition, then rerun check.',
          )
        : roleFailure != null
        ? StructuralProofFailure(roleFailure.message, roleFailure.recoveryHint)
        : StructuralProofFailure(
            'MAIN document ${mainPath ?? package.binding.root} is ${native?.mainFact?.documentStatus ?? 'unavailable'}; complete raw MAIN dependency-name membership is unproved.',
            'Restore the MAIN document and finish its selected dependency-name scans, then rerun check.',
          );
    for (final entry in rule.mainRequired.entries) {
      for (final occurrence
          in native?.occurrencesOf(entry.key) ??
              <PackageDependencyOccurrence>[]) {
        if (active == true && roleFailure == null) continue;
        final cause = active == false ? null : failure;
        (active == false ? violations : unknowns).add(
          inspectionDiagnostic(
            active == false
                ? 'STRUCTURE_DECLARATION_WRONG_OWNER'
                : 'STRUCTURE_UNAVAILABLE',
            cause.explain(
              'Dependency ${entry.key} at ${package.binding.root} requires actual owner ${rule.owner}.',
            ),
            recoveryHints: cause.recoveryHints,
            project: project,
            path: occurrence.path,
            pointer: entry.value,
          ),
        );
      }
      if (active == false) continue;
      final presence = native?.mainNamePresence(entry.key);
      final decision = plan.requiredPresence(
        entry.value,
        present: presence?.present ?? false,
        namesComplete: active == true && (presence?.complete ?? false),
      );
      if (decision.decision == 'allowed') continue;
      final cause = decision.decision == 'undetermined' ? failure : null;
      (decision.decision == 'denied' ? violations : unknowns).add(
        inspectionDiagnostic(
          decision.decision == 'denied'
              ? 'PACKAGE_DEPENDENCY_REQUIRED_MISSING'
              : 'STRUCTURE_UNAVAILABLE',
          cause.explain(
            'Conditional MAIN dependency ${entry.key} at ${package.binding.root} is ${decision.decision}.',
          ),
          recoveryHints: cause.recoveryHints,
          project: project,
          path: mainPath ?? package.binding.root,
          pointer: entry.value,
        ),
      );
    }
  }

  void _admitRequiredDeclarations(
    Plan plan,
    PlanProject project,
    PackageDeclarationIndex index,
  ) {
    for (final selection in plan.requiredDependencies(project.id)) {
      final collection =
          index[selection.root]?.collections[selection.collection];
      for (final name in selection.names.keys) {
        final decision = plan.requiredDeclarationPermission(
          project.id,
          selection.root,
          selection.collection,
          name,
          present: collection?.names.containsKey(name) ?? false,
          namesComplete: collection?.mainNamesComplete ?? false,
        );
        if (decision.decision != 'denied') continue;
        final prefix = selection.root == './' ? '' : selection.root;
        violations.add(
          inspectionDiagnostic(
            'PACKAGE_DEPENDENCY_REQUIRED_MISSING',
            'Dependency $name in ${selection.collection} at ${selection.root} is required but missing.',
            project: project.id,
            path: '$prefix${project.format.mainManifestBasename}',
            pointer: decision.rulePointer,
          ),
        );
      }
    }
  }

  // This terminal transaction owns qualified publication, coverage adjustment
  // and both graph consumers; keeping it together makes their lifetime explicit.
  // Selector callbacks and graph lifetimes remain in this single terminal transaction.
  // ignore: halstead-volume, cyclomatic-complexity, source-lines-of-code
  void _admitQualifiedFacts(
    Plan plan,
    Map<String, ProjectEvidence> evidence,
    Set<String> conflictedProjects,
    _RepeatedAdmission repeated,
  ) {
    final reachability =
        plan.forbiddenReachability.isNotEmpty ||
        plan.structure.needsDependencyGraph;
    final files = plan.intraModuleFileCycles || reachability
        ? CodeFileDependencies(
            reachability: reachability,
            namedTargets: plan.forbiddenReachability.any(
              (rule) => rule.usesNamedTargets,
            ),
            structural: plan.forbiddenReachability.any(
              (rule) => rule.usesOwnership,
            ),
            isCorpusFile: _files.containsKey,
          )
        : null;
    final cycles = CodeDependencyCycles(
      plan.intraModuleFileCycles ? files : null,
    );
    for (final entry in evidence.entries) {
      if (conflictedProjects.contains(entry.key)) continue;
      final identityUnknowns = _admitSourceFindings(entry.key, entry.value);
      final unknownFiles = _admitProjectFacts(
        plan,
        entry.key,
        entry.value.facts.where((fact) => !repeated.withheld.contains(fact)),
        repeated.disputedFileFacets,
        cycles,
        files,
      );
      unknownFiles.addAll(identityUnknowns);
      if (unknownFiles.isNotEmpty) repeated.partialProjects.add(entry.key);
      for (final cell in entry.value.cells) {
        if (unknownFiles.contains((cell.file, cell.contextId)) &&
            (repeated.groupCoverage[cell] ?? cell.coverage) ==
                WorkCoverage.complete) {
          repeated.groupCoverage[cell] = WorkCoverage.partial;
        }
      }
    }
    violations.addAll(cycles.diagnostics());
    if (files != null && reachability) {
      if (plan.structure.needsDependencyGraph) {
        missingDependencies.addAll(
          _missingDependencies(plan.structure, files, _usersByRoot),
        );
      }
      violations.addAll(
        reachabilityDiagnostics(
          plan.forbiddenReachability,
          files,
          unmatchedReachability,
          owner: (path) =>
              _files[path]?.ownership.ownerId ?? files.terminalOwner(path),
          inSubsystem: plan.moduleInSubsystem,
        ),
      );
    }
  }

  // Compare eligible context findings once per file before admitting a source
  // verdict; disagreements retain their original coverage and rule attribution.
  // ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code
  Set<(String, String)> _admitSourceFindings(
    String project,
    ProjectEvidence evidence,
  ) {
    final unknownFiles = <(String, String)>{};
    final byFile = <String, List<SourceCell>>{};
    for (final cell in evidence.cells) {
      (byFile[cell.file] ??= []).add(cell);
    }
    for (final peers in byFile.values) {
      final cell = peers.first;
      if (_files[cell.file]?.assignment != _Assignment.assigned) {
        continue;
      }
      final findings = peers
          .map((peer) => (peer.finding?.code, peer.finding?.pointer))
          .toSet();
      if (findings.length > 1) {
        unknowns.add(
          inspectionDiagnostic(
            'SOURCE_IDENTITY_CONFLICT',
            'Compiler contexts disagree about source module identity.',
            path: cell.file,
            project: project,
            pointer: peers.map((peer) => peer.finding).nonNulls.first.pointer,
          ),
        );
        unknownFiles.addAll(peers.map((peer) => (peer.file, peer.contextId)));
        continue;
      }
      final finding = cell.finding;
      if (finding == null ||
          !peers.every(
            (peer) =>
                peer.coverage == WorkCoverage.complete ||
                peer.coverage == WorkCoverage.partial,
          )) {
        continue;
      }
      violations.add(
        inspectionDiagnostic(
          finding.code,
          finding.message,
          path: cell.file,
          project: project,
          pointer: finding.pointer,
        ),
      );
    }
    return unknownFiles;
  }

  // Fact admission and the terminal collector share one pass. A parameter
  // carrier would group distinct inputs without adding a responsibility.
  // ignore: number-of-parameters
  Set<(String, String)> _admitProjectFacts(
    Plan plan,
    String projectId,
    Iterable<DirectDependencyFact> surviving,
    Set<DirectDependencyFact> disputedFileFacets,
    CodeDependencyCycles cycles,
    CodeFileDependencies? files,
  ) {
    final unknownFiles = <(String, String)>{};
    final rules = plan.structure;
    for (final fact in surviving) {
      facts.add(InspectionFactRow(projectId, fact));
      if (fact.target case final DirectNamedTarget named) {
        files?.addNamed(
          fact,
          projectId,
          sourceOwner: _files[fact.source]?.ownership.ownerId,
          targetOwner: plan.declaredDependencyOwner(named.dependencyKey),
        );
        if (rules.dependencyRoots.isNotEmpty) {
          _recordDependencyUser(rules, named.dependencyKey, fact.source);
        }
        if (_admitNamedBoundary(
          plan,
          projectId,
          fact,
          disputedFileFacets.contains(fact),
        )) {
          unknownFiles.add((fact.source, fact.contextId));
        }
      } else {
        _admitLocalBoundary(plan, projectId, fact, cycles, files);
      }
    }
    return unknownFiles;
  }

  void _recordDependencyUser(
    StructuralConfiguration rules,
    String key,
    String source,
  ) {
    final root = rules.dependencyRoots[key];
    if (root != null) ((_usersByRoot[root] ??= {})[key] ??= {}).add(source);
  }

  void _checkDirective(
    Plan plan,
    DirectDependencyFact fact,
    String project,
    Map<String, Object?> dependency,
  ) {
    final rules = plan.structure;
    if (rules.forbidSelfDependencies &&
        fact.target is DirectLocalTarget &&
        (fact.target as DirectLocalTarget).path == fact.source) {
      violations.add(
        inspectionDiagnostic(
          'SELF_DEPENDENCY',
          'A file cannot depend on itself.',
          path: fact.source,
          project: project,
          pointer: '/structure/forbid_self_dependencies',
          range: directRangeWire(fact.source, fact.span),
          dependency: dependency,
        ),
      );
    }
    final finding = fact.finding;
    if (finding == null) return;
    violations.add(
      inspectionDiagnostic(
        finding.code,
        finding.message,
        path: fact.source,
        project: project,
        pointer: finding.pointer,
        range: directRangeWire(fact.source, fact.span),
        dependency: dependency,
      ),
    );
  }

  // One admission shares the permission and established owners with structural,
  // direct and graph consumers; splitting it would detach their qualification.
  // ignore: number-of-parameters, cyclomatic-complexity, halstead-volume, source-lines-of-code
  void _admitLocalBoundary(
    Plan plan,
    String projectId,
    DirectDependencyFact fact,
    CodeDependencyCycles cycles,
    CodeFileDependencies? files,
  ) {
    final sourceOwnership = _files[fact.source]?.ownership;
    final localPair = switch (fact.target) {
      DirectLocalTarget(path: final path?) => plan.localPathPermission(
        fact.source,
        path,
        includeDirect: false,
        assigned: (source: sourceOwnership, target: _files[path]?.ownership),
      ),
      _ => null,
    };
    final dependency = dependencyWire(
      fact,
      localPair?.source?.ownerId ?? sourceOwnership?.ownerId,
      localPair?.target.ownerId,
    );
    _checkDirective(plan, fact, projectId, dependency);
    if (fact.target case DirectLocalTarget(path: final path?)
        when !plan.forbiddenDependencies.isEmpty) {
      _recordDirectViolations(
        plan
            .directLocalMatches(
              fact.source,
              path,
              sourceOwnership: localPair?.source ?? sourceOwnership,
              targetOwnership: localPair?.target,
            )
            .rules,
        projectId,
        fact,
        dependency,
      );
    }
    final violation = _boundary(
      projectId,
      fact,
      cycles,
      files,
      localPair,
      sourceOwnership?.ownerId,
    );
    if (violation != null) violations.add(violation);
  }

  // One Plan result supplies independent uncertainty and its principal diagnostic.
  // Direct and ordinary uncertainty meet here so one occurrence emits one unknown.
  // ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity
  bool _admitNamedBoundary(
    Plan plan,
    String projectId,
    DirectDependencyFact fact,
    bool disputedFile,
  ) {
    final target = fact.target as DirectNamedTarget;
    final ownership = _files[fact.source]?.ownership;
    final targetOwner = plan.declaredDependencyOwner(target.dependencyKey);
    final dependency = dependencyWire(fact, ownership?.ownerId, targetOwner);
    _checkDirective(plan, fact, projectId, dependency);
    if (!plan.hasNonlocalConstraints && plan.forbiddenDependencies.isEmpty) {
      return false;
    }
    final direct = plan.directNamedMatches(
      fact.source,
      target.dependencyKey,
      disputedFile ? null : target.entryFile,
      sourceOwnership: ownership,
    );
    _recordDirectViolations(direct.rules, projectId, fact, dependency);
    final verdict = _ordinaryNamedVerdict(
      plan,
      fact,
      ownership,
      disputedFile ? null : target.entryFile,
    );
    final fileUnknown = direct.needsEntry || (verdict?.fileUnknown ?? false);
    if (fileUnknown) {
      final detail = _entryFileDiagnostic(
        target.dependencyKey,
        target.entryFileFailure,
        disputedFile,
      );
      unknowns.add(
        inspectionDiagnostic(
          'EXTERNAL_DEPENDENCY_ANALYSIS_FAILED',
          detail.message,
          path: fact.source,
          project: projectId,
          range: directRangeWire(fact.source, fact.span),
          recoveryHints: detail.hints,
        ),
      );
    }
    if (verdict?.decision case final decision?
        when decision.decision == 'denied') {
      _recordNamedViolation(decision, projectId, fact, dependency);
    }
    return fileUnknown;
  }

  void _recordDirectViolations(
    Iterable<DirectDependencyRule> rules,
    String project,
    DirectDependencyFact fact,
    Map<String, Object?> dependency,
  ) {
    final target = switch (fact.target) {
      DirectLocalTarget(path: final path) => path,
      DirectNamedTarget(dependencyKey: final key, identity: final identity) =>
        '$key ($identity)',
      _ => null,
    };
    Map<String, Object?>? range;
    for (final rule in rules) {
      violations.add(
        inspectionDiagnostic(
          'DEPENDENCY_FORBIDDEN',
          'Direct dependency from ${fact.source} to $target is forbidden by ${rule.id}.',
          path: fact.source,
          project: project,
          range: range ??= directRangeWire(fact.source, fact.span),
          pointer: rule.pointer,
          dependency: dependency,
        ),
      );
    }
  }

  void _recordNamedViolation(
    PolicyDecision decision,
    String projectId,
    DirectDependencyFact fact,
    Map<String, Object?> dependency,
  ) {
    final target = fact.target as DirectNamedTarget;
    final foreignOwner = decision.reason == 'external_owned_by_other';
    violations.add(
      inspectionDiagnostic(
        foreignOwner
            ? 'EXTERNAL_DEPENDENCY_OWNED_BY_OTHER'
            : 'EXTERNAL_DEPENDENCY_NOT_ALLOWED',
        foreignOwner
            ? 'External dependency ${target.dependencyKey} is assigned to another module by ${decision.rulePointer}.'
            : 'External dependency ${target.dependencyKey} is not allowed by ${decision.rulePointer}.',
        path: fact.source,
        project: projectId,
        range: directRangeWire(fact.source, fact.span),
        pointer: decision.rulePointer,
        dependency: dependency,
      ),
    );
  }
}

Set<(PackageDiscoveryProfile, PackageDependencyBinding)> _knownUnownedBindings(
  Plan plan,
  Iterable<MembershipFileFact> files,
) {
  if (!plan.structure.discovery.values.any(
    (profile) => profile.membership?.singular == true,
  )) {
    return const {};
  }
  return {
    for (final file in files)
      if (file.profile.membership?.singular == true &&
          file.sourceAvailable &&
          file.ownership.ownerId == null)
        for (final root in file.roots) (file.profile, root.binding),
  };
}

InspectionAssessment assignEvidence(
  Plan plan,
  List<String> corpus,
  Map<String, ProjectEvidence> evidence,
) {
  final result = InspectionAssessment();
  result._assignFiles(plan, corpus, evidence);
  return result;
}

({PolicyDecision decision, bool fileUnknown})? _ordinaryNamedVerdict(
  Plan plan,
  DirectDependencyFact fact,
  Ownership? ownership,
  String? targetFile,
) {
  if (!plan.hasNonlocalConstraints) return null;
  final module = (ownership ?? plan.owner(fact.source)).ownerId;
  if (module == null) return null;
  final target = fact.target as DirectNamedTarget;
  return plan.nonlocalUseVerdicts(
    module,
    target.dependencyKey,
    specifier: fact.specifier,
    targetFile: targetFile,
  );
}

// Local-target precedence selects one diagnostic; Plan owns denial provenance.
// Keeping these branches together preserves the ordered local-target, graph
// and public-file precedence while dispatching named facts to their own branch.
// Reuse the ownership classification while feeding the local terminal
// collector. A second projection would repeat this boundary work.
// ignore: cyclomatic-complexity, number-of-parameters
Map<String, Object?>? _boundary(
  String projectId,
  DirectDependencyFact fact,
  CodeDependencyCycles cycles,
  CodeFileDependencies? files,
  ({Ownership? source, Ownership target, PolicyDecision? decision})? pair,
  String? admittedSourceOwner,
) {
  final target = fact.target;
  if (target is! DirectLocalTarget) return null;
  final source = fact.source;
  final sourceOwner = pair?.source?.ownerId ?? admittedSourceOwner;
  cycles.add(sourceOwner, pair?.target.ownerId, fact, projectId);
  files?.add(sourceOwner, pair?.target.ownerId, fact, projectId);
  final result = _localBoundaryResult(
    pair?.target ?? const Ownership('', 'outside_scope', null),
    pair?.decision,
  );
  final code = result?.code;
  final pointer = result?.pointer;
  return code == null
      ? null
      : inspectionDiagnostic(
          code,
          'Local dependency violates the declared boundary.',
          path: source,
          project: projectId,
          range: directRangeWire(source, fact.span),
          pointer: pointer,
          dependency: dependencyWire(fact, sourceOwner, pair?.target.ownerId),
        );
}

// One mapping for every admitted local-target consumer.
({String code, String? pointer})? _localBoundaryResult(
  Ownership target,
  PolicyDecision? decision,
) {
  if (target.ownership != 'owned') {
    return (
      code: switch (target.ownership) {
        'excluded' => 'LOCAL_TARGET_EXCLUDED',
        'outside_scope' => 'LOCAL_TARGET_OUTSIDE_SCOPE',
        _ => 'LOCAL_TARGET_UNOWNED',
      },
      pointer: null,
    );
  }
  if (decision == null || decision.decision != 'denied') return null;
  return (
    code: switch (decision.reason) {
      'target_not_public' => 'TARGET_NOT_PUBLIC',
      _ => 'DEPENDENCY_NOT_ALLOWED',
    },
    pointer: decision.rulePointer,
  );
}

// Native facts have already proved form/root/name and exact physical identity.
// The declaration role is an ID; the manifest is never made into a source file.
// Keep logical attribution, factual stages and transient role admission explicit
// through one principal decision, rather than a second permission engine/model.
// ignore: source-lines-of-code, number-of-parameters, halstead-volume, cyclomatic-complexity, maintainability-index
Map<String, Object?>? _declarationConstraint(
  Plan plan,
  String project,
  String root,
  String? sourceManifest,
  String collection,
  String name,
  PackageDependencyOccurrence occurrence,
  DependencyPathConstraint constraint,
  Map<(String, String, String?), _ManifestRoleRefusal> unavailableRoles,
) {
  final detail = occurrence.detail;
  final stage = detail?.stage ?? 'source';
  final refusal = detail?.refusal;
  final refusedAt = refusal?.sourceRange;
  final pointer = stage == 'name'
      ? constraint.pointer
      : '${constraint.pointer}/$stage';
  Map<String, Object?> finding(
    String code,
    String? rule, {
    _ManifestRoleRefusal? role,
  }) {
    final principalRefusal =
        detail?.status != 'valid' ||
            code == 'PACKAGE_DEPENDENCY_ANALYSIS_FAILED'
        ? refusal
        : null;
    return inspectionDiagnostic(
      code,
      'Dependency $name in $collection at $root cannot satisfy $stage.${principalRefusal == null ? (role == null ? '' : ' ${role.message}') : ' ${principalRefusal.operation} at ${principalRefusal.resource}${refusedAt == null ? '' : diagnosticCoordinates(refusedAt)}: ${principalRefusal.reason}'}',
      project: project,
      path: occurrence.path,
      pointer: rule,
      recoveryHints: [
        if (principalRefusal != null)
          principalRefusal.recoveryHint
        else if (role != null)
          role.recoveryHint,
      ],
    );
  }

  if (detail?.status == 'invalid') {
    return finding('PACKAGE_DEPENDENCY_CONSTRAINT_VIOLATION', pointer);
  }
  if (detail == null || detail.status != 'valid') {
    return finding('PACKAGE_DEPENDENCY_ANALYSIS_FAILED', pointer);
  }
  final entry = detail.entry;
  if (entry == null) {
    return finding('PACKAGE_DEPENDENCY_ANALYSIS_FAILED', pointer);
  }
  final target = plan.owner(entry);
  final targetScope = _localBoundaryResult(target, null);
  if (targetScope != null) {
    return finding(targetScope.code, targetScope.pointer);
  }
  _ManifestRoleRefusal? targetRole;
  for (final ref in detail.targets) {
    targetRole ??=
        unavailableRoles[(ref.$1, ref.$2, detail.manifest?.canonical)];
  }
  if (!detail.rootCandidatesComplete ||
      detail.manifest == null ||
      detail.targets.isEmpty ||
      targetRole != null) {
    return finding(
      'PACKAGE_DEPENDENCY_ANALYSIS_FAILED',
      '${constraint.pointer}/entrypoint',
      role:
          targetRole ??
          (
            message:
                'Required target role or physical manifest facet is unavailable for the demanded dependency $name.',
            recoveryHint:
                'Provide complete physical target and registered role evidence for $name, then rerun check.',
          ),
    );
  }
  if (detail.targets.any(
    (ref) => target.ownerId != plan.manifestBinding(ref.$1, ref.$2)?.owner,
  )) {
    return finding(
      'PACKAGE_DEPENDENCY_CONSTRAINT_VIOLATION',
      '${constraint.pointer}/entrypoint',
    );
  }
  final sourceOwner = plan.manifestBinding(project, root)?.owner;
  if (sourceOwner == null ||
      unavailableRoles.containsKey((project, root, sourceManifest))) {
    return finding(
      'PACKAGE_DEPENDENCY_ANALYSIS_FAILED',
      '${constraint.pointer}/entrypoint',
      role:
          unavailableRoles[(project, root, sourceManifest)] ??
          (
            message: 'Binding $root has no known declaration role.',
            recoveryHint:
                'Register the declaration role for binding $root and rerun check.',
          ),
    );
  }
  final permission = plan.declarationEntryPermission(sourceOwner, target);
  final denied = _localBoundaryResult(permission.target, permission.decision);
  return denied == null ? null : finding(denied.code, denied.pointer);
}

// Terminal repeated-cell reconciliation stays at the existing fact/policy owner.
// Facts are original append references, not another raw-evidence authority.
({WorkCoverage coverage, bool disagreement, Set<DirectDependencyFact> withheld})
_reconcile(
  List<SourceCell> group,
  Set<DirectDependencyFact> disputedFileFacets,
) {
  final withheld = Set<DirectDependencyFact>.identity();
  final collected = _collectRepeatedOperands(group, withheld);
  var disagreement = collected.disagreement;
  for (final operands in collected.slots.values) {
    // Evaluate every slot even after an earlier contradiction.
    if (_reconcileSlot(operands, withheld, disputedFileFacets)) {
      disagreement = true;
    }
  }
  return (
    coverage: disagreement
        ? WorkCoverage.partial
        : _workCoverage(group.map((cell) => cell.coverage)),
    disagreement: disagreement,
    withheld: withheld,
  );
}

// Supplying-cell identity, slot inventory, withheld originals and completeness
// belong to this one terminal pass; splitting it would fragment reconciliation.
// ignore: halstead-volume, cyclomatic-complexity
({Map<(int, int), List<DirectiveOperand>> slots, bool disagreement})
_collectRepeatedOperands(
  List<SourceCell> group,
  Set<DirectDependencyFact> withheld,
) {
  final slots = <(int, int), List<DirectiveOperand>>{};
  Set<Object>? completeInventory;
  var disagreement = false;
  for (final cell in group) {
    final inventory = <Object>{};
    for (final operand in cell.takeOperands()) {
      withheld.add(operand.fact);
      if (operand.fact.source != cell.file ||
          operand.fact.contextId != cell.contextId) {
        disagreement = true;
        continue;
      }
      final slot = (operand.locus, operand.fact.branch ?? 0);
      if (cell.coverage == WorkCoverage.complete) {
        inventory.add((slot.$1, slot.$2, _wire(operand.fact)));
      }
      slots.putIfAbsent(slot, () => []).add(operand);
    }
    if (cell.coverage == WorkCoverage.complete) {
      final first = completeInventory;
      if (first == null) {
        completeInventory = inventory;
      } else if (first.length != inventory.length ||
          !first.containsAll(inventory)) {
        disagreement = true;
      }
    }
  }
  return (slots: slots, disagreement: disagreement);
}

// Base compatibility, every positive facet and wire dedup form one transaction.
// ignore: halstead-volume, cyclomatic-complexity
bool _reconcileSlot(
  List<DirectiveOperand> operands,
  Set<DirectDependencyFact> withheld,
  Set<DirectDependencyFact> disputedFileFacets,
) {
  final endpoints = <Object>{};
  for (final operand in operands) {
    final endpoint = _endpoint(operand.fact.target);
    if (endpoint != null) endpoints.add(endpoint);
  }
  if (endpoints.length > 1 ||
      operands.map((o) => _shape(o.fact)).toSet().length > 1) {
    return true;
  }
  // Fold every actual compatible positive before wire dedup discards suppliers.
  final fileFacets = <String?>{
    for (final operand in operands)
      if (operand.fact.target case final DirectNamedTarget target)
        target.entryFile,
  };
  if (fileFacets.length > 1) {
    disputedFileFacets.addAll(operands.map((operand) => operand.fact));
  }
  final unique = <Object>{};
  for (final operand in operands) {
    if (endpoints.isNotEmpty && operand.fact.target is DirectUnresolvedTarget) {
      continue;
    }
    if (unique.add(_wire(operand.fact))) withheld.remove(operand.fact);
  }
  return false;
}

WorkCoverage _workCoverage(Iterable<WorkCoverage> states) {
  var attempted = false;
  var allComplete = true;
  var useful = false;
  for (final state in states) {
    final complete = state == WorkCoverage.complete;
    attempted = attempted || state != WorkCoverage.notAttempted;
    allComplete = allComplete && complete;
    useful = useful || complete || state == WorkCoverage.partial;
  }
  if (!attempted) return WorkCoverage.notAttempted;
  if (allComplete) return WorkCoverage.complete;
  return useful ? WorkCoverage.partial : WorkCoverage.failed;
}

({String message, List<String> hints}) _entryFileDiagnostic(
  String key,
  DirectEntryFileFailure? failure,
  bool disputed,
) {
  if (disputed) {
    return (
      message:
          'Compatible repeated contexts supplied conflicting or incomplete entry-file evidence for external dependency $key.',
      hints: [
        'Reconcile the prepared entry-file evidence for this directive operand across its supplying contexts, then rerun check.',
      ],
    );
  }
  final detail = switch (failure) {
    DirectEntryFileFailure.nonportablePath => (
      'is unavailable: the canonical entry path is not a portable repository file path',
      'Use a portable canonical entry path in the prepared dependency namespace, then rerun check.',
    ),
    DirectEntryFileFailure.outsideNamespace => (
      'is unavailable: the canonical target is outside the verified dependency namespace',
      'Repair the selected dependency namespace mapping outside check, then rerun check.',
    ),
    null => ('is unavailable or inconsistent', null),
  };
  return (
    message:
        'The selected entry file for external dependency $key ${detail.$1}.',
    hints: [?detail.$2],
  );
}

Object? _endpoint(DirectTarget target) => switch (target) {
  DirectLocalTarget() => ('local', target.canonicalFileUri, target.path),
  DirectNamedTarget() => (target.kind, target.identity, target.dependencyKey),
  DirectUnresolvedTarget() => null,
};

// Span path always equals source. The span record compares all four coordinates.
Object _shape(DirectDependencyFact fact) =>
    (fact.source, fact.span, fact.kind, fact.specifier, fact.typeOnly);

Object _wire(DirectDependencyFact fact) => (
  fact.contextId,
  _shape(fact),
  switch (fact.target) {
    final DirectLocalTarget target => (
      'local',
      target.canonicalFileUri,
      target.path,
      target.viaPath,
    ),
    final DirectNamedTarget target => (target.kind, target.identity),
    DirectUnresolvedTarget() => 'unresolved',
  },
);

// Already assigned owners select this temporary path trie. Duplicate paths share
// witnesses and coverage, while each declaration retains its diagnostic pointer.
class _OwnsOccupancyIndex {
  final children = <String, _OwnsOccupancyIndex>{};
  final obligations = <String, _OwnsOccupancyObligation>{};
  _OwnsOccupancyObligation? directory;
  _OwnsOccupancyObligation? exact;
  _OwnsOccupancyIndex([Iterable<OriginalOwnsOccurrence> originals = const []]) {
    for (final original in originals) {
      final obligation = obligations.putIfAbsent(
        original.path,
        () => _OwnsOccupancyObligation(original.path),
      );
      obligation.originals.add(original);
      var current = this;
      for (final segment in _ownSegments(original.path)) {
        current = current.children.putIfAbsent(
          segment,
          _OwnsOccupancyIndex.new,
        );
      }
      if (repositoryPathKind(original.path) == RepositoryPathKind.exact) {
        current.exact = obligation;
      } else {
        current.directory = obligation;
      }
    }
  }

  void witness(String path) {
    var current = this;
    current.directory?.witnessed = true;
    final segments = _ownSegments(path).toList();
    for (final (index, segment) in segments.indexed) {
      final child = current.children[segment];
      if (child == null) return;
      current = child;
      if (index < segments.length - 1) current.directory?.witnessed = true;
    }
    current.exact?.witnessed = true;
  }
}

Iterable<String> _ownSegments(String path) =>
    path == './' ? const [] : path.split('/').where((part) => part.isNotEmpty);

class _OwnsOccupancyObligation {
  final String path;
  final originals = <OriginalOwnsOccurrence>[];
  bool witnessed = false;
  _OwnsOccupancyObligation(this.path);
}

// Intersect the row with its actual selected roots and membership masks. Whole
// package completeness would let an unrelated unfinished root hide this empty row.
// The coverage intersection must retain the original row, package/root, address status and captured format instead of flattening their independent proof boundaries.
// ignore: coupling-between-object-classes
final class _PlacementSourceSelection {
  final SourcePathIndex? _scopes;
  final SourcePathIndex _exclusions;

  _PlacementSourceSelection(PackageMembershipSelection selection)
    : _scopes = switch (selection.scope) {
        final scope? => SourcePathIndex(scope),
        null => null,
      },
      _exclusions = SourcePathIndex(selection.exclude);

  static _PlacementSourceSelection? forProfile(
    PackageDiscoveryProfile profile,
  ) => switch (profile.membership) {
    final selection? => _PlacementSourceSelection(selection),
    null => null,
  };

  // Keep row directness, root selection, exclusions and native coverage in the same short-circuit walk; the first failed predicate supplies its detached cause.
  // ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity
  StructuralProofFailure? failure(
    RenderedFilePlacement declaration,
    SourceCoverage Function() coverage,
  ) {
    final address = declaration.effectiveAddress;
    final package = declaration.package;
    if (address == null || package == null) {
      return StructuralProofFailure(
        declaration.address.status == PlacementAddressStatus.pendingName
            ? packageNameFailure(
                package?.nativePackage,
                declaration.group.binding.root,
              ).message
            : declaration.address.reason ??
                  'Selected package membership is unavailable.',
        'Restore selected package name/address and membership proof for this placement row, then rerun check.',
      );
    }
    final row = declaration.original;
    final direct = !row.special && row.route.match == 'parent';
    for (final root in package.roots) {
      final domains = _rootDomains(
        root,
        address,
        row.sourceRoot,
        direct,
        package.profile.project.format.isSourcePath,
      );
      for (final path in domains) {
        if (_exclusions.covers(path)) continue;
        if (!root.available) {
          return root.failure ??
              StructuralProofFailure(
                'Source-root proof for ${root.path} is unavailable.',
                'Restore the selected source-root proof, then rerun check.',
              );
        }
        final failure = coverage().failure(
          path,
          isSourcePath: package.profile.project.format.isSourcePath,
          excluded: _exclusions,
          direct: direct,
        );
        if (failure != null) return failure;
      }
    }
    return null;
  }

  // Qualify the row address, selected root and directness with its source domain.
  // ignore: number-of-parameters
  Iterable<String> _rootDomains(
    MembershipRootFact root,
    String address,
    String? sourceRoot,
    bool direct,
    bool Function(String) isSourcePath,
  ) {
    if (sourceRoot != null && sourceRoot != root.sourceRoot) return const [];
    final rootCoversAddress = repositoryPathMatches(root.path, address);
    if (!rootCoversAddress &&
        (direct || !repositoryPathMatches(address, root.path))) {
      return const [];
    }
    final domain = rootCoversAddress ? address : root.path;
    return _scopes?.intersections(
          domain,
          directSource: direct ? isSourcePath : null,
        ) ??
        [domain];
  }
}

bool _packageCandidate(
  String root,
  DiscoveredPackage package,
  List<String> conflicts,
  ProjectFormat format,
) =>
    package.isCandidate &&
    !structuralDependencyConflicted(
      '${root == './' ? '' : root}${format.mainManifestBasename}',
      conflicts,
    ) &&
    package.sourceRoots.values.any(
      (fact) =>
          fact.inSearch &&
          fact.endpoint &&
          fact.kind != 'absent' &&
          !structuralDependencyConflicted(fact.path, conflicts),
    );

bool _discoveryConflictRelevant(
  PackageDiscoveryProfile profile,
  SourcePathIndex selected,
  String path,
) =>
    selected.hasPhysicalOverlap(path) &&
    !profile.exclude.any(
      (exclude) =>
          repositoryPathMatches(exclude, path) ||
          (repositoryPathKind(exclude) != RepositoryPathKind.exact &&
              repositoryPathMatches(exclude, path == './' ? path : '$path/')),
    );

Iterable<Object> _placementCollisionKeys(
  RenderedFilePlacement declaration,
  String address,
) {
  final row = declaration.original;
  final identity = declaration.package?.identity;
  final canonical = identity?.canonicalDirectory;
  final main = identity?.canonicalManifest;
  final binding = declaration.group.binding;
  final relative = binding.root == './'
      ? address
      : address.replaceFirst(binding.root, '');
  return <Object>[
    row.addressCollisionKey(binding, address),
    if (canonical != null && main != null)
      (canonical, main, row.owner.id, row.special, relative),
  ];
}

// Retain only absence candidates until final replay proves completeness.
Iterable<Map<String, Object?>> _missingDependencies(
  StructuralConfiguration structure,
  CodeFileDependencies files,
  Map<String, Map<String, Set<String>>> usersByRoot,
) sync* {
  for (final (i, edge) in structure.requiredDependencies.indexed) {
    if (files.contains(edge.from, edge.to)) continue;
    yield inspectionDiagnostic(
      'REQUIRED_DEPENDENCY_MISSING',
      'Missing direct dependency on ${edge.to}.',
      path: edge.from,
      pointer: '/structure/required_dependencies/$i',
    );
  }
  for (final group in usersByRoot.entries) {
    final reached = files.reachableFrom(group.key);
    for (final users in group.value.entries) {
      for (final source in users.value) {
        if (reached.contains(source)) continue;
        yield inspectionDiagnostic(
          'DEPENDENCY_USER_UNREACHABLE',
          '${group.key} cannot reach this user of ${users.key}.',
          path: source,
          pointer: '/structure/dependency_roots/${users.key}',
        );
      }
    }
  }
}
