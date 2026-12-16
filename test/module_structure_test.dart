// Pinned AST spelling and keyword checks plus YAML identity share this suite owner.
// ignore_for_file: number-of-external-imports

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

// These checks protect implementation ownership, not a public embedding API.
// The admitted graph is checked against one owning policy in the normal suite.
void main() {
  _admissionTests();
  _policyTests();
  _capabilityTests();
  _localGraphTests();
  _reachabilityTests();
  test('production graph obeys the closed role and capability policy', () {
    final graph = readProductionGraph(Directory.current);
    expect(productionFailures(graph), isEmpty);
    expect(
      graph.edges['lib/src/cli/cli.dart'],
      contains('lib/src/inspection/dart_adapter.dart'),
    );
  });
}

class ProductionGraph {
  const ProductionGraph(this.edges);
  final Map<String, Set<String>> edges;
}

// Root admission, complete inventory and immutable graph publication form one scan.
// ignore: halstead-volume
ProductionGraph readProductionGraph(
  Directory checkout, {
  SourceAccess access = const SourceAccess(),
}) {
  for (final name in ['lib', 'bin']) {
    final FileSystemEntityType kind;
    try {
      kind = access.kind(p.join(checkout.path, name));
    } on FileSystemException catch (error, stack) {
      Error.throwWithStackTrace(
        _AdmissionFailure('root', name, '$error'),
        stack,
      );
    }
    if (kind != FileSystemEntityType.directory) {
      throw _AdmissionFailure('root', name, 'expected ordinary directory');
    }
  }
  final packageName = _packageName(checkout, access);
  final files = <File>[];
  for (final name in ['lib', 'bin']) {
    _inventory(Directory(p.join(checkout.path, name)), checkout, files, access);
  }
  final names = files.map((file) => _sourceName(file.path, checkout)).toSet();
  if (!names.contains('bin/archway.dart')) {
    throw _AdmissionFailure(
      'entrypoint',
      'bin/archway.dart',
      'missing fixed executable source',
    );
  }
  return ProductionGraph(
    Map.unmodifiable({
      for (final file in files)
        _sourceName(file.path, checkout): Set<String>.unmodifiable(
          _sourceEdges(file, checkout, names, packageName, access),
        ),
    }),
  );
}

String _sourceName(String path, Directory checkout) =>
    p.relative(path, from: checkout.path).split(p.separator).join('/');

// Parsing owns declaration admission, never import resolution or compilation.
// Keep each namespace arm under the same AST admission and lexical target check.
// ignore: number-of-parameters, halstead-volume
Set<String> _sourceEdges(
  File file,
  Directory checkout,
  Set<String> names,
  String packageName,
  SourceAccess access,
) {
  final name = _sourceName(file.path, checkout);
  final String content;
  try {
    content = access.read(file.path);
  } on FileSystemException catch (error, stack) {
    Error.throwWithStackTrace(
      _AdmissionFailure('source-read', name, '$error'),
      stack,
    );
  }
  final parsed = parseString(content: content, throwIfDiagnostics: false);
  if (parsed.errors.isNotEmpty) {
    throw _AdmissionFailure('syntax', name, '${parsed.errors}');
  }
  final edges = <String>{};
  for (final directive in parsed.unit.directives) {
    if (directive is PartDirective || directive is PartOfDirective) {
      throw _AdmissionFailure(
        'part',
        name,
        'production sources must be independent libraries',
      );
    }
    if (directive is! NamespaceDirective) continue;
    for (final uri in [
      directive.uri,
      ...directive.configurations.map((c) => c.uri),
    ]) {
      edges.add(
        _target(_exactUri(uri, content, name), name, names, packageName),
      );
    }
  }
  return edges;
}

String? _owner(String name) {
  if (name == 'bin/archway.dart') return 'executable';
  for (final owner in ['cli', 'inspection', 'bootstrap', 'plan', 'io']) {
    if (name.startsWith('lib/src/$owner/')) return owner;
  }
  return null;
}

void checkProductionDirections(Map<String, Set<String>> imports) {
  final failures = _directionFailures(imports);
  if (failures.isNotEmpty) throw StateError(failures.first);
}

List<String> _directionFailures(Map<String, Set<String>> imports) {
  final failures = <String>[];
  for (final entry in imports.entries) {
    final owner = _owner(entry.key);
    final allowed = switch (owner) {
      'cli' => {'cli', 'plan', 'inspection', 'bootstrap', 'io'},
      'inspection' => {'inspection', 'plan', 'io'},
      'bootstrap' => {'bootstrap', 'io'},
      'plan' => {'plan'},
      'io' => {'io'},
      _ => <String>{},
    };
    for (final target in entry.value.where(imports.containsKey)) {
      final permitted = owner == 'executable'
          ? target == 'lib/src/cli/cli.dart'
          : allowed.contains(_owner(target));
      if (!permitted) {
        failures.add('direction: ${entry.key} -> $target');
      }
    }
  }
  return failures;
}

// This is the sole external-entry authority. Roles are exact lib/src-relative
// source identities, not directory grants or dependency-package permissions.
const _externalGrants = <String, Set<String>>{
  'dart:collection': {'inspection/project_evidence.dart'},
  'dart:async': {
    'bin/archway.dart',
    'bootstrap/bootstrap.dart',
    'plan/policy_loader.dart',
    'inspection/dart_adapter.dart',
    'inspection/inspection.dart',
    'inspection/observations.dart',
    'inspection/runtime_process.dart',
  },
  'dart:convert': {
    'cli/cli_output.dart',
    'cli/explorer_dictionary.dart',
    'plan/policy_admission.dart',
    'io/file_output.dart',
    'inspection/dart_adapter.dart',
    'inspection/dart_context.dart',
    'inspection/dart_flutter.dart',
    'inspection/dart_git.dart',
    'inspection/dart_packages.dart',
    'inspection/dart_resources.dart',
    'inspection/dart_runtime.dart',
    'inspection/input_observation.dart',
    'inspection/observations.dart',
    'inspection/observed_inputs.dart',
    'inspection/report.dart',
    'inspection/code_dependency_cycles.dart',
    'inspection/dependency_reachability.dart',
  },
  'dart:typed_data': {
    'inspection/dart_resources.dart',
    'inspection/runtime_process.dart',
  },
  'dart:io': {
    'bin/archway.dart',
    'cli/cli.dart',
    'cli/cli_output.dart',
    'cli/export_file.dart',
    'cli/explorer_dictionary.dart',
    'bootstrap/bootstrap.dart',
    'plan/policy_loader.dart',
    'io/file_output.dart',
    'io/physical_paths.dart',
    'inspection/inspection.dart',
    'inspection/corpus.dart',
    'inspection/observations.dart',
    'inspection/observed_inputs.dart',
    'inspection/physical_paths.dart',
    'inspection/dart_context.dart',
    'inspection/dart_directives.dart',
    'inspection/dart_flutter.dart',
    'inspection/dart_packages.dart',
    'inspection/dart_parts.dart',
    'inspection/dart_resources.dart',
    'inspection/dart_runtime.dart',
    'inspection/dart_target_resolver.dart',
    'inspection/runtime_process.dart',
  },
  'package:path/path.dart': {
    'plan/project_format.dart',
    'inspection/dart_declarations.dart',
    'bootstrap/bootstrap.dart',
    'cli/export_file.dart',
    'io/physical_paths.dart',
    'inspection/inspection.dart',
    'inspection/corpus.dart',
    'inspection/dart_adapter.dart',
    'inspection/dart_context.dart',
    'inspection/dart_directives.dart',
    'inspection/dart_flutter.dart',
    'inspection/dart_git.dart',
    'inspection/dart_packages.dart',
    'inspection/dart_resources.dart',
    'inspection/dart_runtime.dart',
    'inspection/dart_target_resolver.dart',
    'inspection/observations.dart',
    'inspection/observed_inputs.dart',
    'inspection/physical_paths.dart',
    'inspection/project_evidence.dart',
    'inspection/runtime_process.dart',
  },
  'package:crypto/crypto.dart': {
    'plan/policy_loader.dart',
    'inspection/dart_adapter.dart',
    'inspection/dart_resources.dart',
    'inspection/observations.dart',
  },
  'package:unorm_dart/unorm_dart.dart': {
    'plan/repository_path.dart',
    'inspection/corpus.dart',
    'inspection/physical_paths.dart',
    'inspection/dart_directives.dart',
    'inspection/dart_target_resolver.dart',
  },
  'package:yaml/yaml.dart': {
    'plan/policy_yaml.dart',
    'inspection/dart_context.dart',
    'inspection/dart_provenance_inputs.dart',
  },
  'package:yaml/src/parser.dart': {'plan/policy_yaml.dart'},
  'package:yaml/src/event.dart': {'plan/policy_yaml.dart'},
  'package:package_config/package_config_types.dart': {
    'inspection/dart_context.dart',
  },
  'package:pub_semver/pub_semver.dart': {
    'inspection/dart_compatibility.dart',
    'inspection/dart_packages.dart',
  },
};
const _analyzerRoles = {
  'inspection/dart_adapter.dart',
  'inspection/dart_compatibility.dart',
  'inspection/dart_context.dart',
  'inspection/dart_directives.dart',
  'inspection/dart_flutter.dart',
  'inspection/dart_packages.dart',
  'inspection/dart_parts.dart',
  'inspection/dart_resources.dart',
  'inspection/dart_target_resolver.dart',
};
const _adapter = 'lib/src/inspection/dart_adapter.dart';

