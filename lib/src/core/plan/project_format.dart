import 'package:path/path.dart' as p;

import 'repository_path.dart';

/// Finite, case-closed ASCII grammar for original native dependency names.
/// Captured sets cannot be changed by the caller after admission.
final class NativeNameAlphabet {
  final Set<String> starters;
  final Set<String> continuations;

  /// A scoped name has two independently admitted components, @scope/name.
  final bool allowsScopes;

  NativeNameAlphabet({
    required Iterable<String> starters,
    required Iterable<String> continuations,
    this.allowsScopes = false,
  }) : starters = Set.unmodifiable(starters),
       continuations = Set.unmodifiable(continuations) {
    if (this.starters.isEmpty ||
        this.continuations.isEmpty ||
        !this.starters.every(_isStarter) ||
        !this.continuations.every(_isContinuation) ||
        !this.continuations.containsAll(this.starters) ||
        !_caseClosed(this.starters) ||
        !_caseClosed(this.continuations)) {
      throw ArgumentError(
        'Expected a nonempty case-closed ASCII name alphabet.',
      );
    }
  }

  bool admits(Object? value) =>
      value is String && (admitsComponent(value) || _admitsScopedName(value));

  bool admitsComponent(String value) =>
      value.isNotEmpty &&
      starters.contains(value[0]) &&
      value.split('').skip(1).every(continuations.contains);

  bool admitsContinuation(String value) =>
      value.split('').every(continuations.contains);

  static bool _isStarter(String value) {
    if (value.length != 1) return false;
    final unit = value.codeUnitAt(0);
    return unit == 95 ||
        unit == 45 ||
        unit >= 48 && unit <= 57 ||
        unit >= 65 && unit <= 90 ||
        unit >= 97 && unit <= 122;
  }

  static bool _isContinuation(String value) =>
      value == '.' || _isStarter(value);

  static bool _caseClosed(Set<String> values) => values.every(
    (value) =>
        values.contains(value.toLowerCase()) &&
        values.contains(value.toUpperCase()),
  );
}

/// A scope ends at a component boundary. Its returned spelling includes
/// the separator so consumers can apply it directly to a local name.
extension NativeNamePaths on NativeNameAlphabet {
  static const _marker = '@';

  bool _admitsScopedName(String value) {
    if (!allowsScopes || !value.startsWith(_marker)) return false;
    final parts = value.split('/');
    return parts.length == 2 &&
        _isScope(parts.first) &&
        admitsComponent(parts.last);
  }

  bool _isScope(String value) => scopeAfter(value, '') != null;

  String? scopeAfter(String segment, String prefix) {
    final part = trailingScope(segment);
    return part != null && part.prefix == prefix ? part.scope : null;
  }

  String uriHead(String path) {
    final segments = path.split('/');
    return _isScope(segments.first)
        ? segments.take(2).join('/')
        : segments.first;
  }

  /// A literal template prefix may itself contain the marker.
  ({String prefix, String scope})? trailingScope(String segment) {
    if (!allowsScopes || !segment.contains(_marker)) return null;
    final parts = segment.split(_marker);
    final component = parts.removeLast();
    if (!admitsComponent(component)) return null;
    return (prefix: parts.join(_marker), scope: '$_marker$component/');
  }

  String? scopeExample(String before, String? wanted) {
    if (!allowsScopes) return null;
    final prefix = '$before$_marker';
    final start = wanted != null && wanted.startsWith(prefix)
        ? wanted.replaceFirst(prefix, '')
        : '';
    final value = start.isEmpty ? starters.first : start;
    return admitsComponent(value) ? '$_marker$value/' : null;
  }
}

/// Selects whether an explicit named URI head constrains a specifier.
enum SpecifierComparison { literal, uriHead }

/// Closed detached use vocabulary. The immutable spelling map is authoritative;
/// its derived key set only indexes membership within this captured value.
final class UseCatalog {
  final Map<String, String> specifierKeys;
  final bool lowercaseSpecifiers;
  late final Set<String> _keys = Set.unmodifiable(specifierKeys.values);

  UseCatalog(
    Map<String, String> specifierKeys, {
    this.lowercaseSpecifiers = false,
  }) : specifierKeys = Map.unmodifiable(specifierKeys);

  bool admitsKey(String key) => _keys.contains(key);

  String? keyFor(String specifier) =>
      specifierKeys[lowercaseSpecifiers ? specifier.toLowerCase() : specifier];
}

/// Captured analyzed-project vocabulary; this value grants no acquisition.
final class ProjectFormat {
  final String adapterId;
  final String adapterLabel;
  final Set<String> sourceExtensions;
  final String mainManifestBasename;

  /// Required explicit repository file supplied by this project dialect.
  final String? configField;

  /// Multiple effective contexts jointly describe one project's source.
  final bool allowsMultipleContextsPerSource;

  /// Boolean structure setting compiled into an active acquisition option.
  final String? structureOption;

  /// Ordered section IDs mapped to whether required native names are permitted.
  final Map<String, bool> declarationSections;
  final NativeNameAlphabet nativeNames;
  final String packageNamespace;
  final Set<String> useNamespaces;
  final SpecifierComparison specifierComparison;
  final Map<String, UseCatalog> useCatalogs;
  final RegExp? _policyUseSelector;
  final RegExp? _policyPackageSelector;

