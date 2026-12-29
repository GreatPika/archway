import 'dart:convert';
import 'dart:io';

import 'package:archway/src/cli/cli_output.dart' show CliStatus;
import 'package:archway/src/cli/invocation.dart';

import '../../contracts/run_tests.dart' show contractHashes;
import 'generate_policy_path_pattern.dart'
    show policySchemaSource, extendedPolicySchemaSource, renderPolicyPatterns;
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

String _reference(
  String source,
  int policy,
  int response,
  (int, int) extended,
) {
  final grammar = _block(source, 'CLI grammar', commandGrammar);
  return _block(grammar, 'Exact status/exit mapping', [
    'Policy version: $policy',
    'JSON schema version: $response',
    'Extended policy / JSON schema: ${extended.$1} / ${extended.$2}',
    '',
    for (final status in CliStatus.values)
      '${status.wireName}: ${status.exitCode}',
  ]);
}

int _version(_Json schema, String field) =>
    ((schema['properties'] as _Json)[field] as _Json)['const'] as int;

const _nullPayload = {'type': 'null'};

_Json _payload(String command) {
  if (const {
    'validate',
    'owner',
    'check',
    'init',
    'skill',
    'setup',
  }.contains(command)) {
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

void _projectResults(_Json result, {bool extended = false}) {
  final commands = Invocation.commands
      .where((name) => name != 'export' && name != 'setup')
      .toList();
  if (extended) commands.add('setup');
  final fields = result['properties'] as _Json;
  result[r'$id'] =
      'urn:archway:public-result:${_version(result, 'schema_version')}';
  fields['command'] = {
    'enum': [...commands, null],
  };
  fields.addAll(_statusFields(CliStatus.values));
  result['oneOf'] = _commandOutcomes(commands);
}

// The closed command/status table is reviewed as a unit. Splitting out setup
// would hide differences between legacy and extended envelopes.
// ignore: halstead-volume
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
    if (commands.contains('setup'))
      _outcome(CliStatus.error, commands: 'setup', payload: _nullPayload),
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

_Json _exportSchema(_Json result, {bool extended = false}) {
  final statuses = extended ? CliStatus.values : _exportStatuses;
  final schema = <String, Object?>{
    r'$schema': result[r'$schema'],
    r'$id':
        'urn:archway:export-diagnostics:${_version(result, 'schema_version')}',
    'type': 'object',
    'properties': _exportFields(result['properties'] as _Json, statuses),
    'required': result['required'] as List<Object?>,
    'additionalProperties': false,
    r'$defs': null,
    'oneOf': [for (final status in statuses) _outcome(status)],
    'allOf': _diagnosticRules(result),
  };
  schema[r'$defs'] = _exportDefinitions(schema, result[r'$defs'] as _Json);
  return schema;
}

_Json _exportFields(_Json source, List<CliStatus> statuses) => {
  ...source,
  'command': {'const': 'export'},
  ..._statusFields(statuses),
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

String _receipt(_Json manifest, int policy, int response, (int, int) extended) {
  final hashes = contractHashes(Directory('contracts'));
  final changed =
      !sameJson(hashes, manifest['files']) ||
      manifest['policy_version'] != policy ||
      manifest['public_schema_version'] != response ||
      manifest['extended_policy_version'] != extended.$1 ||
      manifest['extended_public_schema_version'] != extended.$2;
  return _json({
    ...manifest,
    'policy_version': policy,
    'public_schema_version': response,
    'extended_policy_version': extended.$1,
    'extended_public_schema_version': extended.$2,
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

typedef _Versions = (int, int);

_Versions _projectPair(
  Map<String, String> outputs,
  _Json policy, {
  required bool extended,
}) {
  final suffix = extended ? '-v7' : '';
  final path = 'contracts/json/public-result$suffix.schema.json';
  final result = _read(path);
  _projectResults(result, extended: extended);
  _projectNamedSelector(result, policy);
  outputs[path] = _json(result);
  outputs['contracts/json/export-diagnostics$suffix.schema.json'] = _json(
    _exportSchema(result, extended: extended),
  );
  return (_version(policy, 'version'), _version(result, 'schema_version'));
}

void _generate(bool check) {
  const docs = 'contracts/json/public-contract.md';
  final manifest = _read(_manifest);
  final policy = File(policySchemaSource).readAsStringSync();
  final extendedPolicy = _read(extendedPolicySchemaSource);
  final outputs = renderPolicyPatterns(policy, extended: extendedPolicy);
  final (policyVersion, responseVersion) = _projectPair(
    outputs,
    jsonDecode(policy) as _Json,
    extended: false,
  );
  final extended = _projectPair(outputs, extendedPolicy, extended: true);
  // Bootstrap cannot import Core. Generate both copies together and compare
  // them with their respective schema inputs in --check.
  outputs['lib/src/bootstrap/policy_version.g.dart'] =
      '// Generated by tool/validation/generate_contracts.dart. Do not edit.\n'
      'const policyVersion = $policyVersion;\n'
      'const extendedPolicyVersion = ${extended.$1};\n';
  outputs['lib/src/cli/response_version.g.dart'] =
      '// Generated by tool/validation/generate_contracts.dart. Do not edit.\n'
      'const responseSchemaVersion = $responseVersion;\n'
      'const extendedResponseSchemaVersion = ${extended.$2};\n';
  outputs[docs] = _reference(
    File(docs).readAsStringSync(),
    policyVersion,
    responseVersion,
    extended,
  );
  for (final entry in outputs.entries) {
    _update(entry.key, entry.value, check);
  }
  // Hash the files after publication so a failed write cannot certify stale bytes.
  _update(
    _manifest,
    _receipt(manifest, policyVersion, responseVersion, extended),
    check,
  );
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
