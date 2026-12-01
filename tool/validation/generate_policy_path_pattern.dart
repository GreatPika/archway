import 'dart:convert';
import 'dart:io';

const policySchemaSource = 'contracts/json/policy.schema.json';
const policyPathDerivative = 'lib/src/plan/policy_path_pattern.g.dart';
const _patternField = r'$defs.path.pattern';

/// Renders the fixed policy path expression after validating its syntax.
List<int> renderPolicyPathPattern(String schemaSource) {
  final schema = jsonDecode(schemaSource);
  final pattern = switch (schema) {
    {r'$defs': {'path': {'pattern': final String value}}} => value,
    _ => throw const FormatException('Expected a string at $_patternField.'),
  };

  // Match the pinned JSON Schema validator's ECMAScript Unicode mode.
  try {
    RegExp(pattern, unicode: true);
  } on FormatException catch (error, stack) {
    Error.throwWithStackTrace(
      FormatException('Invalid regex at $_patternField: ${error.message}'),
      stack,
    );
  }

  // A JSON double-quoted literal needs Dart interpolation escaping too.
  final literal = jsonEncode(pattern)
      .replaceAll(r'$', r'\$')
      .replaceAll('\u2028', r'\u2028')
      .replaceAll('\u2029', r'\u2029');
  return utf8.encode(
    '// Generated from $policySchemaSource ($_patternField). Do not edit.\n'
    'const policyPathPattern =\n'
    '    $literal;\n',
  );
}

void main() {
  try {
    final output = renderPolicyPathPattern(
      File(policySchemaSource).readAsStringSync(),
    );
    File(policyPathDerivative).writeAsBytesSync(output);
  } on FormatException catch (error) {
    stderr.writeln(error);
    exitCode = 1;
  } on FileSystemException catch (error) {
    stderr.writeln(error);
    exitCode = 1;
  }
}