String _role(String name) =>
    name.startsWith('lib/src/') ? name.replaceFirst('lib/src/', '') : name;

bool _analyzer(String name) => name.startsWith('package:analyzer/');

Set<String> _adapterClosure(Map<String, Set<String>> edges) {
  final seen = <String>{};
  final pending = [if (edges.containsKey(_adapter)) _adapter];
  while (pending.isNotEmpty) {
    final name = pending.removeLast();
    if (!seen.add(name)) continue;
    for (final target in edges[name]!) {
      if (edges.containsKey(target) && !seen.contains(target)) {
        pending.add(target);
      }
    }
  }
  return seen.where((name) => _owner(name) == 'inspection').toSet();
}

const _requiredSeams = {
  'plan/plan.dart',
  'plan/policy_loader.dart',
  'plan/policy_yaml.dart',
  'plan/policy_schema.dart',
  'plan/policy_definition.dart',
  'plan/repository_path.dart',
  'inspection/assessment.dart',
  'inspection/corpus.dart',
  'inspection/input_observation.dart',
  'inspection/dart_runtime.dart',
  'inspection/dart_context.dart',
  'inspection/dart_directives.dart',
  'cli/invocation.dart',
  'cli/cli_output.dart',
  'cli/mermaid.dart',
};

bool _dartSource(String name, Set<String> rooted) =>
    rooted.contains(name) || name.startsWith('lib/src/inspection/dart_');

bool _callback(String source, String target, Set<String> rooted) {
  // The independent cycle rule owns self-loops.
  if (source == target) return false;
  return (_owner(source) == 'cli' && target == 'lib/src/cli/cli.dart') ||
      (_owner(source) == 'inspection' &&
          target == 'lib/src/inspection/inspection.dart') ||
      (_owner(source) == 'plan' &&
          target == 'lib/src/plan/policy_loader.dart') ||
      (_dartSource(source, rooted) && target == _adapter);
}

// Leaf-first Kahn ordering accounts for every node, including disconnected ones.
// Each local edge enters/removes one pending dependency; no source-root restarts.
// Keep the queue/count invariant together rather than hide phases behind helpers.
// ignore: cyclomatic-complexity, halstead-volume
List<String>? _acyclicOrder(Map<String, Set<String>> edges) {
  final remaining = {for (final source in edges.keys) source: 0};
  final parents = {for (final source in edges.keys) source: <String>[]};
  for (final entry in edges.entries) {
    for (final target in entry.value.where(edges.containsKey)) {
      remaining[entry.key] = remaining[entry.key]! + 1;
      parents[target]!.add(entry.key);
    }
  }
  final pending = [
    for (final entry in remaining.entries)
      if (entry.value == 0) entry.key,
  ];
  final order = <String>[];
  while (pending.isNotEmpty) {
    final target = pending.removeLast();
    order.add(target);
    for (final source in parents[target]!) {
      remaining[source] = remaining[source]! - 1;
      if (remaining[source] == 0) pending.add(source);
    }
  }
  return order.length == edges.length ? order : null;
}

// A fixed set of responsibility/entry families bounds each node's summary.
// Witnesses retain actual canonical targets; no per-source transitive traversal
// or unbounded descendant set is needed, including disconnected Dart sources.
enum _Reach {
  yaml,
  io,
  analyzer,
  loader,
  query,
  assessment,
  report,
  filesystem,
  corpus,
  observations,
  inputLedger,
  physicalPaths,
  adapter,
  context,
  compatibility,
  directives,
  flutter,
  packages,
  packageConfigShape,
  provenanceInputs,
  parts,
  resources,
  resolver,
  runtime,
  process,
  nativeFormat,
  native,
}

// One closed classification owns the canonical reach-family spelling. Splitting
// these alternatives would scatter that authority without adding a responsibility.
// ignore: cyclomatic-complexity, halstead-volume
_Reach? _targetFamily(String target) {
  if (target == 'dart:io') return _Reach.io;
  if (_analyzer(target)) return _Reach.analyzer;
  if (target.startsWith('package:yaml/')) return _Reach.yaml;
  return switch (_role(target)) {
    'plan/policy_loader.dart' || 'plan/policy_admission.dart' => _Reach.loader,
    'plan/plan.dart' || 'plan/direct_dependency_rules.dart' => _Reach.query,
    'inspection/assessment.dart' => _Reach.assessment,
    'inspection/code_dependency_cycles.dart' => _Reach.assessment,
    'inspection/code_file_dependencies.dart' => _Reach.assessment,
    'inspection/dependency_reachability.dart' => _Reach.assessment,
    'inspection/forbidden_paths.dart' => _Reach.assessment,
    'inspection/required_files.dart' => _Reach.assessment,
    'inspection/report.dart' => _Reach.report,
    'io/file_output.dart' || 'io/physical_paths.dart' => _Reach.filesystem,
    'inspection/corpus.dart' => _Reach.corpus,
    'inspection/observations.dart' => _Reach.observations,
    'inspection/observed_inputs.dart' => _Reach.inputLedger,
    'inspection/physical_paths.dart' => _Reach.physicalPaths,
    'inspection/dart_project_format.dart' => _Reach.nativeFormat,
    'inspection/dart_adapter.dart' => _Reach.adapter,
    'inspection/dart_context.dart' => _Reach.context,
    'inspection/dart_compatibility.dart' => _Reach.compatibility,
    'inspection/dart_directives.dart' => _Reach.directives,
    'inspection/dart_flutter.dart' => _Reach.flutter,
    'inspection/dart_packages.dart' => _Reach.packages,
    'inspection/dart_package_config_shape.dart' => _Reach.packageConfigShape,
    'inspection/dart_provenance_inputs.dart' => _Reach.provenanceInputs,
    'inspection/dart_parts.dart' => _Reach.parts,
    'inspection/dart_resources.dart' => _Reach.resources,
    'inspection/dart_target_resolver.dart' => _Reach.resolver,
    'inspection/dart_runtime.dart' => _Reach.runtime,
    'inspection/runtime_process.dart' => _Reach.process,
    _ => target.startsWith('lib/src/inspection/dart_') ? _Reach.native : null,
  };
}

const _assessmentAcquisition = {
  _Reach.yaml,
  _Reach.io,
  _Reach.analyzer,
  _Reach.loader,
  _Reach.filesystem,
  _Reach.corpus,
  _Reach.observations,
  _Reach.inputLedger,
  _Reach.physicalPaths,
  _Reach.adapter,
  _Reach.context,
  _Reach.compatibility,
  _Reach.directives,
  _Reach.flutter,
  _Reach.packages,
  _Reach.packageConfigShape,
  _Reach.provenanceInputs,
  _Reach.parts,
  _Reach.resources,
  _Reach.resolver,
  _Reach.runtime,
  _Reach.process,
  _Reach.nativeFormat,
  _Reach.native,
};
const _dartEvaluation = {
  _Reach.inputLedger,
  _Reach.loader,
  _Reach.query,
  _Reach.assessment,
  _Reach.report,
};

