// The context descriptor joins analyzer option parsing with filesystem, YAML and package-config identity.
// ignore_for_file: number-of-external-imports, number-of-imports

import 'dart:convert';
import 'dart:io';

import 'package:analyzer/diagnostic/diagnostic.dart';
import 'package:analyzer/file_system/file_system.dart' as afs;
import 'package:analyzer/source/line_info.dart';
import 'package:analyzer/source/source.dart';
import 'package:analyzer/source/file_source.dart';
// Preserve every operation of the pinned native factory while observing includes.
// ignore: implementation_imports
import 'package:analyzer/src/generated/source.dart';
// SourceFactory's SDK getter remains delegated, including nullability.
// ignore: implementation_imports
import 'package:analyzer/src/generated/sdk.dart';
import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart' as yaml;
import 'package:package_config/package_config_types.dart' as package_config;
// Pinned analyzer internals supply physical context and SDK evidence.
// ignore: implementation_imports
import 'package:analyzer/src/dart/analysis/driver_based_analysis_context.dart';
// Retain the actual first matching native glob until atomic admission.
// ignore: implementation_imports
import 'package:analyzer/src/dart/analysis/context_root.dart';
// Pinned analyzer internals supply physical context and SDK evidence.
// ignore: implementation_imports
import 'package:analyzer/src/analysis_options/analysis_options_parser.dart';
// Match the diagnostic codes and include-warning format of the pinned parser.
// ignore: implementation_imports
import 'package:analyzer/src/diagnostic/diagnostic.dart' as analyzer_codes;

import '../../core/plan/repository_path.dart';
import '../../observations/observations.dart';
import 'project_format.dart';
import 'package_config_shape.dart';
import 'resources.dart';
import 'include_trace.dart';
import 'compatibility.dart';
import 'diagnostic_uri.dart';
import 'diagnostic_yaml.dart';
import '../../observations/physical_paths.dart';

// Publish one canonical descriptor only after every independent admission stage.
// Descriptor, normalization and detached pruning share one admission transaction.
// A wrapper for its short pruning projection would only forward replay facts.
// ignore: halstead-volume, source-lines-of-code
({Map<String, Object?> descriptor, Map<String, DartPruningEvidence> pruned})
describeDartContext(
  DriverBasedAnalysisContext context,
  DartResources resources,
  String sdkVersion,
  ({String root, Iterable<String> paths, Map<String, _NativePruning> pruned})
  admission,
) {
  final options = _replayOptions(context, resources, admission.root);
  final packages = context.contextRoot.packagesFile;
  if (packages == null) {
    throw DartOperationalFailure(
      'DART_PACKAGE_CONFIG_MISSING',
      'Prepared package_config.json is required. '
          'Analyzer selected no package configuration for context '
          '${observedFileUri(context.contextRoot.root.path)}. '
          'Expected: a prepared .dart_tool/package_config.json at the package or '
          'enclosing workspace root; no workspace configuration location is established.',
      const [
        'Prepare dependencies at the package or workspace root outside check, then rerun check.',
      ],
    );
  }
  final config = _preparedPackages(
    resources,
    packages.path,
    sdkVersion,
    admission.root,
  );
  _validateContextMapping(context.contextRoot.root.path, config);
  _validateManifestMappings(context, admission.paths, resources, config);
  String normalize(String path) {
    symlinkHops(path);
    final canonical = File(path).resolveSymbolicLinksSync();
    return repositoryRelativePath(admission.root, canonical) ??
        fileUri(canonical);
  }

  List<String> paths(Iterable<String> values) =>
      values.map(normalize).toSet().toList()..sort(comparePlanText);
  final descriptor = <String, Object?>{
    'excluded_paths': paths(context.contextRoot.excludedPaths),
    'included_paths': paths(context.contextRoot.includedPaths),
    'options_paths': paths(options.paths),
    'package_config_path': normalize(packages.path),
    'root': normalize(context.contextRoot.root.path),
    'sdk_version': sdkVersion,
  };
  return (
    descriptor: descriptor,
    pruned: {
      for (final entry in admission.pruned.entries)
        entry.key: _detachPruning(
          entry.value,
          options.exclusions,
          admission.root,
        ),
    },
  );
}

typedef DartPruningEvidence = ({
  String directory,
  String pattern,
  String? source,
});
typedef _NativePruning = ({String directory, LocatedGlob glob});
typedef _GlobIdentity = ({String parent, String pattern});
typedef _ExcludeOrigin = ({String pattern, String source});
typedef _OptionsReplay = ({
  Set<String> paths,
  Map<_GlobIdentity, Set<_ExcludeOrigin>> exclusions,
});

DartPruningEvidence _detachPruning(
  _NativePruning pruning,
  Map<_GlobIdentity, Set<_ExcludeOrigin>> exclusions,
  String repositoryRoot,
) {
  final glob = pruning.glob;
  final origins =
      exclusions[(parent: glob.parent.path, pattern: glob.glob.pattern)];
  final origin = origins != null && origins.length == 1 ? origins.single : null;
  final source = origin?.source;
  return (
    directory: pruning.directory,
    pattern: origin?.pattern ?? glob.glob.pattern,
    source: source == null
        ? null
        : repositoryRelativePath(repositoryRoot, source) ?? fileUri(source),
  );
}

_OptionsReplay _replayOptions(
  DriverBasedAnalysisContext context,
  DartResources resources,
  String repositoryRoot,
) {
  final options = <String>{};
  final exclusions = <_GlobIdentity, Set<_ExcludeOrigin>>{};
  final root = context.contextRoot;
  for (final file in root.optionsFileMap.keys) {
    final entry = _OptionsEntry(
      resources,
      repositoryRoot,
      root.root,
      context.driver.sourceFactory,
    );
    final replay = entry.run(file);
    options.addAll(replay.paths);
    for (final item in replay.exclusions.entries) {
      exclusions.putIfAbsent(item.key, () => {}).addAll(item.value);
    }
  }
  return (paths: options, exclusions: exclusions);
}

