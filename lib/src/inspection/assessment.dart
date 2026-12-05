import 'input_observation.dart';
import '../plan/plan.dart';
import '../plan/policy_definition.dart';
import '../plan/pub_policy_codec.dart';
import '../plan/repository_path.dart';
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
    final paths = _ForbiddenPaths(
      plan,
      corpus,
      conflicts,
      evidence,
      violations,
      unknowns,
      membership,
      placements,
      placementDeclarations,
      (path) => _files[path]?.ownership,
    );
    paths.sources(_files.values.map((row) => row.ownership));
    paths.mains();
    paths.coverage(membership);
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

// Invocation-local literal dispatch. A candidate is split once per requested
// comparison mode; unrelated prefixes never visit each other's predicates.
class _ForbiddenPathDispatch {
  final children = <String, _ForbiddenPathDispatch>{};
  final prefixes = <(ForbiddenPathRule, ForbiddenPathSelection)>[];
  final exact = <(ForbiddenPathRule, ForbiddenPathSelection)>[];
  _ForbiddenPathDispatch at(String path) {
    var current = this;
    for (final part
        in path == './'
            ? <String>[]
            : path.split('/').where((p) => p.isNotEmpty)) {
      current = current.children.putIfAbsent(part, _ForbiddenPathDispatch.new);
    }
    return current;
  }

  Iterable<(ForbiddenPathRule, ForbiddenPathSelection)> descendants() sync* {
    yield* prefixes;
    yield* exact;
    for (final child in children.values) {
      yield* child.descendants();
    }
  }

  Iterable<(ForbiddenPathRule, ForbiddenPathSelection)> overlapping(
    String path, {
    required bool includeEndpoint,
  }) sync* {
    var current = this;
    final parts = path == './'
        ? <String>[]
        : path.split('/').where((p) => p.isNotEmpty).toList();
    for (final part in parts) {
      yield* current.prefixes;
      final child = current.children[part];
      if (child == null) return;
      current = child;
    }
    if (repositoryPathKind(path) == RepositoryPathKind.exact) {
      yield* current.exact;
    } else if (includeEndpoint) {
      yield* current.descendants();
    } else {
      yield* current.prefixes;
      for (final child in current.children.values) {
        yield* child.descendants();
      }
    }
  }

  Iterable<(ForbiddenPathRule, ForbiddenPathSelection)> select(
    List<String> parts,
  ) sync* {
    var current = this;
    yield* current.prefixes;
    for (final (i, part) in parts.indexed) {
      final child = current.children[part];
      if (child == null) return;
      current = child;
      if (i == parts.length - 1) {
        yield* current.exact;
      } else {
        yield* current.prefixes;
      }
    }
  }
}

class _ForbiddenPathView {
  final String path;
  final List<String> parts;
  String get basename => parts.last;
  _ForbiddenPathView(this.path) : parts = path.split('/');

  bool canMatchDescendant(ForbiddenPathPredicate? predicate) =>
      predicate == null ||
      !predicate.selectsImmediateDirectory ||
      path == './' ||
      parts.length <= predicate.prefixDepth + 1 ||
      predicate.matchesImmediateDirectory(parts[predicate.prefixDepth]);

  bool matches(ForbiddenPathPredicate? predicate) {
    if (predicate == null) return true;
    final prefix = predicate.prefix;
    if (predicate.exact != null && predicate.exact != path ||
        prefix != null && !repositoryPathMatches(prefix, path)) {
      return false;
    }
    if (predicate.selectsImmediateDirectory &&
        (parts.length <= predicate.prefixDepth + 1 ||
            !predicate.matchesImmediateDirectory(
              parts[predicate.prefixDepth],
            ))) {
      return false;
    }
    return matchesBasename(predicate);
  }

  bool matchesBasename(ForbiddenPathPredicate? predicate) {
    if (predicate == null) return true;
    final exact = predicate.exact;
    final filenamePrefix = predicate.filenamePrefix;
    final basenameContains = predicate.basenameContains;
    final suffix = predicate.suffix;
    return (exact == null || _hasBasename(exact, basename)) &&
        (filenamePrefix == null || basename.startsWith(filenamePrefix)) &&
        (basenameContains == null || basename.contains(basenameContains)) &&
        (suffix == null || basename.endsWith(suffix));
  }
}

// Pure path assessment borrows fixed corpus ownership and qualified originals.
// Its invocation-local dispatch, joins and coverage share one release boundary.
// splitting the orchestration would retain duplicate projections of those facts.
// Exact source eligibility and shared ownership lookups use this same lifetime.
// ignore: response-for-class, weighted-methods-per-class, coupling-between-object-classes, number-of-methods
class _ForbiddenPaths {
  static final _caseNeutralAscii = RegExp(r'^[\x20-\x40\x5b-\x60\x7b-\x7e]*$');

