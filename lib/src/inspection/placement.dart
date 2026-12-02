import '../plan/repository_path.dart';
import '../plan/policy_definition.dart';
import 'project_evidence.dart';

/// Pure invocation join. The transient dispatch stores original rule references;
/// published facts retain the sole membership/ownership and root qualification.
// Keep grouping and its sole membership qualification in one bounded join.
// separating these branches would retain a second invocation dispatch lifetime.
// Membership blockers route through that same dispatch before it is released.
// ignore: cyclomatic-complexity, source-lines-of-code, halstead-volume, maintainability-index
FilePlacementEvidence joinFilePlacements(
  Iterable<PackageDiscoveryProfile> profiles,
  PackageMembershipEvidence membership,
) {
  final groups =
      <
        PackageDiscoveryProfile,
        Map<PackageDependencyBinding, _PlacementIndex>
      >{};
  final identities = {
    for (final package in membership.packages)
      (package.profile, package.binding): package,
  };
  for (final profile in profiles) {
    final selected = profile.membership?.placements;
    if (selected == null || selected.isEmpty) continue;
    groups[profile] = {
      for (final group in selected)
        group.binding: _PlacementIndex(
          profile,
          group,
          identities[(profile, group.binding)],
        ),
    };
  }
  if (groups.isEmpty) return FilePlacementEvidence(const [], const []);
  final facts = <FilePlacementFact>[];
  final blockers = <RenderedFilePlacement>{};
  for (final file in membership.files) {
    // Known failed membership is already negative; unavailable membership cannot
    // establish placement. Neither is converted into an empty matching success.
    if (!file.unique) {
      for (final root in [...file.roots, ...file.unfinishedRoots]) {
        final index = groups[file.profile]?[root.binding];
        if (index == null || !index.hasOccupied) continue;
        final selected = index.select(file.ownership, root.sourceRoot);
        blockers.addAll([
          for (final row in [...selected.matches, ...selected.unavailable])
            if (row.original.occupied &&
                row.original.owner.id == file.ownership.ownerId)
              row,
        ]);
      }
      continue;
    }
    final root = file.roots.single;
    final index = groups[file.profile]?[root.binding];
    if (index == null) continue;
    final selected = index.select(file.ownership, root.sourceRoot);
    facts.add(
      FilePlacementFact(
        index.group,
        file,
        root,
        selected.matches,
        selected.unavailable,
      ),
    );
  }
  return FilePlacementEvidence(
    [
      for (final selected in groups.values)
        for (final index in selected.values) ...index.declarations,
    ],
    facts,
    occupancyBlockers: blockers,
  );
}

class _PlacementDispatch {
  final children = <String, _PlacementDispatch>{};
  final names = <(String, String), _PlacementDispatch>{};
  final parents = <String, List<RenderedFilePlacement>>{};
  final subtrees = <String, List<RenderedFilePlacement>>{};

  _PlacementDispatch at(
    String directory, {
    Map<(String, String), (String, String)> nameComparisons = const {},
  }) {
    var node = this;
    for (final segment in _segments(directory)) {
      final pieces = segment.split('{package.name}');
      node = pieces.length == 1
          ? node.children.putIfAbsent(segment, _PlacementDispatch.new)
          : node.names.putIfAbsent(
              nameComparisons[(pieces.first, pieces.last)] ??
                  (pieces.first, pieces.last),
              _PlacementDispatch.new,
            );
    }
    return node;
  }

  // Keep traversal and the single repeated-name candidate in one bounded join.
  // ignore: cyclomatic-complexity, halstead-volume
  List<RenderedFilePlacement> select(
    String file,
    String owner, {
    bool exact = false,
  }) {
    var nodes = <(_PlacementDispatch, String?)>[(this, null)];
    final rows = <RenderedFilePlacement>[...?subtrees[owner]];
    final segments = _segments(file).toList();
    for (final segment in segments.take(
      exact ? segments.length : segments.length - 1,
    )) {
      final comparison = nodes.any((state) => state.$1.names.isNotEmpty)
          ? repositoryComponentComparison(segment)
          : null;
      nodes = [
        for (final (node, candidate) in nodes)
          ...node._childrenFor(segment, comparison, candidate),
      ];
      if (nodes.isEmpty) return rows;
      for (final (node, _) in nodes) {
        rows.addAll(node.subtrees[owner] ?? const []);
      }
    }
    for (final (node, _) in nodes) {
      rows.addAll(node.parents[owner] ?? const []);
    }
    return rows;
  }

