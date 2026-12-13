// The context descriptor joins analyzer option parsing with filesystem, YAML and package-config identity.
// ignore_for_file: number-of-external-imports, number-of-imports

import 'dart:convert';
import 'dart:io';

import 'package:analyzer/diagnostic/diagnostic.dart';
import 'package:analyzer/file_system/file_system.dart' as afs;
import 'package:analyzer/source/line_info.dart';
import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart' as yaml;
import 'package:package_config/package_config_types.dart' as package_config;
// Pinned analyzer internals supply physical context and SDK evidence.
// ignore: implementation_imports
import 'package:analyzer/src/dart/analysis/driver_based_analysis_context.dart';
// Pinned analyzer internals supply physical context and SDK evidence.
// ignore: implementation_imports
import 'package:analyzer/src/analysis_options/analysis_options_parser.dart';
// Match the diagnostic codes and include-warning format of the pinned parser.
// ignore: implementation_imports
import 'package:analyzer/src/diagnostic/diagnostic.dart' as analyzer_codes;

import '../plan/repository_path.dart';
import 'observations.dart';
import 'dart_project_format.dart';
import 'dart_package_config_shape.dart';
import 'dart_resources.dart';
import 'dart_compatibility.dart';
import 'physical_paths.dart';

// Publish one canonical descriptor only after every independent admission stage.
// Keep its path normalization and complete public field projection together.
// ignore: halstead-volume
Map<String, Object?> describeDartContext(
  DriverBasedAnalysisContext context,
  DartResources resources,
  String sdkVersion,
  ({String root, Iterable<String> paths}) admission,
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
  return {
    'excluded_paths': paths(context.contextRoot.excludedPaths),
    'included_paths': paths(context.contextRoot.includedPaths),
    'options_paths': paths(options),
    'package_config_path': normalize(packages.path),
    'root': normalize(context.contextRoot.root.path),
    'sdk_version': sdkVersion,
  };
}

Set<String> _replayOptions(
  DriverBasedAnalysisContext context,
  DartResources resources,
  String repositoryRoot,
) {
  final options = <String>{};
  final root = context.contextRoot;
  for (final file in root.optionsFileMap.keys) {
    final session = AnalysisOptionsParseSession();
    final sourceFactory = context.driver.sourceFactory;
    AnalysisOptionsParseResult parse(afs.File source) => session.parse(
      sourceFactory: sourceFactory,
      contextRoot: root.root,
      file: source,
    );
    final capture = resources.captureReadAttempts(() => parse(file));
    final sources = capture.paths.toSet();
    _validateOptionsDiagnostics(
      capture.value,
      sources,
      (path) => parse(resources.getFile(path)).diagnostics,
      repositoryRoot,
    );
    options.addAll(sources);
    for (final source in sources) {
      _validateOptionsCapabilities(
        source,
        resources.getFile(source).readAsStringSync(),
        repositoryRoot,
      );
    }
  }
  return options;
}

void _validateOptionsDiagnostics(
  AnalysisOptionsParseResult result,
  Set<String> sources,
  List<Diagnostic> Function(String) diagnosticsFor,
  String repositoryRoot,
) {
  // The parse session already owns the YAML and include graph. Cache only the
  // direct causes returned when a reported file is used as the root.
  final directCauses = <String, Map<String, Diagnostic>>{};
  final failures = <DartOperationalFailure>[];
  for (final diagnostic in result.diagnostics) {
    if (_affectsOnlyDiagnosticReporting(diagnostic)) continue;
    var blocking = diagnostic;
    if (diagnostic.diagnosticCode == analyzer_codes.includedFileWarning) {
      final cause = _includedOptionsCause(diagnostic.message, sources, (path) {
        return directCauses.putIfAbsent(
          path,
          () => _directOptionsCauses(diagnosticsFor(path)),
        );
      });
      if (cause != null && _affectsOnlyDiagnosticReporting(cause)) continue;
      blocking = cause ?? diagnostic;
    }
    failures.add(
      _optionsDiagnosticFailure(repositoryRoot, result, diagnostic, blocking),
    );
  }
  if (failures.length == 1) throw failures.single;
  if (failures.isNotEmpty) throw DartOperationalFailures(failures);
}