Map<_GlobIdentity, Set<_ExcludeOrigin>> _excludeOrigins(
  AnalysisOptionsParseResult result,
) {
  final origins = <_GlobIdentity, Set<_ExcludeOrigin>>{};
  for (final excluded in result.analysisOptions.excludePatterns2) {
    final components = p.posix.split(excluded.pattern);
    void add() {
      final key = (
        parent: result.file.parent.path,
        pattern: p.posix.joinAll(components),
      );
      origins.putIfAbsent(key, () => {}).add((
        pattern: excluded.pattern,
        source: excluded.declaringFile.path,
      ));
    }

    add();
    if (components.length > 1 && components.last == '**') {
      components.removeLast();
      add();
    }
  }
  return origins;
}

class _IncludeSourceFactory implements SourceFactory {
  SourceFactory? _delegate;
  final DartIncludeTrace trace;
  final Map<String, afs.File> files;
  _IncludeSourceFactory(SourceFactory delegate, this.trace, this.files)
    : _delegate = delegate;

  SourceFactory get delegate =>
      _delegate ?? (throw StateError('Options factory is closed.'));

  void release() => _delegate = null;

  @override
  DartSdk? get dartSdk => delegate.dartSdk;
  @override
  Map<String, afs.Folder>? get packageMap => delegate.packageMap;
  @override
  Source? forUri(String absoluteUri) => delegate.forUri(absoluteUri);
  @override
  Source? forUri2(Uri absoluteUri) => delegate.forUri2(absoluteUri);
  @override
  Uri? pathToUri(String path) => delegate.pathToUri(path);

  @override
  Source? resolveUri(Source containingSource, String containedUri) {
    Source? resolved;
    Object? failure;
    try {
      resolved = delegate.resolveUri(containingSource, containedUri);
      return resolved;
    } on Object catch (error) {
      failure = error;
      rethrow;
    } finally {
      if (resolved is FileSource) {
        final file = resolved.file;
        files.putIfAbsent(file.path, () => file);
      }
      trace.resolved(containingSource.fullName, containedUri, (
        path: resolved is FileSource ? resolved.fullName : null,
        unresolved: resolved == null && failure == null,
        failure: failure,
      ));
    }
  }
}

// One native options transaction owns capture, cached coordinates and release.
// Splitting these methods would distribute its cache and cleanup invariants.
// ignore: coupling-between-object-classes, response-for-class, weighted-methods-per-class, number-of-methods
class _OptionsEntry {
  final DartResources resources;
  final String repositoryRoot;
  final afs.Folder root;
  final trace = DartIncludeTrace();
  // Native results and resolved handles remain entry-local for warning
  // classification. Coordinate projection uses retained content or captured
  // text without another native parse; all entry state is released together.
  final _results = <String, AnalysisOptionsParseResult>{};
  final _files = <String, afs.File>{};
  final _bound = <String>{};
  // Completed results already own their line index. Only captured-only sources
  // need a lazy index shared by all diagnostic ranges until this entry closes.
  final _lineInfos = <String, LineInfo>{};
  late final _IncludeSourceFactory factory;
  AnalysisOptionsParseSession? _session = AnalysisOptionsParseSession();

  _OptionsEntry(
    this.resources,
    this.repositoryRoot,
    this.root,
    SourceFactory sourceFactory,
  ) {
    factory = _IncludeSourceFactory(sourceFactory, trace, _files);
  }

  AnalysisOptionsParseResult parse(String path, {afs.File? file}) {
    final session = _session;
    if (session == null) throw StateError('Options entry is closed.');
    final source = file ?? _files[path];
    if (source == null) throw StateError('Options file was not observed.');
    return _results.putIfAbsent(
      path,
      () => session.parse(
        sourceFactory: factory,
        contextRoot: root,
        file: source,
      ),
    );
  }

  LineInfo? lineInfo(String path) {
    final content = _results[path]?.content;
    if (content != null) return content.lineInfo;
    final text = trace.texts[path];
    if (text == null) return null;
    return _lineInfos.putIfAbsent(path, () => LineInfo.fromContent(text));
  }

  _OptionsReplay run(afs.File file) {
    _files[file.path] = file;
    try {
      return resources.captureReadAttempts(() {
        final result = parse(file.path);
        final paths = _validateEntryOptions(this, result);
        return (paths: paths, exclusions: _excludeOrigins(result));
      }, onTextRead: trace.read).value;
    } on Object catch (error, stack) {
      final failures = earlyFailures(file.path, error);
      if (failures.length == 1) {
        Error.throwWithStackTrace(failures.single, stack);
      }
      if (failures.isNotEmpty) {
        Error.throwWithStackTrace(DartOperationalFailures(failures), stack);
      }
      rethrow;
    } finally {
      trace.clear();
      _results.clear();
      _files.clear();
      _bound.clear();
      _lineInfos.clear();
      _session = null;
      factory.release();
    }
  }

  List<DartOperationalFailure> earlyFailures(String initial, Object error) {
    final failedReads = trace.readFailures.entries.where(
      (item) => identical(item.value, error),
    );
    final failures = <DartOperationalFailure>[];
    for (final read in failedReads) {
      for (final parent in trace.edges.map((edge) => edge.caller).toSet()) {
        bind(parent);
      }
      for (final start in trace.outgoing(initial)) {
        final chain = trace.shortest(start, (edge) => edge.target == read.key);
        if (chain == null || chain.any((edge) => edge.anchor == null)) continue;
        failures.add(_readFailure(chain, error));
      }
    }
    return failures;
  }

  DartOperationalFailure _readFailure(
    List<DartIncludeEdge> chain,
    Object error,
  ) {
    final edge = chain.last;
    final anchor = edge.anchor;
    final lines = lineInfo(edge.caller);
    final absent = error is ConfirmedAbsentInput;
    final detail = absent
        ? 'confirmed absent; ${safeDartFailure(error, 'readAsStringSync')}'
        : safeDartFailure(error, 'readAsStringSync');
    return _optionsFailure(
      repositoryRoot,
      edge.caller,
      (
        code: absent ? 'DART_INCLUDE_NOT_FOUND' : 'DART_OPTIONS_INVALID',
        recoveryHints: absent
            ? null
            : const [
                'Check that the included target is a readable regular UTF-8 file and check access permissions outside check, then rerun check.',
              ],
        message:
            'Dart options include readAsStringSync: $detail. Include chain: ${_includeChain(chain)}.',
      ),
      anchor == null || lines == null
          ? null
          : (lines: lines, offset: anchor.offset, length: anchor.length),
    );
  }