  final Plan plan;
  final CanonicalCorpus corpus;
  final ({List<String> paths, bool Function(String) originalChanged}) conflicts;
  final Map<String, ProjectEvidence> evidence;
  final Map<bool, _ForbiddenPathDispatch> dispatch = {};
  final List<Map<String, Object?>> violations;
  final List<Map<String, Object?>> unknowns;
  final _sourceModes = <bool>{};
  final _sourceProfiles = <PackageDiscoveryProfile>{};
  final _mainModes = <bool>{};
  bool get needsSources => _sourceModes.isNotEmpty;
  bool get needsMains => _mainModes.isNotEmpty;
  final _members = <(PackageDiscoveryProfile, String), _ForbiddenSource>{};
  // Final raw qualification is immutable before this assessment. Only demanded
  // original roots borrow a native fact/null once; no names or parse state are
  // copied, aliases remain separate, and the projection expires with dispatch.
  final _sourceNames = <MembershipRootFact, PackageMainFact?>{};
  final _availableMembershipRoots =
      <PackageDiscoveryProfile, List<MembershipRootFact>>{};
  final _membershipCoverage = <PackageDiscoveryProfile, _ForbiddenCoverage>{};
  final _placements =
      <(PackageDiscoveryProfile, String), _ForbiddenPlacements>{};
  final _placementDeclarations =
      <
        (PackageDiscoveryProfile, PackageDependencyBinding, Object),
        _ForbiddenPlacementDeclarations
      >{};
  final _placementQueries =
      <
        (PackageDiscoveryProfile, PackageDependencyBinding),
        FilePlacementQuery
      >{};
  final _placementQueryDeclarations =
      <
        (PackageDiscoveryProfile, PackageDependencyBinding),
        List<RenderedFilePlacement>
      >{};
  final Ownership? Function(String) _currentOwnership;
  // Only demanded original exact/MAIN paths missing from C populate this tiny
  // invocation lookup. C ownership is borrowed by reference, never copied.
  // same-path exact preparation and MAIN filters share one pure owner query.
  final _extraOwners = <String, Ownership>{};
  // A rejected original directory can affect only these admitted owner domains.
  // Folded path predicates never change their physical spelling or ownership.
  final _ownerDomains = <PlanNode, SourcePathIndex>{};
  late final _ownerScope = SourcePathIndex(plan.scope);
  late final _ownerExclusions = SourcePathIndex(plan.exclude);
  // Borrow original ordinary exclusions in one lazy invocation index. Compiled
  // source eligibility is independent of MAIN eligibility and never folds native
  // spellings; the derived refs/index expire with this pure assessment.
  _ForbiddenCoverage? _exclusions;
  late final _sourcePrunes = qualifiedDirectoryPrunes(
    corpus.prunedSourceDirectories,
    conflicts.paths,
  );
  final _profileExclusions = <PackageDiscoveryProfile, _ForbiddenCoverage>{};
  final _caseExclusions =
      <(MembershipRootFact, SourcePathIndex?), _ForbiddenCoverage>{};
  final _sourceInert = <(ForbiddenPathRule, ForbiddenPathSelection)>{};
  final _rawConflicts = _ForbiddenCoverage();
  final _actualMains = <(String, String), _ForbiddenMain>{};
  final _selectedProfiles = <(String, String), Set<PackageDiscoveryProfile>>{};
  final _packageSearches = <PackageDiscoveryProfile, PackageSearchEvidence>{};
  // Compile only demanded modes/joins once before visiting any candidate.
  // The nested loops resolve distinct original rules and borrowed factual axes.
  // ignore: source-lines-of-code, halstead-volume, maximum-nesting-level, cyclomatic-complexity, maintainability-index
  _ForbiddenPaths(
    this.plan,
    this.corpus,
    this.conflicts,
    this.evidence,
    this.violations,
    this.unknowns,
    PackageMembershipEvidence? membership,
    List<FilePlacementFact> placements,
    List<RenderedFilePlacement> declarations,
    this._currentOwnership,
  ) {
    for (final conflict in conflicts.paths) {
      _rawConflicts.at(conflict == '.' ? './' : conflict).complete = true;
    }
    final placementProfiles = <PackageDiscoveryProfile>{};
    final placementSelectors = <(PackageDiscoveryProfile, Object)>{};
    for (final rule in plan.structure.forbiddenPaths) {
      for (final branch in rule.select) {
        if (branch.placement case final row?
            when branch.route != null && branch.route != row.route) {
          continue;
        }
        // Exact branches have one possible lexical target. Classify it once
        // with the same predicate/exemption semantics before gap dispatch.
        final path = branch.path;
        if (path != null && !path.canMatchImmediateDirectory) continue;
        final target = path?.exact;
        if (target != null &&
            (rule.exempt.contains(target) ||
                !_ForbiddenPathView(target).matches(path))) {
          continue;
        }
        final literal = target ?? path?.prefix;
        final sourceInert =
            branch.kind != 'main' &&
            (target != null && sourceLanguage(target) == null ||
                path?.suffix != null && !sourceSuffixMayMatch(path!.suffix!) ||
                !rule.lowercase &&
                    literal != null &&
                    _excludedCovers(literal, profile: rule.profile));
        if (sourceInert && branch.kind == 'source') continue;
        if (sourceInert) _sourceInert.add((rule, branch));
        final owner = branch.owner;
        if (target != null &&
            !rule.lowercase &&
            owner != null &&
            _ownerOf(target).ownerId != owner.id) {
          continue;
        }
        final index = dispatch.putIfAbsent(
          rule.lowercase,
          _ForbiddenPathDispatch.new,
        );
        final node = index.at(target ?? path?.prefix ?? './');
        (target == null ? node.prefixes : node.exact).add((rule, branch));

        if (branch.kind != 'main' && !sourceInert) {
          _sourceModes.add(rule.lowercase);
          if (rule.profile case final profile?) {
            _sourceProfiles.add(profile);
            if ((branch.placement ?? branch.route) case final selector?) {
              placementProfiles.add(profile);
              placementSelectors.add((profile, selector));
            }
          }
        }
        if (branch.selectsMain) {
          _mainModes.add(rule.lowercase);
        }
      }
    }
    if (_sourceProfiles.isNotEmpty) {
      for (final file in membership?.files ?? <MembershipFileFact>[]) {
        if (_sourceProfiles.contains(file.profile)) {
          _members[(file.profile, file.ownership.path)] = _ForbiddenSource(
            file,
          );
        }
      }
    }
    if (placementProfiles.isNotEmpty) {
      for (final fact in placements) {
        if (placementProfiles.contains(fact.file.profile)) {
          _placements
              .putIfAbsent((
                fact.file.profile,
                fact.file.ownership.path,
              ), _ForbiddenPlacements.new)
              .add(fact);
        }
      }
    }
    if (placementSelectors.isNotEmpty) {
      for (final declaration in declarations) {
        final profile = declaration.profile;
        final row = declaration.original;
        if (placementProfiles.contains(profile)) {
          _placementQueryDeclarations
              .putIfAbsent((profile, declaration.group.binding), () => [])
              .add(declaration);
        }
        for (final selector in [row, row.route]) {
          if (placementSelectors.contains((profile, selector))) {
            _placementDeclarations
                .putIfAbsent((
                  profile,
                  declaration.group.binding,
                  selector,
                ), () => _ForbiddenPlacementDeclarations(row.route))
                .add(declaration);
          }
        }
      }
    }
  }

  bool _excludedCovers(String path, {PackageDiscoveryProfile? profile}) {
    var index = _exclusions;
    if (index == null) {
      index = _ForbiddenCoverage();
      for (final exclude in plan.exclude.followedBy(_sourcePrunes)) {
        index.at(exclude).domains.add((
          profile: null,
          root: null,
          path: exclude,
        ));
      }
      _exclusions = index;
    }
    if (index.coversDomain(path)) return true;
    final excludes = profile?.membership?.exclude;
    if (profile == null || excludes == null || excludes.isEmpty) return false;
    // Each demanded profile borrows only its original membership exclusions.
    // Global bounds remain shared; all indexes expire with this invocation.
    final selected = _profileExclusions.putIfAbsent(profile, () {
      final result = _ForbiddenCoverage();
      for (final exclude in excludes) {
        result.at(exclude).domains.add((
          profile: profile,
          root: null,
          path: exclude,
        ));
      }
      return result;
    });
    return selected.coversDomain(path);
  }

  Ownership _ownerOf(String path) =>
      _currentOwnership(path) ??
      _extraOwners.putIfAbsent(path, () => plan.owner(path));

  // One C progression performs dispatch, exact subtraction and OR reduction.
  // ignore: halstead-volume, cyclomatic-complexity
  void sources(Iterable<Ownership> sources) {
    if (!needsSources) return;
    for (final ownership in sources) {
      final path = ownership.path;
      final rawAvailable = !_rawConflicts.covers(path);
      for (final entry in dispatch.entries) {
        if (!_sourceModes.contains(entry.key)) continue;
        final view = _ForbiddenPathView(entry.key ? path.toLowerCase() : path);
        final matches = <ForbiddenPathRule, bool?>{};
        for (final (rule, branch) in entry.value.select(view.parts)) {
          if (_sourceInert.contains((rule, branch)) ||
              rule.exempt.contains(view.path) ||
              !view.matches(branch.path) ||
              branch.kind == 'main' ||
              branch.owner != null && branch.owner?.id != ownership.ownerId) {
            continue;
          }
          final result = sourceSelection(
            rule,
            branch,
            path,
            rawAvailable: rawAvailable,
          );
          if (result == false) continue;
          if (result == true || !matches.containsKey(rule)) {
            matches[rule] = result;
          }
        }
        for (final entry in matches.entries) {
          finding(
            entry.key,
            entry.value == true
                ? 'STRUCTURE_PATH_FORBIDDEN'
                : 'STRUCTURE_UNAVAILABLE',
            path,
          );
        }
      }
    }
  }

  // Native identity/raw qualification and name validity are one root decision,
  // independent of source-root availability. A changed MAIN cannot supply false.
  // ignore: cyclomatic-complexity
  bool? _sourceNameMatches(MembershipRootFact root, String expected) {
    final name = _sourceNames.putIfAbsent(root, () {
      final native = root.nativePackage;
      final main = native?.mainPath;
      return native?.canonicalDirectory != null &&
              native?.mainManifest != null &&
              main != null &&
              !_rawConflicts.covers(root.binding.root) &&
              !_rawConflicts.covers(main)
          ? native?.mainFact
          : null;
    });
    return name == null || name.documentStatus == 'unknown'
        ? null
        : name.documentStatus != 'valid' || name.nameStatus != 'valid'
        ? false
        : name.qualifiedName == expected;
  }

