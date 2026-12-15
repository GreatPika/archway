import 'dart:convert';
import 'dart:io';

const policySchemaSource = 'contracts/json/policy.schema.json';
const policyPatternDerivative = 'lib/src/plan/policy_path_pattern.g.dart';

/// Renders the bounded policy vocabulary shared by schema and Plan validation.
List<int> renderPolicyPatterns(String schemaSource) {
  final schema = jsonDecode(schemaSource);
  final properties = _rootProperties(schema);
  _validateSelectorShape(schema);
  if (schema
      case {
        r'$defs': {
          'path': {'pattern': final String pathPattern},
          'namedExceptionUri': {'allOf': final List<Object?> uriRules},
          'useSelector': {
            'type': 'string',
            'pattern': final String selectorPattern,
          },
        },
      }
      when uriRules.isNotEmpty) {
    final uriPatterns = uriRules.map(
      (rule) => switch (rule) {
        {'pattern': final String pattern} => _patternLiteral(pattern),
        _ => throw const FormatException(
          'Expected a named exception URI pattern.',
        ),
      },
    );
    return utf8.encode(
      '// Generated from $policySchemaSource. Do not edit.\n'
      'const policyRootProperties = {\n'
      '${properties.map((name) => '  ${_dartLiteral(name)},\n').join()}'
      '};\n\n'
      'const policyUseSelectorPattern =\n    ${_patternLiteral(selectorPattern)};\n\n'
      'const policyPathPattern =\n    ${_patternLiteral(pathPattern)};\n\n'
      'const namedExceptionUriPatterns = [\n'
      '${uriPatterns.map((pattern) => '  $pattern,\n').join()}'
      '];\n',
    );
  }
  throw const FormatException(
    'Missing policy path or named exception URI patterns.',
  );
}

List<String> _rootProperties(Object? schema) {
  if (schema
      case {
        'type': 'object',
        'additionalProperties': false,
        'properties': final Map<String, Object?> properties,
      }
      when schema.keys.every(
        const {
          r'$schema',
          r'$id',
          r'$defs',
          r'$comment',
          'title',
          'description',
          'type',
          'properties',
          'required',
          'additionalProperties',
        }.contains,
      )) {
    return properties.keys.toList()..sort();
  }
  throw const FormatException('Expected closed policy root properties.');
}

void _validateSelectorShape(Object? schema) {
  if (schema
      case {r'$defs': {'useSelector': final Map<String, Object?> selector}}
      when selector.keys.every(
        const {'type', 'pattern', r'$comment', 'title', 'description'}.contains,
      )) {
    return;
  }
  throw const FormatException('Unsupported public use selector shape.');
}

String _patternLiteral(String pattern) {
  // Match the pinned JSON Schema validator's ECMAScript Unicode mode.
  RegExp(pattern, unicode: true);
  return _dartLiteral(pattern);
}

String _dartLiteral(String value) {
  // A JSON double-quoted literal needs Dart interpolation escaping too.
  return jsonEncode(value)
      .replaceAll(r'$', r'\$')
      .replaceAll('\u2028', r'\u2028')
      .replaceAll('\u2029', r'\u2029');
}

void main() {
  try {
    final output = renderPolicyPatterns(
      File(policySchemaSource).readAsStringSync(),
    );
    File(policyPatternDerivative).writeAsBytesSync(output);
  } on FormatException catch (error) {
    stderr.writeln(error);
    exitCode = 1;
  } on FileSystemException catch (error) {
    stderr.writeln(error);
    exitCode = 1;
  }
}