  void bind(String path) {
    if (!_bound.add(path)) return;
    final document = _entryDocument(this, path);
    if (document is! yaml.YamlMap) return;
    final strings = _includeNodes(document);
    for (final edge in trace.outgoing(path)) {
      if (edge.ordinal >= strings.length) continue;
      final node = strings[edge.ordinal];
      if (node.value != edge.uri) continue;
      final span = node.span;
      edge.anchor = (
        offset: span.start.offset,
        length: span.length,
        line: span.start.line + 1,
        column: span.start.column + 1,
      );
    }
  }

  DartIncludeEdge? starting(Diagnostic diagnostic) {
    bind(diagnostic.source.fullName);
    return trace.starting(
      diagnostic.source.fullName,
      diagnostic.offset,
      diagnostic.length,
    );
  }

  List<DartIncludeEdge>? chain(Diagnostic diagnostic, Diagnostic blocking) {
    final start = starting(diagnostic);
    if (start == null) return null;
    final path = trace.shortest(
      start,
      (edge) => edge.target == blocking.source.fullName,
    );
    if (path == null) return null;
    for (final edge in path) {
      bind(edge.caller);
      if (edge.anchor == null) return null;
    }
    return path;
  }

  List<DartIncludeEdge>? cycle(Diagnostic diagnostic) {
    for (final path in trace.edges.map((edge) => edge.caller).toSet()) {
      bind(path);
    }
    final start = starting(diagnostic);
    if (start == null) return null;
    if (diagnostic.diagnosticCode == analyzer_codes.recursiveIncludeFile) {
      return _anchoredIncludeChain(
        trace.shortest(start, (edge) => _cycleMatches(diagnostic, edge)),
      );
    }
    return _nestedCycleChain(trace, diagnostic, start);
  }

  DartOperationalFailure? includeFailure(Diagnostic diagnostic) {
    if (diagnostic.diagnosticCode != analyzer_codes.includeFileNotFound) {
      return null;
    }
    final start = starting(diagnostic);
    if (start == null) return null;
    final chain = trace.shortest(start, (edge) {
      if (!edge.unresolved && !trace.readFailures.containsKey(edge.target)) {
        return false;
      }
      return _missingIncludeMatches(diagnostic, edge, root.path);
    });
    if (chain == null) return null;
    for (final edge in chain) {
      bind(edge.caller);
      if (edge.anchor == null) return null;
    }
    final edge = chain.last;
    final readFailure = trace.readFailures[edge.target];
    if (readFailure != null) return _readFailure(chain, readFailure);
    return _unresolvedIncludeFailure(this, chain);
  }
}

Set<String> _validateEntryOptions(
  _OptionsEntry entry,
  AnalysisOptionsParseResult result,
) {
  final sources = {...entry.trace.texts.keys, ...entry.trace.readFailures.keys};
  _validateOptionsDiagnostics(result, entry);
  for (final source in sources) {
    _validateOptionsCapabilities(
      source,
      entry.resources.getFile(source).readAsStringSync(),
      entry.repositoryRoot,
    );
  }
  return sources;
}

yaml.YamlNode? _entryDocument(_OptionsEntry entry, String path) {
  final content = entry._results[path]?.content;
  if (content != null) return content.yaml;
  final text = entry.trace.texts[path];
  if (text == null) return null;
  // Binding is attempted at most once per path, including malformed documents.
  // Preserve the native failure if a partial transaction has no completed node.
  try {
    return yaml.loadYamlNode(text);
  } on yaml.YamlException {
    return null;
  }
}

List<yaml.YamlNode> _includeNodes(yaml.YamlMap document) {
  final include = document.nodes['include'];
  final nodes = switch (include) {
    yaml.YamlScalar() => [include],
    yaml.YamlList() => include.nodes,
    _ => <yaml.YamlNode>[],
  };
  return nodes.where((node) => node.value is String).toList();
}

bool _cycleMatches(Diagnostic diagnostic, DartIncludeEdge edge) {
  final anchor = edge.anchor;
  if (anchor == null) return false;
  final recursive =
      diagnostic.diagnosticCode == analyzer_codes.recursiveIncludeFile;
  if (recursive && edge.target != diagnostic.source.fullName) return false;
  final expected = Diagnostic.tmp(
    source: diagnostic.source,
    offset: diagnostic.offset,
    length: diagnostic.length,
    diagnosticCode: diagnostic.diagnosticCode,
    arguments: recursive
        ? [edge.uri, edge.caller]
        : [
            edge.caller,
            anchor.offset,
            anchor.offset + anchor.length - 1,
            'The file includes itself recursively.',
          ],
  );
  return expected.message == diagnostic.message;
}

List<DartIncludeEdge>? _nestedCycleChain(
  DartIncludeTrace trace,
  Diagnostic diagnostic,
  DartIncludeEdge start,
) {
  // YAML aliases reuse the same scalar node and span. Keep the first native
  // event for each exact closure query, without collapsing distinct evidence.
  final traversed = <(String, String, String?, DartIncludeAnchor?)>{};
  List<DartIncludeEdge>? best;
  for (final edge in trace.edges) {
    if (!_cycleMatches(diagnostic, edge)) continue;
    if (!traversed.add((edge.caller, edge.uri, edge.target, edge.anchor))) {
      continue;
    }
    final path = trace.shortestCycle(start, edge);
    if (path != null && (best == null || path.length < best.length)) {
      best = path;
    }
  }
  return _anchoredIncludeChain(best);
}

List<DartIncludeEdge>? _anchoredIncludeChain(List<DartIncludeEdge>? path) =>
    path != null && path.every((edge) => edge.anchor != null) ? path : null;

bool _missingIncludeMatches(
  Diagnostic diagnostic,
  DartIncludeEdge edge,
  String root,
) =>
    Diagnostic.tmp(
      source: diagnostic.source,
      offset: diagnostic.offset,
      length: diagnostic.length,
      diagnosticCode: analyzer_codes.includeFileNotFound,
      arguments: [edge.uri, edge.caller, root],
    ).message ==
    diagnostic.message;

