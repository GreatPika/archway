import 'dart:convert';
import 'dart:io';

const policySchemaSource = 'contracts/json/policy.schema.json';
const policyPatternDerivative = 'lib/src/plan/policy_path_pattern.g.dart';

/// Renders the policy patterns shared by the parsed schema and Plan validation.
List<int> renderPolicyPatterns(String schemaSource) {
  final schema = jsonDecode(schemaSource);
  if (schema
      case {
        r'$defs': {
          'path': {'pattern': final String pathPattern},
          'namedExceptionUri': {'allOf': final List<Object?> uriRules},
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

String _patternLiteral(String pattern) {
  // Match the pinned JSON Schema validator's ECMAScript Unicode mode.
  RegExp(pattern, unicode: true);
  // A JSON double-quoted literal needs Dart interpolation escaping too.
  return jsonEncode(pattern)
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
