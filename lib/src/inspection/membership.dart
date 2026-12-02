import '../plan/plan.dart';
import '../plan/policy_definition.dart';
import '../plan/pub_policy_codec.dart';
import '../plan/repository_path.dart';
import 'project_evidence.dart';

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
      selectedRoots.addAll(current.roots);
      selectedProfiles.addAll(current.profiles);
      if (index == segments.length - 1) {
        selectedProfiles.addAll(current.exactProfiles);
      }
    }
    return (roots: selectedRoots, profiles: selectedProfiles);
  }
}

Iterable<String> _membershipSegments(String path) =>
    path == './' ? const [] : path.split('/').where((part) => part.isNotEmpty);

// This bounded join owns native/root qualification, prefix dispatch and their
// terminal immutable projection; splitting them would retain duplicate state.
// ignore: response-for-class, weighted-methods-per-class, coupling-between-object-classes
class PackageMembershipJoin {
  final Plan plan;
  final CanonicalCorpus corpus;
  final Map<String, ProjectEvidence> evidence;
  final Set<String> conflictedProjects;
  final Set<String> _conflicts;
  final _dispatch = _MembershipDispatch();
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
    Iterable<String> conflicts,
  ) : _conflicts = {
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

  // Freeze one dispatch from the selected root refs and explicit scope masks.
  // ignore: halstead-volume, cyclomatic-complexity
  void _prepare() {
    for (final entry in plan.structure.discovery.entries) {
      final profile = entry.value;
      final selection = profile.membership;
      if (selection == null) continue;
      final packages = _roots.putIfAbsent(profile, () => {});
      for (final binding in profile.bindings) {
        final roots = packages.putIfAbsent(binding, () => []);
        for (final key in selection.sourceRoots) {
          final source = corpus
              .packageSearches[entry.key]
              ?.packages[binding.root]
              ?.sourceRoots[key];
          final fact = _root(profile, binding, key, source);
          roots.add(fact);
          _dispatch.at(fact.path).roots.add(fact);
          if (selection.scope == null) {
            _dispatch.at(fact.path).profiles.add(profile);
          }
        }
      }
      for (final scope in selection.scope ?? <String>[]) {
        final node = _dispatch.at(scope);
        (repositoryPathKind(scope) == RepositoryPathKind.exact
                ? node.exactProfiles
                : node.profiles)
            .add(profile);
      }
    }
  }

  // Every conjunct qualifies the same original no-follow root/native identity.
  // ignore: cyclomatic-complexity, halstead-volume
  MembershipRootFact _root(
    PackageDiscoveryProfile profile,
    PackageDependencyBinding binding,
    String key,
    SourceRootFact? source,
  ) {
    final native = evidence[profile.project.id]?.declarations[binding.root];
    final path =
        '${binding.root == './' ? '' : binding.root}${key == './' ? '' : key}';
    final logical = path.isEmpty ? './' : path;
    final directory = native?.canonicalDirectory;
    final available =
        source?.kind == 'directory' &&
        source?.endpoint == true &&
        source?.path == logical &&
        directory != null &&
        native?.mainManifest != null &&
        source?.withinCanonicalDirectory(directory) == true &&
        !conflictedProjects.contains(profile.project.id) &&
        !_conflicted(binding.root) &&
        !_conflicted(logical) &&
        !_conflicted(
          '${binding.root == './' ? '' : binding.root}$pubMainManifestName',
        );
    return MembershipRootFact(
      profile,
      binding,
      key,
      source,
      native,
      logical,
      available,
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
        packages.add(
          PackageMembershipFact(
            entry.key,
            package.key,
            package.value,
            _members[(entry.key, package.key)] ?? const [],
            _complete(entry.key.membership, package.value),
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
      byProfile.putIfAbsent(root.profile, () => []).add(root);
    }
    for (final profile in selected.profiles) {
      final selection = profile.membership;
      if (selection == null ||
          selection.exclude.any(
            (path) => repositoryPathMatches(path, ownership.path),
          )) {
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
  // ignore: halstead-volume, cyclomatic-complexity
  bool _complete(
    PackageMembershipSelection? selection,
    List<MembershipRootFact> roots,
  ) {
    if (selection == null || roots.any((root) => !root.available)) return false;
    final domains = <String>[];
    for (final root in roots) {
      if (selection.scope == null) {
        domains.add(root.path);
      } else {
        for (final scope in selection.scope ?? <String>[]) {
          if (repositoryPathMatches(root.path, scope)) {
            domains.add(scope);
          } else if (repositoryPathMatches(scope, root.path)) {
            domains.add(root.path);
          }
        }
      }
    }
    final gaps = [...corpus.sourceGaps, ...plan.exclude, ..._conflicts];
    return domains.every(
      (domain) =>
          selection.exclude.any(
            (exclude) => repositoryPathMatches(exclude, domain),
          ) ||
          corpus.completedScopes.any(
                (scope) => repositoryPathMatches(scope, domain),
              ) &&
              !gaps.any(
                (gap) =>
                    sourceDomainsOverlap(domain, gap) &&
                    !selection.exclude.any(
                      (exclude) => repositoryPathMatches(exclude, gap),
                    ),
              ),
    );
  }
}