DartOperationalFailure? _unresolvedIncludeFailure(
  _OptionsEntry entry,
  List<DartIncludeEdge> chain,
) {
  final edge = chain.last;
  final anchor = edge.anchor;
  final lines = entry.lineInfo(edge.caller);
  if (anchor == null || lines == null) return null;
  return _optionsFailure(
    entry.repositoryRoot,
    edge.caller,
    (
      code: 'DART_INCLUDE_UNRESOLVED',
      recoveryHints: null,
      message:
          'Dart options include [INCLUDE_FILE_NOT_FOUND]: resolveUri returned no source for ${_safeOptionsUri(edge.uri)} from ${Uri.file(edge.caller)}. Include chain: ${_includeChain(chain)}.',
    ),
    (lines: lines, offset: anchor.offset, length: anchor.length),
  );
}

void _validateOptionsDiagnostics(
  AnalysisOptionsParseResult result,
  _OptionsEntry entry,
) {
  // The parse session already owns the YAML and include graph. Cache only the
  // direct causes returned when a reported file is used as the root.
  final directCauses = <String, Map<String, Diagnostic>>{};
  final failures = <DartOperationalFailure>[];
  for (final diagnostic in result.diagnostics) {
    if (_affectsOnlyDiagnosticReporting(diagnostic)) continue;
    final blocking = _optionsCause(entry, diagnostic, directCauses);
    if (_affectsOnlyDiagnosticReporting(blocking)) continue;
    final specific =
        entry.includeFailure(diagnostic) ?? _cycleFailure(entry, diagnostic);
    if (specific != null) {
      failures.add(specific);
      continue;
    }
    failures.add(_optionsDiagnosticFailure(entry, diagnostic, blocking));
  }
  if (failures.length == 1) throw failures.single;
  if (failures.isNotEmpty) throw DartOperationalFailures(failures);
}

Diagnostic _optionsCause(
  _OptionsEntry entry,
  Diagnostic diagnostic,
  Map<String, Map<String, Diagnostic>> directCauses,
) {
  if (diagnostic.diagnosticCode == analyzer_codes.includedFileWarning) {
    return _includedOptionsCause(
          diagnostic.message,
          entry.trace.texts.keys.toSet(),
          (path) => directCauses.putIfAbsent(
            path,
            () => _directOptionsCauses(
              entry
                  .parse(path, file: entry.resources.getFile(path))
                  .diagnostics,
            ),
          ),
        ) ??
        diagnostic;
  }
  if (diagnostic.diagnosticCode == analyzer_codes.includedFileParseError) {
    return _includedParseCause(entry, diagnostic) ?? diagnostic;
  }
  return diagnostic;
}

DartOperationalFailure? _cycleFailure(
  _OptionsEntry entry,
  Diagnostic diagnostic,
) {
  if (diagnostic.diagnosticCode != analyzer_codes.recursiveIncludeFile &&
      diagnostic.diagnosticCode != analyzer_codes.includedFileWarning) {
    return null;
  }
  final chain = entry.cycle(diagnostic);
  if (chain == null) return null;
  final closing = chain.last;
  final anchor = closing.anchor;
  final lines = entry.lineInfo(closing.caller);
  if (anchor == null || lines == null) return null;
  return _optionsFailure(
    entry.repositoryRoot,
    closing.caller,
    (
      code: 'DART_INCLUDE_CYCLE',
      recoveryHints: null,
      message:
          'Dart analysis options ${Uri.file(closing.caller)} [${diagnostic.diagnosticCode.lowerCaseName.toUpperCase()}]: The file includes itself recursively. Include chain: ${_includeChain(chain)}.',
    ),
    (lines: lines, offset: anchor.offset, length: anchor.length),
  );
}

// The analyzer retains only "{reason} in {file}({start}..{end})".
// Match its terminal framing and exact captured sources, never split a path on
// a guessed delimiter or rerun native validation to recover the discarded cause.
// Keep captured-source identity, bounded UTF-16 span and uniqueness proof
// together; splitting this projection would distribute one native boundary.
// ignore: halstead-volume
Diagnostic? _includedParseCause(_OptionsEntry entry, Diagnostic diagnostic) {
  final message = diagnostic.message;
  final range = _includedParseRange(message);
  if (range == null) return null;
  Diagnostic? cause;
  for (
    var separator = message.indexOf(' in ');
    separator >= 0 && separator < range.pathEnd;
    separator = message.indexOf(' in ', separator + 1)
  ) {
    // These are the original UTF-16 framing indices, including for file names
    // containing " in " or parentheses. Only an exact captured name is eligible.
    // ignore: avoid-substring
    final path = message.substring(separator + 4, range.pathEnd);
    final text = entry.trace.texts[path];
    final file = entry._files[path];
    if (text == null || file == null || range.end > text.length) continue;
    if (cause != null) return null;
    // The reason stays private until the existing native-code allowlist renders
    // it. Unknown YAML messages cannot publish arbitrary source token content.
    // ignore: avoid-substring
    final reason = message.substring(0, separator);
    cause = Diagnostic.tmp(
      source: FileSource(file),
      offset: range.start,
      length: range.end - range.start,
      diagnosticCode: analyzer_codes.parseError,
      arguments: [reason],
    );
  }
  return cause;
}

({int pathEnd, int start, int end})? _includedParseRange(String message) {
  final offsets = RegExp(r'\(([0-9]+)\.\.([0-9]+)\)$').firstMatch(message);
  if (offsets == null) return null;
  final start = int.tryParse(offsets[1] ?? '');
  final end = int.tryParse(offsets[2] ?? '');
  if (start == null || end == null || end < start) return null;
  return (pathEnd: offsets.start, start: start, end: end);
}

DartOperationalFailure _optionsDiagnosticFailure(
  _OptionsEntry entry,
  Diagnostic diagnostic,
  Diagnostic blocking,
) {
  final detail = _nativeOptionsDetail(blocking);
  final originalCode = diagnostic.diagnosticCode.lowerCaseName.toUpperCase();
  final wrapper = identical(blocking, diagnostic)
      ? detail
      : 'Dart analysis options ${Uri.file(diagnostic.source.fullName)} [$originalCode]: $detail';
  final chain = identical(blocking, diagnostic)
      ? null
      : entry.chain(diagnostic, blocking);
  if (chain != null) {
    final location = _entryLocation(entry, blocking);
    if (location != null) {
      return _optionsFailure(entry.repositoryRoot, blocking.source.fullName, (
        code: 'DART_OPTIONS_INVALID',
        recoveryHints: null,
        message: '$detail Include chain: ${_includeChain(chain)}.',
      ), location);
    }
  }
  return _optionsFailure(entry.repositoryRoot, diagnostic.source.fullName, (
    code: 'DART_OPTIONS_INVALID',
    recoveryHints: null,
    message: '$wrapper${_fallbackIncludeDetail(entry, diagnostic)}',
  ), _entryLocation(entry, diagnostic));
}

