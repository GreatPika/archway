import 'dart:convert';
import 'dart:io';

import 'package:archway/src/cli/invocation.dart';

import '../../contracts/run_tests.dart' show contractHashes;
import 'generate_policy_path_pattern.dart'
    show policyPatternDerivative, policySchemaSource, renderPolicyPatterns;
import 'json_values.dart';

typedef _Json = Map<String, Object?>;

_Json _read(String path) => jsonDecode(File(path).readAsStringSync()) as _Json;

String _json(_Json value) =>
    '${const JsonEncoder.withIndent('  ').convert(value)}\n';

String _grammar(String source) {
  const opening = '## CLI grammar\n\n```text\n';
  final parts = source.split(opening);
  if (parts.length != 2 || !parts.last.contains('\n```\n')) {
    throw const FormatException('Expected one fenced CLI grammar block.');
  }
  final body = parts.last.split('\n```\n').first;
  if (body.contains('```') || body.contains('\n## ')) {
    throw const FormatException('Ambiguous CLI grammar boundary.');
  }
  final lines = [
    '${invocationHelp(null).split('\n').first} [OPERANDS]',
    '',
    for (final command in Invocation.commands) ..._usage(command),
  ];
  return parts.first +
      opening +
      parts.last.replaceFirst(body, lines.join('\n'));
}

Iterable<String> _usage(String command) {
  const prefix = 'archway [--root ROOT] ';
  final lines = invocationHelp(command).split('\n');
  if (!lines.first.startsWith('$prefix$command ')) {
    throw FormatException('Missing CLI usage for $command.');
  }
  return lines
      .takeWhile((line) => line.startsWith(prefix))
      .map((line) => line.replaceFirst(prefix, ''));
}

int _version(_Json schema, String field) =>
    ((schema['properties'] as _Json)[field] as _Json)['const'] as int;

_Json _exportSchema(_Json result, String path) {
  final schema = _read(path);
  final versions = (result[r'$defs'] as _Json)['versions'] as _Json;
  (schema[r'$defs'] as _Json)['versions'] = versions;
  (schema['properties'] as _Json)['schema_version'] =
      (result['properties'] as _Json)['schema_version'];
  return schema;
}

const _manifest = 'contracts/manifest.json';

String _receipt(_Json manifest, int policy, int response) {
  final hashes = contractHashes(Directory('contracts'));
  final changed =
      !sameJson(hashes, manifest['files']) ||
      manifest['policy_version'] != policy ||
      manifest['public_schema_version'] != response;
  return _json({
    ...manifest,
    'policy_version': policy,
    'public_schema_version': response,
    'artifact_revision':
        (manifest['artifact_revision'] as int) + (changed ? 1 : 0),
    'files': {for (final key in hashes.keys.toList()..sort()) key: hashes[key]},
  });
}

void _generate(bool check) {
  const docs = 'contracts/json/public-contract.md';
  const export = 'contracts/json/export-diagnostics.schema.json';
  final result = _read('contracts/json/public-result.schema.json');
  final policy = File(policySchemaSource).readAsStringSync();
  final policyVersion = _version(jsonDecode(policy) as _Json, 'version');
  final responseVersion = _version(result, 'schema_version');
  final manifest = _read(_manifest);
  final outputs = {
    docs: _grammar(File(docs).readAsStringSync()),
    export: _json(_exportSchema(result, export)),
    policyPatternDerivative: utf8.decode(renderPolicyPatterns(policy)),
  };
  for (final entry in outputs.entries) {
    _update(entry.key, entry.value, check);
  }
  // Hash the files after publication so a failed write cannot certify stale bytes.
  _update(_manifest, _receipt(manifest, policyVersion, responseVersion), check);
}

void _update(String path, String expected, bool check) {
  final file = File(path);
  if (file.existsSync() && file.readAsStringSync() == expected) return;
  if (check) {
    stderr.writeln('Stale: $path');
    exitCode = 1;
  } else {
    file.writeAsStringSync(expected);
    stdout.writeln('Updated $path');
  }
}

void main(List<String> args) {
  if (args.isNotEmpty && !(args.length == 1 && args.single == '--check')) {
    stderr.writeln(
      'Usage: dart run tool/validation/generate_contracts.dart [--check]',
    );
    exitCode = 1;
    return;
  }
  try {
    _generate(args.isNotEmpty);
    if (exitCode != 0) {
      stderr.writeln('Run dart run tool/validation/generate_contracts.dart');
    }
  } on Object catch (error) {
    stderr.writeln('Contract generation failed: $error');
    exitCode = 1;
  }
}