  // Membership, native name and prior placement are separate finite conjuncts.
  // Reduce known false before unknown in this one owner-boundary decision.
  // ignore: halstead-volume, cyclomatic-complexity
  bool? sourceSelection(
    ForbiddenPathRule rule,
    ForbiddenPathSelection branch,
    String path, {
    required bool rawAvailable,
  }) {
    final profile = rule.profile;
    final values = <bool?>[rawAvailable ? true : null];
    if (profile == null) return values.single;
    final member = _members[(profile, path)];
    if (member == null) return false;
    final file = member.file;
    final selectedRoot = member.rootsByBinding[branch.root];
    if (branch.root != null && selectedRoot == null) return false;
    values.add(
      file.unique
          ? true
          : file.sourceAvailable &&
                (file.roots.length > 1 || file.unfinishedRoots.isEmpty)
          ? false
          : null,
    );
    if (branch.packageName case final expected?) {
      final root = selectedRoot ?? member.roots.singleOrNull;
      values.add(root == null ? null : _sourceNameMatches(root, expected));
    }
    if (branch.route != null || branch.placement != null) {
      final placement = _placements[(profile, path)];
      final selected = placement == null ? false : placement.select(branch);
      values.add(
        selected == false && !file.unique && file.unfinishedRoots.isNotEmpty
            ? null
            : selected,
      );
    }
    if (values.contains(false)) return false;
    return values.contains(null) ? null : true;
  }

  // Selected and discovered actual MAINs merge by logical path/project. The
  // concrete corpus owner supplies the filename; registration never proves it.
  // Merge only actual selected/discovered MAIN originals, then visit that domain
  // once. Presence, namespace, native syntax and raw qualification stay distinct.
  // ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index
  void mains() {
    if (!needsMains) return;
    for (final profile in plan.structure.discovery.values) {
      for (final binding in profile.bindings) {
        _selectedProfiles
            .putIfAbsent((profile.project.id, binding.root), () => {})
            .add(profile);
      }
    }
    for (final project in evidence.entries) {
      for (final actual in project.value.selectedMains) {
        _actualMains
            .putIfAbsent(
              (project.key, actual.path),
              () => _ForbiddenMain(
                actual.path,
                actual.publicPath,
                project.key,
                actual.root,
                project.value.declarations[actual.root],
                {...?_selectedProfiles[(project.key, actual.root)]},
              ),
            )
            .selected
            .add(actual);
      }
    }
    for (final entry in plan.structure.discovery.entries) {
      final profile = entry.value;
      final search = corpus.packageSearches[entry.key];
      if (search == null) continue;
      _packageSearches[profile] = search;
      for (final package in search.packages.entries) {
        final actual = package.value;
        final path = actual.mainPath;
        if (!actual.mainFile || !actual.mainInSearch || path == null) continue;
        _actualMains.putIfAbsent(
            (profile.project.id, path),
            () => _ForbiddenMain(
              path,
              path,
              profile.project.id,
              package.key,
              evidence[profile.project.id]?.declarations[package.key],
              {},
            ),
          )
          ..discovered = actual
          ..profiles.add(profile);
      }
    }
    for (final main in _actualMains.values) {
      if (!main.current) continue;
      final rawAvailable = _mainAvailable(main);
      final name = _qualifiedMainName(main);
      for (final entry in dispatch.entries) {
        if (!_mainModes.contains(entry.key)) continue;
        final view = _ForbiddenPathView(
          entry.key ? main.path.toLowerCase() : main.path,
        );
        final matches = <ForbiddenPathRule, bool?>{};
        for (final (rule, branch) in entry.value.select(view.parts)) {
          if (rule.exempt.contains(view.path) ||
              !view.matches(branch.path) ||
              !branch.selectsMain ||
              rule.profile != null && !main.profiles.contains(rule.profile) ||
              branch.root != null && branch.root?.root != main.root ||
              branch.owner != null &&
                  !_mainOwnerMayMatch(main, branch.owner!)) {
            continue;
          }
          if (rawAvailable &&
              branch.packageName != null &&
              name != null &&
              name.documentStatus != 'unknown' &&
              name.qualifiedName != branch.packageName) {
            continue;
          }
          final result =
              !rawAvailable ||
                  branch.packageName != null && name?.qualifiedName == null
              ? null
              : true;
          if (result == true || !matches.containsKey(rule)) {
            matches[rule] = result;
          }
        }
        for (final entry in matches.entries) {
          finding(
            entry.key,
            entry.value == true
                ? 'STRUCTURE_PATH_FORBIDDEN'
                : 'STRUCTURE_UNAVAILABLE',
            main.publicPath,
            project: main.project,
          );
        }
      }
    }
  }

  void coverage(PackageMembershipEvidence? membership) {
    if (needsSources) _sourceCoverage(membership);
    if (needsMains) _mainCoverage();
  }

  // Prepare completeness once from the same selected domains and originals.
  // Gaps dispatch to overlapping selectors; rules never rescan the corpus,
  // search inventories, certificates or native observations to publish clean.
  // Source selection, profile root demands and MAIN originals have different
  // completeness boundaries, assembled once before gap-driven publication.
  // The root/membership/C-bound loops are one ordered join before publication.
  // ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index, maximum-nesting-level
  void _sourceCoverage(PackageMembershipEvidence? membership) {
    final domains = _ForbiddenCoverage();
    final selected = _ForbiddenCoverage();
    // The producer's membership index expires with its join. This terminal
    // fixed-C coverage projection borrows immutable original bounds once per
    // profile; its separate static lookup expires with this coverage call.
    final membershipScopes = <PackageDiscoveryProfile, _ForbiddenCoverage>{};
    for (final scope in plan.scope) {
      domains.at(scope).domains.add((profile: null, root: null, path: scope));
      selected.at(scope).domains.add((profile: null, root: null, path: scope));
    }
    for (final package in membership?.packages ?? <PackageMembershipFact>[]) {
      final profile = package.profile;
      final selection = profile.membership;
      if (selection == null || !_sourceProfiles.contains(profile)) continue;
      final scopes = selection.scope;
      final scopeIndex = scopes == null
          ? null
          : membershipScopes.putIfAbsent(profile, () {
              final index = _ForbiddenCoverage();
              for (final scope in scopes) {
                index.at(scope).domains.add((
                  profile: profile,
                  root: null,
                  path: scope,
                ));
              }
              return index;
            });
      for (final root in package.roots) {
        if (root.available) {
          _availableMembershipRoots.putIfAbsent(profile, () => []).add(root);
        }
        final selectedDomains = scopeIndex == null
            ? [root.path]
            : [
                for (final scope in scopeIndex.overlapping(root.path))
                  if (repositoryPathMatches(root.path, scope.path))
                    scope.path
                  else if (repositoryPathMatches(scope.path, root.path))
                    root.path,
              ];
        for (final domain in selectedDomains) {
          // A profile qualifies members of C; its full-root completeness demand
          // remains with membership and cannot expand forbidden source paths.
          for (final original in selected.overlapping(domain)) {
            final bounded = repositoryPathMatches(original.path, domain)
                ? domain
                : original.path;
            if (_excludedCovers(bounded, profile: profile)) {
              continue;
            }
            domains.at(bounded).domains.add((
              profile: profile,
              root: root,
              path: bounded,
            ));
          }
        }
      }
    }
    for (final gap in {...corpus.sourceGaps, ...conflicts.paths}) {
      // Raw failures may name an unclassified physical ancestor. Intersect that
      // region with the original selected exact/prefix bound before dispatch.
      final region = gap.endsWith('/') ? gap : '$gap/';
      final knownDirectory = gap.endsWith('/');
      for (final selection in domains.overlapping(
        gap,
        physicalPrefix: !knownDirectory,
      )) {
        final profile = selection.profile;
        final bounded =
            gap == selection.path ||
                repositoryPathMatches(region, selection.path)
            ? selection.path
            : region;
        if (_excludedCovers(bounded)) continue;
        final includeEndpoint = !knownDirectory && bounded != selection.path;
        if (profile == null) {
          unavailable('source', bounded, includeEndpoint: includeEndpoint);
        } else if (!_excludedCovers(bounded, profile: profile)) {
          unavailable(
            'source',
            bounded,
            profile: profile,
            profileOnly: true,
            sourceRoot: selection.root,
            includeEndpoint: includeEndpoint,
          );
        }
      }
    }
    if (corpus.traversalCancelled) _unfinishedSourceCoverage(domains);
  }

