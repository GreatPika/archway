import 'policy_definition.dart';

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
// ignore: cyclomatic-complexity
String? validatePubDependencyRules(
  Object? value,
  String pointer, {
  bool bare = false,
  bool requiredNames = false,
}) {
  if (value is! Map<Object?, Object?>) return pointer;
  for (final key in value.keys) {
    if (key is! String) return pointer;
    if (!['allow', 'deny', if (requiredNames) 'required'].contains(key)) {
      final escaped = key.replaceAll('~', '~0').replaceAll('/', '~1');
      return '$pointer/$escaped';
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
      ),
};
