import 'policy_definition.dart';
import 'repository_path.dart';
import 'policy_path_pattern.g.dart';

/// The current concrete Pub profile. This codec performs no acquisition and
/// supplies syntax and immutable values, never permission decisions.
const pubDependencyCollections = [
  'dependencies',
  'dev_dependencies',
  'dependency_overrides',
];
final _name = RegExp(r'^[A-Za-z_][A-Za-z0-9_]*$');

bool isPubDependencyName(Object? value) =>
    value is String && _name.hasMatch(value);

bool isPubDependencySelector(Object? value) {
  if (value is! String) return false;
  final parts = value.split(':');
  return parts.length == 2 &&
      const ['package', 'dart'].contains(parts.first) &&
      isPubDependencyName(parts.last);
}

/// Closed allow/deny and main-only required syntax at original caller pointers.
// Field, list and token failures retain one ordered admission transaction.
// ignore: cyclomatic-complexity, halstead-volume
String? validatePubDependencyRules(
  Object? value,
  String pointer, {
  bool bare = false,
  bool requiredNames = false,
}) {
  if (value is! Map<Object?, Object?>) return pointer;
  for (final key in value.keys) {
    if (key is! String) return pointer;
    if (![
      'allow',
      'deny',
      if (requiredNames) 'required',
      if (bare) 'constraints',
      if (!bare) 'entrypoints',
    ].contains(key)) {
      return '$pointer/${_pointerKey(key)}';
    }
  }
  for (final field in ['allow', 'deny', if (requiredNames) 'required']) {
    if (!value.containsKey(field)) continue;
    final names = value[field];
    if (names is! List<Object?>) return '$pointer/$field';
    for (var i = 0; i < names.length; i++) {
      if (!(bare
          ? isPubDependencyName(names[i])
          : isPubDependencySelector(names[i]))) {
        return '$pointer/$field/$i';
      }
    }
  }
  if (!bare && value.containsKey('entrypoints')) {
    return _validateEntrypoints(value['entrypoints'], '$pointer/entrypoints');
  }
  if (bare && value.containsKey('constraints')) {
    return _validateConstraints(value['constraints'], '$pointer/constraints');
  }
  return null;
}

// Literal lists are decoded strings, never paths or URI selectors.
// Closed role admission retains one ordered original-pointer transaction.
// ignore: halstead-volume, cyclomatic-complexity
String? _validateEntrypoints(Object? value, String pointer) {
  if (value is! Map<Object?, Object?>) return pointer;
  for (final entry in value.entries) {
    if (entry.key is! String) return pointer;
    final location = '$pointer/${_pointerKey(entry.key as String)}';
    if (!isPubDependencySelector(entry.key)) return location;
    final rule = entry.value;
    if (rule is! Map<Object?, Object?>) return location;
    for (final key in rule.keys) {
      if (key != 'specifiers' &&
          (key != 'targets' || !(entry.key as String).startsWith('package:'))) {
        return '$location/${_pointerKey('$key')}';
      }
    }
    if (rule.containsKey('targets')) {
      final error = _validateSpecifiers(
        rule['targets'],
        '$location/targets',
        files: true,
      );
      if (error != null) return error;
    }
    if (!rule.containsKey('specifiers')) continue;
    final error = _validateSpecifiers(
      rule['specifiers'],
      '$location/specifiers',
    );
    if (error != null) return error;
  }
  return null;
}

// Shape, list and exact-literal checks retain the first original failure pointer
// as one closed admission transaction, with no normalization or coercion.
// ignore: cyclomatic-complexity
String? _validateSpecifiers(
  Object? value,
  String pointer, {
  bool files = false,
}) {
  if (value is! Map<Object?, Object?>) return pointer;
  for (final key in value.keys) {
    if (key != 'allow' && key != 'deny') {
      return '$pointer/${_pointerKey('$key')}';
    }
  }
  for (final field in ['allow', 'deny']) {
    if (!value.containsKey(field)) continue;
    final literals = value[field];
    if (literals is! List<Object?>) return '$pointer/$field';
    for (final (i, literal) in literals.indexed) {
      if (literal is! String || literal.isEmpty) return '$pointer/$field/$i';
      if (files) {
        if (!RegExp(policyPathPattern).hasMatch(literal)) {
          return '$pointer/$field/$i';
        }
        try {
          normalizeRepositoryPath(literal, file: true);
        } on FormatException {
          return '$pointer/$field/$i';
        }
      }
    }
  }
  return null;
}