List<String> _reachFailures(
  Map<String, Set<String>> edges,
  List<String> order,
  Set<String> rooted,
) {
  final summaries = <String, Map<_Reach, String>>{};
  final failures = <String>[];
  for (final source in order) {
    final reachable = <_Reach, String>{};
    for (final target in edges[source]!) {
      final family = _targetFamily(target);
      if (family != null) reachable.putIfAbsent(family, () => target);
      final descendants = summaries[target];
      if (descendants != null) {
        for (final entry in descendants.entries) {
          reachable.putIfAbsent(entry.key, () => entry.value);
        }
      }
    }
    summaries[source] = reachable;
    for (final entry in reachable.entries) {
      final family = entry.key;
      final witness = '$source -> ${entry.value}';
      for (final restriction in _reachRestrictions(source, family, rooted)) {
        failures.add('$restriction: $witness');
      }
    }
  }
  return failures;
}

// These five restrictions apply independently; retain every applicable verdict
// while keeping their finite reachability policy in one place.
// Keep independent finite reachability restrictions in one policy so mediated paths retain every applicable verdict.
// ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code
Iterable<String> _reachRestrictions(
  String source,
  _Reach family,
  Set<String> rooted,
) sync* {
  if ((_owner(source) == 'plan' ||
          _owner(source) == 'cli' && source != 'lib/src/cli/cli.dart' ||
          _owner(source) == 'inspection' &&
              !source.split('/').last.startsWith('dart_')) &&
      const {
        _Reach.adapter,
        _Reach.context,
        _Reach.compatibility,
        _Reach.directives,
        _Reach.flutter,
        _Reach.packages,
        _Reach.packageConfigShape,
        _Reach.provenanceInputs,
        _Reach.parts,
        _Reach.resources,
        _Reach.resolver,
        _Reach.runtime,
        _Reach.nativeFormat,
        _Reach.native,
        _Reach.analyzer,
      }.contains(family)) {
    yield 'common-direction';
  }
  if (source == 'lib/src/plan/plan.dart' && family == _Reach.yaml) {
    yield 'plan-query';
  }
  if (_targetFamily(source) == _Reach.assessment &&
      _assessmentAcquisition.contains(family)) {
    yield 'assessment';
  }
  if (_dartSource(source, rooted) && _dartEvaluation.contains(family)) {
    yield 'dart-direction';
  }
  if (source == 'lib/src/inspection/dart_context.dart' &&
      (family == _Reach.runtime || family == _Reach.process)) {
    yield 'context-preparation';
  }
  if (source == 'lib/src/inspection/runtime_process.dart' &&
      family == _Reach.analyzer) {
    yield 'process-analyzer';
  }
}

List<String> productionFailures(ProductionGraph graph) {
  final edges = graph.edges;
  final directions = _directionFailures(edges);
  if (directions.isNotEmpty) return directions;
  final rooted = _adapterClosure(edges);
  final failures = <String>[
    for (final role in _requiredSeams)
      if (!edges.containsKey('lib/src/$role')) 'seam: lib/src/$role',
  ];
  failures.addAll(_directFailures(edges, rooted));
  final order = _acyclicOrder(edges);
  if (order == null) failures.add('cycle: production namespace graph');
  if (failures.isEmpty && order != null) {
    failures.addAll(_reachFailures(edges, order, rooted));
  }
  return failures;
}

List<String> _directFailures(
  Map<String, Set<String>> edges,
  Set<String> rooted,
) {
  final failures = <String>[];
  for (final entry in edges.entries) {
    for (final target in entry.value.where(edges.containsKey)) {
      if (_callback(entry.key, target, rooted)) {
        failures.add('callback: ${entry.key} -> $target');
      }
    }
    for (final target in entry.value.where(
      (target) => !edges.containsKey(target),
    )) {
      final allowed = _capabilityAllowed(entry.key, target, rooted);
      if (!allowed) failures.add('capability: ${entry.key} -> $target');
    }
  }
  return failures;
}

bool _capabilityAllowed(String source, String target, Set<String> rooted) {
  final role = _role(source);
  return _owner(source) != null &&
      (_analyzer(target)
          ? _analyzerRoles.contains(role) && rooted.contains(source)
          : (_externalGrants[target]?.contains(role) ?? false));
}

class _AdmissionFailure extends StateError {
  _AdmissionFailure(this.stage, this.path, String detail)
    : super('$stage: $path: $detail');
  final String stage;
  final String path;
}

void _inventory(
  Directory directory,
  Directory checkout,
  List<File> files,
  SourceAccess access,
) {
  for (final entry in access.entries(directory.path)) {
    final name = _sourceName(entry.path, checkout);
    final FileSystemEntityType kind;
    try {
      kind = access.kind(entry.path);
    } on FileSystemException catch (error, stack) {
      Error.throwWithStackTrace(
        _AdmissionFailure('native-kind', name, '$error'),
        stack,
      );
    }
    if (kind == FileSystemEntityType.notFound) {
      throw _AdmissionFailure('native-kind', name, 'unavailable native kind');
    }
    if (kind == FileSystemEntityType.link) {
      throw _AdmissionFailure('inventory', name, 'lexical link');
    }
    if (kind == FileSystemEntityType.directory) {
      _inventory(Directory(entry.path), checkout, files, access);
    } else if (entry.path.endsWith('.dart')) {
      if (kind != FileSystemEntityType.file) {
        throw _AdmissionFailure(
          'native-kind',
          name,
          'expected regular Dart file',
        );
      }
      files.add(File(entry.path));
    }
  }
}

// The same native operations own ordinary discovery and bounded fixture probes.
class SourceAccess {
  const SourceAccess();
  FileSystemEntityType kind(String path) =>
      FileSystemEntity.typeSync(path, followLinks: false);
  List<FileSystemEntity> entries(String path) =>
      Directory(path).listSync(followLinks: false);
  String read(String path) => File(path).readAsStringSync();
}

// All spelling exclusions precede family and target classification.
// ignore: cyclomatic-complexity, halstead-volume
String _exactUri(StringLiteral literal, String content, String source) {
  Never refuse() => throw _AdmissionFailure(
    'uri',
    source,
    'noncanonical namespace URI: $literal',
  );
  final value = literal.stringValue;
  if (literal is! SimpleStringLiteral || value == null || literal.isSynthetic) {
    refuse();
  }
  // Analyzer source offsets index UTF-16 code units, not grapheme clusters.
  // ignore: avoid-substring
  final raw = content.substring(literal.contentsOffset, literal.contentsEnd);
  if (raw != value ||
      value.isEmpty ||
      RegExp(r'[\\%?#\s]').hasMatch(value) ||
      value.startsWith('/')) {
    refuse();
  }
  if (value.startsWith('dart:')) {
    if (!RegExp(r'^dart:[a-z_][a-z0-9_]*$').hasMatch(value)) refuse();
    return value;
  }
  final path = value.startsWith('package:')
      ? value.replaceFirst('package:', '')
      : value;
  final segments = path.split('/');
  if (segments.any((segment) => segment.isEmpty || segment.contains(':'))) {
    refuse();
  }
  if (value.startsWith('package:')) {
    if (segments.length < 2 ||
        !RegExp(r'^[a-z_][a-z0-9_]*$').hasMatch(segments.first) ||
        segments.any((segment) => segment == '.' || segment == '..')) {
      refuse();
    }
  }
  return value;
}

// Preserve relative traversal intent before canonical inventory lookup.
// ignore: cyclomatic-complexity, halstead-volume
String _target(
  String uri,
  String source,
  Set<String> names,
  String packageName,
) {
  if (uri.startsWith('dart:')) return uri;
  if (uri.startsWith('package:') && !uri.startsWith('package:$packageName/')) {
    return uri;
  }
  final String target;
  if (uri.startsWith('package:')) {
    target = uri.replaceFirst('package:$packageName/', 'lib/');
  } else {
    final segments = uri.split('/');
    if (segments.last == '.' || segments.last == '..') {
      throw _AdmissionFailure('target', source, 'directory intent: $uri');
    }
    final path = p.posix.dirname(source).split('/');
    for (final segment in segments) {
      if (segment == '.') continue;
      if (segment == '..') {
        if (path.isEmpty) {
          throw _AdmissionFailure('target', source, 'checkout escape: $uri');
        }
        path.removeLast();
      } else {
        path.add(segment);
      }
    }
    target = path.join('/');
  }
  if (!names.contains(target)) {
    throw _AdmissionFailure(
      'target',
      source,
      'not an exact inventoried source: $uri -> $target',
    );
  }
  return target;
}