String _nativeOptionsDetail(Diagnostic diagnostic) =>
    'Dart analysis options ${Uri.file(diagnostic.source.fullName)} '
    '[${diagnostic.diagnosticCode.lowerCaseName.toUpperCase()}]: '
    '${_safeOptionsDetail(diagnostic)}';

String _fallbackIncludeDetail(_OptionsEntry entry, Diagnostic diagnostic) {
  if (diagnostic.diagnosticCode != analyzer_codes.includedFileWarning &&
      diagnostic.diagnosticCode != analyzer_codes.includedFileParseError) {
    return '';
  }
  final start = entry.starting(diagnostic);
  if (start == null || start.target == null || start.anchor == null) return '';
  return ' Include chain: ${_includeChain([start])}.';
}

({LineInfo lines, int offset, int length})? _entryLocation(
  _OptionsEntry entry,
  Diagnostic diagnostic,
) {
  final path = diagnostic.source.fullName;
  final text = entry._results[path]?.content?.text ?? entry.trace.texts[path];
  if (text == null ||
      diagnostic.offset < 0 ||
      diagnostic.length < 0 ||
      diagnostic.offset + diagnostic.length > text.length) {
    return null;
  }
  final lines = entry.lineInfo(path);
  if (lines == null) return null;
  return (lines: lines, offset: diagnostic.offset, length: diagnostic.length);
}

String _includeChain(List<DartIncludeEdge> chain) {
  final result = StringBuffer();
  for (final edge in chain) {
    final anchor = edge.anchor;
    result.write(
      '${Uri.file(edge.caller)}:${anchor?.line}:${anchor?.column} --${_safeOptionsUri(edge.uri)}--> ',
    );
  }
  final target = chain.last.target;
  result.write(target == null ? '(unresolved)' : Uri.file(target));
  return result.toString();
}

DartOperationalFailure _optionsFailure(
  String repositoryRoot,
  String source,
  ({String code, String message, List<String>? recoveryHints}) reason,
  ({LineInfo lines, int offset, int length})? location,
) {
  final path = repositoryRelativePath(repositoryRoot, source) ?? source;
  Map<String, Object?>? range;
  if (location != null) {
    Map<String, int> position(int offset) {
      final point = location.lines.getLocation(offset);
      return {'line': point.lineNumber, 'column': point.columnNumber};
    }

    range = {
      'path': path,
      'start': position(location.offset),
      'end': position(location.offset + location.length),
    };
  }
  return DartOperationalFailure(
    reason.code,
    reason.message,
    reason.recoveryHints ??
        switch (reason.code) {
          'DART_INCLUDE_UNRESOLVED' => const [
            'Prepare the referenced package or repair the include URI outside check, then rerun check.',
          ],
          'DART_INCLUDE_NOT_FOUND' => const [
            'Restore the included file or repair its include URI outside check, then rerun check.',
          ],
          'DART_INCLUDE_CYCLE' => const [
            'Remove the recursive include outside check, then rerun check.',
          ],
          _ => const [
            'Repair the reported analysis options or their includes outside check, then rerun check.',
          ],
        },
    path: path,
    sourceRange: range,
  );
}

// Publication only: the native code already decided admission above. The pinned
// formatter discards arguments, so exact framing recovers display operands only.
String _safeOptionsDetail(Diagnostic diagnostic) {
  final message = diagnostic.message;
  return switch (diagnostic.diagnosticCode) {
        analyzer_codes.includeFileNotFound => _missingOptionsInclude(message),
        // Only fixed native names are public; plugin section paths can contain YAML text.
        analyzer_codes.invalidSectionFormat
            when const {
              "Invalid format for the 'analyzer' section.",
              "Invalid format for the 'cannot-ignore' section.",
              "Invalid format for the 'chrome-os-manifest-checks' section.",
              "Invalid format for the 'code-style' section.",
              "Invalid format for the 'enable-experiment' section.",
              "Invalid format for the 'errors' section.",
              "Invalid format for the 'exclude' section.",
              "Invalid format for the 'format' section.",
              "Invalid format for the 'formatter' section.",
              "Invalid format for the 'implicit-casts' section.",
              "Invalid format for the 'implicit-dynamic' section.",
              "Invalid format for the 'language' section.",
              "Invalid format for the 'linter' section.",
              "Invalid format for the 'optional-checks' section.",
              "Invalid format for the 'plugins' section.",
              "Invalid format for the 'plugins/dependency_overrides' section.",
              "Invalid format for the 'propagate-linter-exceptions' section.",
              "Invalid format for the 'strict-casts' section.",
              "Invalid format for the 'strict-inference' section.",
              "Invalid format for the 'strict-raw-types' section.",
              "Invalid format for the 'strong-mode' section.",
            }.contains(message) =>
          message,
        analyzer_codes.parseError => safeYamlSyntaxReason(message),
        analyzer_codes.includedFileParseError => _optionsParseDetail(message),
        analyzer_codes.includedFileWarning => _optionsCycleDetail(message),
        _ => null,
      } ??
      'Check the analysis options and their includes for this native diagnostic.';
}

String? _optionsParseDetail(String message) {
  final match = RegExp(
    r'^Expected node content\.? in ([^\r\n]+)\(([0-9]+)\.\.([0-9]+)\)$',
  ).firstMatch(message);
  if (match == null) return null;
  return 'Expected node content in ${Uri.file(match[1] ?? '')}(${match[2]}..${match[3]}).';
}

String? _optionsCycleDetail(String message) {
  final match = RegExp(
    r'^Warning in the included options file ([^\r\n]+)\(([0-9]+)\.\.(-?[0-9]+)\): The file includes itself recursively\.$',
  ).firstMatch(message);
  if (match == null) return null;
  return 'The file ${Uri.file(match[1] ?? '')} includes itself recursively.';
}

