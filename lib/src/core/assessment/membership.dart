import '../plan/plan.dart';
import '../plan/policy_definition.dart';
import '../plan/repository_path.dart';
import 'project_evidence.dart';
import 'source_coverage.dart';

/// Explain the selected native name facet without inferring a missing document.
StructuralProofFailure packageNameFailure(
  PackageDeclarationRoot? native,
  String root, {
  String? observedMain,
}) {
  final path = native?.mainPath ?? native?.mainManifest?.path ?? observedMain;
  final fact = native?.mainFact;
  final status = fact == null
      ? 'document/name unavailable'
      : 'document ${fact.documentStatus}, name ${fact.nameStatus}';
  return StructuralProofFailure(
    'Native package.name for $root is unproved: MAIN ${path ?? '(location unavailable)'} $status.',
    'Restore stable native MAIN document and name proof for $root${path == null ? '' : ' at $path'}, then rerun check.',
  );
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
  final StructuralProofFailure? failure;
  const MembershipRootFact(
    this.profile,
    this.binding,
    this.sourceRoot,
    this.source,
    this.nativePackage,
    this.path,
    this.available, {
    this.failure,
  });
}

class MembershipFileFact {
  final PackageDiscoveryProfile profile;
  final Ownership ownership;
  final List<MembershipRootFact> roots;
  final List<MembershipRootFact> unfinishedRoots;
  final bool sourceAvailable;
  StructuralProofFailure? get failure => !sourceAvailable
      ? StructuralProofFailure(
          'Conflicting observations of source ${ownership.path}.',
          'Stabilize this source and its route, then rerun check.',
        )
      : unfinishedRoots.firstOrNull?.failure;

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
  final PackageDeclarationRoot? nativePackage;
  final StructuralProofFailure? coverageFailure;
  // Missing-owner rules share the first failed membership witness lazily.
  late final StructuralProofFailure? failure = complete
      ? null
      : coverageFailure ?? _fileFailure();

  StructuralProofFailure _fileFailure() {
    final file = files.where((file) => !file.unique).firstOrNull;
    return file?.failure ??
        StructuralProofFailure(
          file == null
              ? 'Selected current package membership is incomplete.'
              : 'Current source ${file.ownership.path} has ${file.roots.length} proved package/source-root relations; unique membership is unproved.',
          'Restore complete unique current membership in the selected package/source-root domain, then rerun check.',
        );
  }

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
    this.nativePackage,
    this.coverageFailure,
  }) : roots = List.unmodifiable(roots),
       files = List.unmodifiable(files),
       complete = complete && files.every((file) => file.unique),
       owners = Set.unmodifiable({
         for (final file in files)
           if (file.ownership.ownerId case final owner? when file.unique) owner,
       });
}

// One transient prefix dispatch serves all selected profiles. Backreferences in
// the frozen relation reuse the sole file/ownership rows, never a second corpus.
class _MembershipDispatch {
  final children = <String, _MembershipDispatch>{};
  final roots = <MembershipRootFact>[];
  final profiles = <PackageDiscoveryProfile>[];
  final exactProfiles = <PackageDiscoveryProfile>[];

  _MembershipDispatch at(String path) {
    var current = this;
    for (final segment in _membershipSegments(path)) {
      current = current.children.putIfAbsent(segment, _MembershipDispatch.new);
    }
    return current;
  }

  ({List<MembershipRootFact> roots, Set<PackageDiscoveryProfile> profiles})
  select(String path) {
    final selectedRoots = <MembershipRootFact>[...roots];
    final selectedProfiles = <PackageDiscoveryProfile>{...profiles};
    var current = this;
    final segments = _membershipSegments(path).toList();
    for (final (index, segment) in segments.indexed) {
      final child = current.children[segment];
      if (child == null) break;
      current = child;
      if (index == segments.length - 1) {
        selectedProfiles.addAll(current.exactProfiles);
      } else {
        selectedRoots.addAll(current.roots);
        selectedProfiles.addAll(current.profiles);
      }
    }
    return (roots: selectedRoots, profiles: selectedProfiles);
  }
}

Iterable<String> _membershipSegments(String path) =>
    path == './' ? const [] : path.split('/').where((part) => part.isNotEmpty);