String _packageName(Directory checkout, SourceAccess access) {
  final path = p.join(checkout.path, 'pubspec.yaml');
  final FileSystemEntityType kind;
  try {
    kind = access.kind(path);
  } on FileSystemException catch (error, stack) {
    Error.throwWithStackTrace(
      _AdmissionFailure('manifest-kind', 'pubspec.yaml', '$error'),
      stack,
    );
  }
  if (kind != FileSystemEntityType.file) {
    throw _AdmissionFailure(
      'manifest-kind',
      'pubspec.yaml',
      'expected ordinary manifest file',
    );
  }
  final String content;
  try {
    content = access.read(path);
  } on FileSystemException catch (error, stack) {
    Error.throwWithStackTrace(
      _AdmissionFailure('manifest-read', 'pubspec.yaml', '$error'),
      stack,
    );
  }
  return _manifestName(content);
}

String _manifestName(String content) {
  final Object? yaml;
  try {
    yaml = loadYaml(content);
  } on YamlException catch (error, stack) {
    Error.throwWithStackTrace(
      _AdmissionFailure('manifest-name', 'pubspec.yaml', '$error'),
      stack,
    );
  }
  final name = yaml is YamlMap ? yaml['name'] : null;
  if (name is! String ||
      !RegExp(r'^[a-z_][a-z0-9_]*$').hasMatch(name) ||
      (Keyword.keywords[name]?.isReservedWord ?? false)) {
    throw _AdmissionFailure(
      'manifest-name',
      'pubspec.yaml',
      'invalid package name',
    );
  }
  return name;
}

Directory _temporaryCheckout() {
  final root = Directory.systemTemp.createTempSync('archway-source-admission-');
  addTearDown(() => root.deleteSync(recursive: true));
  _write(root, 'pubspec.yaml', 'name: archway\n');
  return root;
}

// Quarantined U1 evidence: ordinary temporary trees, no shipping-source fixtures.
Directory _fixture() {
  final root = _temporaryCheckout();
  _write(root, 'bin/archway.dart', "import '../lib/src/cli/cli.dart';");
  _write(root, 'lib/src/cli/cli.dart', "import '../plan/plan.dart';");
  _write(root, 'lib/src/plan/plan.dart', 'class Plan {}');
  return root;
}

void _write(Directory root, String name, String source) {
  final file = File(p.join(root.path, name));
  file.parent.createSync(recursive: true);
  file.writeAsStringSync(source);
}

