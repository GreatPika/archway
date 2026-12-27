import '../plan/repository_path.dart';
import '../plan/policy_definition.dart';
import '../plan/project_format.dart';
import 'membership.dart';

/// Sole rendered declaration authority, retaining original immutable policy rows.
class RenderedFilePlacement {
  final PackageMembershipFact? package;
  final PackageDiscoveryProfile profile;
  final FilePlacementGroup group;
  final FilePlacementRule original;
  final PlacementAddressResult address;
  String? get effectiveAddress => address.value;
  const RenderedFilePlacement(
    this.profile,
    this.package,
    this.group,
    this.original,
    this.address,
  );
}

class FilePlacementEvidence {
  final List<RenderedFilePlacement> declarations;
  final List<FilePlacementFact> files;

  /// Selected rows whose current candidates lack unique native membership.
  /// References reuse this invocation's declarations and never prove presence.
  final Set<RenderedFilePlacement> occupancyBlockers;
  FilePlacementEvidence(
    List<RenderedFilePlacement> declarations,
    List<FilePlacementFact> files, {
    Set<RenderedFilePlacement> occupancyBlockers = const {},
  }) : declarations = List.unmodifiable(declarations),
       files = List.unmodifiable(files),
       occupancyBlockers = Set.unmodifiable(occupancyBlockers);
}

/// Current files reference the rendered authority and the sole membership row.
class FilePlacementFact {
  final FilePlacementGroup group;
  final MembershipFileFact file;
  final MembershipRootFact root;
  final List<RenderedFilePlacement> renderedMatches;

  /// Pending rows that can be the unique owner-correct selection for some name.
  final List<RenderedFilePlacement> unavailable;
  final RenderedFilePlacement? nameDependency;
  List<FilePlacementRule> get matches =>
      List.unmodifiable(renderedMatches.map((row) => row.original));

  bool get _knownOwnerMatch =>
      renderedMatches.length == 1 &&
      renderedMatches.single.original.owner.id == file.ownership.ownerId;

  bool get unique => nameDependency == null && _knownOwnerMatch;

  bool get dependsOnName => nameDependency != null;

  /// Rows that can be selected with the available placement and name evidence.
  Iterable<RenderedFilePlacement> get possibleMatches sync* {
    if (_knownOwnerMatch) yield renderedMatches.single;
    yield* unavailable;
  }

  bool get special => unique && renderedMatches.single.original.special;
  FilePlacementFact(
    this.group,
    this.file,
    this.root,
    List<RenderedFilePlacement> matches,
    List<RenderedFilePlacement> unavailable, {
    this.nameDependency,
  }) : renderedMatches = List.unmodifiable(matches),
       unavailable = List.unmodifiable(unavailable);
}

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
          profile.project.format.nativeNames,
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
        nameDependency: selected.nameDependency,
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

typedef _PlacementMatch = ({
  RenderedFilePlacement row,
  String? name,
  String? scope,
});

/// Pure qualification of a demanded unread endpoint against every declaration
/// in its original group. This reuses file selection without asserting presence.
// One query borrows the declaration index and its grammar; separating them
// would duplicate original-row and native-name qualification.
// All queries borrow one declaration index and original-name grammar; splitting them would duplicate qualification state.
// ignore: coupling-between-object-classes, response-for-class, weighted-methods-per-class
class FilePlacementQuery {
  final _PlacementIndex _index;
  final ProjectFormat format;
  FilePlacementQuery(
    FilePlacementGroup group,
    Iterable<RenderedFilePlacement> declarations, {
    required this.format,
  }) : _index = _PlacementIndex.prepared(group, format.nativeNames) {
    for (final declaration in declarations) {
      _index.add(declaration);
    }
  }

  // Uniqueness compares concrete and symbolic competitors under the same source-root and directness bounds.
  // ignore: cyclomatic-complexity, halstead-volume, number-of-parameters
  bool normalMayBeUnique(
    FilePlacementRule selected,
    String directory,
    String sourceRoot, {
    required bool direct,
    String? name,
  }) =>
      ![
        ...?_index._normal[null]?.select(
          directory,
          selected.owner.id,
          exact: true,
        ),
        ...?_index._normal[sourceRoot]?.select(
          directory,
          selected.owner.id,
          exact: true,
        ),
        if (name != null) ...[
          ...?_index._pendingNormal[null]
              ?.select(directory, selected.owner.id, exact: true)
              .where((match) => match.name == name),
          ...?_index._pendingNormal[sourceRoot]
              ?.select(directory, selected.owner.id, exact: true)
              .where((match) => match.name == name),
        ],
        if (name == null) ...[
          ...?_symbolic.normal[null]?.select(
            selected.symbolicAddress(_index.group.binding.root),
            selected.owner.id,
            exact: true,
          ),
          ...?_symbolic.normal[sourceRoot]?.select(
            selected.symbolicAddress(_index.group.binding.root),
            selected.owner.id,
            exact: true,
          ),
        ],
      ].any(
        (match) =>
            match.row.original != selected &&
            (direct || match.row.original.route.match == 'subtree'),
      );

  late final _symbolic = _symbolicIndex();

  bool specialMayBeUnique(FilePlacementRule selected, String sourceRoot) {
    final address = selected.symbolicAddress(_index.group.binding.root);
    return ![
      ...?_symbolic.special[(address, null)],
      ...?_symbolic.special[(address, sourceRoot)],
    ].any((row) => row != selected);
  }

  late final _foldedSpecials = _foldedSpecialAddresses();
  late final _foldedNormal = _foldedNormalDirectories();

  Map<(String, String?), Set<String>> _foldedSpecialAddresses() {
    final result = <(String, String?), Set<String>>{};
    for (final key in _index._special.keys) {
      result.putIfAbsent((key.$1.toLowerCase(), key.$2), () => {}).add(key.$1);
    }
    return result;
  }

  Map<String?, _PlacementDispatch> _foldedNormalDirectories() {
    final result = <String?, _PlacementDispatch>{};
    for (final declaration in _index.declarations) {
      final row = declaration.original;
      final address = declaration.effectiveAddress;
      if (row.special ||
          declaration.address.status == PlacementAddressStatus.pendingName ||
          address == null) {
        continue;
      }
      final node = result
          .putIfAbsent(
            row.sourceRoot,
            () => _PlacementDispatch(_index.alphabet),
          )
          .at(address.toLowerCase(), literal: true);
      (row.route.match == 'parent' ? node.parents : node.subtrees)
          .putIfAbsent(row.owner.id, () => [])
          .add(declaration);
    }
    return result;
  }

  Iterable<String> _caseBlockingDomains(
    FilePlacementRule selected,
    String sourceRoot,
    String endpoint,
    Iterable<String> excluded,
  ) sync* {
    final view = endpoint.toLowerCase();
    yield* _foldedSpecials[(view, null)] ?? const <String>{};
    yield* _foldedSpecials[(view, sourceRoot)] ?? const <String>{};
    if (!selected.special) {
      for (final key in [null, sourceRoot]) {
        for (final match
            in _foldedNormal[key]?.select(view, selected.owner.id) ??
                const <_PlacementMatch>[]) {
          final address = match.row.effectiveAddress;
          if (match.row.original != selected && address != null) {
            yield address;
          }
        }
      }
    }
    yield* excluded;
  }

