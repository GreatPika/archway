import 'dart:typed_data';

import '../../core/assessment/project_evidence.dart';

import 'coordinates.dart';
import 'index_reader.dart';
import 'scip.g.dart';

typedef ScipSource = ({String file, String uri, Uint8List bytes});
typedef ByteRange = ({int start, int end});
typedef RetainReference = bool Function(ScipSource source, ByteRange range);
typedef ConfirmExternal = bool Function(Site site, Set<String> symbols);
typedef Site = ({
  ByteRange range,
  String specifier,
  DependencyRelation relation,
  bool? typeOnly,
  DirectTarget? resolved,
  DirectLocalTarget? indexedTarget,
  bool allowCandidate,
});
typedef CellEvidence = ({
  WorkCoverage coverage,
  List<DirectDependencyFact> facts,
  Map<DirectSpan, String?> gaps,
});

final class ScipIndex {
  final _contexts = <String, Set<String>>{};
  final _byContext = <(String, ByteRange), Map<String, DirectLocalTarget>>{};
  final _unbound = <(String, ByteRange), Set<String>>{};
  final _coordinates = <String, Coordinates>{};

  /// Missing entry means no module proof. Null preserves conflicting evidence.
  late final Map<String, Map<ByteRange, DirectLocalTarget?>> candidates;

  late final Map<String, ScipSource> sourcesByFile;

  /// Non-module uses remain scoped to their document, including local symbols.
  final references = <String, Map<ByteRange, List<String>>>{};

  ScipIndex.decode(
    Uint8List bytes, {
    required String root,
    required Map<String, ScipSource> sources,
    required Iterable<SourceCell> cells,
    RetainReference? retainReference,
    int maxRecords = 200000,
    int maxBytes = 32 << 20,
  }) {
    final index = readIndex(bytes, maxBytes, maxRecords);
    _verifyRoot(index, root);
    _register(cells, sources, maxBytes, root);
    sourcesByFile = Map.unmodifiable({
      for (final s in sources.values) s.file: s,
    });
    final symbols = _Symbols(_contexts, _byContext, retainReference);
    final paths = <String>{};
    // Stock indexers can emit native relative paths on Windows.
    final driveRoot = RegExp(r'^file:///[A-Za-z]:/').hasMatch(root);
    for (final doc in index.documents) {
      final source = _source(doc, sources, paths, driveRoot);
      if (source == null) {
        symbols.exclude(doc);
        continue;
      }
      symbols.add(
        doc,
        source,
        _coordinates[source.file]!,
        references[source.file] = {},
      );
    }
    candidates = symbols.candidates(_unbound);
  }

  void _register(
    Iterable<SourceCell> cells,
    Map<String, ScipSource> sources,
    int maxBytes,
    String root,
  ) {
    for (final cell in cells) {
      if (!(_contexts[cell.file] ??= {}).add(cell.contextId)) {
        throw const FormatException('Duplicate cell');
      }
    }

    final physical = <String>{};
    var remaining = maxBytes;
    // All documents stay live through the join. Every line start also costs
    // a checkpoint, so this project budget bounds both coordinate lists.
    var remainingCheckpoints = 500000;
    for (final source in sources.values) {
      remaining -= source.bytes.length;
      if (remaining < 0 ||
          !_within(root, source.uri) ||
          !physical.add(source.uri) ||
          _coordinates.containsKey(source.file)) {
        throw const FormatException('Source bytes or identity');
      }
      final coordinates = Coordinates(source.bytes, remainingCheckpoints);
      remainingCheckpoints -= coordinates.checkpointCount;
      _coordinates[source.file] = coordinates;
    }
    if (!_contexts.keys.every(_coordinates.containsKey)) {
      throw const FormatException('Missing source bytes');
    }
  }

  DirectTarget? _target(
    SourceCell cell,
    Site site,
    String? context,
    ConfirmExternal? confirmExternal,
  ) {
    final table =
        candidates[cell.file] ?? const <ByteRange, DirectLocalTarget?>{};
    final candidate = table[site.range];
    final answer = site.resolved;
    if (!table.containsKey(site.range)) return answer;
    if (answer != null) {
      final expected =
          candidate ?? _byContext[(cell.file, site.range)]?[cell.contextId];
      return _confirmed(
        site,
        expected,
        _unbound[(cell.file, site.range)],
        confirmExternal,
      );
    }
    return site.allowCandidate &&
            _contexts[candidate?.path]?.contains(context) == true
        ? candidate
        : null;
  }

