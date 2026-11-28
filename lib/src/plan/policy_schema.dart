import 'policy_definition.dart';

// Closed-schema admission preserves property, missing-field, type and version
// diagnostic precedence.
// ignore: source-lines-of-code, halstead-volume
PolicyDiagnostic? validatePolicySchema(Object? policy) {
  const keys = ['version', 'projects', 'scope', 'exclude', 'nodes'];
  if (policy is! Map<Object?, Object?>) {
    return const PolicyDiagnostic(
      'POLICY_SCHEMA_INVALID',
      'error',
      'Expected a closed policy mapping.',
      '',
    );
  }
  for (final key in policy.keys) {
    if (!keys.contains(key)) {
      return PolicyDiagnostic(
        'POLICY_SCHEMA_INVALID',
        'error',
        'Unknown policy property.',
        '/${_pointerKey(key as String)}',
      );
    }
  }
  for (final key in keys) {
    if (!policy.containsKey(key) ||
        (key == 'version'
            ? policy[key] is! int
            : policy[key] is! List<Object?>)) {
      return PolicyDiagnostic(
        'POLICY_SCHEMA_INVALID',
        'error',
        'Missing or incorrectly typed $key.',
        '/$key',
      );
    }
  }
  if (policy['version'] != 1) {
    return const PolicyDiagnostic(
      'POLICY_VERSION_UNSUPPORTED',
      'error',
      'Only policy version 1 is supported.',
      '/version',
    );
  }
  final shapeError = _validateShape(policy);
  if (shapeError != null) {
    return PolicyDiagnostic(
      'POLICY_SCHEMA_INVALID',
      'error',
      'Invalid policy value.',
      shapeError,
    );
  }
  return null;
}

final _id = RegExp(r'^[A-Za-z][A-Za-z0-9_.-]*$');
bool _identifier(Object? value) => value is String && _id.hasMatch(value);
bool _schemaPath(Object? value) =>
    value is String &&
    value.isNotEmpty &&
    !value.startsWith('/') &&
    !RegExp(r'^[A-Za-z]:').hasMatch(value) &&
    !RegExp(r'[\x00-\x1f*?\[\]{}]').hasMatch(value);

// The shape traversal keeps record constraints and precise array/field
// pointers in one deterministic schema pass.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index
String? _validateShape(Map<Object?, Object?> policy) {
  String? fields(
    Object? value,
    List<String> required,
    List<String> optional,
    String pointer,
  ) {
    if (value is! Map<Object?, Object?>) return pointer;
    for (final key in value.keys) {
      if (key is! String) return pointer;
      if (![...required, ...optional].contains(key)) {
        return '$pointer/${_pointerKey(key)}';
      }
    }
    for (final key in required) {
      if (!value.containsKey(key)) return '$pointer/$key';
    }
    return null;
  }

  String? array(
    Object? value,
    bool Function(Object?) valid,
    String pointer, {
    bool nonempty = false,
  }) {
    if (value is! List<Object?> || (nonempty && value.isEmpty)) return pointer;
    for (var i = 0; i < value.length; i++) {
      if (!valid(value[i])) return '$pointer/$i';
    }
    return null;
  }

  for (final key in ['scope', 'exclude']) {
    final error = array(policy[key], _schemaPath, '/$key');
    if (error != null) return error;
  }
  final projects = policy['projects'] as List<Object?>;
  for (var i = 0; i < projects.length; i++) {
    final p = projects[i];
    final pointer = '/projects/$i';
    if (p is! Map<Object?, Object?>) return pointer;
    final adapter = p['adapter'];
    if (adapter != 'dart') return '$pointer/adapter';
    final error = fields(p, ['id', 'adapter', 'package_roots'], [], pointer);
    if (error != null) return error;
    if (!_identifier(p['id'])) return '$pointer/id';
    final rootsError = array(
      p['package_roots'],
      _schemaPath,
      '$pointer/package_roots',
      nonempty: true,
    );
    if (rootsError != null) return rootsError;
  }
  final nodes = policy['nodes'] as List<Object?>;
  for (var i = 0; i < nodes.length; i++) {
    final n = nodes[i];
    final pointer = '/nodes/$i';
    final error = fields(
      n,
      ['id', 'responsibility', 'owns', 'allows', 'public'],
      ['contracts'],
      pointer,
    );
    if (error != null) return error;
    final node = n as Map<Object?, Object?>;
    if (!_identifier(node['id'])) return '$pointer/id';
    if (node['responsibility'] is! String ||
        (node['responsibility'] as String).isEmpty) {
      return '$pointer/responsibility';
    }
    for (final key in [
      'owns',
      'public',
      'allows',
      if (node.containsKey('contracts')) 'contracts',
    ]) {
      final error = array(
        node[key],
        key == 'allows'
            ? _identifier
            : key == 'contracts'
            ? (v) => v is String && v.isNotEmpty
            : _schemaPath,
        '$pointer/$key',
      );
      if (error != null) return error;
    }
  }
  return null;
}

String _pointerKey(String key) =>
    key.replaceAll('~', '~0').replaceAll('/', '~1');
