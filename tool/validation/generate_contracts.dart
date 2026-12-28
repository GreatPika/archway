import 'dart:convert';
import 'dart:io';

import 'package:archway/src/cli/cli_output.dart' show CliStatus;
import 'package:archway/src/adapters/typescript/use_catalogs.g.dart';
import 'package:archway/src/cli/invocation.dart';

import '../../contracts/run_tests.dart' show contractHashes;
import 'generate_policy_path_pattern.dart'
    show policySchemaSource, renderPolicyPatterns;
import 'json_values.dart';

typedef _Json = Map<String, Object?>;

_Json _read(String path) => jsonDecode(File(path).readAsStringSync()) as _Json;

String _json(_Json value) =>
    '${const JsonEncoder.withIndent('  ').convert(value)}\n';

String _block(String source, String heading, List<String> lines) {
  final opening = '## $heading\n\n```text\n';
  final parts = source.split(opening);
  if (parts.length != 2 || !parts.last.contains('\n```\n')) {
    throw FormatException('Expected one fenced $heading block.');
  }
  final body = parts.last.split('\n```\n').first;
  if (body.contains('```') || body.contains('\n## ')) {
    throw FormatException('Ambiguous $heading boundary.');
  }
  return parts.first +
      opening +
      parts.last.replaceFirst(body, lines.join('\n'));
}

String _reference(String source, int policy, int response) {
  final grammar = _block(source, 'CLI grammar', commandGrammar);
  return _block(grammar, 'Exact status/exit mapping', [
    'Policy version: $policy',
    'JSON schema version: $response',
    '',
    for (final status in CliStatus.values)
      '${status.wireName}: ${status.exitCode}',
  ]);
}

int _version(_Json schema, String field) =>
    ((schema['properties'] as _Json)[field] as _Json)['const'] as int;

const _nullPayload = {'type': 'null'};

_Json _payload(String command) {
  if (const {'validate', 'owner', 'check', 'init', 'skill'}.contains(command)) {
    return {r'$ref': '#/\$defs/$command'};
  }
  final names = switch (command) {
    'node' => ['catalogue', 'node_id', 'node_path'],
    'subsystem' => ['subsystem_catalogue', 'subsystem_id'],
    'allows' => ['allows_ids', 'allows_paths', 'allows_dependency'],
    _ => throw FormatException('Missing result contract for $command'),
  };
  final refs = [
    for (final name in names) {r'$ref': '#/\$defs/$name'},
  ];
  return {'oneOf': refs};
}

_Json _outcome(CliStatus status, {Object? commands, _Json? payload}) => {
  'properties': {
    if (commands is String) 'command': {'const': commands},
    if (commands is List<String>) 'command': {'enum': commands},
    'status': {'const': status.wireName},
    'exit_code': {'const': status.exitCode},
    'payload': ?payload,
  },
};

void _projectResults(_Json result) {
  final commands = Invocation.commands
      .where((name) => name != 'export')
      .toList();
  final fields = result['properties'] as _Json;
  result[r'$id'] =
      'urn:archway:public-result:${_version(result, 'schema_version')}';
  fields['command'] = {
    'enum': [...commands, null],
  };
  fields.addAll(_statusFields(CliStatus.values));
  result['oneOf'] = _commandOutcomes(commands);
}

List<_Json> _commandOutcomes(List<String> commands) {
  final queries = policyCommands.difference({'check', 'export'}).toList();
  return [
    for (final name in commands)
      _outcome(CliStatus.ok, commands: name, payload: _payload(name)),
    for (final name in ['owner', 'node', 'allows', 'check', 'skill'])
      _outcome(CliStatus.negative, commands: name, payload: _payload(name)),
    for (final status in [CliStatus.invalidPolicy, CliStatus.error]) ...[
      _outcome(status, commands: queries, payload: _nullPayload),
      _outcome(status, commands: 'check', payload: _payload('check')),
    ],
    _outcome(
      CliStatus.incomplete,
      commands: 'check',
      payload: _payload('check'),
    ),
    _outcome(
      CliStatus.error,
      commands: 'init',
      payload: {
        'anyOf': [_payload('init'), _nullPayload],
      },
    ),
    _outcome(CliStatus.error, commands: 'skill', payload: _nullPayload),
    _outcome(CliStatus.usageError, payload: _nullPayload),
  ];
}

_Json _statusFields(List<CliStatus> statuses) => {
  'status': {'enum': statuses.map((s) => s.wireName).toList()},
  'exit_code': {'enum': statuses.map((s) => s.exitCode).toSet().toList()},
};

const _exportStatuses = [
  CliStatus.ok,
  CliStatus.invalidPolicy,
  CliStatus.error,
  CliStatus.usageError,
];

_Json _exportSchema(_Json result) {
  final schema = <String, Object?>{
    r'$schema': result[r'$schema'],
    r'$id':
        'urn:archway:export-diagnostics:${_version(result, 'schema_version')}',
    'type': 'object',
    'properties': _exportFields(result['properties'] as _Json),
    'required': result['required'] as List<Object?>,
    'additionalProperties': false,
    r'$defs': null,
    'oneOf': [for (final status in _exportStatuses) _outcome(status)],
    'allOf': _diagnosticRules(result),
  };
  schema[r'$defs'] = _exportDefinitions(schema, result[r'$defs'] as _Json);
  return schema;
}