  void _mainCoverage() {
    final discoveryConflicts = _discoveryConflicts();
    for (final profile in plan.structure.discovery.values) {
      final search = _packageSearches[profile];
      final gaps = {...?search?.gaps, ...?discoveryConflicts[profile]};
      if (gaps.isEmpty && !corpus.traversalCancelled) continue;
      final selected = SourcePathIndex(profile.scope);
      final pruned = directoryPruneCoverage(
        discoveryPrunes(search, conflicts.paths),
      );
      if (gaps.isNotEmpty) {
        final excluded = SourcePathIndex(profile.exclude.followedBy(pruned));
        for (final gap in gaps) {
          _mainSearchGap(profile, selected, excluded, gap);
        }
      }
      if (corpus.traversalCancelled) {
        _unfinishedMainCoverage(profile, search, selected, pruned);
      }
    }
    _selectedMainCoverage();
  }

  void _mainSearchGap(
    PackageDiscoveryProfile profile,
    SourcePathIndex selected,
    SourcePathIndex excluded,
    String gap,
  ) {
    final region = gap.endsWith('/') ? gap : '$gap/';
    // An untyped raw path can affect an endpoint as well as its descendants.
    // Only the original search bounds can authorize either part of that gap.
    if (gap != region && selected.covers(gap) && !excluded.covers(gap)) {
      unavailable(
        'main',
        gap,
        profile: profile,
        project: profile.project.id,
        findingDomain: region,
        fixedBasename: pubMainManifestName,
      );
    }
    final domains = selected.covers(region)
        ? [region]
        : selected
              .intersections(region)
              .where((path) => !selected.covers(path, includeEndpoint: false));
    for (final bounded in domains) {
      if (excluded.covers(bounded)) continue;
      unavailable(
        'main',
        bounded,
        profile: profile,
        project: profile.project.id,
        includeEndpoint: false,
        completed: excluded,
        fixedBasename: pubMainManifestName,
      );
    }
  }

  void _unfinishedMainCoverage(
    PackageDiscoveryProfile profile,
    PackageSearchEvidence? search,
    SourcePathIndex selected,
    Iterable<String> pruned,
  ) {
    final completed = SourcePathIndex([
      ...profile.exclude,
      ...?search?.completedScopes,
      ...pruned,
    ]);
    for (final scope in profile.scope) {
      if (completed.covers(scope) ||
          selected.covers(scope, includeEndpoint: false)) {
        continue;
      }
      unavailable(
        'main',
        scope,
        profile: profile,
        project: profile.project.id,
        includeEndpoint: false,
        completed: completed,
        fixedBasename: pubMainManifestName,
      );
    }
  }

  void _selectedMainCoverage() {
    for (final project in evidence.values) {
      for (final entry in project.declarations.entries) {
        final native = entry.value;
        final path = native.mainPath;
        if (path == null) continue;
        final actual = _actualMains[(project.request.project.id, path)];
        if (actual != null &&
            (actual.current ||
                actual
                    .qualifiedOriginals(conflicts.originalChanged)
                    .isNotEmpty)) {
          continue;
        }
        unavailable(
          'main',
          path,
          project: project.request.project.id,
          unscopedOnly: true,
        );
        for (final profile
            in _selectedProfiles[(project.request.project.id, entry.key)] ??
                <PackageDiscoveryProfile>{}) {
          unavailable(
            'main',
            path,
            profile: profile,
            profileOnly: true,
            project: project.request.project.id,
          );
        }
      }
    }
  }

  Map<PackageDiscoveryProfile, Set<String>> _discoveryConflicts() {
    final affected = <PackageDiscoveryProfile, Set<String>>{};
    if (conflicts.paths.isEmpty) return affected;
    final scopes = _discoveryScopes();
    for (final conflict in conflicts.paths) {
      final region = conflict.endsWith('/') ? conflict : '$conflict/';
      for (final domain in scopes.overlapping(region, physicalPrefix: true)) {
        final profile = domain.profile;
        if (profile == null) continue;
        affected.putIfAbsent(profile, () => {}).add(conflict);
      }
    }
    return affected;
  }

  _ForbiddenCoverage _discoveryScopes() {
    final scopes = _ForbiddenCoverage();
    for (final profile in plan.structure.discovery.values) {
      for (final path in profile.scope) {
        scopes.at(path).domains.add((profile: profile, root: null, path: path));
      }
    }
    return scopes;
  }

  void _unfinishedSourceCoverage(_ForbiddenCoverage domains) {
    final completed = SourcePathIndex(
      corpus.completedScopes.followedBy(directoryPruneCoverage(_sourcePrunes)),
    );
    for (final selection in domains.descendants().toSet()) {
      final path = selection.path;
      final profile = selection.profile;
      if (completed.covers(path) || _excludedCovers(path, profile: profile)) {
        continue;
      }
      unavailable(
        'source',
        path,
        profile: profile,
        profileOnly: profile != null,
        sourceRoot: selection.root,
        includeEndpoint: false,
        completed: completed,
      );
    }
  }

  // Each argument qualifies a distinct domain/provenance axis. Dispatch keeps
  // the finite conjunction and borrowed root qualification here without a
  // generic condition evaluator or repeated domain/root search.
  // ignore: number-of-parameters, halstead-volume, cyclomatic-complexity, source-lines-of-code, maintainability-index
  void unavailable(
    String kind,
    String domain, {
    PackageDiscoveryProfile? profile,
    bool profileOnly = false,
    bool unscopedOnly = false,
    String? project,
    MembershipRootFact? sourceRoot,
    bool includeEndpoint = true,
    SourcePathIndex? completed,
    String? findingDomain,
    String? fixedBasename,
  }) {
    final exact = repositoryPathKind(domain) == RepositoryPathKind.exact;
    if (kind == 'source' && exact && sourceLanguage(domain) == null) return;
    if (exact &&
        fixedBasename != null &&
        !_hasBasename(domain, fixedBasename)) {
      return;
    }
    final selected = <ForbiddenPathRule>{};
    for (final entry in dispatch.entries) {
      final view = entry.key ? domain.toLowerCase() : domain;
      final path = _ForbiddenPathView(view);
      final basename = fixedBasename == null
          ? null
          : _ForbiddenPathView(
              entry.key ? fixedBasename.toLowerCase() : fixedBasename,
            );
      for (final (rule, branch) in entry.value.overlapping(
        view,
        includeEndpoint: includeEndpoint,
      )) {
        final expectedName = branch.packageName;
        if (basename?.matchesBasename(branch.path) == false ||
            kind == 'source' && _sourceInert.contains((rule, branch)) ||
            unscopedOnly && rule.profile != null ||
            branch.kind != null && branch.kind != kind ||
            profileOnly && rule.profile != profile ||
            !profileOnly &&
                profile != null &&
                rule.profile != null &&
                rule.profile != profile ||
            kind == 'main' && !branch.selectsMain ||
            kind == 'source' && profile == null && rule.profile != null ||
            project != null &&
                rule.profile != null &&
                rule.profile?.project.id != project ||
            branch.root != null &&
                (sourceRoot != null
                    ? branch.root != sourceRoot.binding
                    : !sourceDomainsOverlap(
                        branch.root?.root ?? './',
                        domain,
                      )) ||
            sourceRoot != null &&
                expectedName != null &&
                _sourceNameMatches(sourceRoot, expectedName) == false) {
          continue;
        }
        final mainPath = kind == 'main' ? _fixedMainPath(rule, branch) : null;
        if (mainPath != null &&
            (!_mayContainEndpoint(domain, mainPath, includeEndpoint) ||
                !_matchesEndpoint(rule, branch, mainPath) ||
                _fixedMainCovered(rule, branch, mainPath))) {
          continue;
        }
        if (completed != null &&
            (mainPath != null
                ? completed.covers(mainPath)
                : rule.lowercase
                ? _foldedSelectorCovered(
                    (source: kind == 'source', basename: fixedBasename),
                    (original: domain, folded: view),
                    branch.path,
                    completed,
                  )
                : !_canContainUnfinishedPath(branch.path, domain, completed))) {
          continue;
        }
        // Ownership stays on the original domain, including directory gaps.
        // A folded lexical target cannot supply a different original owner.
        if ((exact
                ? !_matchesEndpoint(rule, branch, domain)
                : !path.canMatchDescendant(branch.path)) ||
            !_domainMaySelectGap(rule, branch, (
              kind,
              (
                path: domain,
                includeEndpoint: includeEndpoint,
                completed: completed,
              ),
              sourceRoot,
            ))) {
          continue;
        }
        if (kind == 'source' &&
            sourceRoot != null &&
            (branch.route != null || branch.placement != null) &&
            !_sourcePlacementMaySelectGap(rule, branch, sourceRoot, (
              path: domain,
              includeEndpoint: includeEndpoint,
              completed: completed,
            ))) {
          continue;
        }
        selected.add(rule);
      }
    }
    for (final rule in selected) {
      finding(
        rule,
        'STRUCTURE_UNAVAILABLE',
        findingDomain ?? domain,
        project: project,
      );
    }
  }