  // Capture and validate the bounded vocabulary atomically; partially admitted configuration must never escape.
  // Namespace catalogs participate in the same atomic detached capture.
  // Optional config-field claims share that admission, including reserved keys.
  // ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code
  ProjectFormat({
    required this.adapterId,
    required this.adapterLabel,
    required Iterable<String> sourceExtensions,
    required this.mainManifestBasename,
    required Map<String, bool> declarationSections,
    required this.nativeNames,
    required this.packageNamespace,
    required Iterable<String> additionalUseNamespaces,
    required this.specifierComparison,
    Map<String, UseCatalog> useCatalogs = const {},
    String? policyUseSelectorPattern,
    String? policyPackageSelectorPattern,
    this.structureOption,
    this.configField,
    this.allowsMultipleContextsPerSource = false,
  }) : sourceExtensions = Set.unmodifiable(sourceExtensions),
       useCatalogs = Map.unmodifiable(useCatalogs),
       declarationSections = Map.unmodifiable(declarationSections),
       _policyUseSelector = policyUseSelectorPattern == null
           ? null
           : RegExp(policyUseSelectorPattern, unicode: true),
       _policyPackageSelector = policyPackageSelectorPattern == null
           ? null
           : RegExp(policyPackageSelectorPattern, unicode: true),
       useNamespaces = Set.unmodifiable([
         packageNamespace,
         ...additionalUseNamespaces,
       ]) {
    final token = RegExp(r'^[a-z][a-z0-9_]*$');
    final configKey = configField;
    if (!token.hasMatch(adapterId) ||
        adapterLabel.isEmpty ||
        (configKey != null &&
            (!token.hasMatch(configKey) ||
                const {
                  'id',
                  'adapter',
                  'package_roots',
                }.contains(configKey))) ||
        !token.hasMatch(packageNamespace) ||
        !useNamespaces.every(token.hasMatch) ||
        !this.useCatalogs.entries.every(
          (entry) =>
              entry.key != packageNamespace &&
              useNamespaces.contains(entry.key) &&
              entry.value.specifierKeys.entries.every(
                (spelling) =>
                    spelling.key.isNotEmpty &&
                    spelling.value.startsWith('${entry.key}:') &&
                    spelling.value.length > entry.key.length + 1,
              ),
        ) ||
        !this.declarationSections.keys.every(
          (id) =>
              token.hasMatch(id) &&
              !const {'project', 'root', 'owner'}.contains(id),
        ) ||
        this.sourceExtensions.isEmpty ||
        !this.sourceExtensions.every(RegExp(r'^\.[a-z][a-z0-9]*$').hasMatch)) {
      throw ArgumentError('Expected bounded exact project-format tokens.');
    }
    try {
      if (mainManifestBasename.contains('/') ||
          mainManifestBasename.contains(r'\') ||
          normalizeRepositoryPath(mainManifestBasename, file: true) !=
              mainManifestBasename) {
        throw const FormatException(
          'Expected an exact portable MAIN basename.',
        );
      }
    } on FormatException catch (error, stack) {
      Error.throwWithStackTrace(ArgumentError(error.message), stack);
    }
  }

  String packageKey(String name) => '$packageNamespace:$name';

  bool admitsUseSelector(Object? value) {
    if (value is! String) return false;
    final pattern = _policyUseSelector;
    if (pattern != null) return pattern.hasMatch(value);
    final parts = value.split(':');
    if (parts.length != 2) return false;
    final catalog = useCatalogs[parts.first];
    if (catalog != null) return catalog.admitsKey(value);
    return useNamespaces.contains(parts.first) &&
        nativeNames.admits(parts.last);
  }

  /// Compare only an explicit named URI head. Keep the original literal for
  /// entry rules and leave physical origin to inspection.
  bool admitsUseSpecifier(String selector, Object? value) {
    if (value is! String || value.isEmpty) return false;
    final catalog = useCatalogs[selector.split(':').first];
    if (catalog != null) return catalog.keyFor(value) == selector;
    if (specifierComparison == SpecifierComparison.literal) return true;
    if (!value.contains(':') ||
        !useNamespaces.contains(value.split(':').first.toLowerCase())) {
      return true;
    }
    final uri = Uri.tryParse(value);
    return uri != null &&
        !uri.hasAuthority &&
        '${uri.scheme}:${nativeNames.uriHead(uri.path)}' == selector;
  }

  /// An explicit policy dialect binding selects its projected entry grammar.
  /// Without that binding, alternate formats retain their native vocabulary.
  bool admitsPackageSelector(Object? value) {
    if (value is! String) return false;
    final pattern = _policyPackageSelector;
    if (pattern != null) return pattern.hasMatch(value);
    final parts = value.split(':');
    return parts.length == 2 &&
        parts.first == packageNamespace &&
        nativeNames.admits(parts.last);
  }

  bool isSourcePath(String path) =>
      sourceExtensions.contains(sourcePathExtension(path));

  /// Possibility in an incomplete domain, never actual file admission.
  bool sourceSuffixMayMatch(String suffix) => sourceExtensions.any(
    (extension) => suffix.endsWith(extension) || extension.endsWith(suffix),
  );
}

/// Case-sensitive final extension shared by source recognition and eligibility.
String sourcePathExtension(String path) => p.extension(path);

/// Immutable descriptor-only input; no project acquisition is retained here.
final class ProjectFormats {
  final Map<String, ProjectFormat> byAdapter;

  factory ProjectFormats(Iterable<ProjectFormat> formats) {
    final byAdapter = <String, ProjectFormat>{};
    for (final format in formats) {
      if (byAdapter.containsKey(format.adapterId)) {
        throw ArgumentError.value(
          format.adapterId,
          'formats',
          'Duplicate descriptor ID.',
        );
      }
      byAdapter[format.adapterId] = format;
    }
    return ProjectFormats._(Map.unmodifiable(byAdapter));
  }
  ProjectFormats._(this.byAdapter);
}