_Json _exportFields(_Json source) => {
  ...source,
  'command': {'const': 'export'},
  ..._statusFields(_exportStatuses),
  'diagnostics': {...source['diagnostics'] as _Json, 'minItems': 1},
  'payload': {
    'type': 'object',
    'properties': {
      'format': {
        'enum': [...Invocation.exportFormats, null],
      },
      'out': source['policy_path'] as _Json,
    },
    'required': ['format', 'out'],
    'additionalProperties': false,
  },
};

List<Object?> _diagnosticRules(_Json result) {
  final rules = result['allOf'] as List<Object?>;
  // Export always carries diagnostics, so only the severity constraints apply.
  return [
    for (final keyword in ['items', 'contains'])
      rules.singleWhere(
        (rule) => switch (rule) {
          {
            'if': {'properties': {'status': _}},
            'then': {'properties': {'diagnostics': final _Json constraints}},
          } =>
            constraints.containsKey(keyword),
          _ => false,
        },
      ),
  ];
}

_Json _exportDefinitions(_Json schema, _Json definitions) {
  final used = <String>{};
  void visit(Object? value) {
    if (value is List<Object?>) {
      value.forEach(visit);
    } else if (value is _Json) {
      if (value[r'$ref'] case final String ref) {
        const prefix = r'#/$defs/';
        final name = ref.replaceFirst(prefix, '');
        if (!ref.startsWith(prefix) || !definitions.containsKey(name)) {
          throw FormatException('Unknown export reference: $ref');
        }
        if (used.add(name)) visit(definitions[name] as _Json);
      }
      value.values.forEach(visit);
    }
  }

  visit({...schema}..remove(r'$defs'));
  return {
    for (final key in definitions.keys)
      if (used.contains(key)) key: definitions[key],
  };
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

// Result syntax derives from the unchanged policy selector authority.
void _projectNamedSelector(_Json result, _Json policySchema) {
  final named = (result[r'$defs'] as _Json)['allows_dependency'] as _Json;
  final target =
      ((named['properties'] as _Json)['to'] as _Json)['properties'] as _Json;
  target['dependency'] = (policySchema[r'$defs'] as _Json)['useSelector'];
}

// Closed use vocabularies are projections of the supplier's pinned catalogs.
// Regeneration updates every consumer while Dart keeps its own narrow patterns.
void _projectPublicSelectors(_Json schema) {
  final definitions = schema[r'$defs'] as _Json;
  final npm = _selectorBody(definitions, 'npmPackageSelector');
  final node = nodeBuiltinSpecifiers.values.toSet().toList()..sort();
  final use = [
    _selectorBody(definitions, 'dartUseSelector'),
    npm,
    ...node.map(RegExp.escape),
    'ts_lib:(?:${typescriptLibraryNames.map(RegExp.escape).join('|')})',
  ];
  (definitions['useSelector'] as _Json)['pattern'] =
      '^(?:${use.join('|')})(?![\\s\\S])';
  (definitions['directPackageSelector'] as _Json)['pattern'] =
      '^(?:${_selectorBody(definitions, 'dartPackageSelector')}|$npm)(?![\\s\\S])';
}

String _selectorBody(_Json definitions, String name) {
  final selector = definitions[name] as _Json;
  final pattern = selector['pattern'] as String;
  final end = pattern.endsWith(r'$') ? r'$' : r'(?![\s\S])';
  if (!pattern.startsWith('^') || !pattern.endsWith(end)) {
    throw const FormatException('Expected an anchored selector pattern.');
  }
  // Checked ASCII delimiters bound both cuts; no Unicode text is split.
  // ignore: avoid-substring
  return pattern.substring(1, pattern.length - end.length);
}

// Validate and publish one coherent schema, reference and compiled-version set.
// Splitting this transaction would obscure its no-publication-before-validation guard.
// ignore: halstead-volume
void _generate(bool check) {
  const docs = 'contracts/json/public-contract.md';
  const export = 'contracts/json/export-diagnostics.schema.json';
  const resultPath = 'contracts/json/public-result.schema.json';
  final result = _read(resultPath);
  _projectResults(result);
  final policySchema = _read(policySchemaSource);
  // Validate the supplied shapes before any projected value can replace them.
  renderPolicyPatterns(_json(policySchema));
  _projectPublicSelectors(policySchema);
  final policy = _json(policySchema);
  _projectNamedSelector(result, policySchema);
  final policyVersion = _version(policySchema, 'version');
  final responseVersion = _version(result, 'schema_version');
  final manifest = _read(_manifest);
  // Bootstrap cannot depend on Core under the existing grants. Both compiled
  // copies derive from this schema; --check verifies that invariant.
  final outputs = {
    policySchemaSource: policy,
    'lib/src/bootstrap/policy_version.g.dart':
        '// Generated from $policySchemaSource. Do not edit.\n'
        'const policyVersion = $policyVersion;\n',
    'lib/src/cli/response_version.g.dart':
        '// Generated by tool/validation/generate_contracts.dart. Do not edit.\n'
        'const responseSchemaVersion = $responseVersion;\n',
    docs: _reference(
      File(docs).readAsStringSync(),
      policyVersion,
      responseVersion,
    ),
    resultPath: _json(result),
    export: _json(_exportSchema(result)),
    ...renderPolicyPatterns(policy),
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