  // One transient candidate enforces repeated occurrences of the sole name atom.
  // It localizes unavailable proof only and is never a qualified native name.
  // ignore: cyclomatic-complexity
  Iterable<(_PlacementDispatch, String?)> _childrenFor(
    String segment,
    String? comparison,
    String? candidate,
  ) sync* {
    final literal = children[segment];
    if (literal != null) yield (literal, candidate);
    if (comparison == null) return;
    for (final entry in names.entries) {
      final (prefix, suffix) = entry.key;
      if (!comparison.startsWith(prefix) ||
          !comparison.endsWith(suffix) ||
          comparison.length <= prefix.length + suffix.length) {
        continue;
      }
      final possible = comparison
          .replaceRange(
            comparison.length - suffix.length,
            comparison.length,
            '',
          )
          .replaceRange(0, prefix.length, '');
      if (candidate == null || candidate == possible) {
        yield (entry.value, possible);
      }
    }
  }
}

Iterable<String> _segments(String path) => path == './'
    ? const []
    : path.split('/').where((part) => part.isNotEmpty && part != '.');

// This dispatch retains the primary policy and qualified package references.
// Their shared lifetime avoids a second invocation index.
// ignore: coupling-between-object-classes
class _PlacementIndex {
  final FilePlacementGroup group;
  final _normal = <String?, _PlacementDispatch>{};
  final _special = <(String, String?), List<RenderedFilePlacement>>{};
  final declarations = <RenderedFilePlacement>[];
  bool hasOccupied = false;
  final _pendingNormal = <String?, _PlacementDispatch>{};
  final _pendingSpecial = <String?, _PlacementDispatch>{};
  _PlacementIndex(
    PackageDiscoveryProfile profile,
    this.group,
    PackageMembershipFact? package,
  ) {
    final name = package?.identity?.qualifiedName;
    for (final row in group.rows) {
      hasOccupied = hasOccupied || row.occupied;
      final prepared = group.preparedAddresses[row]!;
      final address =
          prepared.status == PlacementAddressStatus.pendingName && name != null
          ? row.renderAddress(group.binding.root, name)
          : prepared;
      final rendered = RenderedFilePlacement(
        profile,
        package,
        group,
        row,
        address,
      );
      declarations.add(rendered);
      _index(rendered);
    }
  }

  void _index(RenderedFilePlacement rendered) {
    final row = rendered.original;
    final address = rendered.effectiveAddress;
    if (rendered.address.status == PlacementAddressStatus.pendingName) {
      _indexPending(rendered);
      return;
    }
    if (address == null) return;
    if (row.special) {
      _special.putIfAbsent((address, row.sourceRoot), () => []).add(rendered);
      return;
    }
    final node = _normal
        .putIfAbsent(row.sourceRoot, _PlacementDispatch.new)
        .at(address);
    (row.route.match == 'parent' ? node.parents : node.subtrees)
        .putIfAbsent(row.owner.id, () => [])
        .add(rendered);
  }

  void _indexPending(RenderedFilePlacement rendered) {
    final row = rendered.original;
    final pattern = _unavailablePattern(group.binding.root, row);
    final node = (row.special ? _pendingSpecial : _pendingNormal)
        .putIfAbsent(row.sourceRoot, _PlacementDispatch.new)
        .at(
          pattern,
          nameComparisons: {
            ...?row.route.template?.nameComparisons,
            ...?row.specialTemplate?.nameComparisons,
          },
        );
    (row.special || row.route.match == 'parent' ? node.parents : node.subtrees)
        .putIfAbsent(row.special ? '*' : row.owner.id, () => [])
        .add(rendered);
  }

  // Source-root admission and exact-special precedence share these dispatch keys.
  // ignore: cyclomatic-complexity
  List<RenderedFilePlacement> unavailableFor(
    Ownership ownership,
    String source,
    bool hasSpecial,
  ) {
    final path = ownership.path;
    final owner = ownership.ownerId;
    return [
      ...?_pendingSpecial[null]?.select(path, '*', exact: true),
      ...?_pendingSpecial[source]?.select(path, '*', exact: true),
      if (owner != null && !hasSpecial) ...[
        ...?_pendingNormal[null]?.select(path, owner),
        ...?_pendingNormal[source]?.select(path, owner),
      ],
    ];
  }

  ({
    List<RenderedFilePlacement> matches,
    List<RenderedFilePlacement> unavailable,
  })
  select(Ownership ownership, String key) {
    final path = ownership.path;
    final generic = _special[(path, null)];
    final specific = _special[(path, key)];
    final hasSpecial = generic != null || specific != null;
    final owner = ownership.ownerId;
    return (
      matches: hasSpecial
          ? [...?generic, ...?specific]
          : owner == null
          ? const []
          : [
              ...?_normal[null]?.select(path, owner),
              ...?_normal[key]?.select(path, owner),
            ],
      unavailable: unavailableFor(ownership, key, hasSpecial),
    );
  }
}

String _unavailablePattern(String root, FilePlacementRule row) {
  final route =
      row.route.template?.render(row.coordinates, '{package.name}') ??
      row.route.path;
  final special =
      row.specialTemplate?.render(row.coordinates, '{package.name}') ??
      row.specialPath;
  return '$root${row.sourceRoot ?? ''}$route/${special ?? ''}';
}
