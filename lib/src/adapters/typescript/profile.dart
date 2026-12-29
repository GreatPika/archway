import 'package:crypto/crypto.dart';

import '../../core/assessment/project_evidence.dart';
import '../../observations/guarded_inputs.dart';
import '../scip/scip.dart';
import 'admission.dart';
import 'guarded_process.dart';

Future<Map<SourceCell, CellEvidence>> profileTypeScript(
  List<TypeScriptContext> contexts,
  ScipIndex index,
  GuardedProcess tool,
  GuardedInputs inputs,
) async {
  final cells = {
    for (final c in contexts)
      for (final cell in c.admission.cells) (cell.file, cell.contextId): cell,
  };
  final files = cells.values.map((c) => c.file).toSet();
  final rows = await tool.run(
    TypeScriptPhase.profile,
    inputs,
    data: _request(contexts, index, files),
  );
  if (rows is! List<Object?> ||
      rows.length != cells.length ||
      !inputs.accepted) {
    throw const FormatException('Profile coverage');
  }
  final hashes = _hashes(files, index);
  return _join(index, cells, rows, hashes);
}

Map<String, Object> _request(
  List<TypeScriptContext> contexts,
  ScipIndex index,
  Set<String> files,
) {
  final ids = <String, int>{};
  for (final file in files) {
    ids[file] = ids.length;
  }
  return {
    'contexts': [for (final c in contexts) _context(c)],
    'documents': [
      for (final file in files)
        _document(index.sourcesByFile[file]!, index, ids),
    ],
  };
}

Map<String, String> _hashes(Set<String> files, ScipIndex index) => {
  for (final file in files)
    file: sha256.convert(index.sourcesByFile[file]!.bytes).toString(),
};

Map<SourceCell, CellEvidence> _join(
  ScipIndex index,
  Map<(String, String), SourceCell> cells,
  List<Object?> rows,
  Map<String, String> hashes,
) {
  final sources = index.sourcesByFile;

  final targets = {
    for (final source in sources.values) source.uri: source.file,
  };
  final result = <SourceCell, CellEvidence>{};
  for (final row in rows) {
    if (row case [
      final String file,
      final String id,
      final String hash,
      final List<Object?> sites,
    ]) {
      final cell = cells.remove((file, id));
      if (cell == null) throw const FormatException('Foreign or repeated cell');
      if (hash != hashes[file]) {
        throw const FormatException('Profile identity');
      }
      result[cell] = index.join(
        cell,
        sites.map((site) => _site(site, targets)),
      );
    } else {
      throw const FormatException('Profile cell');
    }
  }
  return result;
}

Map<String, Object?> _context(TypeScriptContext context) => {
  'id': context.admission.contextId,
  'options': context.options,
  'gap': context.gap,
  'sources': [
    for (final entry in context.sources.entries)
      [entry.key, entry.value.route, entry.value.physical],
  ],
};

Map<String, Object?> _document(
  ScipSource source,
  ScipIndex index,
  Map<String, int> ids,
) {
  final file = source.file;
  final uses = index.references[file];
  final candidates = index.candidates[file];
  return {
    'file': file,
    'candidates': [
      if (candidates != null)
        for (final e in candidates.entries)
          if (ids[e.value?.path] case final int id)
            [e.key.start, e.key.end, id],
    ],
    'callees': [
      if (uses != null)
        for (final e in uses.entries)
          if (e.key.end - e.key.start == 7 &&
              String.fromCharCodes(source.bytes, e.key.start, e.key.end) ==
                  'require')
            for (final symbol in e.value) [e.key.start, e.key.end, symbol],
    ],
  };
}

Site _site(Object? row, Map<String, String> targets) {
  if (row case [final int start, final int end]) return _gap(start, end);
  if (row
      case [
        final int start,
        final int end,
        final String specifier,
        final String kind,
        final bool typeOnly,
        final bool bypass,
        final String? path,
      ]
      when const {
            'require',
            'import',
            'export',
            'dynamic_import',
            'import_type',
          }.contains(kind) &&
          specifier.isNotEmpty &&
          (!bypass || path == null)) {
    final uri = path == null ? null : Uri.file(path).toString();
    final target = targets[uri];
    return (
      range: (start: start, end: end),
      specifier: specifier,
      relation: DependencyRelation(kind, participatesInGraph: true),
      typeOnly: typeOnly,
      allowCandidate: bypass,
      resolved: uri == null || target == null
          ? null
          : DirectLocalTarget(
              canonicalFileUri: uri,
              path: target,
              viaPath: null,
            ),
    );
  }
  throw const FormatException('Profile site');
}

Site _gap(int start, int end) => (
  range: (start: start, end: end),
  specifier: '',
  relation: DependencyRelation('import', participatesInGraph: true),
  typeOnly: null,
  allowCandidate: false,
  resolved: null,
);