  CellEvidence join(
    SourceCell cell,
    Iterable<Site> sites, {
    ConfirmExternal? confirmExternal,
  }) {
    final context = _uniqueContext(cell, _contexts[cell.file]);
    final facts = <DirectDependencyFact>[];
    final gaps = <DirectSpan, String?>{};
    final missing = !candidates.containsKey(cell.file);
    for (final site in _uniqueSites(sites)) {
      final range = site.range;
      final span = _coordinates[cell.file]!.span(range.start, range.end);
      final target = _target(cell, site, context, confirmExternal);
      final fact = _fact(cell, site, span, target);
      if (fact == null || missing) {
        gaps[span] = missing ? null : site.specifier;
      }
      if (fact != null) facts.add(fact);
    }
    return (
      coverage: missing || gaps.isNotEmpty
          ? WorkCoverage.partial
          : WorkCoverage.complete,
      facts: facts,
      gaps: gaps,
    );
  }
}

Iterable<Site> _uniqueSites(Iterable<Site> sites) sync* {
  final seen = <ByteRange>{};
  for (final site in sites) {
    if (!seen.add(site.range)) throw const FormatException('Duplicate site');
    yield site;
  }
}

ByteRange _range(Occurrence occurrence, Coordinates coordinates, int encoding) {
  final legacy = occurrence.range;
  final typed = _typedRange(occurrence);
  ByteRange convert(List<int> values) {
    if (values.length != 3 && values.length != 4) {
      throw const FormatException('SCIP range size');
    }
    final start = coordinates.byte(values.first, values[1], encoding);
    final end = coordinates.byte(
      values.length == 3 ? values.first : values[2],
      values.last,
      encoding,
    );
    if (start > end) throw const FormatException('Reversed SCIP range');
    return (start: start, end: end);
  }

  final range = convert(typed ?? legacy);
  if (typed != null && legacy.isNotEmpty && range != convert(legacy)) {
    throw const FormatException('Conflicting SCIP ranges');
  }
  return range;
}

final class _Symbols {
  final Map<String, Set<String>> contexts;
  final Map<(String, ByteRange), Map<String, DirectLocalTarget>> byContext;
  final _partitions = <String, Map<String, DirectLocalTarget>>{};
  final RetainReference? retainReference;
  _Symbols(this.contexts, this.byContext, this.retainReference);

  final definitions = <String, List<DirectLocalTarget>>{};
  final excluded = <String>{};

  // Stock indexes the whole config. Outside the frozen inventory, only
  // collisions matter; these documents cannot contribute a physical target.
  void exclude(Document doc) {
    for (final occurrence in doc.occurrences) {
      if (occurrence.symbolRoles & 1 != 0 && occurrence.symbol.endsWith('/')) {
        excluded.add(occurrence.symbol);
      }
    }
  }

  final uses = <String, Map<ByteRange, Set<String>>>{};
  void add(
    Document doc,
    ScipSource source,
    Coordinates coordinates,
    Map<ByteRange, List<String>> identifiers,
  ) {
    final file = source.file;
    final references = uses[file] = {};
    final target = DirectLocalTarget(
      canonicalFileUri: source.uri,
      path: file,
      viaPath: null,
    );
    for (final occurrence in doc.occurrences) {
      final range = _range(occurrence, coordinates, doc.positionEncoding);
      final symbol = occurrence.symbol;
      // Document-local identifiers have no module descriptor.
      if (symbol.startsWith('local ') || !symbol.endsWith('/')) {
        if (_retainIdentifier(occurrence, source, range)) {
          (identifiers[range] ??= []).add(symbol);
        }
        continue;
      }
      if (occurrence.symbolRoles & 1 != 0) {
        (definitions[symbol] ??= []).add(target);
      } else {
        (references[range] ??= {}).add(symbol);
      }
    }
  }

  bool _retainIdentifier(
    Occurrence occurrence,
    ScipSource source,
    ByteRange range,
  ) =>
      occurrence.symbol.isNotEmpty &&
      occurrence.symbolRoles & 1 == 0 &&
      (retainReference?.call(source, range) ?? true);

  Map<String, DirectLocalTarget> _forSymbol(String symbol) => _partitions
      .putIfAbsent(symbol, () => _partition(definitions[symbol]!, contexts));

  bool _local(String symbol) =>
      definitions.containsKey(symbol) || excluded.contains(symbol);