DartOperationalFailure _optionsDiagnosticFailure(
  String repositoryRoot,
  AnalysisOptionsParseResult result,
  Diagnostic diagnostic,
  Diagnostic blocking,
) {
  final code = blocking.diagnosticCode.lowerCaseName.toUpperCase();
  final detail =
      'Dart analysis options ${Uri.file(blocking.source.fullName)} [$code]: '
      '${_safeOptionsDetail(blocking)}';
  final originalCode = diagnostic.diagnosticCode.lowerCaseName.toUpperCase();
  final content = result.content;
  return _optionsFailure(
    repositoryRoot,
    diagnostic.source.fullName,
    identical(blocking, diagnostic)
        ? detail
        : 'Dart analysis options ${Uri.file(diagnostic.source.fullName)} [$originalCode]: $detail',
    content == null ||
            diagnostic.source.fullName != result.file.path ||
            diagnostic.offset < 0 ||
            diagnostic.length < 0 ||
            diagnostic.offset + diagnostic.length > content.text.length
        ? null
        : (
            lines: content.lineInfo,
            offset: diagnostic.offset,
            length: diagnostic.length,
          ),
  );
}

DartOperationalFailure _optionsFailure(
  String repositoryRoot,
  String source,
  String reason,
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
    'DART_OPTIONS_INVALID',
    reason,
    const [
      'Repair the reported analysis options or their includes outside check, then rerun check.',
    ],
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
        analyzer_codes.invalidSectionFormat
            when message == "Invalid format for the 'exclude' section." ||
                message == "Invalid format for the 'language' section." =>
          message,
        analyzer_codes.parseError when message == 'Expected node content.' =>
          message,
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

String _safeOptionsUri(String operand) {
  if (operand.length > 4096 || RegExp(r'[\x00-\x20\x7f]').hasMatch(operand)) {
    return '(unavailable URI)';
  }
  final uri = Uri.tryParse(operand);
  if (uri == null ||
      !{'', 'file', 'package', 'http', 'https'}.contains(uri.scheme)) {
    return '(unavailable URI)';
  }
  return Uri(
    scheme: uri.scheme.isEmpty ? null : uri.scheme,
    host: uri.hasAuthority ? uri.host : null,
    port: uri.hasPort ? uri.port : null,
    path: uri.path,
  ).toString();
}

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
      _optionsFailure(repositoryRoot, source, reason, (
        lines: LineInfo.fromContent(contents),
        offset: node.span.start.offset,
        length: node.span.length,
      ));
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
  try {
    package_config.PackageConfig.parseString(contents, File(configPath).uri);
  } on FormatException catch (error, stack) {
    final offset = error.source == contents ? error.offset : null;
    Error.throwWithStackTrace(
      _packageConfigFailure(
        repositoryRoot,
        configPath,
        offset == null
            ? 'Invalid prepared package configuration: unsupported document structure or values.'
            : 'Invalid package configuration JSON.',
        source: offset == null ? null : (contents: contents, offset: offset),
      ),
      stack,
    );
  }
  final config = version2PackageConfigMap(jsonDecode(contents));
  if (config == null) {
    throw _packageConfigFailure(
      repositoryRoot,
      configPath,
      'Prepared package config version 2 is required.',
    );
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
    Map<String, int> position(int index) {
      // Parser offsets and public columns count UTF-16 code units, not graphemes.
      // ignore: avoid-substring
      final lines = contents.substring(0, index).split(RegExp(r'\r\n|\r|\n'));
      return {'line': lines.length, 'column': lines.last.length + 1};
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

typedef _DirectoryRoute = ({bool included, String? pruned});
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

  ({List<String> members, Map<String, String> pruned}) collect(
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
    final pruned = <String, String>{};
    for (final MapEntry(key: absolute, value: file) in paths.entries) {
      final directory = _hasGlobs ? _routes.prunedDirectory(absolute) : null;
      if (directory != null) {
        pruned[file] = directory;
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

  String? prunedDirectory(String file) => route(p.dirname(file)).pruned;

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
    return (included: true, pruned: _matches(directory) ? directory : null);
  }

  bool _matches(String path) =>
      _root.excludedGlobs.any((glob) => glob.matches(path));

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
      if (limits != null && routes.route(path).pruned == path) {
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