// Contract U1 pairs each refusal with its ordinary native/AST control in this owner.
// DCM aggregates these independently named native/AST admission cases. Each
// callback retains its own fixture and complete positive/negative controls.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index
void _admissionTests() {
  test('native kinds precede suffix and listed class without omission', () {
    final root = _fixture();
    _write(
      root,
      'lib/container.dart/inside.dart',
      "import '../src/cli/cli.dart';",
    );
    _write(root, 'lib/plain/inside.dart', 'class Ordinary {}');
    _write(root, 'ignored/not-production.dart', 'import ;');
    _write(root, 'lib/ordinary.log', 'import ;');
    final access = _ObservedAccess();
    final control = readProductionGraph(root, access: access);
    expect(
      control.edges.keys,
      unorderedEquals([
        'bin/archway.dart',
        'lib/src/cli/cli.dart',
        'lib/src/plan/plan.dart',
        'lib/container.dart/inside.dart',
        'lib/plain/inside.dart',
      ]),
    );
    expect(
      access.reads.map(
        (path) => p.relative(path, from: root.path).replaceAll('\\', '/'),
      ),
      unorderedEquals(['pubspec.yaml', ...control.edges.keys]),
    );
    expect(
      () => checkProductionDirections(control.edges),
      throwsA(
        isA<StateError>().having(
          (error) => error.message,
          'nested edge is governed',
          'direction: lib/container.dart/inside.dart -> lib/src/cli/cli.dart',
        ),
      ),
    );
    for (final name in ['lib/plain', 'lib/src/plan/plan.dart']) {
      for (final missing in [true, false]) {
        for (final unhinted in [false, true]) {
          final unavailable = _UnavailableKind(
            p.normalize(p.join(root.path, name)),
            missing: missing,
            unhinted: unhinted,
          );
          expect(
            () => readProductionGraph(root, access: unavailable),
            _refuses('native-kind', name),
            reason: '$name missing=$missing unhinted=$unhinted',
          );
          expect(unavailable.reads, [p.join(root.path, 'pubspec.yaml')]);
          expect(
            unavailable.listedDirectories,
            isNot(contains(unavailable.unavailablePath)),
            reason:
                '$name must not be listed; missing=$missing unhinted=$unhinted',
          );
        }
      }
    }
  });
  test(
    'native Dart FIFO is rejected before any source open',
    () async {
      final root = _fixture();
      final fifo = p.join(root.path, 'lib/blocked.dart');
      final healthyAccess = _ObservedAccess();
      final healthy = readProductionGraph(root, access: healthyAccess);
      checkProductionDirections(healthy.edges);
      final created = await Process.run('mkfifo', [fifo]);
      expect(created.exitCode, 0, reason: '${created.stderr}');
      expect(
        FileSystemEntity.typeSync(fifo, followLinks: false),
        FileSystemEntityType.pipe,
      );
      final result = await _boundedGate(root);
      expect(result['exit'], 1);
      expect(result['stderr'], contains('native-kind: lib/blocked.dart:'));
      expect(
        (jsonDecode(result['stdout']! as String)
            as Map<String, Object?>)['reads'],
        [p.join(root.path, 'pubspec.yaml')],
      );
      File(fifo).deleteSync();
      final harmless = p.join(root.path, 'lib/harmless.log');
      final paired = await Process.run('mkfifo', [harmless]);
      expect(paired.exitCode, 0, reason: '${paired.stderr}');
      expect(
        FileSystemEntity.typeSync(harmless, followLinks: false),
        FileSystemEntityType.pipe,
      );
      final admitted = await _boundedGate(root);
      expect(admitted['exit'], 0, reason: '${admitted["stderr"]}');
      final decoded =
          jsonDecode(admitted['stdout']! as String) as Map<String, Object?>;
      expect(decoded['sources'], unorderedEquals(healthy.edges.keys));
      expect(decoded['reads'], unorderedEquals(healthyAccess.reads));
      expect(decoded['reads'], isNot(contains(harmless)));
    },
    timeout: const Timeout(Duration(minutes: 2)),
    skip: Platform.isWindows ? 'Requires a POSIX FIFO and mkfifo.' : false,
  );
  test('each import and export default first and later arm is independently governed', () {
    for (final directive in ['import', 'export']) {
      final root = _fixture();
      const name = 'lib/src/plan/plan.dart';
      for (final leaf in ['first.dart', 'second.dart', 'third.dart']) {
        _write(root, 'lib/src/plan/$leaf', 'class Leaf {}');
      }
      final allowed = ['first.dart', 'second.dart', 'third.dart'];
      void declaration(List<String> uris) => _write(
        root,
        name,
        "$directive '${uris[0]}' if (dart.library.io) '${uris[1]}' if (dart.library.html) '${uris[2]}';",
      );
      declaration(allowed);
      final control = readProductionGraph(root);
      expect(control.edges[name], {
        'lib/src/plan/first.dart',
        'lib/src/plan/second.dart',
        'lib/src/plan/third.dart',
      });
      checkProductionDirections(control.edges);
      for (var arm = 0; arm < 3; arm++) {
        final uris = [...allowed];
        uris[arm] = '../cli/cli.dart';
        declaration(uris);
        final graph = readProductionGraph(root);
        expect(graph.edges[name], contains('lib/src/cli/cli.dart'));
        expect(
          () => checkProductionDirections(graph.edges),
          throwsA(
            isA<StateError>().having(
              (error) => error.message,
              'retained direction verdict',
              'direction: $name -> lib/src/cli/cli.dart',
            ),
          ),
          reason: '$directive arm $arm',
        );
      }
    }
  });
  test('local targets preserve file intent containment and exact inventory identity', () {
    final root = _fixture();
    const source = 'lib/src/plan/plan.dart';
    for (final value in [
      'missing.dart',
      'Plan.dart',
      '../../../../outside/../lib/src/plan/plan.dart',
      'plan.dart/.',
      'plan.dart/next/..',
    ]) {
      _write(root, source, "import '$value';");
      expect(
        () => readProductionGraph(root),
        _refuses('target', source),
        reason: value,
      );
    }
    _write(root, source, "import '../plan/plan.dart';");
    expect(readProductionGraph(root).edges[source], {'lib/src/plan/plan.dart'});
    _write(root, source, 'class Plan {}');
    _write(
      root,
      'bin/archway.dart',
      "import '../lib/src/cli/cli.dart'; export 'package:archway/src/cli/cli.dart';",
    );
    final graph = readProductionGraph(root);
    expect(graph.edges['bin/archway.dart'], {'lib/src/cli/cli.dart'});
    expect(graph.edges.keys.where((name) => name.endsWith('/cli.dart')), [
      'lib/src/cli/cli.dart',
    ]);
  });
  test('URI spelling is exact before SDK package or local classification', () {
    final root = _fixture();
    const name = 'lib/src/plan/policy_yaml.dart';
    const plan = 'lib/src/plan/plan.dart';
    _write(
      root,
      'pubspec.yaml',
      'name: archway\ndependencies: {yaml: 3.1.4}\n',
    );
    final rejected = <String>[
      "'dart:io?query'",
      "'dart:io#fragment'",
      "'dart:%69o'",
      r"'dart:\x69o'",
      r"r'dart:\io'",
      "''",
      "'/absolute.dart'",
      "'file:local.dart'",
      "'https://example.test/file.dart'",
      "'unknown:item'",
      "'//network/file.dart'",
      "'package:yaml//yaml.dart'",
      "'package:yaml/./yaml.dart'",
      "'package:yaml/src/../yaml.dart'",
      "'package:archway/src/./plan/plan.dart'",
      "'package:archway/src/plan/../plan/plan.dart'",
      r"'${name}'",
    ];
    for (final literal in rejected) {
      _write(root, name, 'import $literal;');
      expect(
        () => readProductionGraph(root),
        _refuses('uri', name),
        reason: literal,
      );
    }
    const executable = 'bin/archway.dart';
    _write(root, executable, "import 'dart:io';");
    _write(root, name, 'library ordinary;');
    expect(readProductionGraph(root).edges[executable], {'dart:io'});
    for (final (uri, target) in [
      ('package:yaml/yaml.dart', 'package:yaml/yaml.dart'),
      ('plan.dart', plan),
      ('package:archway/src/plan/plan.dart', plan),
    ]) {
      _write(root, name, "import '$uri';");
      expect(readProductionGraph(root).edges[name], {target}, reason: uri);
    }
  });
  test(
    'namespace syntax rejects both part directives and malformed declarations',
    () {
      final root = _fixture();
      final name = 'lib/src/plan/plan.dart';
      for (final source in [
        "part 'neighbor.dart';",
        "part of ordinary;",
        'import ;',
      ]) {
        _write(root, name, source);
        expect(
          () => readProductionGraph(root),
          _refuses(source.startsWith('part') ? 'part' : 'syntax', name),
        );
      }
      _write(root, name, 'library ordinary; class Plan {}');
      expect(readProductionGraph(root).edges, contains(name));
    },
  );
  test(
    'read failure after ordinary source admission cannot omit the source',
    () {
      final root = _fixture();
      final name = 'lib/src/plan/plan.dart';
      final path = p.normalize(p.join(root.path, name));
      final access = _ReadFailure(path);
      expect(
        () => readProductionGraph(root, access: access),
        _refuses('source-read', name),
      );
      expect(access.reads, contains(path));
      expect(readProductionGraph(root).edges, contains(name));
    },
  );
  test(
    'links fail at their lexical boundary without following targets',
    () {
      for (final name in ['lib', 'bin']) {
        final root = _fixture();
        Directory(p.join(root.path, name))
            .renameSync(p.join(root.path, 'target'));
        Link(p.join(root.path, name)).createSync('target');
        final access = _ObservedAccess();
        expect(
          () => readProductionGraph(root, access: access),
          _refuses('root', name),
        );
        expect(access.reads, isEmpty);
      }
      for (final name in [
        'lib/nested',
        'bin/alias.dart',
        r'lib/dangling\name.log',
      ]) {
        final root = _fixture();
        final target = name.endsWith('.log') ? 'absent' : '../lib/src/plan';
        if (name.endsWith('.dart')) {
          _write(root, 'target.dart', 'class Target {}');
        }
        Link(p.join(root.path, name))
            .createSync(name.endsWith('.dart') ? '../target.dart' : target);
        final access = _ObservedAccess();
        expect(
          () => readProductionGraph(root, access: access),
          _refuses('inventory', name),
        );
        expect(access.reads, [p.join(root.path, 'pubspec.yaml')]);
      }
    },
    skip: Platform.isWindows
        ? 'Native links require host permission; POSIX route is covered separately.'
        : false,
  );
  test('both production roots require ordinary directory admission', () {
    for (final name in ['lib', 'bin']) {
      for (final replacement in ['missing', 'file']) {
        final root = _fixture();
        Directory(p.join(root.path, name)).deleteSync(recursive: true);
        if (replacement == 'file') _write(root, name, 'not a root');
        final access = _ObservedAccess();
        expect(
          () => readProductionGraph(root, access: access),
          _refuses('root', name),
        );
        expect(access.reads, isEmpty);
      }
    }
  });
  test('lexical inventory includes both roots and newly unwired sources', () {
    final root = _fixture();
    expect(
      readProductionGraph(root).edges.keys,
      unorderedEquals([
        'bin/archway.dart',
        'lib/src/cli/cli.dart',
        'lib/src/plan/plan.dart',
      ]),
    );
    for (final name in [
      'lib/new/deep/generated.g.dart',
      'bin/new/deep/tool.dart',
    ]) {
      _write(root, name, "part 'hidden.dart';");
      expect(() => readProductionGraph(root), throwsStateError, reason: name);
      File(p.join(root.path, name)).deleteSync();
    }
  });
}

Matcher _refuses(String stage, String path) => throwsA(
  isA<_AdmissionFailure>()
      .having((error) => error.stage, 'admission stage', stage)
      .having((error) => error.path, 'lexical path', path),
);

class _ObservedAccess extends SourceAccess {
  final reads = <String>[];
  @override
  String read(String path) {
    reads.add(path);
    return super.read(path);
  }
}

Future<Map<String, Object?>> _boundedGate(Directory root) async {
  final child = File(p.join(root.path, 'probe.dart'));
  child.writeAsStringSync('''
import 'dart:convert';
import 'dart:io';
import '${File('test/module_structure_test.dart').absolute.uri}';
class Observed extends SourceAccess {
  final reads = <String>[];
  @override
  String read(String path) { reads.add(path); return super.read(path); }
}
void main() {
  final access = Observed();
  try {
    final graph = readProductionGraph(Directory(${jsonEncode(root.path)}), access: access);
    checkProductionDirections(graph.edges);
    print(jsonEncode({'sources': graph.edges.keys.toList(), 'reads': access.reads}));
  } on StateError catch (error) {
    print(jsonEncode({'reads': access.reads}));
    stderr.write(error);
    exitCode = 1;
  }
}
''');
  final childProcess = await Process.start(Platform.resolvedExecutable, [
    '--packages=${File('.dart_tool/package_config.json').absolute.path}',
    child.path,
  ]);
  final output = childProcess.stdout.transform(utf8.decoder).join();
  final errors = childProcess.stderr.transform(utf8.decoder).join();
  final int exit;
  try {
    exit = await childProcess.exitCode.timeout(const Duration(seconds: 25));
  } on TimeoutException {
    childProcess.kill(ProcessSignal.sigkill);
    await childProcess.exitCode;
    rethrow;
  }
  return {'exit': exit, 'stdout': await output, 'stderr': await errors};
}

class _ReadFailure extends _ObservedAccess {
  _ReadFailure(this.failedPath);
  final String failedPath;
  @override
  String read(String path) {
    if (path == failedPath) {
      reads.add(path);
      throw FileSystemException(
        'bounded read failure after native admission',
        path,
      );
    }
    return super.read(path);
  }
}