  /// Subtract known original domains from the finite comparison class of an
  /// exact source path. Only existing blocker prefixes are traversed; missing
  /// originals establish possibility without enumerating their combinations.
  // The original-case family, selected row and source root jointly bound one endpoint coverage proof.
  // ignore: number-of-parameters
  bool foldedEndpointCovered(
    FilePlacementRule selected,
    String sourceRoot,
    String directory,
    String endpoint,
    Iterable<String> excluded,
  ) {
    final prefix = directory == './' ? '' : directory;
    final view = endpoint.toLowerCase();
    if (!view.startsWith(prefix.toLowerCase())) return false;
    final cases = _PlacementCasePaths.sourceCases(
      // Offsets use full matched affixes or ASCII template/name tokens; grapheme slicing changes exact policy comparisons.
      // ignore: avoid-substring
      view.substring(prefix.length),
      format,
    );
    if (cases == null) return false;
    final paths = _PlacementCasePaths();
    for (final domain in _caseBlockingDomains(
      selected,
      sourceRoot,
      endpoint,
      excluded,
    )) {
      paths.addDomain(domain, prefix);
    }
    return paths.covers(cases);
  }

  /// Count distinct blocked originals within one finite name-prefix class.
  /// The last native character is fixed before NFC; repeated name atoms are
  /// checked by the same original component dispatch as actual placements.
  // Count blocked originals within one correlated finite prefix family; independent component proofs would overstate coverage.
  // ignore: cyclomatic-complexity, halstead-volume, maintainability-index, source-lines-of-code
  bool caseFamilyCovered(
    PendingPlacementPossibility pending,
    String sourceRoot,
    String endpoint,
    Iterable<String> excluded,
  ) {
    final family = pending.caseName;
    if (family == null) return false;
    final row = pending.row;
    final index = (row.special
        ? _index._pendingSpecial
        : _index._pendingNormal)[row.sourceRoot];
    if (index == null) return false;
    final cases = row.special
        ? const [
            <String>[''],
          ]
        : _PlacementCasePaths.sourceCases(
            // Offsets use full matched affixes or ASCII template/name tokens; grapheme slicing changes exact policy comparisons.
            // ignore: avoid-substring
            endpoint.substring(pending.address.length).toLowerCase(),
            format,
          );
    if (cases == null) return false;
    final blocked = <String, _PlacementCasePaths>{};
    for (final domain in _caseBlockingDomains(
      row,
      sourceRoot,
      endpoint,
      excluded,
    )) {
      final directory = repositoryPathKind(domain) != RepositoryPathKind.exact;
      for (final match in index.select(
        domain,
        row.special ? '*' : row.owner.id,
        exact: row.special,
        descendants: directory,
      )) {
        final name = match.name;
        if (match.row.original != row ||
            name == null ||
            !name.startsWith(family.scope) ||
            !name.endsWith(family.last) ||
            name.toLowerCase() !=
                '${family.scope}${family.prefix}${family.last}'.toLowerCase()) {
          continue;
        }
        final rendered = row.renderAddress(_index.group.binding.root, name);
        final address = rendered.value;
        if (address == null) continue;
        if (row.special) {
          if (repositoryPathMatches(domain, address)) {
            blocked.putIfAbsent(name, _PlacementCasePaths.new).add('');
          }
        } else {
          blocked
              .putIfAbsent(name, _PlacementCasePaths.new)
              .addDomain(domain, address);
        }
      }
    }
    final complete = blocked.values
        .where((paths) => paths.covers(cases))
        .length;
    // Saturate at observed blockers + 1. Neither 2^N originals nor an
    // overflowing native integer is constructed for a long ASCII name.
    var required = 1;
    for (final unit in family.prefix.codeUnits) {
      if (unit >= 97 && unit <= 122) {
        if (required > complete ~/ 2) return false;
        required *= 2;
      }
    }
    return complete == required;
  }

  // Keep source-root grouping and original symbolic row attribution together.
  // ignore: halstead-volume
  ({
    Map<String?, _PlacementDispatch> normal,
    Map<(String, String?), List<FilePlacementRule>> special,
  })
  _symbolicIndex() {
    final normal = <String?, _PlacementDispatch>{};
    final special = <(String, String?), List<FilePlacementRule>>{};
    for (final declaration in _index.declarations) {
      if (declaration.address.status != PlacementAddressStatus.pendingName) {
        continue;
      }
      final row = declaration.original;
      final address = row.symbolicAddress(_index.group.binding.root);
      if (row.special) {
        // Special precedence counts every applicable original row, including
        // a different owner. Equal symbolic addresses coincide for every name.
        special.putIfAbsent((address, row.sourceRoot), () => []).add(row);
      } else {
        final node = normal
            .putIfAbsent(
              row.sourceRoot,
              () => _PlacementDispatch(_index.alphabet),
            )
            .at(address, literal: true);
        (row.route.match == 'parent' ? node.parents : node.subtrees)
            .putIfAbsent(row.owner.id, () => [])
            .add(declaration);
      }
    }
    return (normal: normal, special: special);
  }

  Iterable<FilePlacementRule> possible(
    Ownership ownership,
    String sourceRoot, {
    String? name,
  }) sync* {
    final selected = _index.select(ownership, sourceRoot, requiredName: name);
    if (selected.matches.length == 1 &&
        selected.matches.single.original.owner.id == ownership.ownerId) {
      yield selected.matches.single.original;
    }
    yield* selected.unavailable.map((row) => row.original);
  }
}

/// A transient union of actual blocking originals, never generated candidates.
class _PlacementCasePaths {
  final children = <int, _PlacementCasePaths>{};
  bool complete = false;

  void addDomain(String domain, String directory) {
    if (repositoryPathMatches(domain, directory)) {
      add('');
    } else if (domain.startsWith(directory)) {
      // Offsets use full matched affixes or ASCII template/name tokens; grapheme slicing changes exact policy comparisons.
      // ignore: avoid-substring
      add(domain.substring(directory.length));
    }
  }

  void add(String path) {
    var node = this;
    for (final rune in path.runes) {
      if (node.complete) return;
      node = node.children.putIfAbsent(rune, _PlacementCasePaths.new);
    }
    node.complete = true;
    node.children.clear();
  }

  // Collective original-case coverage uses one trie frontier across alternatives; partial branches cannot close the family.
  // ignore: cyclomatic-complexity
  bool covers(List<List<String>> cases) {
    if (cases.any((alternatives) => alternatives.isEmpty)) return true;
    var nodes = [this];
    for (final alternatives in cases) {
      final next = <_PlacementCasePaths>[];
      for (final node in nodes) {
        if (node.complete) continue;
        for (final value in alternatives) {
          _PlacementCasePaths? child = node;
          for (final rune in value.runes) {
            if (child == null || child.complete) break;
            child = child.children[rune];
          }
          if (child == null) return false;
          if (!child.complete) next.add(child);
        }
      }
      if (next.isEmpty) return true;
      nodes = next;
    }
    return nodes.every((node) => node.complete);
  }

  static const _extraOriginals = {
    'i': 'İ',
    'ǆ': 'ǅ',
    'ǉ': 'ǈ',
    'ǌ': 'ǋ',
    'ǳ': 'ǲ',
    'θ': 'ϴ',
    'ß': 'ẞ',
  };

  static List<String> _originals(String value) =>
      {value, value.toUpperCase(), ?_extraOriginals[value]}
          .where(
            (candidate) =>
                candidate.toLowerCase() == value &&
                hasRepositoryNfcSpelling(candidate),
          )
          .toList();

