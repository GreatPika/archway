import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:archway/src/cli/cli.dart';
import 'package:crypto/crypto.dart';

import '../support/dart_fixture.dart';

import '../../contracts/json/oracle/reachability.dart';
import '../../tool/validation/json_schema.dart';
import '../support/json_values.dart';
import 'contract_json.dart';

const _a = (path: 'lib/a.dart', key: null, uri: null);
const _b = (path: 'unowned/b.dart', key: null, uri: null);
const _z = (path: 'outside/z.dart', key: null, uri: null);
const _context =
    'dart:web:86599d4922183a854d817fda3ff6e3cc01e14b2449d41582d64018ac0f22318e';

// Keep the five authored finite corpus judgments and corruption tables at one public seam.
// ignore: source-lines-of-code, halstead-volume, maintainability-index, cyclomatic-complexity
void main() {
  test('real competing paths expose every selected structured hop in both views', () async {
    final root = await dartFixture(
      main: "import 'a.dart';\nimport 'b.dart';\n",
      policy:
          '$dartPolicy\nforbidden_reachability: {ban: {from: [{path: lib/app/main.dart}], to: [{dependency: dart:io}], ignore_edges: [{from: lib/app/a.dart, to: {path: lib/app/tail.dart}}]}}\n',
    );
    for (final (name, contents) in [
      ('a', "import 'tail.dart';\n"),
      ('b', "import 'tail.dart';\n"),
      ('tail', "import 'dart:io';\n"),
    ]) {
      await File('${root.path}/lib/app/$name.dart').writeAsString(contents);
    }
    final descriptor = {
      'excluded_paths': <String>[],
      'included_paths': ['./'],
      'options_paths': <String>[],
      'package_config_path': '.dart_tool/package_config.json',
      'root': './',
      'sdk_version': Platform.version.split(' ').first,
    };
    final context =
        'dart:app:${sha256.convert(utf8.encode(jsonEncode(descriptor)))}';
    for (final detail in [
      <String>[],
      ['--detail', 'full'],
    ]) {
      final output = StringBuffer(), error = StringBuffer();
      expect(
        await CLI().run([
          '--root',
          root.path,
          'check',
          ...detail,
        ], CliStreams(output, error)),
        1,
        reason: output.toString(),
      );
      expect(error.toString(), isEmpty);
      final payload = jsonObject(
        jsonObject(jsonDecode(output.toString()))['payload'],
      );
      final finding = jsonObjects(payload['violations']).single;
      expect(finding['witness'], [
        for (final (source, target, targetOwner, line, end) in [
          ('lib/app/main.dart', 'lib/app/b.dart', 'app', 2, 17),
          ('lib/app/b.dart', 'lib/app/tail.dart', 'app', 1, 20),
          ('lib/app/tail.dart', 'dart:io', null, 1, 18),
        ])
          {
            'dependency': {
              'source': source,
              'target': target,
              'source_module_id': 'app',
              'target_module_id': targetOwner,
              'kind': 'import',
              'branch': 0,
            },
            'project_id': 'app',
            'context_id': context,
            'source_range': {
              'path': source,
              'start': {'line': line, 'column': 1},
              'end': {'line': line, 'column': end},
            },
          },
      ]);
    }
  });
  test('pins parallel and non-witness occurrences before judging a report', () {
    final facts = [
      _fact('lib/a.dart', 'unowned/b.dart', 2),
      _fact('lib/a.dart', 'unowned/b.dart', 10),
      _fact('unowned/b.dart', 'outside/z.dart', 3),
    ];
    final inventory = ReachabilityInventory(
      facts: facts,
      rules: const [],
      complete: true,
    );
    final valid = _report(facts);
    _accepts(valid, inventory);
    for (var omitted = 0; omitted < facts.length; omitted++) {
      final corrupt = _report([...facts]..removeAt(omitted));
      expect(
        () => verifyReachability(corrupt, inventory),
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'message',
            contains('inventory'),
          ),
        ),
      );
    }
    final extra = _report([...facts, facts.first]);
    expect(() => verifyReachability(extra, inventory), throwsFormatException);
  });
  test(
    'checks shortest positive proof and every diagnostic field and channel',
    () {
      final facts = [
        _fact('lib/a.dart', 'unowned/b.dart', 10),
        _fact('unowned/b.dart', 'outside/z.dart', 3),
        _fact('lib/a.dart', 'unowned/b.dart', 2),
        _fact('lib/a.dart', 'unowned/c.dart', 1),
        _fact('unowned/c.dart', 'outside/z.dart', 1),
        _fact('unrelated.dart', 'unused.dart', 1),
      ];
      const rule = ReachabilityRule(
        id: 'ban',
        pointer: '/forbidden_reachability/ban',
        sources: {_a},
        targets: {_z},
      );
      final inventory = ReachabilityInventory(
        facts: facts,
        rules: [rule],
        complete: true,
      );
      final valid = _withFinding(_report(facts));
      _accepts(valid, inventory);
      final wrongHop = jsonObject(jsonDecode(jsonEncode(valid)));
      final hops = jsonObjects(
        jsonObjects(jsonObject(wrongHop['payload'])['violations'])
            .single['witness'],
      );
      jsonObject(hops[1]['dependency'])['target'] = 'wrong.dart';
      expect(
        () => verifyReachability(wrongHop, inventory),
        throwsFormatException,
      );
      for (final change in <(String, Object?)>[
        ('message', 'fabricated proof'),
        ('message', _proof.replaceFirst(':2:1-2:20', ':10:1-10:20')),
        ('message', _proof.replaceFirst('unowned/b.dart', 'unowned/c.dart')),
        ('rule_pointer', '/forbidden_reachability/0'),
        ('project_id', 'other'),
        ('path', 'wrong.dart'),
        ('severity', 'warning'),
        ('source_range', _span('lib/a.dart', 10)),
      ]) {
        final corrupt = _withFinding(_report(facts));
        jsonObjects(jsonObject(corrupt['payload'])['violations'])
                .single[change.$1] =
            change.$2;
        expect(
          () => verifyReachability(corrupt, inventory),
          throwsFormatException,
        );
      }
      final partialInventory = ReachabilityInventory(
        facts: facts,
        rules: [rule],
        complete: false,
      );
      for (final channel in ['unknowns', 'tool_errors', 'warnings']) {
        final corrupt = _partial(_withFinding(_report(facts)));
        final payload = jsonObject(corrupt['payload']);
        final finding = jsonObjects(payload['violations']).single;
        (payload[channel] as List<Object?>).add({...finding});
        expect(
          () => verifyReachability(corrupt, partialInventory),
          _wrongChannel,
        );
      }
      final omitted = _report([facts[0], ...facts.skip(3)]);
      expect(
        () => verifyReachability(omitted, inventory),
        throwsFormatException,
      );
      expect(
        () => verifyReachability(_report(facts), inventory),
        throwsFormatException,
      );
      final duplicate = _withFinding(_report(facts));
      final violations = jsonObjects(
        jsonObject(duplicate['payload'])['violations'],
      );
      jsonObject(duplicate['payload'])['violations'] = [
        ...violations,
        ...violations,
      ];
      expect(
        () => verifyReachability(duplicate, inventory),
        throwsFormatException,
      );
    },
  );

  test('masks exact directed pairs per rule and gates absence on authored completeness', () {
    final facts = [
      _fact('lib/a.dart', 'unowned/b.dart', 2),
      _fact('unowned/b.dart', 'outside/z.dart', 3),
    ];
    const missing = ReachabilityException(
      _b,
      _a,
      '/forbidden_reachability/ban/ignore_edges/1',
    );
    const ignored = ReachabilityException(
      _a,
      _b,
      '/forbidden_reachability/ban/ignore_edges/0',
    );
    const rule = ReachabilityRule(
      id: 'ban',
      pointer: '/forbidden_reachability/ban',
      sources: {_a},
      targets: {_z},
      exceptions: [
        ignored,
        missing,
        ReachabilityException(
          _b,
          _a,
          '/forbidden_reachability/ban/ignore_edges/2',
        ),
      ],
    );
    final complete = ReachabilityInventory(
      facts: facts,
      rules: [rule],
      complete: true,
    );
    final valid = _report(facts);
    jsonObject(valid['payload'])['warnings'] = [_warning()];
    _accepts(valid, complete);
    expect(
      () => verifyReachability(_withFinding(_report(facts)), complete),
      throwsFormatException,
    );
    final partial = ReachabilityInventory(
      facts: facts,
      rules: [rule],
      complete: false,
    );
    final incomplete = _partial(_report(facts));
    _accepts(incomplete, partial);
    final premature = _partial(_report(facts));
    jsonObject(premature['payload'])['warnings'] = [_warning()];
    expect(() => verifyReachability(premature, partial), throwsFormatException);
    expect(() => verifyReachability(valid, partial), throwsFormatException);
    for (final field in [
      'rule_pointer',
      'path',
      'project_id',
      'source_range',
      'message',
    ]) {
      final corrupt = _report(facts);
      jsonObject(corrupt['payload'])['warnings'] = [
        {..._warning(), field: 'wrong'},
      ];
      expect(
        () => verifyReachability(corrupt, complete),
        throwsFormatException,
      );
    }
    for (final channel in ['violations', 'diagnostics']) {
      final corrupt = _report(facts);
      final payload = jsonObject(corrupt['payload']);
      payload['warnings'] = [_warning()];
      (channel == 'diagnostics' ? corrupt : payload)[channel] = [_warning()];
      if (channel == 'violations') {
        corrupt['status'] = 'negative';
        corrupt['exit_code'] = 1;
      }
      expect(() => verifyReachability(corrupt, complete), _wrongChannel);
    }
  });

  test(
    'admits proved terminal occurrences with ranked numeric original evidence',
    () {
      const terminal = (
        path: null,
        key: 'package:proved',
        uri: 'package:alias/z.dart',
      );
      final facts = [
        _fact('lib/a.dart', 'unowned/b.dart', 2),
        ReachabilityFact(
          {
            ..._named(
              'unowned/b.dart',
              'package:proved',
              'package:alias/z.dart',
              3,
            ).wire,
            'specifier': 'alias',
          },
          provedKey: 'package:proved',
          branch: 1,
        ),
        _named('unowned/b.dart', 'package:proved', 'package:alias/z.dart', 3),
        _named('lib/a.dart', 'package:other', 'package:alias/z.dart', 1),
        _named('lib/a.dart', null, 'package:alias/z.dart', 1),
        ReachabilityFact({
          ..._fact('lib/a.dart', 'outside/z.dart', 1).wire,
          'kind': 'part_of',
        }),
        ReachabilityFact({
          ..._fact('lib/a.dart', 'outside/z.dart', 1).wire,
          'resolution': {'kind': 'unresolved'},
        }),
        _fact('alias/z.dart', 'outside/z.dart', 1),
      ];
      const rule = ReachabilityRule(
        id: 'ban',
        pointer: '/forbidden_reachability/ban',
        sources: {_a},
        targets: {terminal},
      );
      final inventory = ReachabilityInventory(
        facts: facts,
        rules: [rule],
        complete: false,
      );
      final valid = _partial(_withFinding(_report(facts)));
      jsonObjects(jsonObject(valid['payload'])['violations'])
          .single['message'] = _proof.replaceFirst(
        '"outside/z.dart"',
        'dependency("package:proved", "package:alias/z.dart")',
      );
      jsonObjects(jsonObject(valid['payload'])['violations'])
          .single['witness'] = [
        _hop('lib/a.dart', 'unowned/b.dart', 2),
        _hop('unowned/b.dart', 'package:proved', 3),
      ];
      _accepts(valid, inventory);
      final wrongKey = [...facts];
      for (final index in [1, 2]) {
        wrongKey[index] = ReachabilityFact(
          facts[index].wire,
          provedKey: 'package:alias',
        );
      }
      expect(
        () => verifyReachability(
          valid,
          ReachabilityInventory(
            facts: wrongKey,
            rules: [rule],
            complete: false,
          ),
        ),
        throwsFormatException,
      );
      const outside = ReachabilityRule(
        id: 'outside',
        pointer: '/forbidden_reachability/outside',
        sources: {_a},
        targets: {_z},
      );
      _accepts(
        _partial(_report(facts)),
        ReachabilityInventory(facts: facts, rules: [outside], complete: false),
      );
      for (final change in <(String, Object?)>[
        ('project_id', null),
        ('context_id', ''),
        ('source_range', _span('wrong.dart', 2)),
        (
          'source_range',
          {
            'path': 'lib/a.dart',
            'start': {'line': '2', 'column': 1},
            'end': {'line': 2, 'column': 20},
          },
        ),
      ]) {
        final malformed = [
          ReachabilityFact({...facts.first.wire, change.$1: change.$2}),
        ];
        expect(
          () => verifyReachability(
            _report(malformed),
            ReachabilityInventory(
              facts: malformed,
              rules: const [],
              complete: true,
            ),
          ),
          throwsFormatException,
        );
      }
    },
  );

  test('compares the entire reverse chain and requires positive complete verdicts', () {
    const d = (path: 'lib/d.dart', key: null, uri: null);
    final facts = [
      _fact('lib/a.dart', 'lib/c.dart', 1),
      _fact('lib/c.dart', 'lib/e.dart', 1),
      _fact('lib/d.dart', 'lib/b.dart', 2),
      _fact('lib/b.dart', 'lib/e.dart', 3),
      _fact('lib/e.dart', 'outside/z.dart', 4),
      _fact('outside/z.dart', 'lib/a.dart', 5),
    ];
    const rule = ReachabilityRule(
      id: 'ban',
      pointer: '/forbidden_reachability/ban',
      sources: {_a, d},
      targets: {_z},
    );
    final inventory = ReachabilityInventory(
      facts: facts,
      rules: [rule],
      complete: true,
    );
    final valid = _withFinding(_report(facts));
    final finding = jsonObjects(jsonObject(valid['payload'])['violations'])
        .single;
    finding['witness'] = [
      _hop('lib/d.dart', 'lib/b.dart', 2),
      _hop('lib/b.dart', 'lib/e.dart', 3),
      _hop('lib/e.dart', 'outside/z.dart', 4),
    ];
    finding['path'] = 'lib/d.dart';
    finding['source_range'] = _span('lib/d.dart', 2);
    finding['message'] =
        'Forbidden reachability rule "ban": "lib/d.dart" → "lib/b.dart" → "lib/e.dart" → "outside/z.dart". Edges: "lib/d.dart":2:1-2:20 (project "web", context "$_context"); "lib/b.dart":3:1-3:20 (project "web", context "$_context"); "lib/e.dart":4:1-4:20 (project "web", context "$_context").';
    _accepts(valid, inventory);
    _accepts(
      valid,
      ReachabilityInventory(
        facts: facts.reversed.toList(),
        rules: [rule],
        complete: true,
      ),
    );
    final corrupt = jsonObject(jsonDecode(jsonEncode(valid)));
    corrupt['status'] = 'incomplete';
    corrupt['exit_code'] = 2;
    expect(() => verifyReachability(corrupt, inventory), throwsFormatException);
    const returns = ReachabilityRule(
      id: 'ban',
      pointer: '/forbidden_reachability/ban',
      sources: {_a},
      targets: {_a},
    );
    final positive = _withFinding(_report(facts));
    final returnFinding = jsonObjects(
      jsonObject(positive['payload'])['violations'],
    ).single;
    returnFinding['witness'] = [
      _hop('lib/a.dart', 'lib/c.dart', 1),
      _hop('lib/c.dart', 'lib/e.dart', 1),
      _hop('lib/e.dart', 'outside/z.dart', 4),
      _hop('outside/z.dart', 'lib/a.dart', 5),
    ];
    returnFinding['source_range'] = _span('lib/a.dart', 1);
    returnFinding['message'] =
        'Forbidden reachability rule "ban": "lib/a.dart" → "lib/c.dart" → "lib/e.dart" → "outside/z.dart" → "lib/a.dart". Edges: "lib/a.dart":1:1-1:20 (project "web", context "$_context"); "lib/c.dart":1:1-1:20 (project "web", context "$_context"); "lib/e.dart":4:1-4:20 (project "web", context "$_context"); "outside/z.dart":5:1-5:20 (project "web", context "$_context").';
    _accepts(
      positive,
      ReachabilityInventory(facts: facts, rules: [returns], complete: true),
    );
    _accepts(
      _report(facts.take(1).toList()),
      ReachabilityInventory(
        facts: facts.take(1).toList(),
        rules: [returns],
        complete: true,
      ),
    );
  });
}