class _UnavailableKind extends _ObservedAccess {
  _UnavailableKind(
    this.unavailablePath, {
    required this.missing,
    required this.unhinted,
  });
  final String unavailablePath;
  final listedDirectories = <String>[];
  final bool missing;
  final bool unhinted;
  @override
  FileSystemEntityType kind(String path) {
    if (path == unavailablePath) {
      if (missing) return FileSystemEntityType.notFound;
      throw FileSystemException(
        'bounded unavailable native classification',
        path,
      );
    }
    return super.kind(path);
  }

  @override
  List<FileSystemEntity> entries(String path) {
    listedDirectories.add(path);
    return super
        .entries(path)
        .map(
          (entry) => unhinted && entry.path == unavailablePath
              ? File(entry.path)
              : entry,
        )
        .toList();
  }
}

// Policy controls are physical temporary sources admitted by the same AST scanner.
Directory _policyFixture() {
  final root = _temporaryCheckout();
  _write(root, 'bin/archway.dart', 'library;');
  for (final seam in _requiredSeams) {
    _write(root, 'lib/src/$seam', 'library;');
  }
  return root;
}

void _edge(
  Directory root,
  String source,
  String target, {
  bool export = false,
}) {
  final uri = target.startsWith('lib/') || target.startsWith('bin/')
      ? p.posix.relative(target, from: p.posix.dirname(source))
      : target;
  _write(root, source, "${export ? 'export' : 'import'} '$uri';");
}

void _policyTests() {
  test(
    'local policy refuses unowned endpoints executable siblings and lookalikes',
    () {
      for (final (source, target) in [
        ('bin/archway.dart', 'lib/src/cli/invocation.dart'),
        ('lib/src/cli/cli.dart', 'bin/archway.dart'),
        ('lib/src/cli/cli.dart', 'lib/src/unknown/helper.dart'),
        ('lib/src/unknown/helper.dart', 'lib/src/plan/plan.dart'),
        ('lib/other/cli/helper.dart', 'lib/src/plan/plan.dart'),
        ('lib/src/cli_extra/helper.dart', 'lib/src/plan/plan.dart'),
        ('bin/nested/archway.dart', 'lib/src/cli/cli.dart'),
      ]) {
        final root = _policyFixture();
        _write(root, source, 'library;');
        _write(root, target, 'library;');
        checkProductionDirections(readProductionGraph(root).edges);
        _edge(root, source, target);
        expect(
          () => checkProductionDirections(readProductionGraph(root).edges),
          throwsA(
            isA<StateError>().having(
              (e) => e.message,
              'direct owner verdict',
              'direction: $source -> $target',
            ),
          ),
          reason: '$source -> $target',
        );
      }
    },
  );
}

List<String> _verdict(Directory root) =>
    productionFailures(readProductionGraph(root));

void _attach(Directory root, String source) {
  const adapter = 'lib/src/inspection/dart_adapter.dart';
  if (source != adapter) _edge(root, adapter, source);
}

// DCM aggregates independently named capability cases and literal grant controls.
// Their fixtures and assertions stay directly visible in this policy registry.
// ignore: source-lines-of-code, halstead-volume, maintainability-index
void _capabilityTests() {
  test(
    'exact provenance input role acquires public YAML without a wildcard',
    () {
      final root = _policyFixture();
      const source = 'lib/src/inspection/dart_provenance_inputs.dart';
      const uri = 'package:yaml/yaml.dart';
      _edge(root, source, uri);
      expect(_verdict(root), isEmpty);
      const lookalike = 'lib/src/inspection/dart_provenance_inputs_copy.dart';
      _edge(root, lookalike, uri);
      expect(_verdict(root), ['capability: $lookalike -> $uri']);
    },
  );
  test('former Flutter caller no longer acquires public YAML', () {
    final root = _policyFixture();
    const source = 'lib/src/inspection/dart_flutter.dart';
    const uri = 'package:yaml/yaml.dart';
    _edge(root, source, uri);
    expect(_verdict(root), ['capability: $source -> $uri']);
  });
  test('former Pub caller no longer acquires public YAML', () {
    final root = _policyFixture();
    const source = 'lib/src/inspection/dart_packages.dart';
    const uri = 'package:yaml/yaml.dart';
    _edge(root, source, uri);
    expect(_verdict(root), ['capability: $source -> $uri']);
  });
  for (final (source, uri) in [
    ('lib/src/bootstrap/bootstrap.dart', 'package:path/path.dart'),
    ('lib/src/plan/policy_loader.dart', 'package:crypto/crypto.dart'),
    ('lib/src/plan/repository_path.dart', 'package:unorm_dart/unorm_dart.dart'),
    (
      'lib/src/inspection/dart_context.dart',
      'package:package_config/package_config_types.dart',
    ),
    (
      'lib/src/inspection/dart_compatibility.dart',
      'package:pub_semver/pub_semver.dart',
    ),
    ('lib/src/plan/policy_yaml.dart', 'package:yaml/yaml.dart'),
  ]) {
    test('exact capability entry $uri has no package wildcard', () {
      final root = _policyFixture();
      _edge(root, source, uri);
      expect(_verdict(root), isEmpty);
      final sibling = '${uri.split('/').first}/ungranted.dart';
      _edge(root, source, sibling);
      expect(_verdict(root), ['capability: $source -> $sibling']);
    });
  }
  for (final internal in [
    'package:yaml/src/parser.dart',
    'package:yaml/src/event.dart',
  ]) {
    test('Plan syntax alone admits pinned YAML internal $internal', () {
      final root = _policyFixture();
      _edge(root, 'lib/src/plan/policy_yaml.dart', internal);
      expect(_verdict(root), isEmpty);
      for (final leaf in ['dart_context.dart', 'dart_provenance_inputs.dart']) {
        final source = 'lib/src/inspection/$leaf';
        _edge(root, source, 'package:yaml/yaml.dart');
        expect(_verdict(root), isEmpty, reason: source);
        _edge(root, source, internal);
        expect(_verdict(root), ['capability: $source -> $internal']);
        _write(root, source, 'library;');
      }
    });
  }
  for (final (source, uri) in [
    ('lib/src/bootstrap/bootstrap.dart', 'dart:async'),
    ('lib/src/bootstrap/bootstrap.dart', 'dart:io'),
    ('lib/src/bootstrap/bootstrap.dart', 'package:path/path.dart'),
    ('lib/src/io/file_output.dart', 'dart:io'),
    ('lib/src/io/physical_paths.dart', 'dart:io'),
    ('lib/src/inspection/project_evidence.dart', 'dart:collection'),
    ('lib/src/inspection/code_dependency_cycles.dart', 'dart:convert'),
    ('lib/src/inspection/dependency_reachability.dart', 'dart:convert'),
  ]) {
    test('exact file privilege $source $uri does not extend to helpers', () {
      final root = _policyFixture();
      _edge(root, source, uri);
      expect(_verdict(root), isEmpty);
      final helper = '${p.posix.dirname(source)}/ordinary.dart';
      _edge(root, helper, uri);
      expect(_verdict(root), ['capability: $helper -> $uri']);
    });
  }
  for (final uri in [
    'dart:async',
    'dart:convert',
    'dart:typed_data',
    'dart:io',
    'dart:math',
    'package:path/path.dart',
    'package:crypto/crypto.dart',
    'package:unorm_dart/unorm_dart.dart',
    'package:yaml/yaml.dart',
    'package:package_config/package_config_types.dart',
    'package:pub_semver/pub_semver.dart',
    'package:analyzer/dart/ast/ast.dart',
    'package:unknown/unknown.dart',
  ]) {
    test('ordinary Plan values have no ungranted capability $uri', () {
      final root = _policyFixture();
      const source = 'lib/src/plan/policy_definition.dart';
      _edge(root, source, uri);
      expect(_verdict(root), ['capability: $source -> $uri']);
    });
  }
  test('external export uses the same capability rule and unowned sources gain none', () {
    final root = _policyFixture();
    const uri = 'dart:convert';
    const source = 'lib/src/inspection/report.dart';
    _edge(root, source, uri, export: true);
    expect(_verdict(root), isEmpty);
    for (final source in [
      'lib/src/plan/policy_definition.dart',
      'lib/unowned.dart',
      'bin/archway.dart',
      'lib/src/cli/cli_output_extra.dart',
    ]) {
      _edge(root, source, uri, export: true);
      expect(_verdict(root), ['capability: $source -> $uri']);
      _write(root, source, 'library;');
    }
  });
  test('analyzer requires exact anchor and actual adapter attachment', () {
    const uri = 'package:analyzer/dart/ast/ast.dart';
    final root = _policyFixture();
    const source = 'lib/src/inspection/dart_context.dart';
    _write(root, 'lib/src/inspection/dart_adapter.dart', 'library;');
    _edge(root, source, uri);
    expect(_verdict(root), ['capability: $source -> $uri']);
    _attach(root, source);
    expect(_verdict(root), isEmpty);
    for (final source in [
      'lib/src/inspection/ordinary.dart',
      'lib/src/inspection/dart_helper.dart',
      'lib/src/inspection/dart_provenance.dart',
      'lib/src/inspection/nested/dart_context.dart',
    ]) {
      _write(root, 'lib/src/inspection/dart_context.dart', 'library;');
      _edge(root, source, uri);
      _write(root, 'lib/src/inspection/dart_adapter.dart', 'library;');
      expect(_verdict(root), ['capability: $source -> $uri']);
      _attach(root, source);
      expect(_verdict(root), ['capability: $source -> $uri']);
      _write(root, source, 'library;');
    }
  });
}