  static List<List<String>>? sourceCases(String folded, ProjectFormat format) {
    if (!format.isSourcePath(folded)) return null;
    final extension = format.sourceExtensions.firstWhere(folded.endsWith);
    // Offsets use full matched affixes or ASCII template/name tokens; grapheme slicing changes exact policy comparisons.
    // ignore: avoid-substring
    final stem = folded.substring(0, folded.length - extension.length);
    final blocks = <List<String>>[];
    var heads = [''];
    final fixed = StringBuffer();
    void finish() {
      final tail = fixed.toString();
      blocks.add([
        for (final head in heads)
          if (hasRepositoryNfcSpelling('$head$tail')) '$head$tail',
      ]);
      fixed.clear();
    }

    // Every ambiguous scalar inverse begins an independent normalization
    // segment. Keep its fixed following text with it: J + caron is an NFC
    // original, whereas j + caron is not. The runtime inverse classes are
    // checked independently against all Unicode scalars in the test suite.
    for (final rune in stem.runes) {
      final originals = _originals(String.fromCharCode(rune));
      if (originals.length != 1) {
        finish();
        heads = originals;
      } else {
        fixed.write(originals.single);
      }
    }
    // Source grammar is case sensitive even when the selector is folded.
    fixed.write(extension);
    finish();
    return blocks;
  }
}

// One-component and two-component transitions arrive at different depths.
// Publish each match only when the complete name has been consumed.
class _PlacementCursor {
  List<(_PlacementDispatch, String?)> nodes;
  List<(_PlacementDispatch, String?)> _following = const [];
  _PlacementCursor(_PlacementDispatch root) : nodes = [(root, null)];

  bool get exhausted => nodes.isEmpty && _following.isEmpty;

  void advance(String segment, String? next) {
    final current = nodes;
    final comparison =
        current.any((state) => state.$1._names?.isNotEmpty == true)
        ? repositoryComponentComparison(segment)
        : null;
    nodes = [
      ..._following,
      for (final (node, candidate) in current)
        ...node._childrenFor(segment, comparison, candidate),
    ];
    _following = const [];
    if (next == null ||
        comparison == null ||
        current.first.$1.alphabet.trailingScope(comparison) == null) {
      return;
    }
    final pair = '$comparison/${repositoryComponentComparison(next)}';
    _following = [
      for (final (node, candidate) in current)
        ...node._namedChildren(pair, candidate),
    ];
  }
}

class _PlacementDispatch {
  final NativeNameAlphabet alphabet;
  _PlacementDispatch(this.alphabet);
  final children = <String, _PlacementDispatch>{};
  _PlacementNames? _names;
  final parents = <String, List<RenderedFilePlacement>>{};
  final subtrees = <String, List<RenderedFilePlacement>>{};
  late final _foldedChildren = _indexFoldedChildren();

  Map<String, List<_PlacementDispatch>> _indexFoldedChildren() {
    final result = <String, List<_PlacementDispatch>>{};
    for (final entry in children.entries) {
      result.putIfAbsent(entry.key.toLowerCase(), () => []).add(entry.value);
    }
    return result;
  }

  _PlacementDispatch at(
    String directory, {
    Map<(String, String), (String, String)> nameComparisons = const {},
    bool literal = false,
  }) {
    var node = this;
    for (final segment in _segments(directory)) {
      final pieces = segment.split('{package.name}');
      node = literal || pieces.length == 1
          ? node.children.putIfAbsent(
              segment,
              () => _PlacementDispatch(alphabet),
            )
          : (node._names ??= _PlacementNames(alphabet)).at(
              nameComparisons[(pieces.first, pieces.last)] ??
                  (pieces.first, pieces.last),
            );
    }
    return node;
  }

  // Keep traversal and the single repeated-name candidate in one bounded join.
  // Traversal and the single repeated-name candidate share the original path and alphabet in one bounded join.
  // ignore: cyclomatic-complexity, halstead-volume, number-of-parameters
  Iterable<_PlacementMatch> select(
    String file,
    String? owner, {
    bool exact = false,
    bool descendants = false,
    List<String> literalPrefix = const [],
  }) sync* {
    final cursor = _PlacementCursor(this);
    for (final row in _rows(subtrees, owner)) {
      yield (row: row, name: null, scope: null);
    }
    final segments = _segments(file).toList();
    final limit = exact || descendants ? segments.length : segments.length - 1;
    for (var i = 0; i < limit; i++) {
      if (descendants && i + 1 == limit && alphabet.allowsScopes) {
        final segment = repositoryComponentComparison(segments[i]);
        if (alphabet.trailingScope(segment) case final scope?) {
          final rest = (literalPrefix, limit);
          for (final (node, candidate) in cursor.nodes) {
            yield* node._partialScopes(scope, owner, candidate, rest);
          }
        }
      }
      cursor.advance(segments[i], i + 1 < limit ? segments[i + 1] : null);
      if (cursor.exhausted) return;
      for (final (node, name) in cursor.nodes) {
        for (final row in _rows(node.subtrees, owner)) {
          yield (row: row, name: name, scope: null);
        }
      }
    }
    for (final (node, name) in cursor.nodes) {
      if (!descendants || !exact) {
        for (final row in _rows(node.parents, owner)) {
          yield (row: row, name: name, scope: null);
        }
      }
      if (descendants) {
        yield* node._descendants(
          owner,
          name,
          literalPrefix: literalPrefix,
          depth: segments.length,
        );
      }
    }
  }

  // A directory gap can end after the scope, before the local name.
  Iterable<_PlacementMatch> _partialScopes(
    ({String prefix, String scope}) part,
    String? owner,
    String? candidate,
    (List<String>, int) remaining,
  ) sync* {
    final names = _names;
    if (names == null ||
        candidate != null && !candidate.startsWith(part.scope)) {
      return;
    }
    final (literalPrefix, depth) = remaining;
    final tail = depth < literalPrefix.length ? literalPrefix[depth] : null;
    for (final branch in names.partialBranches(part.prefix, tail)) {
      for (final match in branch.node._all(
        owner,
        candidate,
        literalPrefix: literalPrefix,
        depth: depth + 1,
      )) {
        yield (row: match.row, name: candidate, scope: part.scope);
      }
    }
  }

  static Iterable<RenderedFilePlacement> _rows(
    Map<String, List<RenderedFilePlacement>> rows,
    String? owner,
  ) => owner == null
      ? rows.values.expand((rows) => rows)
      : rows[owner] ?? const [];

  // Descendant traversal retains the same original-name candidate and literal-prefix qualification across trie branches.
  // ignore: cyclomatic-complexity
  Iterable<_PlacementMatch> _descendants(
    String? owner,
    String? name, {
    List<String> literalPrefix = const [],
    int depth = 0,
  }) sync* {
    // Fixed literals and stable NFC affixes bound folded traversal without
    // changing an already known original name. Full NFC and shared-name
    // feasibility remain in the finite conjunction after candidate dispatch.
    final target = depth < literalPrefix.length ? literalPrefix[depth] : null;
    final literals = target != null
        ? _foldedChildren[target] ?? const <_PlacementDispatch>[]
        : children.values;
    for (final child in literals) {
      yield* child._all(
        owner,
        name,
        literalPrefix: literalPrefix,
        depth: depth + 1,
      );
    }
    final names = _names;
    if (names == null) return;
    for (final (branch, nextDepth) in names.foldedBranches(
      literalPrefix,
      depth,
    )) {
      if (name != null) {
        try {
          normalizeRepositoryPath(
            '${branch.prefix}$name${branch.suffix}',
            file: true,
          );
        } on FormatException {
          continue;
        }
      }
      yield* branch.node._all(
        owner,
        name,
        literalPrefix: literalPrefix,
        depth: nextDepth,
      );
    }
  }