  Map<String, Map<ByteRange, DirectLocalTarget?>> candidates(
    Map<(String, ByteRange), Set<String>> unbound,
  ) {
    return Map.unmodifiable(
      uses.map((file, usesByRange) {
        final table = <ByteRange, DirectLocalTarget?>{};
        for (final entry in usesByRange.entries) {
          if (entry.value.length != 1) {
            // Only the supplier can reconcile multiple external declarations.
            // Any local or excluded definition keeps the conflict unresolved.
            if (!entry.value.any(_local)) {
              unbound[(file, entry.key)] = Set.unmodifiable(entry.value);
            }
            table[entry.key] = null;
            continue;
          }
          final symbol = entry.value.single;
          if (definitions.containsKey(symbol)) {
            table[entry.key] = _candidate(file, entry.key, symbol);
          }
        }
        return MapEntry(
          file,
          Map<ByteRange, DirectLocalTarget?>.unmodifiable(table),
        );
      }),
    );
  }

  DirectLocalTarget? _candidate(String file, ByteRange range, String symbol) {
    if (excluded.contains(symbol)) return null;
    final targets = definitions[symbol]!;
    if (targets.length > 1 && contexts[file]?.length != 1) {
      byContext[(file, range)] = _forSymbol(symbol);
    }
    return targets.singleOrNull;
  }
}

// Only distinct, singly admitted definitions can explain a shared symbol.
// A partition validates an independent lookup and never permits bypass.
Map<String, DirectLocalTarget> _partition(
  List<DirectLocalTarget> targets,
  Map<String, Set<String>> contexts,
) {
  final result = <String, DirectLocalTarget>{};
  for (final target in targets) {
    final ids = contexts[target.path];
    if (ids == null || ids.length != 1 || result.containsKey(ids.single)) {
      return const {};
    }
    result[ids.single] = target;
  }
  return result;
}

List<int>? _typedRange(Occurrence occurrence) {
  if (occurrence.hasSingleLineRange() && occurrence.hasMultiLineRange()) {
    throw const FormatException('Conflicting SCIP ranges');
  }
  final single = occurrence.singleLineRange;
  final multi = occurrence.multiLineRange;

  return occurrence.hasSingleLineRange()
      ? [single.line, single.startCharacter, single.endCharacter]
      : occurrence.hasMultiLineRange()
      ? [
          multi.startLine,
          multi.startCharacter,
          multi.endLine,
          multi.endCharacter,
        ]
      : null;
}

ScipSource? _source(
  Document doc,
  Map<String, ScipSource> sources,
  Set<String> paths,
  bool driveRoot,
) {
  final path = driveRoot
      ? doc.relativePath.replaceAll(r'\', '/')
      : doc.relativePath;
  if (path.contains(r'\') ||
      path.contains(':') ||
      path.split('/').any(const {'', '.', '..'}.contains) ||
      !paths.add(path) ||
      doc.positionEncoding > 3) {
    throw const FormatException('SCIP document');
  }
  return sources[path];
}

DirectTarget? _confirmed(
  Site site,
  DirectLocalTarget? candidate,
  Set<String>? symbols,
  ConfirmExternal? confirmExternal,
) {
  if (symbols != null && site.resolved is DirectNamedTarget) {
    return confirmExternal?.call(site, symbols) == true ? site.resolved : null;
  }
  // The compiler may index a declaration for a distinct runtime file.
  final indexed = site.indexedTarget ?? site.resolved;
  return candidate != null &&
          indexed is DirectLocalTarget &&
          indexed.canonicalFileUri == candidate.canonicalFileUri &&
          indexed.path == candidate.path
      ? site.resolved
      : null;
}

DirectDependencyFact? _fact(
  SourceCell cell,
  Site site,
  DirectSpan span,
  DirectTarget? target,
) {
  final typeOnly = site.typeOnly;
  if (target == null || target is DirectUnresolvedTarget || typeOnly == null) {
    return null;
  }
  return DirectDependencyFact(
    contextId: cell.contextId,
    source: cell.file,
    span: span,
    kind: site.relation,
    specifier: site.specifier,
    typeOnly: typeOnly,
    target: target,
    branch: null,
  );
}

bool _within(String root, String uri) {
  final parsed = Uri.parse(uri);
  return uri.startsWith(root.endsWith('/') ? root : '$root/') &&
      parsed.toString() == uri &&
      !parsed.hasQuery &&
      !parsed.hasFragment;
}

String? _uniqueContext(SourceCell cell, Set<String>? contexts) {
  if (contexts == null || !contexts.contains(cell.contextId)) {
    throw const FormatException('Foreign cell');
  }
  return contexts.length == 1 ? cell.contextId : null;
}

void _verifyRoot(Index index, String root) {
  if (index.metadata.projectRoot != root ||
      !root.startsWith('file:///') ||
      index.metadata.textDocumentEncoding > 1) {
    throw const FormatException('SCIP root or source encoding');
  }
}