// Independent direction, executable identity, callback, cycle and seam cases
// remain distinct callbacks. DCM aggregates them under this direct registry.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index
void _localGraphTests() {
  test('every local owner direction is closed with admitted neighbors', () {
    const owners = ['cli', 'inspection', 'bootstrap', 'plan', 'io'];
    for (final sourceOwner in owners) {
      for (final targetOwner in owners) {
        final root = _policyFixture();
        final source = 'lib/src/$sourceOwner/source.dart';
        final target = 'lib/src/$targetOwner/target.dart';
        _write(root, target, 'library;');
        _edge(root, source, target);
        final allowed = switch (sourceOwner) {
          'cli' => true,
          'inspection' => ['inspection', 'plan', 'io'].contains(targetOwner),
          'bootstrap' => ['bootstrap', 'io'].contains(targetOwner),
          'plan' => targetOwner == 'plan',
          _ => targetOwner == 'io',
        };
        expect(
          _verdict(root),
          allowed ? isEmpty : ['direction: $source -> $target'],
        );
      }
    }
  });
  test('executable admits only the exact CLI composition entry', () {
    final root = _policyFixture();
    const executable = 'bin/archway.dart';
    const cli = 'lib/src/cli/cli.dart';
    const lookalike = 'lib/src/cli/nested/cli.dart';
    _write(root, cli, 'library;');
    _write(root, lookalike, 'library;');
    _edge(root, executable, cli);
    expect(_verdict(root), isEmpty);
    _edge(root, executable, lookalike);
    final graph = readProductionGraph(root);
    expect(graph.edges[executable], {lookalike});
    expect(productionFailures(graph), ['direction: $executable -> $lookalike']);
  });
  for (final (source, target) in [
    ('lib/src/cli/helper.dart', 'lib/src/cli/cli.dart'),
    ('lib/src/inspection/helper.dart', 'lib/src/inspection/inspection.dart'),
    (
      'lib/src/inspection/dart_helper.dart',
      'lib/src/inspection/dart_adapter.dart',
    ),
    ('lib/src/plan/helper.dart', 'lib/src/plan/policy_loader.dart'),
    ('lib/src/plan/plan.dart', 'lib/src/plan/policy_loader.dart'),
  ]) {
    test('same-owner callback is refused $source -> $target', () {
      final root = _policyFixture();
      _write(root, target, 'library;');
      _write(root, 'lib/src/plan/policy_definition.dart', 'library;');
      _edge(root, source, 'lib/src/plan/policy_definition.dart');
      expect(_verdict(root), isEmpty);
      _edge(root, source, target);
      expect(_verdict(root), ['callback: $source -> $target']);
    });
  }
  for (final self in [false, true]) {
    test(
      'local graph rejects ${self ? 'self-loop' : 'two-node cycle'} independently',
      () {
        final root = _policyFixture();
        const a = 'lib/src/plan/a.dart';
        const b = 'lib/src/plan/b.dart';
        _edge(root, a, b);
        _write(root, b, 'library;');
        expect(_verdict(root), isEmpty);
        _edge(root, b, self ? b : a);
        expect(_verdict(root), contains(startsWith('cycle:')));
      },
    );
  }
  for (final seam in [
    'plan/plan.dart',
    'plan/policy_loader.dart',
    'plan/policy_yaml.dart',
    'plan/policy_schema.dart',
    'plan/policy_definition.dart',
    'plan/repository_path.dart',
    'inspection/assessment.dart',
    'inspection/corpus.dart',
    'inspection/input_observation.dart',
    'inspection/dart_runtime.dart',
    'inspection/dart_context.dart',
    'inspection/dart_directives.dart',
    'cli/invocation.dart',
    'cli/cli_output.dart',
    'cli/mermaid.dart',
  ]) {
    test('required seam survives deletion of its last reference $seam', () {
      final root = _policyFixture();
      _write(root, 'lib/src/$seam', 'library;');
      expect(_verdict(root), isEmpty);
      File(p.join(root.path, 'lib/src/$seam')).deleteSync();
      expect(_verdict(root), contains('seam: lib/src/$seam'));
    });
  }
  test('ordinary non-anchor removal leaves no exhaustive source list', () {
    final root = _policyFixture();
    _write(root, 'lib/src/plan/ordinary.dart', 'library;');
    _edge(root, 'lib/src/plan/plan.dart', 'lib/src/plan/ordinary.dart');
    expect(_verdict(root), isEmpty);
    _write(root, 'lib/src/plan/plan.dart', 'library;');
    File(p.join(root.path, 'lib/src/plan/ordinary.dart')).deleteSync();
    expect(_verdict(root), isEmpty);
  });
}

void _expectReach(Directory root, String stage, String source, String target) {
  final verdict = _verdict(root);
  expect(verdict, contains('$stage: $source -> $target'));
  expect(
    verdict.where(
      (failure) =>
          !failure.startsWith('assessment:') &&
          !failure.startsWith('dart-direction:') &&
          !failure.startsWith('plan-query:') &&
          !failure.startsWith('context-preparation:') &&
          !failure.startsWith('process-analyzer:') &&
          !failure.startsWith('common-direction:'),
    ),
    isEmpty,
    reason:
        'The reach witness must pass every prior admission and direct rule.',
  );
}

