import 'package:crypto/crypto.dart';

import '../../core/assessment/project_evidence.dart';
import '../../observations/guarded_inputs.dart';
import '../scip/scip.dart';
import 'admission.dart';
import 'guarded_process.dart';

Future<Map<SourceCell, CellEvidence>> profileTypeScript(
  TypeScriptAdmission admission,
  ScipIndex index,
  GuardedProcess tool,
  GuardedInputs inputs,
) async {
  final cells = {
    for (final c in admission.contexts)
      for (final cell in c.admission.cells) (cell.file, cell.contextId): cell,
  };
  final ids = <String, int>{};
  for (final cell in cells.values) {
    ids.putIfAbsent(cell.file, () => ids.length);
  }
  final rows = await tool.run(
    TypeScriptPhase.profile,
    inputs,
    data: _request(admission, index, ids),
  );
  if (rows is! List<Object?> ||
      rows.length != cells.length ||
      !inputs.accepted) {
    throw const FormatException('Profile coverage');
  }
  final targets = _Targets(index, inputs.root, ids.keys);
  final result = _join(index, cells, rows, targets);
  targets.verify(inputs);
  return result;
}

Map<String, Object?> _request(
  TypeScriptAdmission admission,
  ScipIndex index,
  Map<String, int> ids,
) => {
  'contexts': [for (final c in admission.contexts) _context(c)],
  'documents': [
    for (final file in ids.keys)
      _document(index.sourcesByFile[file]!, index, ids),
  ],
  'packages': admission.packages,
  'entryFileKeys': admission.entryFileKeys.toList(),
};

Map<String, String> _hashes(Iterable<String> files, ScipIndex index) => {
  for (final file in files)
    file: sha256.convert(index.sourcesByFile[file]!.bytes).toString(),
};