String? _missingOptionsInclude(String message) {
  final match = RegExp(
    r"^The URI '([^'\r\n]*)' included in '([^'\r\n]*)' can't be found when analyzing '([^'\r\n]*)'\.$",
  ).firstMatch(message);
  if ([match?[1], match?[2], match?[3]] case [
    final String operand,
    final String including,
    final String root,
  ]) {
    return "The URI '${_safeOptionsUri(operand)}' included in "
        "'${Uri.file(including)}' can't be found when analyzing '${Uri.file(root)}'.";
  }
  return null;
}

String _safeOptionsUri(String operand) => safeDiagnosticUri(operand);

Map<String, Diagnostic> _directOptionsCauses(List<Diagnostic> diagnostics) {
  final causes = <String, Diagnostic>{};
  for (final diagnostic in diagnostics) {
    if (diagnostic.diagnosticCode == analyzer_codes.includedFileWarning) {
      continue;
    }
    final message = _includedWarningMessage(diagnostic);
    // A blocking cause takes precedence if two codes render the same message.
    if (_affectsOnlyDiagnosticReporting(diagnostic)) {
      causes.putIfAbsent(message, () => diagnostic);
    } else {
      causes[message] = diagnostic;
    }
  }
  return causes;
}

bool _affectsOnlyDiagnosticReporting(Diagnostic diagnostic) =>
    diagnostic.diagnosticCode == analyzer_codes.undefinedLint ||
    // Unknown names in analyzer.errors and cannot-ignore only affect reporting.
    diagnostic.diagnosticCode == analyzer_codes.unrecognizedErrorCode;

final _includedWarningPrefix = analyzer_codes.includedFileWarning.problemMessage
    .split('{0}')
    .first;
final _includedWarningOffsets = RegExp(r'\([0-9]+\.\.-?[0-9]+\): ');

Diagnostic? _includedOptionsCause(
  String message,
  Set<String> sources,
  Map<String, Diagnostic> Function(String) directCausesFor,
) {
  if (!message.startsWith(_includedWarningPrefix)) return null;
  Diagnostic? cause;
  final pathStart = _includedWarningPrefix.length;
  for (final offsets in _includedWarningOffsets.allMatches(
    message,
    pathStart,
  )) {
    // File names may contain the delimiter. These indices are UTF-16 boundaries
    // of the ASCII framing found by the matcher, even for non-ASCII file names.
    // ignore: avoid-substring
    final path = message.substring(pathStart, offsets.start);
    if (!sources.contains(path)) continue;
    final match = directCausesFor(path)[message];
    if (match == null) continue;
    if (cause != null) return null;
    cause = match;
  }
  return cause;
}

// The pinned Analyzer discards the original code when it wraps a diagnostic.
// Only an exact native rewrap establishes the cause, including its source span.
String _includedWarningMessage(Diagnostic cause) => Diagnostic.tmp(
  source: cause.source,
  offset: 0,
  length: 0,
  diagnosticCode: analyzer_codes.includedFileWarning,
  arguments: [
    cause.source.fullName,
    cause.offset,
    cause.offset + cause.length - 1,
    cause.message,
  ],
).message;

// One synchronous input validation owns its single YAML parse, original guard
// order and positioned failure projection; splitting would scatter that transaction.
// ignore: halstead-volume
void _validateOptionsCapabilities(
  String source,
  String contents,
  String repositoryRoot,
) {
  final document = yaml.loadYamlNode(contents, sourceUrl: File(source).uri);
  if (document.value == null) return;
  DartOperationalFailure failure(String reason, yaml.YamlNode node) =>
      _optionsFailure(
        repositoryRoot,
        source,
        (code: 'DART_OPTIONS_INVALID', recoveryHints: null, message: reason),
        (
          lines: LineInfo.fromContent(contents),
          offset: node.span.start.offset,
          length: node.span.length,
        ),
      );
  if (document is! yaml.YamlMap) {
    throw failure(
      'Dart analysis options ${Uri.file(source)} must be a mapping.',
      document,
    );
  }
  final Map<Object?, Object?> content = document;
  switch (content['include']) {
    case null || String():
    case final List<Object?> includes
        when includes.every((uri) => uri is String):
      break;
    default:
      throw failure(
        'Dart analysis options ${Uri.file(source)} has an invalid include; '
        'expected a URI or a list of URIs.',
        document.nodes['include'] ?? document,
      );
  }
  final unsupported = _unsupportedOptions(document);
  if (unsupported != null) {
    throw failure(
      '${unsupported.reason} in ${Uri.file(source)}.',
      unsupported.node,
    );
  }
}

({yaml.YamlNode node, String reason})? _unsupportedOptions(
  yaml.YamlMap document,
) {
  final analyzerNode = document.nodes['analyzer'];
  final plugins = document.nodes['plugins'];
  final configuredPlugins = plugins?.value != null
      ? plugins
      : analyzerNode is yaml.YamlMap
      ? analyzerNode.nodes['plugins']
      : null;
  if (configuredPlugins != null && configuredPlugins.value != null) {
    return (
      node: configuredPlugins,
      reason: 'Plugin-dependent Dart analysis is unsupported',
    );
  }
  if (analyzerNode is yaml.YamlMap) {
    final flags = analyzerNode.nodes['enable-experiment'];
    if (flags is yaml.YamlList && flags.isNotEmpty) {
      return (
        node: flags,
        reason: 'Experimental Dart analysis flags are unsupported',
      );
    }
  }
  return null;
}

typedef _PreparedPackages = ({
  String path,
  String repositoryRoot,
  List<Object?> entries,
});

// Exact fixed messages from the pinned parser and its validators exclude input
// values. Named-field, URI and conflict messages can expose names, URIs or maps.
const _packageConfigReasons = {
  'Missing configVersion entry': 'missing configVersion entry',
  'Missing packages list': 'missing packages list',
  'Missing name entry': 'missing name entry',
  'Missing rootUri entry': 'missing rootUri entry',
  'value is not a JSON object': 'document is not a JSON object',
  'configVersion is not a JSON int': 'configVersion is not a JSON integer',
  'packages is not a JSON array': 'packages is not a JSON array',
  'package entry is not a JSON object': 'package entry is not a JSON object',
  'name is not a JSON string': 'name is not a JSON string',
  'rootUri is not a JSON string': 'rootUri is not a JSON string',
  'packageUri is not a JSON string': 'packageUri is not a JSON string',
  'languageVersion is not a JSON string':
      'languageVersion is not a JSON string',
  'Not a valid package name': 'invalid package name',
  'Must not be a package URI': 'rootUri must not use the package scheme',
  'The package URI root is not below the package root':
      'packageUri resolves outside the package root',
  'Missing number': 'languageVersion is missing a number',
  'Number too large':
      'languageVersion contains a number exceeding the supported integer range',
  'Leading zero not allowed': 'languageVersion contains a leading zero',
  "Missing '.'": 'languageVersion is missing the version separator',
  'Unexpected trailing character':
      'languageVersion contains an unexpected trailing character',
};