// Each named reach-boundary case keeps its own complete graph and verdict.
// DCM aggregates these independent callbacks, including the admitted control.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index
void _reachabilityTests() {
  for (final target in [
    'lib/src/inspection/dart_adapter.dart',
    'lib/src/inspection/dart_project_format.dart',
  ]) {
    for (final mediated in [false, true]) {
      test(
        'common rejects ${mediated ? 'mediated' : 'direct'} concrete $target',
        () {
          final root = _policyFixture();
          const source = 'lib/src/inspection/inspection.dart';
          const bridge = 'lib/src/inspection/inspection_adapter_binding.dart';
          _write(root, target, 'library;');
          _write(root, bridge, 'library;');
          _edge(root, source, bridge);
          expect(_verdict(root), isEmpty);
          _edge(root, mediated ? bridge : source, target);
          _expectReach(root, 'common-direction', source, target);
        },
      );
    }
  }
  test(
    'sole CLI composition may reach concrete and neutral pure neighbors',
    () {
      final root = _policyFixture();
      _write(
        root,
        'lib/src/inspection/dart_adapter.dart',
        "import 'dart_project_format.dart'; import 'inspection_adapter_binding.dart';",
      );
      _write(
        root,
        'lib/src/inspection/dart_project_format.dart',
        "import '../plan/project_format.dart';",
      );
      _write(
        root,
        'lib/src/inspection/inspection_adapter_binding.dart',
        "import '../plan/project_format.dart'; import 'project_evidence.dart'; import 'runtime_process.dart';",
      );
      _write(root, 'lib/src/plan/project_format.dart', 'library;');
      _write(
        root,
        'lib/src/inspection/project_evidence.dart',
        "import '../plan/policy_definition.dart';",
      );
      _write(
        root,
        'lib/src/inspection/runtime_process.dart',
        "import 'dart:io';",
      );
      _edge(
        root,
        'lib/src/cli/cli.dart',
        'lib/src/inspection/dart_adapter.dart',
      );
      _edge(
        root,
        'lib/src/inspection/inspection.dart',
        'lib/src/inspection/inspection_adapter_binding.dart',
      );
      expect(_verdict(root), isEmpty);
    },
  );

  test(
    'Plan query cannot reach authorized YAML syntax over admitted Plan edges',
    () {
      final root = _policyFixture();
      const query = 'lib/src/plan/plan.dart';
      const syntax = 'lib/src/plan/policy_yaml.dart';
      const yaml = 'package:yaml/yaml.dart';
      _edge(root, syntax, yaml);
      _write(root, 'lib/src/plan/policy_definition.dart', 'library;');
      _edge(root, query, 'lib/src/plan/policy_definition.dart');
      expect(_verdict(root), isEmpty);
      _edge(root, query, syntax);
      _expectReach(root, 'plan-query', query, yaml);
    },
  );
  for (final source in [
    'lib/src/inspection/assessment.dart',
    'lib/src/inspection/code_dependency_cycles.dart',
    'lib/src/inspection/code_file_dependencies.dart',
    'lib/src/inspection/dependency_reachability.dart',
  ]) {
    for (final target in [
      'plan/policy_loader.dart',
      'io/file_output.dart',
      'io/physical_paths.dart',
      'inspection/corpus.dart',
      'inspection/observations.dart',
      'inspection/physical_paths.dart',
      'inspection/dart_adapter.dart',
      'inspection/dart_context.dart',
      'inspection/dart_compatibility.dart',
      'inspection/dart_directives.dart',
      'inspection/dart_flutter.dart',
      'inspection/dart_packages.dart',
      'inspection/dart_package_config_shape.dart',
      'inspection/dart_provenance_inputs.dart',
      'inspection/dart_parts.dart',
      'inspection/dart_resources.dart',
      'inspection/dart_target_resolver.dart',
      'inspection/dart_runtime.dart',
      'inspection/runtime_process.dart',
    ]) {
      test('$source refuses acquired role $target on admitted edges', () {
        final root = _policyFixture();
        const bridge = 'lib/src/inspection/ordinary.dart';
        _edge(root, source, bridge);
        _write(root, bridge, 'library;');
        _write(root, 'lib/src/$target', 'library;');
        expect(_verdict(root), isEmpty);
        _edge(root, bridge, 'lib/src/$target');
        _expectReach(root, 'assessment', source, 'lib/src/$target');
      });
    }
    for (final (owner, uri) in [
      ('lib/src/plan/policy_loader.dart', 'dart:io'),
      ('lib/src/plan/policy_yaml.dart', 'package:yaml/yaml.dart'),
      (
        'lib/src/inspection/dart_context.dart',
        'package:analyzer/dart/ast/ast.dart',
      ),
    ]) {
      test('$source independently refuses reachable external $uri', () {
        final root = _policyFixture();
        _edge(root, owner, uri);
        if (uri.startsWith('package:analyzer/')) _attach(root, owner);
        expect(_verdict(root), isEmpty);
        _edge(root, source, owner);
        _expectReach(root, 'assessment', source, uri);
      });
    }
  }
  for (final target in [
    'lib/src/plan/policy_loader.dart',
    'lib/src/plan/plan.dart',
    'lib/src/plan/direct_dependency_rules.dart',
    'lib/src/inspection/assessment.dart',
    'lib/src/inspection/code_dependency_cycles.dart',
    'lib/src/inspection/code_file_dependencies.dart',
    'lib/src/inspection/dependency_reachability.dart',
    'lib/src/inspection/report.dart',
  ]) {
    for (final rooted in [false, true]) {
      test(
        '${rooted ? 'rooted nonprefix' : 'detached dart_'} facts refuse $target',
        () {
          final root = _policyFixture();
          final source = rooted
              ? 'lib/src/inspection/ordinary.dart'
              : 'lib/src/inspection/dart_helper.dart';
          _write(root, target, 'library;');
          _write(root, 'lib/src/plan/policy_definition.dart', 'library;');
          _write(root, 'lib/src/inspection/dart_adapter.dart', 'library;');
          _edge(root, source, 'lib/src/plan/policy_definition.dart');
          if (rooted) _attach(root, source);
          expect(_verdict(root), isEmpty);
          _edge(root, source, target);
          final graph = readProductionGraph(root);
          expect(_adapterClosure(graph.edges).contains(source), rooted);
          _expectReach(root, 'dart-direction', source, target);
        },
      );
    }
  }
  for (final source in [
    'lib/src/inspection/project_evidence.dart',
    'lib/src/inspection/input_observation.dart',
  ]) {
    test('exact rooted pure value source retains Dart direction $source', () {
      final root = _policyFixture();
      const target = 'lib/src/plan/policy_loader.dart';
      _write(root, target, 'library;');
      _write(root, 'lib/src/plan/repository_path.dart', 'library;');
      _edge(root, source, 'lib/src/plan/repository_path.dart');
      _edge(root, 'lib/src/inspection/assessment.dart', source);
      _attach(root, source);
      expect(_verdict(root), isEmpty);
      _edge(root, source, target);
      expect(
        _adapterClosure(readProductionGraph(root).edges),
        contains(source),
      );
      _expectReach(root, 'dart-direction', source, target);
      _expectReach(
        root,
        'assessment',
        'lib/src/inspection/assessment.dart',
        target,
      );
    });
  }
  for (final target in [
    'lib/src/plan/plan.dart',
    'lib/src/inspection/report.dart',
  ]) {
    test('real detached provenance remains constrained against $target', () {
      final root = _policyFixture();
      const source = 'lib/src/inspection/dart_provenance.dart';
      _write(root, target, 'library;');
      _write(root, 'lib/src/inspection/dart_adapter.dart', 'library;');
      _edge(root, source, target);
      expect(readProductionGraph(root).edges, contains(source));
      expect(
        _adapterClosure(readProductionGraph(root).edges),
        isNot(contains(source)),
      );
      _expectReach(root, 'dart-direction', source, target);
    });
  }
  for (final target in [
    'lib/src/inspection/dart_runtime.dart',
    'lib/src/inspection/runtime_process.dart',
  ]) {
    test('context independently refuses preparation $target', () {
      final root = _policyFixture();
      const source = 'lib/src/inspection/dart_context.dart';
      const bridge = 'lib/src/inspection/ordinary.dart';
      _edge(root, source, bridge);
      _write(root, bridge, 'library;');
      _write(root, target, 'library;');
      expect(_verdict(root), isEmpty);
      _edge(root, bridge, target);
      _expectReach(root, 'context-preparation', source, target);
    });
  }
  test(
    'process independently refuses analyzer through rooted authorized context',
    () {
      final root = _policyFixture();
      const process = 'lib/src/inspection/runtime_process.dart';
      const context = 'lib/src/inspection/dart_context.dart';
      const analyzer = 'package:analyzer/dart/ast/ast.dart';
      _edge(root, context, analyzer);
      _attach(root, context);
      expect(_verdict(root), isEmpty);
      _edge(root, process, context);
      _expectReach(root, 'process-analyzer', process, analyzer);
    },
  );
  test('pure values encoding policy lexical and adapter runtime neighbors stay usable', () {
    final root = _policyFixture();
    _write(root, 'lib/src/plan/repository_path.dart', 'library;');
    _edge(
      root,
      'lib/src/inspection/project_evidence.dart',
      'lib/src/inspection/input_observation.dart',
    );
    _edge(root, 'lib/src/inspection/input_observation.dart', 'dart:convert');
    _write(
      root,
      'lib/src/inspection/assessment.dart',
      "import 'project_evidence.dart'; import 'report.dart'; import '../plan/plan.dart';",
    );
    _write(
      root,
      'lib/src/inspection/report.dart',
      "import 'dart:convert'; import '../plan/repository_path.dart';",
    );
    _write(
      root,
      'lib/src/inspection/dart_adapter.dart',
      "import 'project_evidence.dart'; import 'dart_runtime.dart';",
    );
    _edge(
      root,
      'lib/src/inspection/dart_runtime.dart',
      'lib/src/inspection/runtime_process.dart',
    );
    _edge(root, 'lib/src/inspection/runtime_process.dart', 'dart:io');
    _edge(
      root,
      'lib/src/plan/plan.dart',
      'lib/src/plan/policy_definition.dart',
    );
    _edge(
      root,
      'lib/src/plan/policy_definition.dart',
      'lib/src/plan/repository_path.dart',
    );
    expect(_verdict(root), isEmpty);
  });
}