  Iterable<_PlacementMatch> _all(
    String? owner,
    String? name, {
    List<String> literalPrefix = const [],
    int depth = 0,
  }) sync* {
    for (final row in [..._rows(parents, owner), ..._rows(subtrees, owner)]) {
      yield (row: row, name: name, scope: null);
    }
    yield* _descendants(
      owner,
      name,
      literalPrefix: literalPrefix,
      depth: depth,
    );
  }

  // One transient candidate enforces repeated occurrences of the sole name atom.
  // It localizes unavailable proof only and is never a qualified native name.
  Iterable<(_PlacementDispatch, String?)> _childrenFor(
    String segment,
    String? comparison,
    String? candidate,
  ) sync* {
    if (children[segment] case final literal?) yield (literal, candidate);
    if (comparison != null) yield* _namedChildren(comparison, candidate);
  }

  Iterable<(_PlacementDispatch, String?)> _namedChildren(
    String comparison,
    String? candidate,
  ) sync* {
    for (final branch
        in _names?._exact.matching(comparison) ??
            const <_PlacementNameBranch>[]) {
      final prefix = branch.prefix;
      final suffix = branch.suffix;
      if (comparison.length <= prefix.length + suffix.length) continue;
      // Offsets use full matched affixes or ASCII template/name tokens; grapheme slicing changes exact policy comparisons.
      // ignore: avoid-substring
      final possible = comparison.substring(
        prefix.length,
        comparison.length - suffix.length,
      );
      if (!alphabet.admits(possible) ||
          candidate != null && candidate != possible) {
        continue;
      }
      yield (branch.node, possible);
    }
  }
}

typedef _PlacementNameBranch = ({
  String prefix,
  String suffix,
  _PlacementDispatch node,
});

class _PlacementNames {
  final NativeNameAlphabet alphabet;
  _PlacementNames(this.alphabet);
  final _exact = _PlacementNameIndex();
  late final _folded = _indexFolded();
  bool get isNotEmpty => _exact._branches.isNotEmpty;

  _PlacementDispatch at((String, String) affixes) {
    final existing = _exact._branches[affixes.$1]?[affixes.$2];
    if (existing != null) return existing.single.node;
    final branch = (
      prefix: affixes.$1,
      suffix: affixes.$2,
      node: _PlacementDispatch(alphabet),
    );
    _exact.add(affixes, branch);
    return branch.node;
  }

  // A physical scope fixes the original prefix. Only the following
  // component, when present, is compared in folded spelling.
  Iterable<_PlacementNameBranch> partialBranches(String prefix, String? tail) =>
      tail == null
      ? _exact.withPrefix(prefix)
      : _folded
            .withPrefix(_foldedPrefix(prefix), tail)
            .where((branch) => branch.prefix == prefix);

  // A plain name consumes one component and a scoped name consumes two.
  // Keep the remaining literal constraints aligned even after repeated atoms.
  Iterable<(_PlacementNameBranch, int)> foldedBranches(
    List<String> path,
    int depth,
  ) sync* {
    if (depth >= path.length) {
      for (final branch in _exact.entries) {
        yield (branch, depth + 1);
      }
      return;
    }
    final target = path[depth];
    final part = alphabet.trailingScope(target);
    for (final branch in _folded.matching(target, exceptPrefix: part?.prefix)) {
      yield (branch, depth + 1);
    }
    if (part == null) return;
    final next = depth + 1;
    for (final branch in _folded.withPrefix(
      part.prefix,
      next < path.length ? path[next] : null,
    )) {
      yield (branch, next + 1);
    }
  }

  _PlacementNameIndex _indexFolded() {
    final result = _PlacementNameIndex();
    final prefixes = <String, String>{};
    final suffixes = <String, String>{};
    for (final branch in _exact.entries) {
      result.add((
        prefixes.putIfAbsent(branch.prefix, () => _foldedPrefix(branch.prefix)),
        suffixes.putIfAbsent(branch.suffix, () => _foldedSuffix(branch.suffix)),
      ), branch);
    }
    return result;
  }

  // The name starts with an ASCII starter, so the whole leading affix has
  // its final NFC spelling before the name is substituted and case is folded.
  static String _foldedPrefix(String value) =>
      normalizeRepositoryPathAffix(value, beforeToken: true).toLowerCase();

  // Only the last name unit can compose with the following affix. The common
  // suffix of every possible normalized/folded tail is therefore a necessary
  // bound for all original names. Each distinct affix is prepared only once.
  String _foldedSuffix(String value) {
    String? suffix;
    for (final last in alphabet.continuations) {
      final tail = normalizeRepositoryPathAffix(
        '$last$value',
        beforeToken: false,
      ).toLowerCase();
      if (suffix == null) {
        suffix = tail;
        continue;
      }
      var common = 0;
      while (common < suffix.length &&
          common < tail.length &&
          suffix.codeUnitAt(suffix.length - common - 1) ==
              tail.codeUnitAt(tail.length - common - 1)) {
        common++;
      }
      // Offsets use full matched affixes or ASCII template/name tokens; grapheme slicing changes exact policy comparisons.
      // ignore: avoid-substring
      suffix = suffix.substring(suffix.length - common);
      if (suffix.isEmpty) return suffix;
    }
    return suffix ?? '';
  }
}

/// Each affix index visits the component once. Only matched prefix/suffix pairs
/// are joined, so different prefixes never repeat an unrelated suffix walk.
class _PlacementNameIndex {
  final _prefixes = _PlacementAffixes();
  final _suffixes = _PlacementAffixes();
  final _branches = <String, Map<String, List<_PlacementNameBranch>>>{};

  Iterable<_PlacementNameBranch> get entries => _branches.values.expand(
    (suffixes) => suffixes.values.expand((branches) => branches),
  );

  void add((String, String) affixes, _PlacementNameBranch branch) {
    final (prefix, suffix) = affixes;
    final group = _branches.putIfAbsent(prefix, () {
      _prefixes.add(prefix.codeUnits, prefix);
      return {};
    });
    group
        .putIfAbsent(suffix, () {
          _suffixes.add(suffix.codeUnits.reversed, suffix);
          return [];
        })
        .add(branch);
  }

  Iterable<_PlacementNameBranch> withPrefix(
    String prefix, [
    String? tail,
  ]) sync* {
    final group = _branches[prefix];
    if (group == null) return;
    final suffixes = tail == null
        ? group.keys
        : _suffixes.matching(tail.codeUnits.reversed);
    for (final suffix in suffixes) {
      yield* group[suffix] ?? const [];
    }
  }

  Iterable<_PlacementNameBranch> matching(
    String value, {
    String? exceptPrefix,
  }) sync* {
    final suffixes = _suffixes.matching(value.codeUnits.reversed).toList();
    if (suffixes.isEmpty) return;
    for (final prefix in _prefixes.matching(value.codeUnits)) {
      if (prefix == exceptPrefix) continue;
      for (final suffix in suffixes) {
        yield* _branches[prefix]?[suffix] ?? const [];
      }
    }
  }
}

class _PlacementAffixes {
  final children = <int, _PlacementAffixes>{};
  String? affix;

  void add(Iterable<int> units, String value) {
    var node = this;
    for (final unit in units) {
      node = node.children.putIfAbsent(unit, _PlacementAffixes.new);
    }
    node.affix = value;
  }

  Iterable<String> matching(Iterable<int> units) sync* {
    var node = this;
    if (node.affix case final value?) yield value;
    for (final unit in units) {
      final child = node.children[unit];
      if (child == null) return;
      node = child;
      if (node.affix case final value?) yield value;
    }
  }
}