// The selected config's format and every package language version are admitted
// from the same observed bytes before any context or manifest mapping can use it.
// ignore: halstead-volume, source-lines-of-code, cyclomatic-complexity
_PreparedPackages _preparedPackages(
  DartResources resources,
  String configPath,
  String sdkVersion,
  String repositoryRoot,
) {
  final contents = resources.getFile(configPath).readAsStringSync();
  const versionFailure =
      'Invalid prepared package configuration: configVersion must be 2.';
  try {
    package_config.PackageConfig.parseString(contents, File(configPath).uri);
  } on package_config.PackageConfigVersionException catch (_, stack) {
    Error.throwWithStackTrace(
      _packageConfigFailure(repositoryRoot, configPath, versionFailure),
      stack,
    );
  } on FormatException catch (error, stack) {
    final offset = error.source == contents ? error.offset : null;
    Error.throwWithStackTrace(
      _packageConfigFailure(
        repositoryRoot,
        configPath,
        offset == null
            ? 'Invalid prepared package configuration: '
                  '${_packageConfigReasons[error.message] ?? 'unsupported document structure or values'}.'
            : 'Invalid package configuration JSON.',
        source: offset == null ? null : (contents: contents, offset: offset),
      ),
      stack,
    );
  }
  final config = version2PackageConfigMap(jsonDecode(contents));
  if (config == null) {
    throw _packageConfigFailure(repositoryRoot, configPath, versionFailure);
  }
  final entries = packageConfigEntries(config);
  if (entries == null) {
    throw _packageConfigFailure(
      repositoryRoot,
      configPath,
      'Declared context lacks a prepared package mapping.',
    );
  }
  for (final entry in entries) {
    final version = entry is Map<Object?, Object?>
        ? entry['languageVersion']
        : null;
    final match = version is String
        ? RegExp(r'^(2|3)\.([0-9]+)$').firstMatch(version)
        : null;
    if (match == null ||
        !supportsDartLanguageVersion(
          int.parse(match[1] as String),
          int.parse(match[2] as String),
          sdkVersion,
        )) {
      throw _packageConfigFailure(
        repositoryRoot,
        configPath,
        'Unsupported prepared package language version${match == null ? '' : ' $version'}; '
        'selected SDK $sdkVersion; supported: $dartSdkSupportDescription.',
      );
    }
  }
  return (path: configPath, repositoryRoot: repositoryRoot, entries: entries);
}

// Positions are used only when the decoder supplies an offset in this text.
DartOperationalFailure _packageConfigFailure(
  String repositoryRoot,
  String configPath,
  String reason, {
  ({String contents, int offset})? source,
}) {
  final path = repositoryRelativePath(repositoryRoot, configPath) ?? configPath;
  Map<String, Object?>? range;
  if (source != null &&
      source.offset >= 0 &&
      source.offset <= source.contents.length) {
    final contents = source.contents;
    final offset = source.offset;
    final lines = LineInfo.fromContent(contents);
    Map<String, int> position(int index) {
      // Parser offsets and public columns count UTF-16 code units, not graphemes.
      final point = lines.getLocation(index);
      return {'line': point.lineNumber, 'column': point.columnNumber};
    }

    range = {
      'path': path,
      'start': position(offset),
      'end': position(offset == contents.length ? offset : offset + 1),
    };
  }
  return DartOperationalFailure(
    'DART_PACKAGE_CONFIG_INVALID',
    reason,
    const [
      'Repair the selected package configuration and prepare dependencies at the package or workspace root outside check, then rerun check.',
    ],
    path: path,
    sourceRange: range,
  );
}

void _validateContextMapping(String contextRoot, _PreparedPackages config) {
  if (!config.entries.any((entry) {
    if (entry is! Map<Object?, Object?> || entry['rootUri'] is! String) {
      return false;
    }
    final uri = File(config.path).uri.resolve(entry['rootUri'] as String);
    if (uri.scheme != 'file') return false;
    final root = p.normalize(uri.toFilePath());
    return root == contextRoot || p.isWithin(root, contextRoot);
  })) {
    throw _packageConfigFailure(
      config.repositoryRoot,
      config.path,
      'Declared context lacks a prepared package mapping.',
    );
  }
}

// The ancestor walk shares one checked-folder set across declared and analyzed
// paths, stops at the selected context root, and validates the first manifest.
// ignore: halstead-volume
void _validateManifestMappings(
  DriverBasedAnalysisContext context,
  Iterable<String> admittedPaths,
  DartResources resources,
  _PreparedPackages config,
) {
  final checkedFolders = <String>{};
  for (final path in [
    ...context.contextRoot.includedPaths,
    ...admittedPaths.map(p.dirname),
  ]) {
    var folder = path;
    while (checkedFolders.add(folder)) {
      final manifest = resources.getFile(
        p.join(folder, dartProjectFormat.mainManifestBasename),
      );
      if (manifest.exists) {
        final pubspec = yaml.loadYaml(
          resources.readTextInput(manifest.path, packageMain: true).text,
        );
        final name = pubspec is Map<Object?, Object?> ? pubspec['name'] : null;
        if (name is! String ||
            !_matchesManifest(name, folder, resources, config)) {
          throw _packageConfigFailure(
            config.repositoryRoot,
            config.path,
            'Package manifest disagrees with the selected prepared mapping. '
            'Manifest: ${observedFileUri(manifest.path)}.',
          );
        }
        break;
      }
      if (folder == context.contextRoot.root.path) break;
      final parent = p.dirname(folder);
      if (parent == folder) break;
      folder = parent;
    }
  }
}

bool _matchesManifest(
  String name,
  String folder,
  DartResources resources,
  _PreparedPackages config,
) => config.entries.any((entry) {
  if (entry is! Map<Object?, Object?> ||
      entry['name'] != name ||
      entry['rootUri'] is! String) {
    return false;
  }
  final uri = File(config.path).uri.resolve(entry['rootUri'] as String);
  return uri.scheme == 'file' &&
      resources
              .getFolder(p.normalize(uri.toFilePath()))
              .resolveSymbolicLinksSync()
              .path ==
          resources.getFolder(folder).resolveSymbolicLinksSync().path;
});

