// Source, MAIN and placement share one forbidden-path assessment transaction.
// Its explicit pure alphabet joins the existing policy and evidence boundaries.
import '../plan/plan.dart';
import '../plan/policy_definition.dart';
import '../plan/project_format.dart';
import '../plan/repository_path.dart';
import 'input_observation.dart';
import 'membership.dart';
import 'placement.dart';
import 'project_evidence.dart';
import 'report.dart';
import 'source_coverage.dart';

// This terminal pure join consumes independent evidence projections; a parameter bundle would duplicate their acquisition lifetimes.
// ignore: number-of-parameters
void assessForbiddenPaths(
  Plan plan,
  CanonicalCorpus corpus,
  ({List<String> paths, bool Function(String) originalChanged}) conflicts, {
  required Map<String, ProjectEvidence> evidence,
  required List<Map<String, Object?>> violations,
  required List<Map<String, Object?>> unknowns,
  required PackageMembershipEvidence? membership,
  required List<FilePlacementFact> placements,
  required List<RenderedFilePlacement> placementDeclarations,
  required Iterable<Ownership> ownership,
  required Ownership? Function(String) currentOwnership,
}) {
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
    currentOwnership,
  );
  paths.sources(ownership);
  paths.mains();
  paths.coverage(membership);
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
  // Preserve one unavailable row for each original pointer, path and project.
  // Index only grounded causes so a placeholder cannot hide a later known cause.
  // Nonportable paths retain their original internal identity when the public
  // anchor is null. Confirmed findings bypass this invocation-local index.
  late final _unavailableAssertions = <(String, String?, String?)>{};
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
        final suffix = path?.suffix;
        if (target != null &&
            (rule.exempt.contains(target) ||
                !_ForbiddenPathView(target).matches(path))) {
          continue;
        }
        final literal = target ?? path?.prefix;
        final format = rule.profile?.project.format;
        final sourceInert =
            branch.kind != 'main' &&
            (target != null &&
                    !(format?.isSourcePath(target) ??
                        plan.isSourcePath(target)) ||
                suffix != null &&
                    !(format?.sourceSuffixMayMatch(suffix) ??
                        plan.sourceSuffixMayMatch(suffix)) ||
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
                .putIfAbsent(
                  (profile, declaration.group.binding, selector),
                  () => _ForbiddenPlacementDeclarations(
                    row.route,
                    profile.project.format,
                  ),
                )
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
  // Each current source reduces all applicable OR branches once, carrying the selected branch cause only when no branch is decisive.
  // ignore: halstead-volume, cyclomatic-complexity, source-lines-of-code
  void sources(Iterable<Ownership> sources) {
    if (!needsSources) return;
    for (final ownership in sources) {
      final path = ownership.path;
      final rawAvailable = !_rawConflicts.covers(path);
      for (final entry in dispatch.entries) {
        if (!_sourceModes.contains(entry.key)) continue;
        final view = _ForbiddenPathView(entry.key ? path.toLowerCase() : path);
        final matches =
            <
              ForbiddenPathRule,
              ({bool? selected, StructuralProofFailure? failure})
            >{};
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
          if (result.selected == false) continue;
          if (result.selected == true || !matches.containsKey(rule)) {
            matches[rule] = result;
          }
        }
        for (final entry in matches.entries) {
          finding(
            entry.key,
            entry.value.selected == true
                ? 'STRUCTURE_PATH_FORBIDDEN'
                : 'STRUCTURE_UNAVAILABLE',
            path,
            failure: entry.value.failure,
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
  // One finite conjunction retains false-before-unknown and the exact unavailable operand; a separate diagnostic evaluator could disagree with selector eligibility.
  // ignore: halstead-volume, cyclomatic-complexity, source-lines-of-code, maintainability-index
  ({bool? selected, StructuralProofFailure? failure}) sourceSelection(
    ForbiddenPathRule rule,
    ForbiddenPathSelection branch,
    String path, {
    required bool rawAvailable,
  }) {
    final profile = rule.profile;
    final values = <bool?>[rawAvailable ? true : null];
    var failure = rawAvailable
        ? null
        : StructuralProofFailure(
            'Conflicting observations of source $path prevent current-path eligibility proof.',
            'Stabilize this source and its route, then rerun check.',
          );
    if (profile == null) return (selected: values.single, failure: failure);
    final member = _members[(profile, path)];
    if (member == null) return (selected: false, failure: null);
    final file = member.file;
    final selectedRoot = member.rootsByBinding[branch.root];
    final root = selectedRoot ?? member.roots.singleOrNull;
    if (branch.root != null && selectedRoot == null) {
      return (selected: false, failure: null);
    }
    values.add(
      file.unique
          ? true
          : file.sourceAvailable &&
                (file.roots.length > 1 || file.unfinishedRoots.isEmpty)
          ? false
          : null,
    );
    if (values.last == null) failure ??= file.failure;
    if (branch.packageName case final expected?) {
      values.add(root == null ? null : _sourceNameMatches(root, expected));
      if (values.last == null && root != null) {
        failure ??=
            root.failure ??
            packageNameFailure(root.nativePackage, root.binding.root);
      }
    }
    if (branch.route != null || branch.placement != null) {
      final placement = _placements[(profile, path)];
      final selected = placement == null ? false : placement.select(branch);
      values.add(
        selected == false && !file.unique && file.unfinishedRoots.isNotEmpty
            ? null
            : selected,
      );
      if (values.last == null) {
        failure ??=
            file.failure ??
            packageNameFailure(
              selectedRoot?.nativePackage ??
                  member.roots.singleOrNull?.nativePackage,
              selectedRoot?.binding.root ??
                  member.roots.singleOrNull?.binding.root ??
                  profile.pointer,
            );
      }
    }
    if (values.contains(false)) return (selected: false, failure: null);
    return (selected: values.contains(null) ? null : true, failure: failure);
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
                project.value.request.project,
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
              profile.project,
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
      final nativePath = main.native?.mainPath;
      late final resource = main.displayResource;
      late final subject = resource == null
          ? 'the selected MAIN'
          : 'MAIN $resource';
      late final failure =
          !rawAvailable ||
              (nativePath != null && _rawConflicts.covers(nativePath))
          ? StructuralProofFailure(
              _rawConflicts.covers(main.path) ||
                      (nativePath != null && _rawConflicts.covers(nativePath))
                  ? 'Conflicting observations of $subject prevent current MAIN eligibility proof.'
                  : 'Original regular-file proof for $subject is unavailable after qualification.',
              'Restore stable regular-file proof for $subject, then rerun check.',
            )
          : _mainNameFailure(main, resource);
      for (final entry in dispatch.entries) {
        if (!_mainModes.contains(entry.key)) continue;
        final view = _ForbiddenPathView(
          entry.key ? main.path.toLowerCase() : main.path,
        );
        final matches = <ForbiddenPathRule, bool?>{};
        for (final (rule, branch) in entry.value.select(view.parts)) {
          final owner = branch.owner;
          if (rule.exempt.contains(view.path) ||
              !view.matches(branch.path) ||
              !branch.selectsMain ||
              rule.profile != null && !main.profiles.contains(rule.profile) ||
              branch.root != null && branch.root?.root != main.root ||
              owner != null && !_mainOwnerMayMatch(main, owner)) {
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
            project: main.project.id,
            identityPath: main.path,
            failure: entry.value == null ? failure : null,
          );
        }
      }
    }
  }

  StructuralProofFailure _mainNameFailure(
    _ForbiddenMain main,
    String? resource,
  ) {
    final root = structuralDiagnosticPath(main.root);
    final native = main.native;
    final path = native?.mainPath ?? native?.mainManifest?.path;
    if (root != null &&
        resource != null &&
        (path == null || structuralDiagnosticPath(path) != null)) {
      return packageNameFailure(native, root, observedMain: resource);
    }
    final subject = resource == null ? 'the selected MAIN' : 'MAIN $resource';
    return StructuralProofFailure(
      'Native package.name proof for $subject is unavailable.',
      'Restore stable native MAIN document and name proof for $subject, then rerun check.',
    );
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
      final failure = _coverageFailure(
        'Source inventory',
        gap,
        corpus.sourceRefusals[gap],
      );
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
          unavailable(
            'source',
            bounded,
            includeEndpoint: includeEndpoint,
            failure: failure,
          );
        } else if (!_excludedCovers(bounded, profile: profile)) {
          unavailable(
            'source',
            bounded,
            profile: profile,
            profileOnly: true,
            sourceRoot: selection.root,
            includeEndpoint: includeEndpoint,
            failure: failure,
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

  StructuralProofFailure _coverageFailure(
    String subject,
    String gap,
    InputRefusal? refusal,
  ) {
    final path = structuralDiagnosticPath(gap);
    final location = path == null ? 'in the selected domain' : 'at $path';
    return StructuralProofFailure(
      _rawConflicts.covers(gap)
          ? 'Conflicting observations $location prevent $subject coverage proof.'
          : '$subject $location is unfinished.${refusal == null ? '' : ' ${refusal.message}'}',
      refusal?.recoveryHint ??
          'Restore complete stable $subject $location, then rerun check.',
    );
  }

  void _mainSearchGap(
    PackageDiscoveryProfile profile,
    SourcePathIndex selected,
    SourcePathIndex excluded,
    String gap,
  ) {
    final region = gap.endsWith('/') ? gap : '$gap/';
    final failure = _coverageFailure(
      'MAIN search',
      region,
      _packageSearches[profile]?.logicalRefusals[gap]?.firstOrNull,
    );
    // An untyped raw path can affect an endpoint as well as its descendants.
    // Only the original search bounds can authorize either part of that gap.
    if (gap != region && selected.covers(gap) && !excluded.covers(gap)) {
      unavailable(
        'main',
        gap,
        profile: profile,
        project: profile.project.id,
        findingDomain: region,
        fixedBasename: profile.project.format.mainManifestBasename,
        failure: failure,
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
        fixedBasename: profile.project.format.mainManifestBasename,
        failure: failure,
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
        fixedBasename: profile.project.format.mainManifestBasename,
        failure: StructuralProofFailure(
          'Cancelled traversal left MAIN search in $scope unfinished.',
          'Rerun check and allow the selected MAIN search to finish.',
        ),
      );
    }
  }

  // Qualified original/current MAIN evidence must close both unscoped and selected-profile coverage in one pass without another declaration inventory.
  // ignore: halstead-volume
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
        final failure = StructuralProofFailure(
          'Current MAIN regular-file presence at $path is unproved.',
          'Restore stable regular-file MAIN observation at $path, then rerun check.',
        );
        unavailable(
          'main',
          path,
          project: project.request.project.id,
          unscopedOnly: true,
          failure: failure,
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
            failure: failure,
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
        failure: StructuralProofFailure(
          'Cancelled traversal left source inventory for $path unfinished.',
          'Rerun check and allow this selected source inventory to finish.',
        ),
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
    StructuralProofFailure? failure,
  }) {
    final exact = repositoryPathKind(domain) == RepositoryPathKind.exact;
    if (kind == 'source' &&
        exact &&
        !(profile?.project.format.isSourcePath(domain) ??
            plan.isSourcePath(domain))) {
      return;
    }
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
            ), fixedBasename: fixedBasename)) {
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
        failure: failure,
      );
    }
  }

  // One original unread region is intersected with source or MAIN selection before any unavailable finding is emitted.
  // Exact source eligibility and supplying MAIN basename remain conjuncts of this same region decision.
  // ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code
  bool _domainMaySelectGap(
    ForbiddenPathRule rule,
    ForbiddenPathSelection branch,
    (String, _ForbiddenSourceGap, MembershipRootFact?) region, {
    String? fixedBasename,
  }) {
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
                  ? (rule.profile?.project.format.isSourcePath(domain) ??
                        plan.isSourcePath(domain))
                  : fixedBasename == null ||
                        _hasBasename(domain, fixedBasename)) &&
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

  // One existential source-gap proof intersects owner, membership and placement bounds; splitting could admit witnesses from different domains.
  // ignore: cyclomatic-complexity, halstead-volume, maintainability-index, maximum-nesting-level, source-lines-of-code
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
    final selectedOwner = branch.owner;
    for (final owner in selectedOwner == null ? rows.owners : [selectedOwner]) {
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

  // One pending original must satisfy every name, root, ownership and blocker condition before possibility is published.
  // ignore: cyclomatic-complexity, halstead-volume, maintainability-index, number-of-parameters, source-lines-of-code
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
        format: root.profile.project.format,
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
    required ProjectFormat format,
    bool allowCaseVariants = false,
  }) {
    final prefix = directory == './' ? '' : directory;
    final comparison = prefix.toLowerCase();
    if (!target.startsWith(comparison)) return null;
    // Offsets use full matched affixes or ASCII template/name tokens; grapheme slicing changes exact policy comparisons.
    // ignore: avoid-substring
    final tail = target.substring(comparison.length);
    for (final extension in format.sourceExtensions) {
      if (tail.endsWith(extension) &&
          (allowCaseVariants ||
              _caseNeutralAscii.hasMatch(
                // Offsets use full matched affixes or ASCII template/name tokens; grapheme slicing changes exact policy comparisons.
                // ignore: avoid-substring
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
      () => FilePlacementQuery(
        declarations.first.group,
        declarations,
        format: root.profile.project.format,
      ),
    );
  }

  // The exact endpoint is qualified against the same gap, membership root and selected declaration before it can witness possibility.
  // ignore: cyclomatic-complexity, number-of-parameters
  bool _exactPlacementMaySelect(
    ForbiddenPathRule rule,
    ForbiddenPathSelection branch,
    MembershipRootFact root,
    _ForbiddenSourceGap gap,
    String target, {
    String? name,
  }) {
    if (!root.profile.project.format.isSourcePath(target) ||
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

  // Exact and folded selector bounds retain endpoint inclusion and immediate-directory correlation in one domain projection.
  // ignore: cyclomatic-complexity
  Iterable<String> _selectorDomains(
    ForbiddenPathRule rule,
    ForbiddenPathPredicate? predicate,
    String domain, {
    bool includeEndpoint = false,
  }) sync* {
    final target = predicate?.exact;
    if (!rule.lowercase && target != null) {
      if (_mayContainEndpoint(domain, target, includeEndpoint)) yield target;
      return;
    }
    final prefix = predicate?.prefix;
    if (rule.lowercase || predicate == null || prefix == null) {
      yield domain;
      return;
    }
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

  // The same unavailable placement/root pair must pass lexical, membership and owner qualification as one witness.
  // ignore: cyclomatic-complexity, halstead-volume, maintainability-index, number-of-parameters, source-lines-of-code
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
        final endpoint = _foldedPlacementEndpoint(
          directory,
          target,
          format: root.profile.project.format,
        );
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
          format: root.profile.project.format,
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
    final caseNeutral = kind.source && plan.isSourcePath(literal)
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
    final basename = structuralDiagnosticPath(main.path.split('/').last);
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
              basename == null ||
              _hasBasename(domain, basename)),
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

  // Original rule, code, public path, project and detached cause are independent fields.
  // A hidden public anchor cannot replace the original MAIN identity used for deduplication.
  // ignore: number-of-parameters
  void finding(
    ForbiddenPathRule rule,
    String code,
    String? path, {
    String? project,
    String? identityPath,
    StructuralProofFailure? failure,
  }) {
    final effectiveProject = project ?? rule.profile?.project.id;
    final portablePath = structuralDiagnosticPath(path);
    if (code == 'STRUCTURE_UNAVAILABLE' &&
        failure != null &&
        !_unavailableAssertions.add((
          rule.pointer,
          identityPath ?? portablePath ?? path,
          effectiveProject,
        ))) {
      return;
    }
    (code == 'STRUCTURE_UNAVAILABLE' ? unknowns : violations).add(
      inspectionDiagnostic(
        code,
        failure.explain(
          'Configured current path assertion at ${rule.pointer}.',
        ),
        recoveryHints: failure.recoveryHints,
        path: portablePath,
        project: effectiveProject,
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
  final PlanProject project;
  final String root;
  final PackageDeclarationRoot? native;
  final Set<PackageDiscoveryProfile> profiles;
  final selected = <SelectedPackageMain>[];
  DiscoveredPackage? discovered;
  bool get current =>
      selected.any((original) => original.original.kind == 'file') ||
      discovered?.mainFile == true && discovered?.mainInSearch == true;

  String? get displayResource {
    final portable = structuralDiagnosticPath(publicPath);
    if (portable != null) return portable;
    String? observed;
    for (final input in selected) {
      if (input.original.kind != 'file') continue;
      final canonical = _encodedFileUri(input.original.canonical);
      if (canonical != null) return canonical;
      observed ??= _encodedFileUri(input.original.observed);
    }
    return observed;
  }

  static String? _encodedFileUri(String? value) {
    if (value == null) return null;
    // URI parsing may collapse an original alias/.. route. Validate its encoded
    // literal portions without replacing the already detached display string.
    final literalParts = value.replaceAll(RegExp(r'%[0-9a-fA-F]{2}'), '');
    if (Uri.encodeFull(literalParts) != literalParts) return null;
    final uri = Uri.tryParse(value);
    return uri != null &&
            uri.scheme == 'file' &&
            uri.hasAbsolutePath &&
            uri.userInfo.isEmpty &&
            !uri.hasQuery &&
            !uri.hasFragment
        ? value
        : null;
  }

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
  final ProjectFormat _format;
  final owners = <PlanNode>{};
  final _byAddress = <String, List<FilePlacementRule>>{};
  final _pending = <String?, PendingFilePlacementIndex>{};
  final _pendingDeclarations = <String?, List<RenderedFilePlacement>>{};
  // Demand buckets borrow the immutable rendered declarations for this check.
  // Build the address index only after preparation, on the first gap query.
  late final _addresses = SourcePathIndex(_byAddress.keys);

  _ForbiddenPlacementDeclarations(this._route, this._format);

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
        final result = PendingFilePlacementIndex(_format);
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
      if (endpoint != null && _format.isSourcePath(endpoint)) {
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
