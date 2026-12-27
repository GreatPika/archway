import '../core/plan/policy_definition.dart';
import '../core/plan/plan.dart';
import '../core/plan/project_format.dart';
import '../core/plan/repository_path.dart';
import 'policy_schema.g.dart';

/// Closed allow/deny and main-only required syntax at original caller pointers.
// Field, list and token failures retain one ordered admission transaction.
// Closed fields, lists, token grammar and original pointers form one rule admission transaction.
// ignore: cyclomatic-complexity, halstead-volume, number-of-parameters
String? _validateDependencyRules(
  Object? value,
  String pointer,
  bool Function(Object?) admitsName, {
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
      return '$pointer/${escapePointerKey(key)}';
    }
  }
  for (final field in ['allow', 'deny', if (requiredNames) 'required']) {
    if (!value.containsKey(field)) continue;
    final names = value[field];
    if (names is! List<Object?>) return '$pointer/$field';
    for (var i = 0; i < names.length; i++) {
      if (!admitsName(names[i])) {
        return '$pointer/$field/$i';
      }
    }
  }
  if (!bare && value.containsKey('entrypoints')) {
    return _validateEntrypoints(
      value['entrypoints'],
      '$pointer/entrypoints',
      admitsName,
    );
  }
  if (bare && value.containsKey('constraints')) {
    return _validateConstraints(
      value['constraints'],
      '$pointer/constraints',
      admitsName,
    );
  }
  return null;
}

// Literal lists are decoded strings, never paths or URI selectors.
// Closed role admission retains one ordered original-pointer transaction.
// ignore: halstead-volume, cyclomatic-complexity
String? _validateEntrypoints(
  Object? value,
  String pointer,
  bool Function(Object?) admitsName,
) {
  if (value is! Map<Object?, Object?>) return pointer;
  for (final entry in value.entries) {
    if (entry.key is! String) return pointer;
    final location = '$pointer/${escapePointerKey(entry.key as String)}';
    if (!admitsName(entry.key)) return location;
    final rule = entry.value;
    if (rule is! Map<Object?, Object?>) return location;
    for (final key in rule.keys) {
      if (key != 'specifiers' && key != 'targets') {
        return '$location/${escapePointerKey('$key')}';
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
      return '$pointer/${escapePointerKey('$key')}';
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
String? _validateConstraints(
  Object? value,
  String pointer,
  bool Function(Object?) admitsName,
) {
  if (value is! Map<Object?, Object?>) return pointer;
  for (final entry in value.entries) {
    if (entry.key is! String) return pointer;
    final location = '$pointer/${escapePointerKey(entry.key as String)}';
    if (!admitsName(entry.key)) return location;
    final rule = entry.value;
    if (rule is! Map<Object?, Object?>) return location;
    for (final key in rule.keys) {
      if (key is! String) return location;
      if (!['source', 'roots', 'entrypoint'].contains(key)) {
        return '$location/${escapePointerKey(key)}';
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
          return '$ref/${escapePointerKey(key)}';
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

Map<String, DependencyDeclarationRules> decodeDeclarationRules(
  Map<Object?, Object?> binding,
  String pointer,
  ProjectFormat format,
) => {
  for (final collection in format.declarationSections.keys)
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
              '$pointer/$collection/constraints/${escapePointerKey(entry.key as String)}',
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

/// Encode one original dependency-rule mapping key as an RFC 6901 token.
String escapePointerKey(String key) =>
    key.replaceAll('~', '~0').replaceAll('/', '~1');

String? validateNamedDependencyRules(
  Object? value,
  String pointer,
  PlanVocabulary vocabulary,
) => _validateDependencyRules(value, pointer, vocabulary.admitsUseSelector);

String? validateDependencyRules(
  Object? value,
  String pointer,
  ProjectFormat format, {
  bool requiredNames = false,
}) => _validateDependencyRules(
  value,
  pointer,
  format.nativeNames.admits,
  bare: true,
  requiredNames: requiredNames,
);