Map<String, Object?> _span(String source, int line) => {
  'path': source,
  'start': {'line': line, 'column': 1},
  'end': {'line': line, 'column': 20},
};

ReachabilityFact _fact(String source, String target, int line) =>
    ReachabilityFact({
      'project_id': 'web',
      'context_id': _context,
      'source': source,
      'source_range': _span(source, line),
      'kind': 'import',
      'specifier': './target',
      'type_only': false,
      'resolution': {
        'kind': 'local',
        'path': target,
        'canonical_file_uri': 'file:///repo/$target',
        'via_path': null,
      },
    });

// Update the fixture coverage and fact counts together so corruption cases remain coherent reports.
// ignore: halstead-volume
Map<String, Object?> _report(List<ReachabilityFact> facts) {
  final result = readContractJson(
    Directory('contracts/json/fixtures'),
    'check-complete-fact.json',
  );
  final payload = jsonObject(result['payload']);
  jsonObject(payload['facts'])['edges'] = [
    for (final fact in facts) jsonDecode(jsonEncode(fact.wire)),
  ];
  jsonObject(payload['observed'])['edges'] = facts.length;
  final coverage = jsonObject(payload['coverage']);
  final template = jsonObjects(coverage['files']).single;
  final sources = facts.map((fact) => fact.wire['source']).toSet().toList();
  coverage['files'] = [
    for (final source in sources) {...template, 'path': source},
  ];
  final project = jsonObjects(coverage['projects']).single;
  project['files'] = sources.length;
  project['analyzed_files'] = sources.length;
  jsonObject(payload['observed'])['files'] = sources.length;
  jsonObject(payload['observed'])['analyzed_files'] = sources.length;
  return result;
}