typedef _DirectoryRoute = ({bool included, _NativePruning? pruned});
typedef DartInventoryLimits = ({
  void Function(String) onPruned,
  void Function() checkBudget,
});
typedef _InventoryConsumer = ({
  bool Function(String) wantsFile,
  void Function(String) onFile,
  DartInventoryLimits? limits,
});

/// One walk of an original context, including proved file-glob exclusions.
class DartContextInventory {
  final DriverBasedAnalysisContext _context;
  late final _routes = _DartDirectoryRoutes(_context);

  DartContextInventory(this._context);

  bool get _hasGlobs => _context.contextRoot.excludedGlobs.isNotEmpty;

  ({List<String> members, Map<String, _NativePruning> pruned}) collect(
    DartResources resources,
    Map<String, String> paths,
  ) {
    final observed = <String>{};
    walk(
      resources,
      onFile: observed.add,
      wantsFile: (path) => _hasGlobs && paths.containsKey(path),
    );
    final members = <String>[];
    final pruned = <String, _NativePruning>{};
    for (final MapEntry(key: absolute, value: file) in paths.entries) {
      final pruning = _hasGlobs ? _routes.prunedDirectory(absolute) : null;
      if (pruning != null) {
        pruned[file] = pruning;
      } else if (_hasGlobs
          ? observed.contains(absolute)
          : _context.contextRoot.isAnalyzed(absolute)) {
        members.add(absolute);
      }
    }
    return (members: members, pruned: pruned);
  }

  void walk(
    DartResources resources, {
    required bool Function(String) wantsFile,
    required void Function(String) onFile,
    DartInventoryLimits? limits,
  }) {
    void nativeWalk() {
      for (final path in _context.contextRoot.analyzedFiles()) {
        limits?.checkBudget();
        if (wantsFile(path) &&
            (!_hasGlobs || _routes.prunedDirectory(path) == null)) {
          onFile(path);
        }
      }
    }

    if (!_hasGlobs) {
      nativeWalk();
      return;
    }
    resources.observeDirectoryListings(
      (inventory, children) => _visitContextListing(
        _routes,
        (wantsFile: wantsFile, onFile: onFile, limits: limits),
        inventory,
        children,
      ),
      nativeWalk,
    );
  }
}

class _DartDirectoryRoutes {
  final DriverBasedAnalysisContext _context;
  final _routes = <String, _DirectoryRoute>{};
  late final _root = _context.contextRoot;
  late final _anchors = _root.included
      .whereType<afs.Folder>()
      .map((folder) => folder.path)
      .toSet();

  _DartDirectoryRoutes(this._context);

  _NativePruning? prunedDirectory(String file) => route(p.dirname(file)).pruned;

  bool canRecover(String path) =>
      !p.basename(path).startsWith('.') &&
      !_structurallyExcluded(path) &&
      _matches(path) &&
      !_root.isAnalyzed(path);

  _DirectoryRoute route(String directory) {
    final previous = _routes[directory];
    if (previous != null) return previous;
    return _routes[directory] = _computeRoute(directory);
  }

  _DirectoryRoute _computeRoute(String directory) {
    if (_anchors.contains(directory) && _root.isAnalyzed(directory)) {
      return (included: true, pruned: null);
    }
    if (p.basename(directory).startsWith('.') ||
        !_anchors.any((anchor) => p.isWithin(anchor, directory)) ||
        _structurallyExcluded(directory)) {
      return (included: false, pruned: null);
    }
    final parent = route(p.dirname(directory));
    if (!parent.included || parent.pruned != null) return parent;
    // The locator prunes strict child folders even when analyzedFiles ignores
    // a glob that also matches its explicitly included starting folder.
    final glob = _matchingGlob(directory);
    return (
      included: true,
      pruned: glob == null ? null : (directory: directory, glob: glob),
    );
  }

  bool _matches(String path) => _matchingGlob(path) != null;

  LocatedGlob? _matchingGlob(String path) {
    for (final glob in _root.excludedGlobs) {
      if (glob.matches(path)) return glob;
    }
    return null;
  }

  bool _structurallyExcluded(String path) => _root.excludedPaths.any(
    (excluded) => excluded == path || p.isWithin(excluded, path),
  );
}

void _visitContextListing(
  _DartDirectoryRoutes routes,
  _InventoryConsumer consumer,
  ObservationInventory inventory,
  List<afs.Resource> children,
) {
  final route = routes.route(inventory.native);
  if (!route.included || route.pruned != null) return;
  final expected = _excludedContextEntries(routes, consumer, inventory);
  for (final child in children) {
    consumer.limits?.checkBudget();
    final kind = expected.remove(child.path);
    if (kind == 'file' && child is afs.File) {
      consumer.onFile(child.path);
    } else if (kind != null ||
        _unexpectedContextFile(routes, consumer, child)) {
      _inconsistentContextListing(child.path);
    }
  }
  if (expected.isNotEmpty) _inconsistentContextListing(inventory.native);
}

bool _unexpectedContextFile(
  _DartDirectoryRoutes routes,
  _InventoryConsumer consumer,
  afs.Resource child,
) =>
    child is afs.File &&
    consumer.wantsFile(child.path) &&
    routes.canRecover(child.path);

Map<String, String> _excludedContextEntries(
  _DartDirectoryRoutes routes,
  _InventoryConsumer consumer,
  ObservationInventory inventory,
) {
  final entries = <String, String>{};
  final limits = consumer.limits;
  for (final entry in inventory.entries) {
    limits?.checkBudget();
    final path = p.join(inventory.native, entry.name);
    if (entry.kind == 'directory') {
      if (limits != null && routes.route(path).pruned?.directory == path) {
        limits.onPruned(path);
      }
    } else if (consumer.wantsFile(path) && routes.canRecover(path)) {
      entries[path] = entry.kind;
    }
  }
  return entries;
}

Never _inconsistentContextListing(String path) =>
    // Analyzer's native walk catches its own FileSystemException.
    throw DartDiagnosticFailure(
      'Analyzer directory entries disagree at $path.',
    );