Map<SourceCell, CellEvidence> _join(
  ScipIndex index,
  Map<(String, String), SourceCell> cells,
  List<Object?> rows,
  _Targets targets,
) {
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
      if (hash != targets.hashes[file]) {
        throw const FormatException('Profile identity');
      }
      result[cell] = index.join(
        cell,
        sites.map((site) => _site(site, targets)),
        confirmExternal: targets.packages.confirm,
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
          [e.key.start, e.key.end, ids[e.value?.path]],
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

Site _site(Object? row, _Targets targets) {
  if (row case [final int start, final int end]) return _gap(start, end);
  if (row
      case [
        final int start,
        final int end,
        final String specifier,
        final String kind,
        final bool typeOnly,
        final bool bypass,
        final target,
      ]
      when const {
            'require',
            'import',
            'export',
            'dynamic_import',
            'import_type',
          }.contains(kind) &&
          specifier.isNotEmpty &&
          (!bypass || target == null)) {
    final (resolved, indexed) = targets.resolve(target, specifier, typeOnly);
    return (
      indexedTarget: indexed,
      range: (start: start, end: end),
      specifier: specifier,
      relation: DependencyRelation(kind, participatesInGraph: true),
      typeOnly: typeOnly,
      allowCandidate: bypass,
      resolved: resolved,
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
  indexedTarget: null,
);

bool _runtimeMapping(String specifier, DirectTarget? runtime) {
  if (specifier.startsWith('#')) return runtime is DirectLocalTarget;
  final parts = specifier.split('/');
  final key = parts.take(specifier.startsWith('@') ? 2 : 1).join('/');
  return typeScriptProjectFormat.nativeNames.admits(key) &&
      (runtime is DirectLocalTarget ||
          (runtime is DirectNamedTarget &&
              runtime.dependencyKey.startsWith('npm:')));
}

class _Targets {
  final String root;
  final Map<String, String> sources;
  final _pending = <(String, String)>{};
  final packages = _PackageSymbols();
  final Map<String, String> hashes;

  _Targets(ScipIndex index, this.root, Iterable<String> files)
    : hashes = _hashes(files, index),
      sources = {
        for (final source in index.sourcesByFile.values)
          source.uri: source.file,
      };

  void verify(GuardedInputs inputs) {
    if (_pending.isEmpty) return;
    _pending.removeAll(inputs.pathEvidence);
    if (_pending.isNotEmpty) {
      throw const FormatException('Unobserved profile target');
    }
  }

  Uri _expect(String physical, {String? relative, bool directory = false}) {
    final uri = Uri.file(physical);
    final base = Uri.directory(root);
    if (!uri.isAbsolute ||
        uri.toFilePath() != physical ||
        !uri.toString().startsWith(base.toString()) ||
        (relative != null &&
            uri.pathSegments.skip(base.pathSegments.length - 1).join('/') !=
                relative)) {
      throw const FormatException('Profile target identity');
    }
    _pending.add((physical, 'realpath'));
    _pending.add((physical, directory ? 'directory' : 'file'));
    return uri;
  }

  void _expectEntry(String directory, String entry) {
    final parts = entry.split('/');
    if (parts.any((part) => part.isEmpty || part == '.' || part == '..')) {
      throw const FormatException('Profile entry');
    }
    final file = Uri.directory(directory).resolveUri(Uri(pathSegments: parts));
    _expect(file.toFilePath());
  }

  (DirectTarget?, DirectLocalTarget?) resolve(
    Object? value,
    String specifier,
    bool typeOnly,
  ) {
    if (value case ['runtime', final source, final executable]) {
      final indexed = decode(source);
      final runtime = decode(executable);
      if (!typeOnly &&
          indexed is DirectLocalTarget &&
          _runtimeMapping(specifier, runtime)) {
        return (runtime, indexed);
      }
      throw const FormatException('Invalid runtime mapping');
    }
    return (decode(value), null);
  }

  DirectTarget? decode(Object? value) {
    try {
      return _decode(value);
    } on Object catch (error, stack) {
      // Uri.file and toFilePath reject malformed Windows names differently.
      if (error is! ArgumentError && error is! UnsupportedError) rethrow;
      Error.throwWithStackTrace(
        const FormatException('Invalid profile path'),
        stack,
      );
    }
  }

  DirectTarget? _decode(Object? value) {
    if (value == null) return null;
    if (value case [final String physical, final String relative]) {
      final uri = _expect(physical, relative: relative).toString();
      return DirectLocalTarget(
        canonicalFileUri: uri,
        path: sources[uri] ?? projectEntryFile(relative).file,
        viaPath: null,
      );
    }
    return _named(value);
  }

  DirectNamedTarget _named(Object value) {
    if (value case ['node', final String name, null]
        when typeScriptProjectFormat.admitsUseSelector('node:$name')) {
      return DirectNamedTarget(
        DirectNamedTargetKind.builtin,
        'node:$name',
        'node:$name',
      );
    }
    if (value
        case [
          'npm',
          final String name,
          final String? entry,
          final String directory,
          final String version,
        ]
        when typeScriptProjectFormat.nativeNames.admits(name) &&
            version.isNotEmpty) {
      _expect(directory, directory: true);
      _expectEntry(directory, 'package.json');
      if (entry != null) _expectEntry(directory, entry);
      final identity = packages.register(directory, name, version);
      final projection = projectEntryFile(entry);
      return DirectNamedTarget(
        DirectNamedTargetKind.external,
        identity,
        typeScriptProjectFormat.packageKey(name),
        entryFile: projection.file,
        entryFileFailure: projection.failure,
      );
    }
    throw const FormatException('Profile target');
  }
}

final class _PackageSymbols {
  final _prefixes = <String, String>{};

  String register(String directory, String name, String version) {
    final identity = Uri.directory(directory).toString();
    final prefix = 'scip-typescript npm $name $version ';
    if (_prefixes.putIfAbsent(identity, () => prefix) != prefix) {
      throw const FormatException('Conflicting package identity');
    }
    return identity;
  }

  // A module augmentation adds a symbol for the quoted module name next to
  // the original definition. Both must belong to the verified installation.
  bool confirm(Site site, Set<String> symbols) {
    if (site.resolved case DirectNamedTarget(:final identity)) {
      final prefix = _prefixes[identity];
      if (prefix == null || site.indexedTarget != null) return false;
      var modules = 0;
      for (final symbol in symbols) {
        if (!symbol.startsWith(prefix)) return false;
        if (!symbol.endsWith("/`'${site.specifier}'`/") &&
            !symbol.endsWith('/`"${site.specifier}"`/')) {
          modules++;
        }
      }
      return modules == 1;
    }
    return false;
  }
}
