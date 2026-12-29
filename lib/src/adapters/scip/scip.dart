import 'dart:typed_data';

import '../../core/assessment/project_evidence.dart';

import 'coordinates.dart';
import 'index_reader.dart';
import 'scip.g.dart';

typedef ScipSource = ({String file, String uri, Uint8List bytes});
typedef ByteRange = ({int start, int end});
typedef Site = ({
  ByteRange range,
  String specifier,
  DependencyRelation relation,
  bool? typeOnly,
  DirectTarget? resolved,
  bool allowCandidate,
});
typedef CellEvidence = ({
  WorkCoverage coverage,
  List<DirectDependencyFact> facts,
  List<DirectSpan> gaps,
});

final class ScipIndex {
  final _contexts = <String, Set<String>>{};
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
    int maxRecords = 200000,
    int maxBytes = 32 << 20,
  }) {
    final index = readIndex(bytes, maxBytes, maxRecords);
    if (index.metadata.projectRoot != root ||
        !root.startsWith('file:///') ||
        index.metadata.textDocumentEncoding > 1) {
      throw const FormatException('SCIP root or source encoding');
    }
    _register(cells, sources, maxBytes, root);
    sourcesByFile = Map.unmodifiable({
      for (final s in sources.values) s.file: s,
    });
    final symbols = _Symbols();
    for (final doc in index.documents) {
      final source = _source(doc, sources, symbols);
      symbols.add(
        doc,
        source,
        _coordinates[source.file]!,
        references[source.file] = {},
      );
    }
    candidates = symbols.candidates();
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
    for (final source in sources.values) {
      remaining -= source.bytes.length;
      if (remaining < 0 ||
          !_within(root, source.uri) ||
          !physical.add(source.uri) ||
          _coordinates.containsKey(source.file)) {
        throw const FormatException('Source bytes or identity');
      }
      _coordinates[source.file] = Coordinates(source.bytes);
    }
    if (!_contexts.keys.every(_coordinates.containsKey)) {
      throw const FormatException('Missing source bytes');
    }
  }

  DirectTarget? _target(
    Site site,
    Map<ByteRange, DirectLocalTarget?>? table,
    String? context,
  ) {
    final candidate = table?[site.range];
    final answer = site.resolved;

    if (candidate == null) {
      return table?.containsKey(site.range) == true ? null : answer;
    }
    if (answer != null) {
      return _agrees(answer, candidate) ? answer : null;
    }
    return site.allowCandidate &&
            (_contexts[candidate.path] ?? const <String>{}).contains(context)
        ? candidate
        : null;
  }

  CellEvidence join(SourceCell cell, Iterable<Site> sites) {
    final file = cell.file;
    final context = _uniqueContext(cell, _contexts[file]);
    final facts = <DirectDependencyFact>[];
    final gaps = <DirectSpan>[];
    final table = candidates[file];
    final seen = <ByteRange>{};
    for (final site in sites) {
      final range = site.range;
      if (!seen.add(range)) throw const FormatException('Duplicate site');
      final span = _coordinates[file]!.span(range.start, range.end);
      final fact = _fact(cell, site, span, _target(site, table, context));
      if (fact == null || table == null) gaps.add(span);
      if (fact != null) facts.add(fact);
    }
    return (
      coverage: table == null || gaps.isNotEmpty
          ? WorkCoverage.partial
          : WorkCoverage.complete,
      facts: facts,
      gaps: gaps,
    );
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
  final definitions = <String, DirectLocalTarget?>{};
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
        if (symbol.isNotEmpty && occurrence.symbolRoles & 1 == 0) {
          (identifiers[range] ??= []).add(symbol);
        }
        continue;
      }
      if (occurrence.symbolRoles & 1 != 0) {
        definitions.update(symbol, (_) => null, ifAbsent: () => target);
      } else {
        (references[range] ??= {}).add(symbol);
      }
    }
  }

  Map<String, Map<ByteRange, DirectLocalTarget?>> candidates() =>
      Map.unmodifiable({
        for (final entry in uses.entries)
          entry.key: Map<ByteRange, DirectLocalTarget?>.unmodifiable({
            for (final use in entry.value.entries)
              if (use.value.length > 1 ||
                  definitions.containsKey(use.value.single))
                use.key: use.value.length > 1
                    ? null
                    : definitions[use.value.single],
          }),
      });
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

ScipSource _source(
  Document doc,
  Map<String, ScipSource> sources,
  _Symbols symbols,
) {
  final path = doc.relativePath;
  final source = sources[path];
  if (source == null ||
      path.contains(r'\') ||
      path.contains(':') ||
      path.split('/').any(const {'', '.', '..'}.contains) ||
      symbols.uses.containsKey(source.file) ||
      doc.positionEncoding > 3) {
    throw const FormatException('SCIP document');
  }
  return source;
}

bool _agrees(DirectTarget answer, DirectLocalTarget candidate) =>
    answer is DirectLocalTarget &&
    answer.canonicalFileUri == candidate.canonicalFileUri &&
    answer.path == candidate.path;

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