/// The same symbolic component dispatch bounds unread domains and actual files.
/// It retains original declaration references, never a guessed native name.
// The admitted grammar and the same transient dispatch jointly bound each
// original declaration; neither is a separate native evidence source.
// One transient index owns the grammar and correlated original declaration possibilities; it is not native evidence.
// ignore: coupling-between-object-classes, weighted-methods-per-class
class PendingFilePlacementIndex {
  final ProjectFormat format;
  NativeNameAlphabet get alphabet => format.nativeNames;
  late final _normal = _PlacementDispatch(alphabet);
  late final _special = _PlacementDispatch(alphabet);
  PendingFilePlacementIndex(this.format);
  final _sourceNames = <RenderedFilePlacement, Set<String>>{};
  final _components = <RenderedFilePlacement, List<String>>{};

  // A declaration enters the source-name filter and template dispatch atomically under the same format.
  // ignore: cyclomatic-complexity, halstead-volume
  void add(RenderedFilePlacement declaration) {
    final row = declaration.original;
    final address = row.symbolicAddress(declaration.group.binding.root);
    final parts = _segments(address).toList();
    if (row.special) {
      final names = _sourceNamesForSpecial(parts.last, format);
      if (names != null) {
        names.removeWhere(
          (name) =>
              row.renderAddress(declaration.group.binding.root, name).status !=
              PlacementAddressStatus.resolved,
        );
        if (names.isEmpty) return;
        _sourceNames[declaration] = names;
      }
    }
    _components[declaration] = parts;
    final node = (row.special ? _special : _normal).at(
      address,
      nameComparisons: {
        ...?row.route.template?.nameComparisons,
        ...?row.specialTemplate?.nameComparisons,
      },
    );
    (row.special || row.route.match == 'parent' ? node.parents : node.subtrees)
        .putIfAbsent(row.owner.id, () => [])
        .add(declaration);
  }

  // One pending candidate must satisfy folded lexical and physical bounds before any original-name possibility is yielded.
  // ignore: number-of-parameters, source-lines-of-code
  Iterable<PendingPlacementPossibility> possible(
    String original,
    ForbiddenPathPredicate? predicate, {
    String? owner,
    bool lowercase = false,
    String? name,
  }) sync* {
    // A folded lexical suffix must not be pushed through a decomposed symbolic
    // component: NFC and lowercase do not commute at the name boundary. The
    // shared index first bounds actual physical reach; the finite conjunction
    // below applies every lexical component to that same name possibility.
    for (final prefix in _pendingPrefixes(predicate)) {
      final selected = _pendingConstraint(
        original,
        predicate,
        lowercase,
        prefix: prefix,
      );
      if (selected == null) continue;
      final matches = _normal
          .select(
            selected.path,
            owner,
            descendants: !selected.exact,
            literalPrefix: selected.literalPrefix,
          )
          .followedBy(
            _special.select(
              selected.path,
              owner,
              exact: true,
              descendants: !selected.exact,
              literalPrefix: selected.literalPrefix,
            ),
          );
      for (final match in matches) {
        yield* _possibilities(
          match,
          predicate,
          comparison: (lowercase, selected.literalPrefix),
          name: name,
        );
      }
    }
  }

  // Choose the final original ASCII character before normalization and folding, then check all bounds on that same witness.
  // ignore: cyclomatic-complexity, halstead-volume, maintainability-index, source-lines-of-code
  Iterable<PendingPlacementPossibility> _possibilities(
    _PlacementMatch match,
    ForbiddenPathPredicate? predicate, {
    required (bool, List<String>) comparison,
    String? name,
  }) sync* {
    final (lowercase, lexical) = comparison;
    final candidate = match.name;
    final sourceNames = _sourceNames[match.row];
    final names = name != null
        ? <String?>[name]
        : sourceNames != null
        ? sourceNames.toList()
        : <String?>[candidate];
    final parts = _components[match.row]!;
    final fixedParts = parts
        .takeWhile((part) => !part.contains('{package.name}'))
        .toList();
    final fixedDirectory = fixedParts.isEmpty
        ? './'
        : '${fixedParts.join('/')}/';
    final scope = match.scope;
    for (final originalName in names) {
      if (originalName != null &&
          (!alphabet.admits(originalName) ||
              scope != null && !originalName.startsWith(scope) ||
              sourceNames != null && !sourceNames.contains(originalName) ||
              candidate != null && originalName != candidate)) {
        continue;
      }
      if (originalName != null) {
        final rendered = match.row.original.renderAddress(
          match.row.group.binding.root,
          originalName,
        );
        if (rendered.value case final address?
            when (!match.row.original.special ||
                    format.isSourcePath(address)) &&
                _renderedConditions(
                  match.row.original,
                  address,
                  predicate,
                  lowercase: lowercase,
                )) {
          yield (
            row: match.row.original,
            address: address,
            name: originalName,
            caseName: null,
            comparisonExact: true,
            fixedDirectory: fixedDirectory,
          );
        }
        continue;
      }
      final domain = _PlacementDomain(
        match.row,
        parts,
        fixedDirectory,
        predicate,
        lowercase,
        format,
      );
      if (match.scope == null) yield* domain.witnesses();
      if (alphabet.allowsScopes) {
        yield* domain.scoped(match.scope, lexical, fixedParts.length);
      }
    }
  }
}

class _PlacementDomain {
  final RenderedFilePlacement declaration;
  final List<String> parts;
  final String fixedDirectory;
  final ForbiddenPathPredicate? predicate;
  final bool lowercase;
  final ProjectFormat format;
  NativeNameAlphabet get alphabet => format.nativeNames;

  _PlacementDomain(
    this.declaration,
    this.parts,
    this.fixedDirectory,
    this.predicate,
    this.lowercase,
    this.format,
  );

  // The first occurrence fixes the scope for every repeated atom. If no
  // complete scope is given, only an immediate prefix can constrain it.
  Iterable<PendingPlacementPossibility> scoped(
    String? physical,
    List<String> lexical,
    int depth,
  ) sync* {
    if (depth >= parts.length) return;
    final before = parts[depth].split('{package.name}').first;
    final prefix = lowercase ? before.toLowerCase() : before;
    if (physical != null) {
      yield* witnesses(physicalScope: physical);
    } else if (depth < lexical.length) {
      final scope = alphabet.scopeAfter(lexical[depth], prefix);
      if (scope != null) yield* witnesses(scope: scope);
    } else {
      final wanted = predicate?.prefixDepth == depth
          ? predicate?.immediatePrefix
          : null;
      final scope = alphabet.scopeExample(prefix, wanted);
      if (scope != null) yield* witnesses(scope: scope, fixed: false);
    }
  }

  // Each final-character branch shares the same correlated name and scope bounds.
  // ignore: cyclomatic-complexity, halstead-volume
  Iterable<PendingPlacementPossibility> witnesses({
    String scope = '',
    String physicalScope = '',
    bool fixed = true,
  }) sync* {
    final fullScope = '$physicalScope$scope';
    final components = fullScope.isEmpty
        ? parts
        : [
            for (final part in parts)
              ...part
                  .replaceFirst('{package.name}', '$fullScope{package.name}')
                  .split('/'),
          ];
    for (final last in alphabet.continuations) {
      final List<String> patterns;
      try {
        patterns = [
          for (final part in components)
            _namePrefixPattern(part, last, lowercase: lowercase),
        ];
      } on FormatException {
        // An admitted native character may end a nonportable path component.
        // Only this candidate is impossible; independent names remain viable.
        continue;
      }
      final bounds = _nameConditions(declaration.original, patterns, predicate);
      final prefixes = [
        if (alphabet.admitsComponent(last)) ('', true),
        for (final bound in bounds)
          (bound.example(alphabet), bound.exact != null),
      ];
      for (final (prefix, constrained) in prefixes) {
        final witness = _witness(
          physicalScope,
          '$scope$prefix',
          last,
          fixed && constrained,
        );
        if (witness != null) yield witness;
      }
    }
  }