  bool _domainMaySelectGap(
    ForbiddenPathRule rule,
    ForbiddenPathSelection branch,
    (String, _ForbiddenSourceGap, MembershipRootFact?) region,
  ) {
    final owner = branch.owner;
    final (kind, gap, root) = region;
    final originals = owner == null
        ? [gap.path]
        : _ownerIntersections(owner, gap);
    for (final original in originals) {
      for (final domain in _selectorDomains(
        rule,
        branch.path,
        original,
        includeEndpoint: gap.includeEndpoint,
      )) {
        if (gap.completed?.covers(domain) == true ||
            kind == 'source' &&
                root != null &&
                !_membershipMayBeUnique(root, domain) ||
            (kind == 'source'
                ? _excludedCovers(domain, profile: rule.profile)
                : owner != null && _ownerExclusions.covers(domain))) {
          continue;
        }
        if (repositoryPathKind(domain) == RepositoryPathKind.exact) {
          if ((kind == 'source'
                  ? sourceLanguage(domain) != null
                  : _hasBasename(domain, pubMainManifestName)) &&
              _matchesEndpoint(rule, branch, domain)) {
            return true;
          }
          continue;
        }
        final view = rule.lowercase ? domain.toLowerCase() : domain;
        final target = branch.path?.exact ?? branch.path?.prefix;
        if ((target == null || sourceDomainsOverlap(view, target)) &&
            _ForbiddenPathView(view).canMatchDescendant(branch.path)) {
          return true;
        }
      }
    }
    return false;
  }

  bool _membershipMayBeUnique(MembershipRootFact selected, String domain) {
    final index = _membershipCoverage.putIfAbsent(selected.profile, () {
      final result = _ForbiddenCoverage();
      for (final root
          in _availableMembershipRoots[selected.profile] ??
              <MembershipRootFact>[]) {
        result.at(root.path).domains.add((
          profile: root.profile,
          root: root,
          path: root.path,
        ));
      }
      return result;
    });
    return !index.covering(domain).any((entry) => entry.root != selected);
  }

  Iterable<String> _ownerIntersections(
    PlanNode owner,
    _ForbiddenSourceGap gap,
  ) sync* {
    final owned = _ownerDomains.putIfAbsent(
      owner,
      () => SourcePathIndex(owner.owns.expand(_ownerScope.intersections)),
    );
    for (final path in owned.overlapping(
      gap.path,
      includeEndpoint: gap.includeEndpoint,
    )) {
      yield repositoryPathMatches(path, gap.path) ? gap.path : path;
    }
  }

  bool _sourcePlacementMaySelectGap(
    ForbiddenPathRule rule,
    ForbiddenPathSelection branch,
    MembershipRootFact root,
    _ForbiddenSourceGap gap,
  ) {
    final selector = branch.placement ?? branch.route;
    final rows = _placementDeclarations[(root.profile, root.binding, selector)];
    if (rows == null) return false;
    final target = repositoryPathKind(gap.path) == RepositoryPathKind.exact
        ? gap.path
        : rule.lowercase
        ? null
        : branch.path?.exact;
    if (target != null) {
      return _exactPlacementMaySelect(rule, branch, root, gap, target);
    }
    for (final owner in branch.owner == null ? rows.owners : [branch.owner!]) {
      for (final owned in _ownerIntersections(owner, gap)) {
        for (final domain in _selectorDomains(rule, branch.path, owned)) {
          if (_excludedCovers(domain, profile: rule.profile) ||
              gap.completed?.covers(domain) == true ||
              !_membershipMayBeUnique(root, domain)) {
            continue;
          }
          if (repositoryPathKind(domain) == RepositoryPathKind.exact) {
            if (_exactPlacementMaySelect(rule, branch, root, gap, domain)) {
              return true;
            }
            continue;
          }
          final bounded = (
            path: domain,
            includeEndpoint: gap.includeEndpoint,
            completed: gap.completed,
          );
          for (final pending in rows.pending(root.sourceRoot, owner, bounded, (
            path: branch.path,
            lowercase: rule.lowercase,
            name: branch.packageName,
          ))) {
            if (_pendingPlacementMaySelect(
              rule,
              branch,
              root,
              bounded,
              pending,
            )) {
              return true;
            }
          }
          if (rows.overlapping(bounded).any((placement) {
            final (row, _) = placement;
            return row.owner == owner &&
                (row.sourceRoot == null || row.sourceRoot == root.sourceRoot) &&
                _placementMaySelectGap(rule, branch, (
                  root,
                  placement.$1,
                  placement.$2,
                ), bounded);
          })) {
            return true;
          }
        }
      }
    }
    return false;
  }

  bool _pendingPlacementMaySelect(
    ForbiddenPathRule rule,
    ForbiddenPathSelection branch,
    MembershipRootFact root,
    _ForbiddenSourceGap gap,
    PendingPlacementPossibility pending,
  ) {
    final row = pending.row;
    if (pending.comparisonExact &&
        row.special &&
        rule.exempt.contains(
          rule.lowercase ? pending.address.toLowerCase() : pending.address,
        )) {
      return false;
    }
    final name = pending.name;
    if (name != null) {
      if (row.special) {
        return _exactPlacementMaySelect(
          rule,
          branch,
          root,
          gap,
          pending.address,
          name: name,
        );
      }
      return _placementMaySelectGap(
        rule,
        branch,
        (root, row, pending.address),
        gap,
        name: name,
      );
    }
    final domain = _placementGapDirectory(
      pending.fixedDirectory,
      gap.path,
      direct: false,
    );
    if (domain == null ||
        _excludedCovers(domain, profile: rule.profile) ||
        gap.completed?.covers(domain) == true ||
        !_membershipMayBeUnique(root, domain)) {
      return false;
    }
    final query = _placementQuery(root);
    if (row.special
        ? query?.specialMayBeUnique(row, root.sourceRoot) == false
        : query?.normalMayBeUnique(
                row,
                domain,
                root.sourceRoot,
                direct: false,
              ) ==
              false) {
      return false;
    }
    String? endpoint;
    if (row.special) {
      endpoint = pending.address;
    } else if (branch.path?.exact case final target?) {
      endpoint = _foldedPlacementEndpoint(
        pending.address,
        target,
        allowCaseVariants: true,
      );
    }
    return pending.caseName == null ||
        endpoint == null ||
        query?.caseFamilyCovered(
              pending,
              root.sourceRoot,
              endpoint,
              _caseExcludedPaths(root, gap, endpoint),
            ) !=
            true;
  }

