import '../plan/policy_definition.dart';
import '../plan/repository_path.dart';
import 'project_evidence.dart';

/// Pure invocation join. The transient dispatch stores original rule references;
/// published facts retain the sole membership/ownership and root qualification.
// Keep grouping and its sole membership qualification in one bounded join.
// separating these branches would retain a second invocation dispatch lifetime.
// ignore: cyclomatic-complexity
List<FilePlacementFact> joinFilePlacements(
  Iterable<PackageDiscoveryProfile> profiles,
  PackageMembershipEvidence membership,
) {
  final groups =
      <
        PackageDiscoveryProfile,
        Map<PackageDependencyBinding, _PlacementIndex>
      >{};
  for (final profile in profiles) {
    final selected = profile.membership?.placements;
    if (selected == null || selected.isEmpty) continue;
    groups[profile] = {
      for (final group in selected) group.binding: _PlacementIndex(group),
    };
  }
  if (groups.isEmpty) return const [];
  final facts = <FilePlacementFact>[];
  for (final file in membership.files) {
    // Known failed membership is already negative; unavailable membership cannot
    // establish placement. Neither is converted into an empty matching success.
    if (!file.unique) continue;
    final root = file.roots.single;
    final index = groups[file.profile]?[root.binding];
    if (index == null) continue;
    facts.add(FilePlacementFact(index.group, file, root, index.select(file)));
  }
  return List.unmodifiable(facts);
}

class _PlacementDispatch {
  final children = <String, _PlacementDispatch>{};
  final parents = <String, List<FilePlacementRule>>{};
  final subtrees = <String, List<FilePlacementRule>>{};

  _PlacementDispatch at(String directory) {
    var node = this;
    for (final segment in _segments(directory)) {
      node = node.children.putIfAbsent(segment, _PlacementDispatch.new);
    }
    return node;
  }

  List<FilePlacementRule> select(String file, String owner) {
    var node = this;
    final rows = <FilePlacementRule>[...?subtrees[owner]];
    final segments = _segments(file).toList();
    for (final segment in segments.take(segments.length - 1)) {
      final child = node.children[segment];
      if (child == null) return rows;
      node = child;
      rows.addAll(node.subtrees[owner] ?? const []);
    }
    rows.addAll(node.parents[owner] ?? const []);
    return rows;
  }
}

Iterable<String> _segments(String path) =>
    path == './' ? const [] : path.split('/').where((part) => part.isNotEmpty);

class _PlacementIndex {
  final FilePlacementGroup group;
  final _normal = <String?, _PlacementDispatch>{};
  final _special = <(String, String?), List<FilePlacementRule>>{};
  _PlacementIndex(this.group) {
    for (final row in group.rows) {
      final directory = normalizeRepositoryPath(
        '${group.binding.root}${row.sourceRoot ?? ''}${row.route.path}',
        directory: true,
      );
      if (row.specialPath case final path?) {
        final exact = normalizeRepositoryPath('$directory$path', file: true);
        _special.putIfAbsent((exact, row.sourceRoot), () => []).add(row);
        continue;
      }
      final node = _normal
          .putIfAbsent(row.sourceRoot, _PlacementDispatch.new)
          .at(directory);
      (row.route.match == 'parent' ? node.parents : node.subtrees)
          .putIfAbsent(row.owner.id, () => [])
          .add(row);
    }
  }

  List<FilePlacementRule> select(MembershipFileFact file) {
    final key = file.roots.single.sourceRoot;
    final path = file.ownership.path;
    final generic = _special[(path, null)];
    final specific = _special[(path, key)];
    // Address existence and cardinality precede expected owner validation; a
    // wrong-owner competitor cannot disappear or fall back to normal matching.
    if (generic != null || specific != null) return [...?generic, ...?specific];
    final owner = file.ownership.ownerId;
    if (owner == null) return const [];
    return [
      ...?_normal[null]?.select(path, owner),
      ...?_normal[key]?.select(path, owner),
    ];
  }
}