const _proof =
    'Forbidden reachability rule "ban": "lib/a.dart" → "unowned/b.dart" → "outside/z.dart". Edges: "lib/a.dart":2:1-2:20 (project "web", context "$_context"); "unowned/b.dart":3:1-3:20 (project "web", context "$_context").';

Map<String, Object?> _withFinding(Map<String, Object?> result) {
  result['status'] = 'negative';
  result['exit_code'] = 1;
  jsonObject(result['payload'])['violations'] = [
    {
      'witness': [
        _hop('lib/a.dart', 'unowned/b.dart', 2),
        _hop('unowned/b.dart', 'outside/z.dart', 3),
      ],
      'code': 'REACHABILITY_FORBIDDEN',
      'recovery_hints': <String>[],
      'severity': 'error',
      'message': _proof,
      'rule_pointer': '/forbidden_reachability/ban',
      'path': 'lib/a.dart',
      'source_range': _span('lib/a.dart', 2),
      'project_id': 'web',
    },
  ];
  return result;
}

Map<String, Object?> _warning() => {
  'code': 'REACHABILITY_EXCEPTION_UNUSED',
  'recovery_hints': <String>[],
  'severity': 'warning',
  'message': 'Unused reachability exception for rule "ban": "unowned/b.dart" → "lib/a.dart".',
  'rule_pointer': '/forbidden_reachability/ban/ignore_edges/1',
  'path': null,
  'source_range': null,
  'project_id': null,
};