  Iterable<String> _caseExcludedPaths(
    MembershipRootFact root,
    _ForbiddenSourceGap gap,
    String endpoint,
  ) {
    final index = _caseExclusions.putIfAbsent((root, gap.completed), () {
      final result = _ForbiddenCoverage();
      final paths = [
        ...plan.exclude,
        ..._sourcePrunes,
        ...?root.profile.membership?.exclude,
        ...?gap.completed?.overlapping('./'),
        for (final other
            in _availableMembershipRoots[root.profile] ??
                <MembershipRootFact>[])
          if (other != root) other.path,
      ];
      for (final path in paths) {
        result.at(path.toLowerCase()).domains.add((
          profile: root.profile,
          root: null,
          path: path,
        ));
      }
      return result;
    });
    return index
        .covering(endpoint.toLowerCase(), lowercase: true)
        .map((domain) => domain.path);
  }

  String? _foldedPlacementEndpoint(
    String directory,
    String target, {
    bool allowCaseVariants = false,
  }) {
    final prefix = directory == './' ? '' : directory;
    final comparison = prefix.toLowerCase();
    if (!target.startsWith(comparison)) return null;
    final tail = target.substring(comparison.length);
    for (final extension in sourceFileExtensions) {
      if (tail.endsWith(extension) &&
          (allowCaseVariants ||
              _caseNeutralAscii.hasMatch(
                tail.substring(0, tail.length - extension.length),
              ))) {
        return '$prefix$tail';
      }
    }
    return null;
  }

  FilePlacementQuery? _placementQuery(MembershipRootFact root) {
    final key = (root.profile, root.binding);
    final declarations = _placementQueryDeclarations[key];
    if (declarations == null || declarations.isEmpty) return null;
    return _placementQueries.putIfAbsent(
      key,
      () => FilePlacementQuery(declarations.first.group, declarations),
    );
  }

  bool _exactPlacementMaySelect(
    ForbiddenPathRule rule,
    ForbiddenPathSelection branch,
    MembershipRootFact root,
    _ForbiddenSourceGap gap,
    String target, {
    String? name,
  }) {
    if (sourceLanguage(target) == null ||
        !_mayContainEndpoint(gap.path, target, gap.includeEndpoint) ||
        !_matchesEndpoint(rule, branch, target) ||
        _excludedCovers(target, profile: rule.profile) ||
        gap.completed?.covers(target) == true ||
        !_membershipMayBeUnique(root, target)) {
      return false;
    }
    final selected =
        _placementQuery(root)?.possible(
          _ownerOf(target),
          root.sourceRoot,
          name: name ?? branch.packageName,
        ) ??
        const <FilePlacementRule>[];
    final selector = branch.placement ?? branch.route;
    return selected.any((row) => row == selector || row.route == selector);
  }

  Iterable<String> _selectorDomains(
    ForbiddenPathRule rule,
    ForbiddenPathPredicate? predicate,
    String domain, {
    bool includeEndpoint = false,
  }) sync* {
    if (!rule.lowercase && predicate?.exact != null) {
      final target = predicate!.exact!;
      if (_mayContainEndpoint(domain, target, includeEndpoint)) yield target;
      return;
    }
    if (rule.lowercase || predicate?.prefix == null) {
      yield domain;
      return;
    }
    final prefix = predicate!.prefix!;
    final bounds = predicate.immediateTokens.isEmpty
        ? [prefix]
        : [
            for (final token in predicate.immediateTokens)
              if (predicate.matchesImmediateDirectory(token))
                '${prefix == './' ? '' : prefix}$token/',
          ];
    for (final bound in bounds) {
      if (repositoryPathMatches(domain, bound)) {
        yield bound;
      } else if (repositoryPathMatches(bound, domain)) {
        yield domain;
      }
    }
  }

  bool _placementMaySelectGap(
    ForbiddenPathRule rule,
    ForbiddenPathSelection branch,
    (MembershipRootFact, FilePlacementRule, String) placement,
    _ForbiddenSourceGap gap, {
    String? name,
  }) {
    final (root, row, address) = placement;
    if (row.special) {
      return _exactPlacementMaySelect(rule, branch, root, gap, address);
    }
    final endpoint = _placementGapEndpoint(gap);
    if (endpoint != null &&
        _exactPlacementMaySelect(rule, branch, root, gap, endpoint)) {
      return true;
    }
    final direct = row.route.match == 'parent';
    final directory = _placementGapDirectory(address, gap.path, direct: direct);
    if (directory == null ||
        _excludedCovers(directory, profile: rule.profile) ||
        gap.completed?.covers(directory) == true ||
        !_membershipMayBeUnique(root, directory) ||
        _placementQuery(root)?.normalMayBeUnique(
              row,
              directory,
              root.sourceRoot,
              direct: direct,
              name: name ?? branch.packageName,
            ) ==
            false) {
      return false;
    }
    final view = rule.lowercase ? directory.toLowerCase() : directory;
    final predicate = branch.path;
    if (predicate?.exact case final target?) {
      if (!_placementDirectoryMatches(view, target, direct: direct)) {
        return false;
      }
      if (rule.lowercase) {
        final endpoint = _foldedPlacementEndpoint(directory, target);
        if (endpoint != null) {
          return _exactPlacementMaySelect(
            rule,
            branch,
            root,
            gap,
            endpoint,
            name: name,
          );
        }
        final family = _foldedPlacementEndpoint(
          directory,
          target,
          allowCaseVariants: true,
        );
        if (family != null &&
            _placementQuery(root)?.foldedEndpointCovered(
                  row,
                  root.sourceRoot,
                  directory,
                  family,
                  _caseExcludedPaths(root, gap, family),
                ) ==
                true) {
          return false;
        }
      }
      return true;
    }
    return _placementDirectoryMayMatch(view, predicate, direct: direct);
  }

  bool _canContainUnfinishedPath(
    ForbiddenPathPredicate? predicate,
    String domain,
    SourcePathIndex completed,
  ) {
    if (predicate == null) return true;
    final exact = predicate.exact;
    if (exact != null) return !completed.covers(exact);
    final prefix = predicate.prefix;
    if (prefix == null) return true;
    if (predicate.immediateTokens.isEmpty) {
      return !completed.covers(
        repositoryPathMatches(domain, prefix) ? prefix : domain,
      );
    }
    return _hasUnfinishedImmediateDirectory(predicate, domain, completed);
  }

  bool _hasUnfinishedImmediateDirectory(
    ForbiddenPathPredicate predicate,
    String domain,
    SourcePathIndex completed, {
    String? originalDomain,
  }) {
    final prefix = predicate.prefix;
    final container = prefix == './' ? '' : prefix;
    return predicate.immediateTokens.any((token) {
      if (!predicate.matchesImmediateDirectory(token)) return false;
      final directory = '$container$token/';
      if (repositoryPathMatches(domain, directory)) {
        if (originalDomain == null) return !completed.covers(directory);
        return !_foldedExactCovered(
          (source: false, basename: null),
          (original: originalDomain, folded: domain),
          directory,
          completed,
        );
      }
      return repositoryPathMatches(directory, domain) &&
          !completed.covers(originalDomain ?? domain);
    });
  }

  bool _foldedSelectorCovered(
    ({bool source, String? basename}) kind,
    ({String original, String folded}) domain,
    ForbiddenPathPredicate? predicate,
    SourcePathIndex completed,
  ) {
    if (predicate?.exact case final literal?) {
      return _foldedExactCovered(kind, domain, literal, completed);
    }
    if (predicate == null ||
        predicate.immediatePrefix == null ||
        predicate.immediateTokens.isEmpty) {
      return false;
    }
    return !_hasUnfinishedImmediateDirectory(
      predicate,
      domain.folded,
      completed,
      originalDomain: domain.original,
    );
  }