  PendingPlacementPossibility? _witness(
    String physicalScope,
    String prefix,
    String last,
    bool exact,
  ) {
    final possible = '$physicalScope$prefix$last';
    final rendered = declaration.original.renderAddress(
      declaration.group.binding.root,
      possible,
    );
    final address = rendered.value;
    if (address == null ||
        declaration.original.special && !format.isSourcePath(address) ||
        !_renderedConditions(
          declaration.original,
          address,
          predicate,
          lowercase: lowercase,
        )) {
      return null;
    }
    final variableCase = lowercase && _asciiLetters.hasMatch(prefix);
    return (
      row: declaration.original,
      address: address,
      name: exact && !variableCase ? possible : null,
      caseName: exact && variableCase
          ? (prefix: prefix, last: last, scope: physicalScope)
          : null,
      comparisonExact: exact,
      fixedDirectory: fixedDirectory,
    );
  }

  static final _asciiLetters = RegExp('[A-Za-z]');

  String _namePrefixPattern(
    String component,
    String last, {
    required bool lowercase,
  }) {
    final parts = component.split('{package.name}');
    if (parts.length == 1) {
      return lowercase ? component.toLowerCase() : component;
    }
    final before = parts.first;
    final after = normalizeRepositoryPathAffix(
      '$last${parts.last}',
      beforeToken: false,
    );
    return '${lowercase ? before.toLowerCase() : before}{package.name}${lowercase ? after.toLowerCase() : after}';
  }

  // Conjoin every component against one native-name atom; separate alternatives would lose repeated-name correlation.
  // ignore: cyclomatic-complexity, halstead-volume, maintainability-index, source-lines-of-code
  Iterable<_NameBounds> _nameConditions(
    FilePlacementRule row,
    List<String> parts,
    ForbiddenPathPredicate? predicate,
  ) {
    var bounds = <_NameBounds>[const _NameBounds()];
    final directories = parts.length - (row.special ? 1 : 0);
    void constrain(int index, String kind, String? value) {
      if (value == null) return;
      bounds = [
        for (final bound in bounds)
          ...bound.constrain(parts[index], kind, value, alphabet),
      ];
    }

    final literal = predicate?.exact ?? predicate?.prefix;
    final lexical = literal == null
        ? const <String>[]
        : _segments(literal).toList();
    if (predicate?.exact != null) {
      if (row.special
          ? lexical.length != parts.length
          : lexical.length <= directories ||
                row.route.match == 'parent' &&
                    lexical.length != directories + 1) {
        return const [];
      }
    } else if (row.special
        ? lexical.length >= parts.length
        : row.route.match == 'parent' && lexical.length > directories) {
      return const [];
    }
    for (
      var index = 0;
      index < lexical.length && index < parts.length;
      index++
    ) {
      constrain(index, 'exact', lexical[index]);
    }
    final depth = predicate?.prefixDepth ?? 0;
    if (predicate != null && predicate.selectsImmediateDirectory) {
      if (depth >= directories) {
        if (row.special || row.route.match == 'parent') return const [];
      } else {
        final tokens = predicate.immediateTokens;
        if (tokens.isNotEmpty) {
          bounds = [
            for (final bound in bounds)
              for (final token in tokens)
                if (predicate.matchesImmediateDirectory(token))
                  ...bound.constrain(parts[depth], 'exact', token, alphabet),
          ];
        }
        constrain(depth, 'prefix', predicate.immediatePrefix);
      }
    }
    if (row.special) {
      if (alphabet.continuations.contains('.')) {
        bounds = [
          for (final bound in bounds)
            for (final extension in format.sourceExtensions)
              ...bound.constrain(parts.last, 'suffix', extension, alphabet),
        ];
      }
      constrain(parts.length - 1, 'prefix', predicate?.filenamePrefix);
      constrain(parts.length - 1, 'contains', predicate?.basenameContains);
      constrain(parts.length - 1, 'suffix', predicate?.suffix);
    }
    return bounds;
  }
}

// The same rendered witness must meet every physical and lexical predicate, including parent versus subtree semantics.
// ignore: cyclomatic-complexity, halstead-volume
bool _renderedConditions(
  FilePlacementRule row,
  String address,
  ForbiddenPathPredicate? predicate, {
  required bool lowercase,
}) {
  if (predicate == null) return true;
  final view = lowercase ? address.toLowerCase() : address;
  final parts = _segments(view).toList();
  final directories = parts.length - (row.special ? 1 : 0);
  final target = predicate.exact;
  if (target != null &&
      (row.special
          ? view != target
          : !repositoryPathMatches(view, target) ||
                row.route.match == 'parent' &&
                    _segments(target).length != directories + 1)) {
    return false;
  }
  final prefix = predicate.prefix;
  if (prefix != null &&
      !repositoryPathMatches(prefix, view) &&
      (row.special ||
          row.route.match == 'parent' ||
          !repositoryPathMatches(view, prefix))) {
    return false;
  }
  if (predicate.selectsImmediateDirectory) {
    if (predicate.prefixDepth < directories) {
      if (!predicate.matchesImmediateDirectory(parts[predicate.prefixDepth])) {
        return false;
      }
    } else if (row.special || row.route.match == 'parent') {
      return false;
    }
  }
  if (!row.special) return true;
  final basename = parts.last;
  final filenamePrefix = predicate.filenamePrefix;
  final contains = predicate.basenameContains;
  final suffix = predicate.suffix;
  return (filenamePrefix == null || basename.startsWith(filenamePrefix)) &&
      (contains == null || basename.contains(contains)) &&
      (suffix == null || basename.endsWith(suffix));
}

/// A temporary existential possibility, never a native identity or file fact.
/// [name] is present only when original casing is fixed. A fixed comparison
/// address alone cannot justify excluding all original case alternatives.
typedef PendingPlacementPossibility = ({
  FilePlacementRule row,
  String address,
  String? name,
  ({String prefix, String last, String scope})? caseName,
  bool comparisonExact,
  String fixedDirectory,
});

// These finite constraints concern the one native-name atom, shared across all
// components. Each alternative is an exact value or compatible prefix/suffix
// and substring obligations; no policy callback or general expression language.
// Exact, prefix, suffix and contains constraints are one finite native-name algebra, not independent solver services.
// ignore: weighted-methods-per-class
class _NameBounds {
  final String? exact;
  final String prefix;
  final String suffix;
  final Set<String> contains;
  const _NameBounds({
    this.exact,
    this.prefix = '',
    this.suffix = '',
    this.contains = const {},
  });

  String example(NativeNameAlphabet alphabet) {
    final separator = alphabet.continuations.first;
    // Five admitted continuation units outgrow every current portable device
    // stem (at most four units). Padding precedes any fixed suffix; the sole
    // portable renderer still rejects exact or name-independent invalid paths.
    final padding = List.filled(5, separator).join();
    return exact ??
        '${prefix.isEmpty ? alphabet.starters.first : prefix}$separator${contains.join(separator)}$padding$suffix';
  }

