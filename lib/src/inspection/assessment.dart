import 'input_observation.dart';
import '../plan/plan.dart';
import '../plan/policy_definition.dart';
import '../plan/pub_policy_codec.dart';
import '../plan/repository_path.dart';
import 'forbidden_paths.dart' as forbidden;
import 'project_evidence.dart';
import 'membership.dart';
import 'placement.dart';
import 'report.dart';
import 'source_coverage.dart';

typedef _FileCandidate = ({String projectId, String contextId});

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
    final language = sourceLanguage(file);
    final relevant = plan.projects.where((p) => p.adapter == language);
    final candidates = <_FileCandidate>[];
    final unresolved = <String>[];
    for (final project in relevant) {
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
    final assignment = unresolved.isNotEmpty
        ? _Assignment.failed
        : candidates.isEmpty
        ? _Assignment.missing
        : candidates.length > 1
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
      evidence.values
          .expand((result) => result.memberships(path))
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
    if (conflictedProjects.isNotEmpty && plan.projects.isNotEmpty) {
      final language = sourceLanguage(path);
      for (final project in plan.projects) {
        if (project.adapter == language &&
            conflictedProjects.contains(project.id)) {
          unresolvedProjects.add(project.id);
        }
      }
    }
    unresolved = unresolvedProjects.toList()..sort(comparePlanText);
    if (unresolvedProjects.isNotEmpty) assignment = _Assignment.failed;
  }

  Map<String, Object?>? assignmentDiagnostic() {
    final code = switch (assignment) {
      _Assignment.missing => 'ANALYSIS_CONTEXT_MISSING',
      _Assignment.ambiguous => 'ANALYSIS_CONTEXT_AMBIGUOUS',
      _Assignment.failed => 'ANALYSIS_CONTEXT_DISCOVERY_FAILED',
      _Assignment.assigned => null,
    };
    return code == null
        ? null
        : inspectionDiagnostic(
            code,
            'Source assignment is ${assignment.name}.',
            path: path,
          );
  }

  Map<String, Object?> toWire() {
    final selected = assignment == _Assignment.assigned
        ? candidates.first
        : null;
    return {
      'path': path,
      'project_id': selected?.projectId,
      'context_id': selected?.contextId,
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
  ) =>
      !plan.structure.discovery.values.any(
        (profile) => profile.membership != null,
      )
      ? null
      : PackageMembershipJoin(
          plan,
          corpus,
          evidence,
          conflictedProjects,
          conflictedPaths,
        ).build(_files.values.map((row) => row.ownership));

  // Native MAIN facts already contain adapter-owned name validity and identity.
  // Neither registration spelling nor a failed document supplies a guessed name.
  // ignore: number-of-parameters
  List<RequiredFileFact> prepareRequiredFiles(
    Plan plan,
    Map<String, ProjectEvidence> evidence,
    Set<String> conflictedProjects,
    PackageMembershipEvidence? relation,
    List<String> conflictedPaths,
  ) {
    final rendered =
        <
          (PackageDependencyBinding, StructuralPathTemplate),
          PlacementAddressResult
        >{};
    return qualifyRequiredFiles([
      for (final rule in plan.structure.requiredFiles)
        RequiredFileFact(
          rule,
          _requiredAddress(
            rule,
            evidence,
            conflictedProjects,
            conflictedPaths,
            rendered,
          ),
          true,
          nameSource: rule.template?.needsName == true
              ? evidence[rule.project.id]?.declarations[rule.binding.root]
              : null,
        ),
    ], relation);
  }

  // Original row and the two factual qualification authorities remain separate.
  // ignore: number-of-parameters
  PlacementAddressResult _requiredAddress(
    RequiredFileObligation rule,
    Map<String, ProjectEvidence> evidence,
    Set<String> conflictedProjects,
    List<String> conflictedPaths,
    Map<
      (PackageDependencyBinding, StructuralPathTemplate),
      PlacementAddressResult
    >
    rendered,
  ) {
    if (rule.preparedAddress.status != PlacementAddressStatus.pendingName) {
      return rule.preparedAddress;
    }
    final native = evidence[rule.project.id]?.declarations[rule.binding.root];
    final name = native?.mainFact?.qualifiedName;
    if (name == null ||
        !_requiredNameQualified(
          rule,
          native,
          conflictedProjects,
          conflictedPaths,
        )) {
      return const PlacementAddressResult.pendingName();
    }
    return rendered.putIfAbsent((
      rule.binding,
      rule.template ??
          (throw StateError('Pending exact address has no template.')),
    ), () => rule.renderAddress(name));
  }

  /// One package lookup serves all conditions without per-rule scans of C/roots.
  List<RequiredFileFact> qualifyRequiredFiles(
    List<RequiredFileFact> required,
    PackageMembershipEvidence? relation,
  ) {
    final packages = {
      for (final package in relation?.packages ?? <PackageMembershipFact>[])
        (package.profile, package.binding): package,
    };
    return [
      for (final fact in required)
        RequiredFileFact(fact.rule, fact.address, switch (fact.rule.condition) {
          null => true,
          final condition =>
            packages[(condition.profile, fact.rule.binding)]?.hasCurrentOwner(
              condition.owner,
            ),
        }, nameSource: fact.nameSource),
    ];
  }

  // Policy, exact facts, source completion and both ledger qualifications are
  // separate authorities. The transient owner map shares work across row pointers.
  // ignore: number-of-parameters
  void assessRequiredFiles(
    Plan plan,
    List<RequiredFileFact> required,
    Map<String, InputObservation> proofs,
    List<String> conflictedPaths,
    CanonicalCorpus corpus,
    Set<String> conflictedProjects,
  ) {
    final owners = <String, Ownership>{};
    final corpusComplete = _requiredCorpusCoverage(
      plan,
      corpus,
      conflictedPaths,
    );
    for (final fact in required) {
      if (fact.active == false) continue;
      final path = fact.address.value;
      final code =
          _requiredAddressFailure(fact, conflictedPaths, conflictedProjects) ??
          (path == null ||
                  _structuralDependencyConflicted(path, conflictedPaths)
              ? 'STRUCTURE_UNAVAILABLE'
              : _requiredPresenceFailure(plan, fact, proofs[path]));
      if (code != null) {
        _requiredFinding(fact, code, path);
        continue;
      }
      _assessRequiredFacets(plan, fact, owners, corpusComplete);
    }
  }

  // Physical regularity precedes optional facets. C reuses its sole ownership
  // rows; each other distinct exact target makes one pure Plan owner query.
  // Keep the independently selected owner/public/C facets on that same proof.
  // ignore: cyclomatic-complexity
  void _assessRequiredFacets(
    Plan plan,
    RequiredFileFact fact,
    Map<String, Ownership> owners,
    bool Function(String path) corpusComplete,
  ) {
    final path = fact.address.value;
    if (path == null) return;
    final selectedOwner = fact.rule.owner;
    if (selectedOwner != null) {
      final ownership =
          _files[path]?.ownership ??
          owners.putIfAbsent(path, () => plan.owner(path));
      if (ownership.ownership != 'owned' ||
          ownership.ownerId != selectedOwner.id) {
        _requiredFinding(fact, 'STRUCTURE_REQUIRED_OWNER', path);
      }
      if (fact.rule.public && !selectedOwner.public.contains(path)) {
        _requiredFinding(fact, 'STRUCTURE_REQUIRED_PUBLIC', path);
      }
    }
    if (fact.rule.inCorpus && !_files.containsKey(path)) {
      final complete = corpusComplete(path);
      _requiredFinding(
        fact,
        complete ? 'STRUCTURE_REQUIRED_CORPUS' : 'STRUCTURE_UNAVAILABLE',
        path,
      );
    }
  }

  void _requiredFinding(RequiredFileFact fact, String code, String? path) {
    (code == 'STRUCTURE_UNAVAILABLE' ? unknowns : violations).add(
      inspectionDiagnostic(
        code,
        'Exact required file assertion at ${fact.rule.pointer}.',
        path: path ?? fact.rule.binding.root,
        project: fact.rule.project.id,
        pointer: fact.rule.pointer,
      ),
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
      unknowns.add(
        inspectionDiagnostic(
          'STRUCTURE_PLACEMENT_UNAVAILABLE',
          'Current placement depends on unavailable package.name.',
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
  // ignore: halstead-volume, cyclomatic-complexity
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
        (package.complete ? violations : unknowns).add(
          inspectionDiagnostic(
            package.complete
                ? 'STRUCTURE_OWNER_MISSING'
                : 'STRUCTURE_UNAVAILABLE',
            'Selected package requires a uniquely owned current source of ${obligation.owner}.',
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
    (code == 'STRUCTURE_UNAVAILABLE' ? unknowns : violations).add(
      inspectionDiagnostic(
        code,
        'Source requires one proved package/source-root relation.',
        path: file.ownership.path,
        pointer: '${file.profile.pointer}/membership',
        project: file.profile.project.id,
      ),
    );
  }

  // Ordered prerequisites retain independent negatives before any exemption.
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
    (code == 'STRUCTURE_UNAVAILABLE' ? unknowns : violations).add(
      inspectionDiagnostic(
        code,
        'Selected package requires complete singular owner attribution.',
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
  // ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index
  void assessPackageDiscovery(
    Plan plan,
    CanonicalCorpus corpus,
    List<String> conflictedPaths,
  ) {
    final conflicts = conflictedPaths;
    for (final entry in plan.structure.discovery.entries) {
      final profile = entry.value;
      final search = corpus.packageSearches[entry.key]!;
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
      final searchConflicts = conflicts.where(
        (path) =>
            _discoveryConflictRelevant(profile, selected, path) &&
            prunedIndex?.covers(path) != true,
      );
      final gaps = SourcePathIndex(search.gaps.followedBy(searchConflicts));
      final complete = profile.scope.every(
        (domain) => _sourceDomainComplete(domain, completed, gaps),
      );
      final observed = {
        for (final package in search.packages.entries)
          if (_packageCandidate(package.key, package.value, conflicts))
            package.key,
      };
      final expected = {for (final binding in profile.bindings) binding.root};
      final missing = {
        for (final root in expected.difference(observed))
          root:
              !selected.covers(root) ||
              _sourceDomainComplete(root, completed, gaps),
      };
      if (!complete && missing.values.every((known) => known)) {
        final gap = search.gaps.firstOrNull;
        unknowns.add(
          inspectionDiagnostic(
            'STRUCTURE_UNAVAILABLE',
            'Package discovery is unfinished.',
            path: gap == './'
                ? gap
                : gap?.replaceFirst(RegExp(r'/$'), '') ??
                      profile.scope.firstOrNull,
            project: profile.project.id,
            pointer: profile.pointer,
          ),
        );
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
        (root.value ? violations : unknowns).add(
          inspectionDiagnostic(
            root.value ? 'STRUCTURE_PACKAGE_MISSING' : 'STRUCTURE_UNAVAILABLE',
            root.value
                ? 'Expected package was not observed.'
                : 'Package discovery is unfinished.',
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
  // ignore: halstead-volume, cyclomatic-complexity
  void _assessSourceRootKinds(
    PackageDiscoveryProfile profile,
    PackageSearchEvidence search,
    ({Set<String> expected, bool Function(String) excludes}) selection,
    List<String> conflicts,
  ) {
    for (final package in search.packages.entries) {
      final expected = selection.expected.contains(package.key);
      if (!expected &&
          !_packageCandidate(package.key, package.value, conflicts)) {
        continue;
      }
      final prefix = package.key == './' ? '' : package.key;
      for (final root in profile.sourceRoots.entries) {
        final fact = package.value.sourceRoots[root.key];
        final requested = root.key == './' ? package.key : '$prefix${root.key}';
        final disputed =
            fact != null &&
            _structuralDependencyConflicted(fact.path, conflicts);
        if (fact == null
            ? expected || !selection.excludes(requested)
            : fact.kind == 'symlink' || disputed) {
          unknowns.add(
            inspectionDiagnostic(
              'STRUCTURE_UNAVAILABLE',
              'Configured source-root proof is unavailable or hides a linked domain.',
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
        final path = '${root == './' ? '' : root}$pubMainManifestName';
        final declaration = evidence[profile.project.id]?.declarations[root];
        _assessPackageIdentity(
          profile,
          root,
          declaration,
          identities,
          conflicts,
        );
        final fact = declaration?.mainFact;
        final String? code;
        if (fact == null ||
            fact.documentStatus == 'unknown' ||
            _structuralDependencyConflicted(path, conflicts)) {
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
              'Package MAIN must supply a valid distinct native name.',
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
  ) {
    final directory = declaration?.canonicalDirectory;
    final main = declaration?.mainManifest?.canonical;
    final path = '${root == './' ? '' : root}$pubMainManifestName';
    final unavailable =
        directory == null ||
        main == null ||
        _structuralDependencyConflicted(root, conflicts) ||
        _structuralDependencyConflicted(path, conflicts);
    if (unavailable || !identities.add((directory, main))) {
      (unavailable ? unknowns : violations).add(
        inspectionDiagnostic(
          unavailable
              ? 'STRUCTURE_UNAVAILABLE'
              : 'STRUCTURE_PACKAGE_IDENTITY_DUPLICATE',
          unavailable ? 'Native package identity is unavailable.' : 'Distinct logical packages claim the same native directory and MAIN.',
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
    final coverage = SourceCoverage.forCorpus(corpus, plan.exclude, conflicts);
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
    _assessOccupiedNodes(plan, witnessed, coverage);
    _assessOriginalOwns(originals.values, coverage);
  }

  void _assessOccupiedNodes(
    Plan plan,
    Set<String> witnessed,
    SourceCoverage coverage,
  ) {
    for (final node in plan.nodes) {
      final pointer = plan.occupiedNodes[node.id];
      if (pointer == null || witnessed.contains(node.id)) continue;
      final complete = node.owns.every(coverage.complete);
      (complete ? violations : unknowns).add(
        inspectionDiagnostic(
          complete ? 'STRUCTURE_NODE_EMPTY' : 'STRUCTURE_UNAVAILABLE',
          complete
              ? 'Selected node ${node.id} has no current owned source.'
              : 'Cannot establish current source occupancy for node ${node.id}.',
          pointer: pointer,
        ),
      );
    }
  }

  void _assessOriginalOwns(
    Iterable<_OwnsOccupancyIndex> originals,
    SourceCoverage coverage,
  ) {
    for (final selected in originals) {
      for (final obligation in selected.obligations.values) {
        if (obligation.witnessed) continue;
        final complete = coverage.complete(obligation.path);
        for (final original in obligation.originals) {
          (complete ? violations : unknowns).add(
            inspectionDiagnostic(
              complete ? 'STRUCTURE_OWNS_EMPTY' : 'STRUCTURE_UNAVAILABLE',
              complete
                  ? 'Selected owns declaration has no current owned source.'
                  : 'Cannot establish current source occupancy for this owns declaration.',
              path: original.path,
              pointer: original.pointer,
            ),
          );
        }
      }
    }
  }

  void _assessPlacementOccupancy(SourceCoverage coverage) {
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
      final complete =
          !_uncertainPlacements.contains(declaration) &&
          selection?.complete(declaration, coverage) == true;
      (complete ? violations : unknowns).add(
        inspectionDiagnostic(
          complete ? 'STRUCTURE_PLACEMENT_EMPTY' : 'STRUCTURE_UNAVAILABLE',
          complete
              ? 'Selected placement has no uniquely matched current owned source.'
              : 'Cannot establish current source occupancy for this placement.',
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
  int projectEvidence(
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
    for (final entry in evidence.entries) {
      if (conflictedProjects.contains(entry.key)) continue;
      final unknownFiles = _admitProjectFacts(
        plan,
        entry.key,
        entry.value.facts.where((fact) => !repeated.withheld.contains(fact)),
        repeated.disputedFileFacets,
      );
      if (unknownFiles.isNotEmpty) repeated.partialProjects.add(entry.key);
      for (final cell in entry.value.cells) {
        if (unknownFiles.contains((cell.file, cell.contextId)) &&
            (repeated.groupCoverage[cell] ?? cell.coverage) ==
                WorkCoverage.complete) {
          repeated.groupCoverage[cell] = WorkCoverage.partial;
        }
      }
    }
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
        _admitRequiredDeclarations(plan, project.id, acquired.declarations);
      }
    }
    return coverage.analyzedFiles;
  }

  // One terminal group admission preserves base and optional facet dispositions.
  // ignore: halstead-volume
  ({
    Map<SourceCell, WorkCoverage> groupCoverage,
    Set<DirectDependencyFact> withheld,
    Set<DirectDependencyFact> disputedFileFacets,
    Set<String> partialProjects,
  })
  _reconcileRepeatedEvidence(
    Map<String, ProjectEvidence> evidence,
    Set<String> conflictedProjects,
  ) {
    final groupCoverage = <SourceCell, WorkCoverage>{};
    final withheld = Set<DirectDependencyFact>.identity();
    final partialProjects = <String>{};
    final disputedFileFacets = Set<DirectDependencyFact>.identity();
    for (final entry in evidence.entries) {
      for (final group in entry.value.takeRepeatedGroups()) {
        if (conflictedProjects.contains(entry.key)) {
          for (final cell in group) {
            cell.takeOperands();
          }
          continue;
        }
        final verdict = _reconcile(group, disputedFileFacets);
        withheld.addAll(verdict.withheld);
        for (final cell in group) {
          groupCoverage[cell] = verdict.coverage;
        }
        if (verdict.coverage != WorkCoverage.complete) {
          partialProjects.add(entry.key);
        }
        if (verdict.disagreement) {
          unknowns.add(
            inspectionDiagnostic(
              'DART_ANALYSIS_FAILED',
              'Dart context ${group.first.contextId} has inconsistent repeated evidence.',
              project: entry.key,
              path: group.first.file,
            ),
          );
        }
      }
    }
    return (
      groupCoverage: groupCoverage,
      withheld: withheld,
      disputedFileFacets: disputedFileFacets,
      partialProjects: partialProjects,
    );
  }

  ({Map<String, ({int files, int analyzedFiles})> projects, int analyzedFiles})
  _projectFileCoverage(
    Plan plan,
    Map<String, ProjectEvidence> evidence,
    Set<String> conflictedProjects,
    Map<SourceCell, WorkCoverage> groupCoverage,
  ) {
    final coverage = <String, ({int files, int analyzedFiles})>{};
    var analyzedFiles = 0;
    for (final row in _files.values) {
      final analyzed = row.projectCoverage(
        plan,
        evidence,
        conflictedProjects,
        groupCoverage,
      );
      if (analyzed) analyzedFiles++;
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
      final diagnostic = row.assignmentDiagnostic();
      if (diagnostic != null) unknowns.add(diagnostic);
    }
    return (projects: coverage, analyzedFiles: analyzedFiles);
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
  ({Set<String> partial, Set<(String, String, String?)> unavailable})
  _admitManifestRoles(
    Plan plan,
    Map<String, ProjectEvidence> evidence,
    Set<String> conflictedProjects,
  ) {
    final suppliers =
        <
          (String, String, String?),
          ({PackageDependencyBinding binding, bool admitted, bool source})
        >{};
    final roles = <String, Set<String>>{};
    // One D-008 role table serves source and demanded endpoint suppliers.
    // Source provenance and reused association must be updated atomically.
    // ignore: cyclomatic-complexity, halstead-volume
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
          );
        }
        return;
      }
      final physical = manifest?.path;
      final prefix = binding.root == './' ? '' : binding.root;
      final lexical = plan.owner('$prefix$pubMainManifestName').ownerId;
      final owner = physical == null ? null : plan.owner(physical);
      final admitted =
          owner != null &&
          (lexical != null
              ? owner.ownerId == lexical
              : owner.ownerId == null || owner.ownerId == role);
      suppliers[key] = (binding: binding, admitted: admitted, source: source);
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
    final unavailable = <(String, String, String?)>{};
    for (final entry in suppliers.entries) {
      final supplier = entry.value;
      final (project, _, canonical) = entry.key;
      if (supplier.admitted && (roles[canonical]?.length ?? 0) <= 1) {
        continue;
      }
      unavailable.add(entry.key);
      if (!supplier.source || !supplier.binding.requiresRole) continue;
      partial.add(project);
      // Native failure already carries its attributed issue.
      if (canonical == null) {
        continue;
      }
      final binding = supplier.binding;
      final prefix = binding.root == './' ? '' : binding.root;
      unknowns.add(
        inspectionDiagnostic(
          'PACKAGE_DEPENDENCY_ANALYSIS_FAILED',
          'Manifest role at ${binding.root} has unavailable or ambiguous physical owner evidence.',
          project: project,
          path: '$prefix$pubMainManifestName',
          pointer: binding.pointer,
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
    Set<(String, String, String?)> unavailableRoles,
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
    Set<(String, String, String?)> unavailableRoles,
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
          roleUnknown: unavailableRoles.contains((
            project,
            package.binding.root,
            native?.mainManifest?.canonical,
          )),
        );
      }
    }
  }

  // Attribution and conditional absence consume the same original rule and native
  // facets, preserving their independent negative/unknown decisions together.
  // ignore: number-of-parameters, source-lines-of-code, halstead-volume, cyclomatic-complexity
  void _admitConditionalDeclaration(
    Plan plan,
    PackageMembershipFact package,
    DeclarationPresenceObligation rule,
    PackageDeclarationRoot? native, {
    required String? mainPath,
    required bool roleUnknown,
  }) {
    final active = package.hasCurrentOwner(rule.owner);
    final project = package.profile.project.id;
    for (final entry in rule.mainRequired.entries) {
      for (final occurrence
          in native?.occurrencesOf(entry.key) ??
              <PackageDependencyOccurrence>[]) {
        if (active == true && !roleUnknown) continue;
        (active == false ? violations : unknowns).add(
          inspectionDiagnostic(
            active == false
                ? 'STRUCTURE_DECLARATION_WRONG_OWNER'
                : 'STRUCTURE_UNAVAILABLE',
            'Dependency ${entry.key} at ${package.binding.root} requires actual owner ${rule.owner}.',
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
      (decision.decision == 'denied' ? violations : unknowns).add(
        inspectionDiagnostic(
          decision.decision == 'denied'
              ? 'PACKAGE_DEPENDENCY_REQUIRED_MISSING'
              : 'STRUCTURE_UNAVAILABLE',
          'Conditional MAIN dependency ${entry.key} at ${package.binding.root} is ${decision.decision}.',
          project: project,
          path: mainPath ?? package.binding.root,
          pointer: entry.value,
        ),
      );
    }
  }

  void _admitRequiredDeclarations(
    Plan plan,
    String project,
    PackageDeclarationIndex index,
  ) {
    for (final selection in plan.requiredDependencies(project)) {
      final collection =
          index[selection.root]?.collections[selection.collection];
      for (final name in selection.names.keys) {
        final decision = plan.requiredDeclarationPermission(
          project,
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
            project: project,
            path: '$prefix$pubMainManifestName',
            pointer: decision.rulePointer,
          ),
        );
      }
    }
  }

  Set<(String, String)> _admitProjectFacts(
    Plan plan,
    String projectId,
    Iterable<DirectDependencyFact> surviving,
    Set<DirectDependencyFact> disputedFileFacets,
  ) {
    final unknownFiles = <(String, String)>{};
    for (final fact in surviving) {
      final range = directRangeWire(fact.source, fact.span);
      facts.add({
        'project_id': projectId,
        'context_id': fact.contextId,
        'source': fact.source,
        'source_range': range,
        'kind': fact.kind.wireName,
        'specifier': fact.specifier,
        'type_only': fact.typeOnly,
        'resolution': _targetWire(fact.target),
      });
      if (fact.target is DirectNamedTarget) {
        if (_admitNamedBoundary(
          plan,
          projectId,
          fact,
          range,
          disputedFileFacets.contains(fact),
        )) {
          unknownFiles.add((fact.source, fact.contextId));
        }
      } else {
        final violation = _boundary(plan, projectId, fact, range);
        if (violation != null) violations.add(violation);
      }
    }
    return unknownFiles;
  }

  // One Plan result supplies independent uncertainty and its principal diagnostic.
  // Caller-computed range, project, fact and aggregate dispute retain their owners.
  // ignore: source-lines-of-code, number-of-parameters, halstead-volume
  bool _admitNamedBoundary(
    Plan plan,
    String projectId,
    DirectDependencyFact fact,
    Map<String, Object?> range,
    bool disputedFile,
  ) {
    if (!plan.hasNonlocalConstraints) return false;
    final target = fact.target as DirectNamedTarget;
    final ownership = _files[fact.source]?.ownership ?? plan.owner(fact.source);
    final module = ownership.ownerId;
    if (module == null) return false;
    final verdict = plan.nonlocalUseVerdicts(
      module,
      target.dependencyKey,
      specifier: fact.specifier,
      targetFile: disputedFile ? null : target.entryFile,
    );
    if (verdict.fileUnknown) {
      unknowns.add(
        inspectionDiagnostic(
          'EXTERNAL_DEPENDENCY_ANALYSIS_FAILED',
          'The selected entry file for external dependency ${target.dependencyKey} is unavailable or inconsistent.',
          path: fact.source,
          project: projectId,
          range: range,
        ),
      );
    }
    final decision = verdict.decision;
    final foreignOwner = decision.reason == 'external_owned_by_other';
    if (decision.decision == 'denied') {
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
          range: range,
          pointer: decision.rulePointer,
        ),
      );
    }
    return verdict.fileUnknown;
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

// Local-target precedence selects one diagnostic; Plan owns denial provenance.
// Keeping these branches together preserves the ordered local-target, graph
// and public-file precedence while dispatching named facts to their own branch.
// ignore: cyclomatic-complexity, halstead-volume
Map<String, Object?>? _boundary(
  Plan plan,
  String projectId,
  DirectDependencyFact fact,
  Map<String, Object?> range,
) {
  final target = fact.target;
  if (target is! DirectLocalTarget) return null;
  final source = fact.source;
  final path = target.path;
  final pair = path == null ? null : plan.localPathPermission(source, path);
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
          range: range,
          pointer: pointer,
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
      'layer_not_allowed' => 'LAYER_DEPENDENCY_NOT_ALLOWED',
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
  Set<(String, String, String?)> unavailableRoles,
) {
  final detail = occurrence.detail;
  final stage = detail?.stage ?? 'source';
  final pointer = stage == 'name'
      ? constraint.pointer
      : '${constraint.pointer}/$stage';
  Map<String, Object?> finding(String code, String? rule) =>
      inspectionDiagnostic(
        code,
        'Dependency $name in $collection at $root cannot satisfy $stage.',
        project: project,
        path: occurrence.path,
        pointer: rule,
      );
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
  if (!detail.rootCandidatesComplete ||
      detail.manifest == null ||
      detail.targets.isEmpty ||
      detail.targets.any(
        (ref) => unavailableRoles.contains((
          ref.$1,
          ref.$2,
          detail.manifest?.canonical,
        )),
      )) {
    return finding(
      'PACKAGE_DEPENDENCY_ANALYSIS_FAILED',
      '${constraint.pointer}/entrypoint',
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
      unavailableRoles.contains((project, root, sourceManifest))) {
    return finding(
      'PACKAGE_DEPENDENCY_ANALYSIS_FAILED',
      '${constraint.pointer}/entrypoint',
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

({Map<(int, int), List<DartOperand>> slots, bool disagreement})
_collectRepeatedOperands(
  List<SourceCell> group,
  Set<DirectDependencyFact> withheld,
) {
  final slots = <(int, int), List<DartOperand>>{};
  Set<Object>? completeInventory;
  var disagreement = false;
  for (final cell in group) {
    final inventory = <Object>{};
    for (final operand in cell.takeOperands()) {
      if (cell.coverage == WorkCoverage.complete) {
        inventory.add((operand.locus, operand.ordinal, _wire(operand.fact)));
      }
      slots
          .putIfAbsent((operand.locus, operand.ordinal), () => [])
          .add(operand);
      withheld.add(operand.fact);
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
  List<DartOperand> operands,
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

Map<String, Object?> _targetWire(DirectTarget target) => switch (target) {
  DirectLocalTarget() => {
    'kind': 'local',
    'path': target.path,
    'canonical_file_uri': target.canonicalFileUri,
    'via_path': target.viaPath,
  },
  DirectNamedTarget() => {
    'kind': target.kind.name,
    'identity': target.identity,
  },
  DirectUnresolvedTarget() => {'kind': 'unresolved'},
};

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

  bool complete(RenderedFilePlacement declaration, SourceCoverage coverage) {
    final address = declaration.effectiveAddress;
    final package = declaration.package;
    if (address == null || package == null) return false;
    final row = declaration.original;
    final direct = !row.special && row.route.match == 'parent';
    for (final root in package.roots) {
      final domains = _rootDomains(root, address, row.sourceRoot, direct);
      if (domains.any(
        (path) =>
            !_exclusions.covers(path) &&
            (!root.available ||
                !coverage.complete(
                  path,
                  excluded: _exclusions,
                  direct: direct,
                )),
      )) {
        return false;
      }
    }
    return true;
  }

  Iterable<String> _rootDomains(
    MembershipRootFact root,
    String address,
    String? sourceRoot,
    bool direct,
  ) {
    if (sourceRoot != null && sourceRoot != root.sourceRoot) return const [];
    final rootCoversAddress = repositoryPathMatches(root.path, address);
    if (!rootCoversAddress &&
        (direct || !repositoryPathMatches(address, root.path))) {
      return const [];
    }
    final domain = rootCoversAddress ? address : root.path;
    return _scopes?.intersections(domain, direct: direct) ?? [domain];
  }
}

// Completion must cover the original domain without an intersecting gap.
bool _sourceDomainComplete(
  String domain,
  SourcePathIndex completed,
  SourcePathIndex gaps,
) => completed.covers(domain) && !gaps.hasPhysicalOverlap(domain);

bool _packageCandidate(
  String root,
  DiscoveredPackage package,
  List<String> conflicts,
) =>
    package.isCandidate &&
    !_structuralDependencyConflicted(
      '${root == './' ? '' : root}$pubMainManifestName',
      conflicts,
    ) &&
    package.sourceRoots.values.any(
      (fact) =>
          fact.inSearch &&
          fact.endpoint &&
          fact.kind != 'absent' &&
          !_structuralDependencyConflicted(fact.path, conflicts),
    );

// A route depends on its own endpoint and admitted prefixes, not on unrelated
// descendant content. The sole ledger remains the authority for affected routes.
bool _structuralDependencyConflicted(String path, List<String> conflicts) {
  final endpoint = path == './' ? path : path.replaceFirst(RegExp(r'/$'), '');
  return conflicts.any(
    (conflict) =>
        conflict == endpoint ||
        repositoryPathMatches(
          conflict == './' || conflict.endsWith('/') ? conflict : '$conflict/',
          endpoint,
        ),
  );
}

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
    (binding, row.owner.id, row.special, address),
    if (canonical != null && main != null)
      (canonical, main, row.owner.id, row.special, relative),
  ];
}

// Identity, native name and each independent ledger dependency form one
// conjunctive qualification; splitting it would duplicate its terminal guard.
// ignore: cyclomatic-complexity
bool _requiredNameQualified(
  RequiredFileObligation rule,
  PackageDeclarationRoot? native,
  Set<String> conflictedProjects,
  List<String> conflicts,
) =>
    native?.mainFact?.qualifiedName != null &&
    native?.canonicalDirectory != null &&
    native?.mainManifest != null &&
    !conflictedProjects.contains(rule.project.id) &&
    !_structuralDependencyConflicted(rule.binding.root, conflicts) &&
    switch (native?.mainPath) {
      null => true,
      final path => !_structuralDependencyConflicted(path, conflicts),
    };

String? _requiredAddressFailure(
  RequiredFileFact fact,
  List<String> conflicts,
  Set<String> conflictedProjects,
) {
  if (fact.active == null ||
      fact.nameSource != null &&
          !_requiredNameQualified(
            fact.rule,
            fact.nameSource,
            conflictedProjects,
            conflicts,
          )) {
    return 'STRUCTURE_UNAVAILABLE';
  }
  return fact.address.status == PlacementAddressStatus.invalid
      ? 'STRUCTURE_REQUIRED_INVALID'
      : null;
}

String? _requiredPresenceFailure(
  Plan plan,
  RequiredFileFact fact,
  InputObservation? proof,
) {
  if (proof == null) return 'STRUCTURE_UNAVAILABLE';
  final absent =
      proof.kind == 'absent' ||
      proof is NativeRouteRefusal &&
          {'file', 'absent', 'pipe', 'unix_socket'}.contains(proof.prefix.kind);
  if (plan
          .requiredPresence(
            fact.rule.pointer,
            present: !absent,
            namesComplete: true,
          )
          .decision ==
      'denied') {
    return 'STRUCTURE_REQUIRED_MISSING';
  }
  if (proof is NativeRouteRefusal) return 'STRUCTURE_UNAVAILABLE';
  return proof.kind == fact.rule.kind ? null : 'STRUCTURE_REQUIRED_KIND';
}

bool Function(String path) _requiredCorpusCoverage(
  Plan plan,
  CanonicalCorpus corpus,
  List<String> conflictedPaths,
) {
  late final selected = SourcePathIndex(plan.scope);
  late final exclusions = SourcePathIndex(
    sourceExclusions(corpus, plan.exclude, conflictedPaths),
  );
  late final completed = SourcePathIndex(corpus.completedScopes);
  late final gaps = SourcePathIndex(corpus.sourceGaps);
  return (path) =>
      selected.covers(path) &&
      !exclusions.covers(path) &&
      _sourceDomainComplete(path, completed, gaps);
}