  bool _foldedExactCovered(
    ({bool source, String? basename}) kind,
    ({String original, String folded}) domain,
    String? literal,
    SourcePathIndex completed,
  ) {
    if (literal == null) return false;
    final prefix = domain.original == './' ? '' : domain.original;
    final foldedPrefix = domain.folded == './' ? '' : domain.folded;
    if (!literal.startsWith(foldedPrefix)) return false;
    final remainder = literal.replaceFirst(foldedPrefix, '');
    if (kind.basename case final basename?) {
      return _foldedMainCovered(prefix, remainder, basename, completed);
    }
    // The original scope fixes its own spelling. For the remaining components
    // prove only case-neutral ASCII; source recognition fixes the extension.
    final caseNeutral = kind.source && sourceLanguage(literal) != null
        ? remainder.replaceFirst(RegExp(r'\.[^./]+$'), '')
        : remainder;
    return _caseNeutralAscii.hasMatch(caseNeutral) &&
        completed.covers('$prefix$remainder');
  }

  bool _foldedMainCovered(
    String prefix,
    String remainder,
    String basename,
    SourcePathIndex completed,
  ) {
    final basenameAtEnd = RegExp(r'[^/]+$');
    if (basenameAtEnd.stringMatch(remainder) != basename.toLowerCase()) {
      return false;
    }
    final parent = remainder.replaceFirst(basenameAtEnd, '');
    return _caseNeutralAscii.hasMatch(parent) &&
        completed.covers('$prefix$parent$basename');
  }

  String? _fixedMainPath(
    ForbiddenPathRule rule,
    ForbiddenPathSelection branch,
  ) {
    final profile = rule.profile;
    final root = branch.root?.root;
    if (profile == null || root == null) return null;
    return evidence[profile.project.id]?.declarations[root]?.mainPath ??
        _packageSearches[profile]?.packages[root]?.mainPath;
  }

  bool _mainOwnerMayMatch(_ForbiddenMain main, PlanNode owner) {
    final path = main.publicPath;
    if (path != null) return _ownerOf(path).ownerId == owner.id;
    // The original portable ancestors still exclude unrelated owners. Stop at
    // the first unrepresentable component without assigning its rewritten path.
    return _ownerIntersections(owner, (
      path: main.portablePrefix,
      includeEndpoint: false,
      completed: null,
    )).any(
      (domain) =>
          !_ownerExclusions.covers(domain) &&
          (repositoryPathKind(domain) != RepositoryPathKind.exact ||
              _hasBasename(domain, pubMainManifestName)),
    );
  }

  bool _mainAvailable(_ForbiddenMain main) =>
      main.discovered?.mainFile == true && !_rawConflicts.covers(main.path) ||
      main
          .qualifiedOriginals(conflicts.originalChanged)
          .any((input) => input.original.kind == 'file');

  PackageMainFact? _qualifiedMainName(_ForbiddenMain main) {
    final path = main.native?.mainPath;
    return path != null && !_rawConflicts.covers(path)
        ? main.native?.mainFact
        : null;
  }

  bool _fixedMainCovered(
    ForbiddenPathRule rule,
    ForbiddenPathSelection branch,
    String path,
  ) {
    final profile = rule.profile;
    if (profile == null) return false;
    final main = _actualMains[(profile.project.id, path)];
    if (main == null || !main.profiles.contains(profile)) return false;
    // A qualified absence or non-file closes this endpoint only when no
    // competing observation supplies a current file.
    if (!main.current) {
      return main.qualifiedOriginals(conflicts.originalChanged).isNotEmpty;
    }
    if (!_mainAvailable(main)) return false;
    if (branch.packageName == null) return true;
    final name = _qualifiedMainName(main);
    return name != null && name.documentStatus != 'unknown';
  }

  bool _matchesEndpoint(
    ForbiddenPathRule rule,
    ForbiddenPathSelection branch,
    String path,
  ) {
    final view = rule.lowercase ? path.toLowerCase() : path;
    return !rule.exempt.contains(view) &&
        _ForbiddenPathView(view).matches(branch.path) &&
        (branch.owner == null || _ownerOf(path).ownerId == branch.owner?.id);
  }

  void finding(
    ForbiddenPathRule rule,
    String code,
    String? path, {
    String? project,
  }) {
    (code == 'STRUCTURE_UNAVAILABLE' ? unknowns : violations).add(
      inspectionDiagnostic(
        code,
        'Configured current path assertion at ${rule.pointer}.',
        path: path,
        project: project ?? rule.profile?.project.id,
        pointer: rule.pointer,
      ),
    );
  }
}

bool _mayContainEndpoint(String domain, String path, bool includeEndpoint) =>
    repositoryPathMatches(domain, path) ||
    includeEndpoint && '$path/' == domain;

typedef _ForbiddenSourceGap = ({
  String path,
  bool includeEndpoint,
  SourcePathIndex? completed,
});

String? _placementGapEndpoint(_ForbiddenSourceGap gap) =>
    switch (repositoryPathKind(gap.path)) {
      RepositoryPathKind.exact => gap.path,
      RepositoryPathKind.directory when gap.includeEndpoint =>
        gap.path.replaceFirst(RegExp(r'/$'), ''),
      _ => null,
    };

String? _placementGapDirectory(
  String address,
  String gap, {
  required bool direct,
}) {
  if (repositoryPathMatches(gap, address)) return address;
  return !direct && repositoryPathMatches(address, gap) ? gap : null;
}

bool _placementDirectoryMatches(
  String directory,
  String file, {
  required bool direct,
}) {
  if (!repositoryPathMatches(directory, file)) return false;
  if (!direct) return true;
  final offset = directory == './' ? 0 : directory.length;
  return !file.contains('/', offset);
}

bool _placementDirectoryMayMatch(
  String directory,
  ForbiddenPathPredicate? predicate, {
  required bool direct,
}) {
  final prefix = predicate?.prefix;
  if (predicate == null || prefix == null) return true;
  if (!repositoryPathMatches(prefix, directory)) {
    return !direct && repositoryPathMatches(directory, prefix);
  }
  return !(direct &&
          directory == prefix &&
          predicate.selectsImmediateDirectory) &&
      _ForbiddenPathView(directory).canMatchDescendant(predicate);
}

bool _hasBasename(String path, String basename) =>
    path == basename || path.endsWith('/$basename');

class _ForbiddenMain {
  final String path;
  final String? publicPath;
  late final String portablePrefix = _portablePrefix();
  final String project;
  final String root;
  final PackageDeclarationRoot? native;
  final Set<PackageDiscoveryProfile> profiles;
  final selected = <SelectedPackageMain>[];
  DiscoveredPackage? discovered;
  bool get current =>
      selected.any((original) => original.original.kind == 'file') ||
      discovered?.mainFile == true && discovered?.mainInSearch == true;

  String _portablePrefix() {
    final parts = path.split('/');
    final known = <String>[];
    for (final part in parts.take(parts.length - 1)) {
      try {
        if (normalizeRepositoryPath(part, file: true) != part) break;
      } on FormatException {
        break;
      }
      known.add(part);
    }
    return known.isEmpty ? './' : '${known.join('/')}/';
  }

  Iterable<SelectedPackageMain> qualifiedOriginals(
    bool Function(String) originalChanged,
  ) => selected.where(
    (input) =>
        input.publicPath != null && !originalChanged(input.original.observed),
  );
  _ForbiddenMain(
    this.path,
    this.publicPath,
    this.project,
    this.root,
    this.native,
    this.profiles,
  );
}

typedef _ForbiddenDomain = ({
  PackageDiscoveryProfile? profile,
  MembershipRootFact? root,
  String path,
});