Map<String, Object?> _partial(Map<String, Object?> result) {
  result['status'] = 'incomplete';
  result['exit_code'] = 2;
  final payload = jsonObject(result['payload']);
  payload['analysis_complete'] = false;
  jsonObjects(jsonObject(payload['coverage'])['projects']).single['status'] =
      'partial';
  payload['unknowns'] = [
    {
      'code': 'INDEPENDENT_UNKNOWN',
      'severity': 'error',
      'message': 'Independent evidence remains unavailable.',
      'rule_pointer': null,
      'path': null,
      'source_range': null,
      'project_id': null,
      'recovery_hints': <String>[],
    },
  ];
  return result;
}

ReachabilityFact _named(String source, String? key, String uri, int line) =>
    ReachabilityFact({
      ..._fact(source, 'unused.dart', line).wire,
      'resolution': {'kind': 'external', 'identity': uri},
    }, provedKey: key);

void _accepts(Map<String, Object?> result, ReachabilityInventory inventory) {
  final schema = ContractSchema(
    readContractJson(Directory('contracts/json'), 'public-result.schema.json'),
  );
  expect(schema.errors(result), isEmpty);
  expect(() => verifyReachability(result, inventory), returnsNormally);
}

Matcher get _wrongChannel => throwsA(
  isA<FormatException>().having(
    (error) => error.message,
    'message',
    'reachability diagnostic in wrong channel',
  ),
);

Map<String, Object?> _hop(String source, String target, int line) => {
  'dependency': {
    'source': source,
    'target': target,
    'source_module_id': null,
    'target_module_id': null,
    'kind': 'import',
    'branch': 0,
  },
  'project_id': 'web',
  'context_id': _context,
  'source_range': _span(source, line),
};