// This bounded join owns native/root qualification, prefix dispatch and their
// terminal immutable projection; splitting them would retain duplicate state.
// ignore: weighted-methods-per-class, coupling-between-object-classes
class PackageMembershipJoin {
  final Plan plan;
  final CanonicalCorpus corpus;
  final Map<String, ProjectEvidence> evidence;
  final Set<String> conflictedProjects;
  final Set<String> _conflicts;
  final _dispatch = _MembershipDispatch();
  final SourceCoverage Function() _coverage;
  // C dispatch above and root-to-domain lookup below need opposite directions.
  // These indexes borrow immutable Plan refs, never a synchronized policy copy.
  final _scopes = <PackageDiscoveryProfile, SourcePathIndex>{};
  final _exclusions = <PackageDiscoveryProfile, SourcePathIndex>{};
  final _roots =
      <
        PackageDiscoveryProfile,
        Map<PackageDependencyBinding, List<MembershipRootFact>>
      >{};
  final _members =
      <
        (PackageDiscoveryProfile, PackageDependencyBinding),
        List<MembershipFileFact>
      >{};
  PackageMembershipJoin(
    this.plan,
    this.corpus,
    this.evidence,
    this.conflictedProjects,
    Iterable<String> conflicts, {
    required SourceCoverage Function() sourceCoverage,
  }) : _coverage = sourceCoverage,
       _conflicts = {
         for (final path in conflicts) path.replaceFirst(RegExp(r'/$'), ''),
       };

  bool _conflicted(String path) {
    if (_conflicts.contains('.') || _conflicts.contains('./')) return true;
    final segments = _membershipSegments(path);
    var prefix = '';
    for (final segment in segments) {
      prefix = prefix.isEmpty ? segment : '$prefix/$segment';
      if (_conflicts.contains(prefix)) return true;
    }
    return false;
  }

  // Prepare source-root dispatch and scope/exclusion indexes in one profile
  // pass, borrowing the same policy references for each direction of the join.
  // ignore: halstead-volume
  void _prepare() {
    for (final entry in plan.structure.discovery.entries) {
      final profile = entry.value;
      final selection = profile.membership;
      if (selection == null) continue;
      _exclusions[profile] = SourcePathIndex(selection.exclude);
      final scopes = selection.scope ?? const <String>[];
      _scopes[profile] = SourcePathIndex(scopes);
      final packages = _roots.putIfAbsent(profile, () => {});
      for (final binding in profile.bindings) {
        final roots = packages.putIfAbsent(binding, () => []);
        for (final key in selection.sourceRoots) {
          final package =
              corpus.packageSearches[entry.key]?.packages[binding.root];
          final fact = _root(profile, binding, key, package);
          roots.add(fact);
          _dispatch.at(fact.path).roots.add(fact);
          if (selection.scope == null) {
            _dispatch.at(fact.path).profiles.add(profile);
          }
        }
      }
      for (final scope in scopes) {
        final node = _dispatch.at(scope);
        (repositoryPathKind(scope) == RepositoryPathKind.exact
                ? node.exactProfiles
                : node.profiles)
            .add(profile);
      }
    }
  }

  // Every conjunct qualifies the same original no-follow root/native identity.
  // Each ordered conjunct qualifies this one no-follow root/native identity; its first failed guard supplies a cause without a second qualification walk.
  // ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code
  MembershipRootFact _root(
    PackageDiscoveryProfile profile,
    PackageDependencyBinding binding,
    String key,
    DiscoveredPackage? package,
  ) {
    final native = evidence[profile.project.id]?.declarations[binding.root];
    final source = package?.sourceRoots[key];
    final mainPath =
        native?.mainPath ?? package?.mainPath ?? native?.mainManifest?.path;
    final path =
        '${binding.root == './' ? '' : binding.root}${key == './' ? '' : key}';
    final logical = path.isEmpty ? './' : path;
    final directory = native?.canonicalDirectory;
    final failure =
        source?.kind != 'directory' ||
            source?.endpoint != true ||
            source?.path != logical
        ? StructuralProofFailure(
            'Source-root endpoint $logical is unproved (observed kind: ${source?.kind ?? 'unavailable'}).',
            'Provide a real no-follow directory at $logical and restore its endpoint proof, then rerun check.',
          )
        : directory == null || native?.mainManifest == null
        ? StructuralProofFailure(
            'Native package directory or MAIN identity at ${binding.root} is unproved.',
            'Restore native directory and MAIN identity proof for ${binding.root}, then rerun check.',
          )
        : source?.withinCanonicalDirectory(directory) != true
        ? StructuralProofFailure(
            'Source root $logical is not proved within the native package directory ${binding.root}.',
            'Restore the source-root route within this package directory, then rerun check.',
          )
        : conflictedProjects.contains(profile.project.id)
        ? StructuralProofFailure(
            'Conflicting project observations for ${profile.project.id}.',
            'Stabilize project inputs and rerun check.',
          )
        : _conflicted(binding.root) || _conflicted(logical)
        ? StructuralProofFailure(
            'Conflicting observations of package/source-root route $logical.',
            'Stabilize this package and source-root route, then rerun check.',
          )
        : mainPath != null && _conflicted(mainPath)
        ? StructuralProofFailure(
            'Conflicting observations of MAIN $mainPath.',
            'Stabilize MAIN $mainPath and its route, then rerun check.',
          )
        : null;
    return MembershipRootFact(
      profile,
      binding,
      key,
      source,
      native,
      logical,
      failure == null,
      failure: failure,
    );
  }

