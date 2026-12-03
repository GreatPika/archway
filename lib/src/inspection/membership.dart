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

// Original path refs live only with this join. Policy lookups retain exact versus
// directory spelling; physical overlap visits both spellings without rewriting
// the returned gap, whose exclusion qualification still uses policy semantics.
class _MembershipPaths {
  final children = <String, _MembershipPaths>{};
  final prefixes = <String>[];
  final exact = <String>[];

  static List<String> _parts(String path) {
    if (path == './') return const [];
    final parts = path.split('/');
    if (parts.last.isEmpty) parts.removeLast();
    return parts;
  }

  void add(String path) {
    var current = this;
    for (final part in _parts(path)) {
      current = current.children.putIfAbsent(part, _MembershipPaths.new);
    }
    (repositoryPathKind(path) == RepositoryPathKind.exact
            ? current.exact
            : current.prefixes)
        .add(path);
  }

  Iterable<String> matching(String path) sync* {
    yield* prefixes;
    var current = this;
    final parts = _parts(path);
    for (final (index, part) in parts.indexed) {
      final child = current.children[part];
      if (child == null) return;
      current = child;
      if (index < parts.length - 1 || path.endsWith('/')) {
        yield* current.prefixes;
      } else {
        yield* current.exact;
      }
    }
  }

  Iterable<String> overlapping(String path) sync* {
    var current = this;
    for (final part in _parts(path)) {
      yield* current.prefixes;
      yield* current.exact;
      final child = current.children[part];
      if (child == null) return;
      current = child;
    }
    yield* current._descendants();
  }

  Iterable<String> _descendants() sync* {
    yield* prefixes;
    yield* exact;
    for (final child in children.values) {
      yield* child._descendants();
    }
  }
}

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
  final _completed = _MembershipPaths();
  final _gaps = _MembershipPaths();
  // C dispatch above and root-to-domain lookup below need opposite directions.
  // These indexes borrow immutable Plan refs, never a synchronized policy copy.
  final _scopes = <PackageDiscoveryProfile, _MembershipPaths>{};
  final _exclusions = <PackageDiscoveryProfile, _MembershipPaths>{};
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

  // Freeze root dispatch and shared coverage indexes together before joining C.
  // separate preparation owners would split the same transient policy refs.
  // ignore: halstead-volume, cyclomatic-complexity, source-lines-of-code
  void _prepare() {
    for (final scope in corpus.completedScopes) {
      _completed.add(scope);
    }
    for (final paths in [corpus.sourceGaps, plan.exclude, _conflicts]) {
      for (final gap in paths) {
        _gaps.add(gap);
      }
    }
    for (final entry in plan.structure.discovery.entries) {
      final profile = entry.value;
      final selection = profile.membership;
      if (selection == null) continue;
      final exclusions = _exclusions[profile] = _MembershipPaths();
      for (final exclude in selection.exclude) {
        exclusions.add(exclude);
      }
      final scopes = _scopes[profile] = _MembershipPaths();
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
        scopes.add(scope);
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
            _complete(entry.key, package.value),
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
      if (_exclusions[profile]!.matching(ownership.path).isNotEmpty) {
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
    PackageDiscoveryProfile profile,
    List<MembershipRootFact> roots,
  ) {
    final selection = profile.membership;
    if (selection == null || roots.any((root) => !root.available)) return false;
    final domains = <String>[];
    for (final root in roots) {
      if (selection.scope == null) {
        domains.add(root.path);
      } else {
        for (final scope in _scopes[profile]!.overlapping(root.path)) {
          if (repositoryPathMatches(root.path, scope)) {
            domains.add(scope);
          } else if (repositoryPathMatches(scope, root.path)) {
            domains.add(root.path);
          }
        }
      }
    }
    final exclusions = _exclusions[profile]!;
    return domains.every(
      (domain) =>
          exclusions.matching(domain).isNotEmpty ||
          _completed.matching(domain).isNotEmpty &&
              !_gaps
                  .overlapping(domain)
                  .any((gap) => exclusions.matching(gap).isEmpty),
    );
  }
}