  // Closed constraint alternatives preserve original-name admission and repeated template correlation in one algebra step.
  // ignore: cyclomatic-complexity, halstead-volume
  Iterable<_NameBounds> constrain(
    String pattern,
    String kind,
    String wanted,
    NativeNameAlphabet alphabet,
  ) sync* {
    final parts = pattern.split('{package.name}');
    if (parts.length == 1 || exact != null) {
      final value = pattern.replaceAll('{package.name}', exact ?? '');
      if (_matches(value, kind, wanted)) yield this;
      return;
    }
    final before = parts.first;
    final after = parts.last;
    final alternatives = switch (kind) {
      'exact' => [
        if (wanted.startsWith(before) &&
            wanted.endsWith(after) &&
            wanted.length > before.length + after.length)
          _NameBounds(
            // Offsets use full matched affixes or ASCII template/name tokens; grapheme slicing changes exact policy comparisons.
            // ignore: avoid-substring
            exact: wanted.substring(
              before.length,
              wanted.length - after.length,
            ),
          ),
      ],
      'prefix' => _starts(before, after, wanted),
      'suffix' => _ends(before, after, wanted),
      _ => _contains(before, after, wanted),
    };
    for (final alternative in alternatives) {
      final merged = _merge(alternative, alphabet);
      if (merged != null) yield merged;
    }
  }

  // One merge checks exact, prefix, suffix and substring compatibility before publishing an admissible name witness.
  // ignore: cyclomatic-complexity, halstead-volume
  _NameBounds? _merge(_NameBounds other, NativeNameAlphabet alphabet) {
    if (exact != null && other.exact != null && exact != other.exact) {
      return null;
    }
    final beginning = prefix.startsWith(other.prefix)
        ? prefix
        : other.prefix.startsWith(prefix)
        ? other.prefix
        : null;
    final ending = suffix.endsWith(other.suffix)
        ? suffix
        : other.suffix.endsWith(suffix)
        ? other.suffix
        : null;
    if (beginning == null ||
        ending == null ||
        beginning.isNotEmpty && !alphabet.admitsComponent(beginning)) {
      return null;
    }
    final required = {...contains, ...other.contains};
    if (![
      ending,
      ...required,
    ].every((value) => alphabet.admitsContinuation(value))) {
      return null;
    }
    final value = exact ?? other.exact;
    if (value != null &&
        (!alphabet.admitsComponent(value) ||
            !value.startsWith(beginning) ||
            !value.endsWith(ending) ||
            !required.every(value.contains))) {
      return null;
    }
    return _NameBounds(
      exact: value,
      prefix: beginning,
      suffix: ending,
      contains: required,
    );
  }

  static bool _matches(String value, String kind, String wanted) =>
      switch (kind) {
        'exact' => value == wanted,
        'prefix' => value.startsWith(wanted),
        'suffix' => value.endsWith(wanted),
        _ => value.contains(wanted),
      };

  static Iterable<_NameBounds> _starts(
    String before,
    String after,
    String wanted,
  ) sync* {
    if (before.startsWith(wanted)) {
      yield const _NameBounds();
    } else if (wanted.startsWith(before)) {
      // Offsets use full matched affixes or ASCII template/name tokens; grapheme slicing changes exact policy comparisons.
      // ignore: avoid-substring
      final rest = wanted.substring(before.length);
      yield _NameBounds(prefix: rest);
      for (var length = 1; length < rest.length; length++) {
        // Offsets use full matched affixes or ASCII template/name tokens; grapheme slicing changes exact policy comparisons.
        // ignore: avoid-substring
        if (after.startsWith(rest.substring(length))) {
          // Offsets use full matched affixes or ASCII template/name tokens; grapheme slicing changes exact policy comparisons.
          // ignore: avoid-substring
          yield _NameBounds(exact: rest.substring(0, length));
        }
      }
    }
  }

  static Iterable<_NameBounds> _ends(
    String before,
    String after,
    String wanted,
  ) sync* {
    if (after.endsWith(wanted)) {
      yield const _NameBounds();
    } else if (wanted.endsWith(after)) {
      // Offsets use full matched affixes or ASCII template/name tokens; grapheme slicing changes exact policy comparisons.
      // ignore: avoid-substring
      final rest = wanted.substring(0, wanted.length - after.length);
      yield _NameBounds(suffix: rest);
      for (var length = 1; length < rest.length; length++) {
        // Offsets use full matched affixes or ASCII template/name tokens; grapheme slicing changes exact policy comparisons.
        // ignore: avoid-substring
        if (before.endsWith(rest.substring(0, rest.length - length))) {
          // Offsets use full matched affixes or ASCII template/name tokens; grapheme slicing changes exact policy comparisons.
          // ignore: avoid-substring
          yield _NameBounds(exact: rest.substring(rest.length - length));
        }
      }
    }
  }

  static Iterable<_NameBounds> _contains(
    String before,
    String after,
    String wanted,
  ) sync* {
    if (before.contains(wanted) || after.contains(wanted)) {
      yield const _NameBounds();
    }
    yield _NameBounds(contains: {wanted});
    for (var split = 1; split < wanted.length; split++) {
      // Offsets use full matched affixes or ASCII template/name tokens; grapheme slicing changes exact policy comparisons.
      // ignore: avoid-substring
      if (before.endsWith(wanted.substring(0, split))) {
        // Offsets use full matched affixes or ASCII template/name tokens; grapheme slicing changes exact policy comparisons.
        // ignore: avoid-substring
        yield* _starts('', after, wanted.substring(split));
      }
      // Offsets use full matched affixes or ASCII template/name tokens; grapheme slicing changes exact policy comparisons.
      // ignore: avoid-substring
      if (after.startsWith(wanted.substring(split))) {
        // Offsets use full matched affixes or ASCII template/name tokens; grapheme slicing changes exact policy comparisons.
        // ignore: avoid-substring
        yield* _ends(before, '', wanted.substring(0, split));
      }
    }
  }
}

// Without native dots a final suffix fixes the extension or supplies a finite
// name set. A dotted native name can itself carry the source extension.
// The final extension and single native-name atom jointly determine the finite source-name candidate set.
// ignore: halstead-volume, cyclomatic-complexity
Set<String>? _sourceNamesForSpecial(String basename, ProjectFormat format) {
  final alphabet = format.nativeNames;
  final parts = basename.split('{package.name}');
  if (parts.length == 1) return format.isSourcePath(basename) ? null : {};
  final prefix = parts.first;
  final suffix = parts.last;
  if (suffix.contains('.')) {
    return format.isSourcePath('$prefix${alphabet.starters.first}$suffix')
        ? null
        : {};
  }
  if (alphabet.continuations.contains('.')) {
    return format.sourceSuffixMayMatch(suffix) ? null : {};
  }
  final dot = prefix.lastIndexOf('.');
  if (dot <= 0) return {};
  // Offsets use full matched affixes or ASCII template/name tokens; grapheme slicing changes exact policy comparisons.
  // ignore: avoid-substring
  final beginning = prefix.substring(dot);
  return {
    for (final extension in format.sourceExtensions)
      if (extension.startsWith(beginning) &&
          extension.endsWith(suffix) &&
          extension.length > beginning.length + suffix.length)
        // Offsets use full matched affixes or ASCII template/name tokens; grapheme slicing changes exact policy comparisons.
        // ignore: avoid-substring
        extension.substring(beginning.length, extension.length - suffix.length),
  }..removeWhere((name) => !alphabet.admits(name));
}

Iterable<String?> _pendingPrefixes(ForbiddenPathPredicate? predicate) sync* {
  if (predicate == null ||
      predicate.exact != null ||
      predicate.immediateTokens.isEmpty) {
    yield null;
    return;
  }
  final prefix = predicate.prefix == './' ? '' : predicate.prefix ?? '';
  for (final token in predicate.immediateTokens) {
    if (predicate.matchesImmediateDirectory(token)) yield '$prefix$token/';
  }
}