/// Invocation-local coverage projection retains original selected domain bounds,
/// borrowed profile/root/native refs and certificates until assessment ends.
class _ForbiddenCoverage {
  final children = <String, _ForbiddenCoverage>{};
  final domains = <_ForbiddenDomain>{};
  bool complete = false;
  _ForbiddenCoverage at(String path) {
    var current = this;
    for (final part
        in path == './'
            ? <String>[]
            : path.split('/').where((p) => p.isNotEmpty)) {
      current = current.children.putIfAbsent(part, _ForbiddenCoverage.new);
    }
    return current;
  }

  bool covers(String path) {
    var current = this;
    for (final part
        in path == './'
            ? <String>[]
            : path.split('/').where((p) => p.isNotEmpty)) {
      if (current.complete) return true;
      final child = current.children[part];
      if (child == null) return false;
      current = child;
    }
    return current.complete;
  }

  // Ordinary exclusion coverage retains exact endpoint versus directory-prefix
  // intent and visits ancestors only, never enumerating unrelated descendants.
  bool coversDomain(String path) {
    var current = this;
    for (final part
        in path == './'
            ? <String>[]
            : path.split('/').where((p) => p.isNotEmpty)) {
      if (current.domains.any(
        (domain) => repositoryPathKind(domain.path) != RepositoryPathKind.exact,
      )) {
        return true;
      }
      final child = current.children[part];
      if (child == null) return false;
      current = child;
    }
    return current.domains.any(
      (domain) => repositoryPathMatches(domain.path, path),
    );
  }

  Iterable<_ForbiddenDomain> covering(
    String path, {
    bool lowercase = false,
  }) sync* {
    var current = this;
    for (final part
        in path == './'
            ? <String>[]
            : path.split('/').where((part) => part.isNotEmpty)) {
      yield* current.domains.where(
        (domain) => repositoryPathMatches(
          lowercase ? domain.path.toLowerCase() : domain.path,
          path,
        ),
      );
      final child = current.children[part];
      if (child == null) return;
      current = child;
    }
    yield* current.domains.where(
      (domain) => repositoryPathMatches(
        lowercase ? domain.path.toLowerCase() : domain.path,
        path,
      ),
    );
  }

  Iterable<_ForbiddenDomain> descendants() sync* {
    yield* domains;
    for (final child in children.values) {
      yield* child.descendants();
    }
  }

  // The raw region includes possible descendants, while an exact selected
  // endpoint contributes nothing to a failure strictly below that endpoint.
  Set<_ForbiddenDomain> overlapping(
    String path, {
    bool physicalPrefix = false,
  }) {
    var current = this;
    final result = <_ForbiddenDomain>{};
    for (final part
        in path == './'
            ? <String>[]
            : path.split('/').where((p) => p.isNotEmpty)) {
      result.addAll(
        current.domains.where(
          (domain) =>
              repositoryPathKind(domain.path) != RepositoryPathKind.exact,
        ),
      );
      final child = current.children[part];
      if (child == null) return result;
      current = child;
    }
    final matches =
        physicalPrefix || repositoryPathKind(path) != RepositoryPathKind.exact
        ? current.descendants()
        : current.domains;
    result.addAll(
      physicalPrefix
          ? matches
          : matches.where(
              (domain) =>
                  repositoryPathMatches(path, domain.path) ||
                  repositoryPathMatches(domain.path, path),
            ),
    );
    return result;
  }
}

/// Borrow primary membership once per demanded profile/path, sharing qualified
/// root and binding facts across all applicable finite selectors.
class _ForbiddenSource {
  final MembershipFileFact file;
  final List<MembershipRootFact> roots;
  final rootsByBinding = <PackageDependencyBinding, MembershipRootFact>{};
  _ForbiddenSource(this.file)
    : roots = [...file.roots, ...file.unfinishedRoots] {
    for (final root in roots) {
      rootsByBinding.putIfAbsent(root.binding, () => root);
    }
  }
}

class _ForbiddenPlacementDeclarations {
  final StructuralRoute _route;
  final owners = <PlanNode>{};
  final _byAddress = <String, List<FilePlacementRule>>{};
  final _pending = <String?, PendingFilePlacementIndex>{};
  final _pendingDeclarations = <String?, List<RenderedFilePlacement>>{};
  // Demand buckets borrow the immutable rendered declarations for this check.
  // Build the address index only after preparation, on the first gap query.
  late final _addresses = SourcePathIndex(_byAddress.keys);

  _ForbiddenPlacementDeclarations(this._route);

  void add(RenderedFilePlacement declaration) {
    final row = declaration.original;
    owners.add(row.owner);
    if (declaration.effectiveAddress case final address?) {
      _byAddress.putIfAbsent(address, () => []).add(row);
    } else if (declaration.address.status ==
        PlacementAddressStatus.pendingName) {
      _addPending(declaration);
    }
  }

  void _addPending(RenderedFilePlacement declaration) {
    _pendingDeclarations
        .putIfAbsent(declaration.original.sourceRoot, () => [])
        .add(declaration);
  }

  Iterable<PendingPlacementPossibility> pending(
    String sourceRoot,
    PlanNode? owner,
    _ForbiddenSourceGap gap,
    ({ForbiddenPathPredicate? path, bool lowercase, String? name}) selector,
  ) sync* {
    for (final key in <String?>[sourceRoot, null]) {
      final declarations = _pendingDeclarations[key];
      if (declarations == null) continue;
      final index = _pending.putIfAbsent(key, () {
        final result = PendingFilePlacementIndex();
        for (final declaration in declarations) {
          result.add(declaration);
        }
        return result;
      });
      yield* index.possible(
        gap.path,
        selector.path,
        owner: owner?.id,
        lowercase: selector.lowercase,
        name: selector.name,
      );
      final endpoint = _placementGapEndpoint(gap);
      if (endpoint != null && sourceLanguage(endpoint) != null) {
        yield* index.possible(
          endpoint,
          selector.path,
          owner: owner?.id,
          lowercase: selector.lowercase,
          name: selector.name,
        );
      }
    }
  }

  Iterable<(FilePlacementRule, String)> overlapping(
    _ForbiddenSourceGap gap,
  ) sync* {
    final endpoint = _placementGapEndpoint(gap);
    for (final address in _addresses.overlapping(
      gap.path,
      includeEndpoint: gap.includeEndpoint,
    )) {
      // All rows in a demand bucket use the same route. Check a parent
      // address once before visiting rows sharing that directory.
      if (_route.match != 'parent' ||
          repositoryPathKind(address) == RepositoryPathKind.exact ||
          repositoryPathMatches(gap.path, address) ||
          endpoint != null &&
              _placementDirectoryMatches(address, endpoint, direct: true)) {
        for (final row in _byAddress[address] ?? const []) {
          yield (row, address);
        }
      }
    }
  }
}

/// Qualified original row/route refs are prepared once, never rematched or
/// rendered by path assertions. Invalid cardinality cannot supply a row.
class _ForbiddenPlacements {
  final resolvedRows = <FilePlacementRule>{};
  final resolvedRoutes = <StructuralRoute>{};
  final pendingRows = <FilePlacementRule>{};
  final pendingRoutes = <StructuralRoute>{};
  void add(FilePlacementFact fact) {
    if (fact.unique) {
      final row = fact.renderedMatches.single.original;
      resolvedRows.add(row);
      resolvedRoutes.add(row.route);
    }
    if (fact.dependsOnName) {
      for (final row in fact.possibleMatches) {
        pendingRows.add(row.original);
        pendingRoutes.add(row.original.route);
      }
    }
  }

  bool? select(ForbiddenPathSelection branch) {
    final row = branch.placement;
    final route = branch.route;
    if (row != null) {
      return resolvedRows.contains(row)
          ? true
          : pendingRows.contains(row)
          ? null
          : false;
    }
    return resolvedRoutes.contains(route)
        ? true
        : pendingRoutes.contains(route)
        ? null
        : false;
  }
}