  PackageMembershipEvidence build(Iterable<Ownership> files) {
    _prepare();
    final joined = <MembershipFileFact>[];
    for (final row in files) {
      joined.addAll(_joinFile(row));
    }
    final packages = <PackageMembershipFact>[];
    for (final entry in _roots.entries) {
      for (final package in entry.value.entries) {
        final failure = _incomplete(entry.key, package.value);
        packages.add(
          PackageMembershipFact(
            entry.key,
            package.key,
            package.value,
            _members[(entry.key, package.key)] ?? const [],
            failure == null,
            coverageFailure: failure,
            nativePackage:
                evidence[entry.key.project.id]?.declarations[package.key.root],
            identity: _identity(package.value),
          ),
        );
      }
    }
    return PackageMembershipEvidence(joined, packages);
  }

  PackageIdentityFact? _identity(List<MembershipRootFact> roots) {
    final root = roots.where((root) => root.available).firstOrNull;
    final native = root?.nativePackage;
    final directory = native?.canonicalDirectory;
    if (directory == null) return null;
    final main = native?.mainFact;
    return PackageIdentityFact(
      directory,
      main?.name,
      main?.nameStatus ?? 'unavailable',
      canonicalManifest: native?.mainManifest?.canonical,
    );
  }

  // All applicable refs for one C row share one dispatch and ownership result.
  // ignore: halstead-volume
  Iterable<MembershipFileFact> _joinFile(Ownership ownership) sync* {
    final selected = _dispatch.select(ownership.path);
    final byProfile = <PackageDiscoveryProfile, List<MembershipRootFact>>{};
    for (final root in selected.roots) {
      if (!root.profile.project.format.isSourcePath(ownership.path)) continue;
      byProfile.putIfAbsent(root.profile, () => []).add(root);
    }
    for (final profile in selected.profiles) {
      if (!profile.project.format.isSourcePath(ownership.path)) continue;
      if (_exclusions[profile]!.covers(ownership.path)) {
        continue;
      }
      final candidates = byProfile[profile] ?? const <MembershipRootFact>[];
      final fact = MembershipFileFact(
        profile,
        ownership,
        candidates.where((root) => root.available).toList(),
        candidates.where((root) => !root.available).toList(),
        !_conflicted(ownership.path),
      );
      yield fact;
      for (final binding in candidates.map((root) => root.binding).toSet()) {
        _members.putIfAbsent((profile, binding), () => []).add(fact);
      }
    }
  }

  // Selected domains subtract only explicit membership exclusions; an ordinary
  // excluded subtree is an unobserved gap even under a completed ancestor.
  StructuralProofFailure? _incomplete(
    PackageDiscoveryProfile profile,
    List<MembershipRootFact> roots,
  ) {
    final selection = profile.membership;
    if (selection == null) {
      return const StructuralProofFailure(
        'Package membership selection is unavailable.',
        'Select the package membership domain before checking owner presence.',
      );
    }
    final exclusions = _exclusions[profile]!;
    for (final root in roots) {
      final domains = selection.scope == null
          ? [root.path]
          : _scopes[profile]!.intersections(root.path);
      for (final domain in domains) {
        if (exclusions.covers(domain)) continue;
        if (!root.available) {
          return root.failure ??
              StructuralProofFailure(
                'Source-root proof for ${root.path} is unavailable.',
                'Restore this selected source-root proof and rerun check.',
              );
        }
        final failure = _coverage().failure(
          domain,
          isSourcePath: profile.project.format.isSourcePath,
          excluded: exclusions,
        );
        if (failure != null) return failure;
      }
    }
    return null;
  }
}