/// Merge exact lexical bounds, or keep physical reach with a folded literal
/// prefix for fixed components and stable NFC affixes around the name atom.
// Physical and folded lexical components form one constraint with the same prefix boundary.
// ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code
({String path, bool exact, List<String> literalPrefix})? _pendingConstraint(
  String original,
  ForbiddenPathPredicate? predicate,
  bool lowercase, {
  String? prefix,
}) {
  final literal = predicate?.exact ?? prefix ?? predicate?.prefix;
  final physical = _segments(original).toList();
  final lexical = literal == null
      ? const <String>[]
      : _segments(literal).toList();
  final originalExact =
      repositoryPathKind(original) == RepositoryPathKind.exact;
  final selectedExact = predicate?.exact != null;
  if (originalExact && physical.length < lexical.length ||
      selectedExact && physical.length > lexical.length ||
      originalExact &&
          !selectedExact &&
          literal != null &&
          physical.length == lexical.length ||
      selectedExact && !originalExact && physical.length == lexical.length) {
    return null;
  }
  final parts = <String>[];
  for (
    var index = 0;
    index < physical.length || index < lexical.length;
    index++
  ) {
    final raw = index < physical.length ? physical[index] : null;
    final target = index < lexical.length ? lexical[index] : null;
    if (raw != null &&
        target != null &&
        (lowercase ? raw.toLowerCase() : raw) != target) {
      return null;
    }
    final part = raw ?? target;
    if (part == null) return null;
    parts.add(part);
  }
  if (lowercase) {
    return (path: original, exact: originalExact, literalPrefix: lexical);
  }
  final exact = originalExact || selectedExact;
  return (
    path: parts.isEmpty ? './' : '${parts.join('/')}${exact ? '' : '/'}',
    exact: exact,
    literalPrefix: const [],
  );
}

Iterable<String> _segments(String path) => path == './'
    ? const []
    : path.split('/').where((part) => part.isNotEmpty && part != '.');

// Resolved and pending row indexes share one source-root and special-precedence
// lookup. Keeping preparation and selection together avoids duplicate indexes
// of the original declarations and their package qualification.
// ignore: coupling-between-object-classes, weighted-methods-per-class
class _PlacementIndex {
  final FilePlacementGroup group;
  final NativeNameAlphabet alphabet;
  final _normal = <String?, _PlacementDispatch>{};
  final _special = <(String, String?), List<RenderedFilePlacement>>{};
  final declarations = <RenderedFilePlacement>[];
  bool hasOccupied = false;
  final _pendingNormal = <String?, _PlacementDispatch>{};
  final _pendingSpecial = <String?, _PlacementDispatch>{};
  _PlacementIndex.prepared(this.group, this.alphabet);
  _PlacementIndex(
    PackageDiscoveryProfile profile,
    this.group,
    PackageMembershipFact? package,
    this.alphabet,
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
      add(rendered);
    }
  }

  void add(RenderedFilePlacement rendered) {
    hasOccupied = hasOccupied || rendered.original.occupied;
    declarations.add(rendered);
    _index(rendered);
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
        .putIfAbsent(row.sourceRoot, () => _PlacementDispatch(alphabet))
        .at(address);
    (row.route.match == 'parent' ? node.parents : node.subtrees)
        .putIfAbsent(row.owner.id, () => [])
        .add(rendered);
  }

  void _indexPending(RenderedFilePlacement rendered) {
    final row = rendered.original;
    final node = (row.special ? _pendingSpecial : _pendingNormal)
        .putIfAbsent(row.sourceRoot, () => _PlacementDispatch(alphabet))
        .at(
          row.symbolicAddress(group.binding.root),
          nameComparisons: {
            ...?row.route.template?.nameComparisons,
            ...?row.specialTemplate?.nameComparisons,
          },
        );
    (row.special || row.route.match == 'parent' ? node.parents : node.subtrees)
        .putIfAbsent(row.special ? '*' : row.owner.id, () => [])
        .add(rendered);
  }

  Iterable<_PlacementMatch> _pending(
    String path,
    String owner,
    String source,
    bool hasSpecial,
  ) {
    return [
      ...?_pendingSpecial[null]?.select(path, '*', exact: true),
      ...?_pendingSpecial[source]?.select(path, '*', exact: true),
      if (!hasSpecial) ...[
        ...?_pendingNormal[null]?.select(path, owner),
        ...?_pendingNormal[source]?.select(path, owner),
      ],
    ];
  }

  // Traversal and the single repeated-name candidate share the original path and alphabet in one bounded join.
  // ignore: cyclomatic-complexity, halstead-volume
  ({
    List<RenderedFilePlacement> matches,
    List<RenderedFilePlacement> unavailable,
    RenderedFilePlacement? nameDependency,
  })
  select(Ownership ownership, String key, {String? requiredName}) {
    final path = ownership.path;
    final specials = [...?_special[(path, null)], ...?_special[(path, key)]];
    final owner = ownership.ownerId;
    if (owner == null) {
      return (matches: specials, unavailable: const [], nameDependency: null);
    }
    final matches = specials.isNotEmpty
        ? specials
        : [
            ...?_normal[null]?.select(path, owner).map((match) => match.row),
            ...?_normal[key]?.select(path, owner).map((match) => match.row),
          ];
    if (requiredName != null) {
      final pending = _pending(path, owner, key, specials.isNotEmpty)
          .where((match) => match.name == requiredName)
          .map((match) => match.row)
          .toList();
      final exact = [
        ...specials,
        ...pending.where((row) => row.original.special),
      ];
      return (
        matches: exact.isNotEmpty ? exact : [...matches, ...pending],
        unavailable: const [],
        nameDependency: null,
      );
    }
    final pending = _possibleSelections(
      _pending(path, owner, key, specials.isNotEmpty),
      matches,
      owner,
      specials.isNotEmpty,
    );
    return (
      matches: matches,
      unavailable: pending.matching,
      nameDependency: pending.dependency,
    );
  }
}

// Each comparison value describes one alternative for the same unavailable
// name. Unmatched values leave only the already-rendered rows applicable.
({List<RenderedFilePlacement> matching, RenderedFilePlacement? dependency})
_possibleSelections(
  Iterable<_PlacementMatch> pending,
  List<RenderedFilePlacement> matches,
  String owner,
  bool hasSpecial,
) {
  final knownUnique =
      matches.length == 1 && matches.single.original.owner.id == owner;
  final matching = <RenderedFilePlacement>[];
  RenderedFilePlacement? dependency;
  for (final rows in _pendingByName(pending).values) {
    final specials = rows.where((row) => row.original.special).toList();
    final applicable = specials.isEmpty ? rows : specials;
    final known = hasSpecial || specials.isEmpty ? matches.length : 0;
    final candidate = _uniquePending(applicable, known, owner);
    if (candidate != null) {
      matching.add(candidate);
      dependency ??= candidate;
    } else if (knownUnique) {
      dependency ??= applicable.first;
    }
  }
  return (matching: matching, dependency: dependency);
}

Map<String, List<RenderedFilePlacement>> _pendingByName(
  Iterable<_PlacementMatch> pending,
) {
  final byName = <String, List<RenderedFilePlacement>>{};
  for (final match in pending) {
    if (match.name case final name?) {
      byName.putIfAbsent(name, () => []).add(match.row);
    }
  }
  return byName;
}

RenderedFilePlacement? _uniquePending(
  List<RenderedFilePlacement> pending,
  int known,
  String owner,
) =>
    known == 0 &&
        pending.length == 1 &&
        pending.single.original.owner.id == owner
    ? pending.single
    : null;