// Closed source/root-ref/exact-file grammar retains original ordered failures
// in one codec transaction; no acquisition or permission predicate enters here.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index
String? _validateConstraints(Object? value, String pointer) {
  if (value is! Map<Object?, Object?>) return pointer;
  for (final entry in value.entries) {
    if (entry.key is! String) return pointer;
    final location = '$pointer/${_pointerKey(entry.key as String)}';
    if (!isPubDependencyName(entry.key)) return location;
    final rule = entry.value;
    if (rule is! Map<Object?, Object?>) return location;
    for (final key in rule.keys) {
      if (key is! String) return location;
      if (!['source', 'roots', 'entrypoint'].contains(key)) {
        return '$location/${_pointerKey(key)}';
      }
    }
    if (rule['source'] != 'path') return '$location/source';
    final roots = rule['roots'];
    if (roots is! List<Object?> || roots.isEmpty) return '$location/roots';
    for (final (i, root) in roots.indexed) {
      final ref = '$location/roots/$i';
      if (root is! Map<Object?, Object?>) return ref;
      for (final key in root.keys) {
        if (key is! String) return ref;
        if (!['project', 'root'].contains(key)) {
          return '$ref/${_pointerKey(key)}';
        }
      }
      final project = root['project'];
      if (project is! String ||
          !RegExp(r'^[A-Za-z][A-Za-z0-9_.-]*$').hasMatch(project)) {
        return '$ref/project';
      }
      final path = root['root'];
      if (path is! String || !RegExp(policyPathPattern).hasMatch(path)) {
        return '$ref/root';
      }
      try {
        normalizeRepositoryPath(path, directory: true);
      } on FormatException {
        return '$ref/root';
      }
    }
    final file = rule['entrypoint'];
    if (file is! String || !RegExp(policyPathPattern).hasMatch(file)) {
      return '$location/entrypoint';
    }
    try {
      if (normalizeRepositoryPath(file, file: true) != file) {
        return '$location/entrypoint';
      }
    } on FormatException {
      return '$location/entrypoint';
    }
  }
  return null;
}

Map<String, DependencyDeclarationRules> pubDeclarationRules(
  Map<Object?, Object?> binding,
  String pointer,
) => {
  for (final collection in pubDependencyCollections)
    if (binding[collection] case final Map<Object?, Object?> rule)
      collection: DependencyDeclarationRules(
        pointer: '$pointer/$collection',
        allow: (rule['allow'] as List<Object?>?)?.cast<String>(),
        deny: (rule['deny'] as List<Object?>? ?? const []).cast<String>(),
        required: (rule['required'] as List<Object?>? ?? const [])
            .cast<String>(),
        constraints: {
          for (final entry
              in (rule['constraints'] as Map<Object?, Object?>? ?? const {})
                  .entries)
            entry.key as String: _pathConstraint(
              entry.value as Map<Object?, Object?>,
              '$pointer/$collection/constraints/${entry.key}',
            ),
        },
      ),
};

DependencyPathConstraint _pathConstraint(
  Map<Object?, Object?> value,
  String pointer,
) {
  final roots = <(String, String), String>{};
  for (final (i, raw) in (value['roots'] as List<Object?>).indexed) {
    final ref = raw as Map<Object?, Object?>;
    roots.putIfAbsent((
      ref['project'] as String,
      normalizeRepositoryPath(ref['root'] as String, directory: true),
    ), () => '$pointer/roots/$i');
  }
  return DependencyPathConstraint(
    pointer,
    roots,
    value['entrypoint'] as String,
  );
}

/// Only constrained occurrences demand native details; raw path text is retained.
String? pubPathSource(Object? value) {
  if (value is! Map<Object?, Object?> ||
      value.keys.any((key) => key != 'path' && key != 'version')) {
    return null;
  }
  final path = value['path'];
  if (path is! String ||
      path.trim().isEmpty ||
      RegExp(r'[\x00-\x1f\x7f-\x9f]').hasMatch(path)) {
    return null;
  }
  final version = value['version'];
  if (version != null && version is! String) return null;
  return path;
}

String _pointerKey(String key) =>
    key.replaceAll('~', '~0').replaceAll('/', '~1');
