// Explicit composition and direct owning seams require these imports; a barrel would obscure dependency direction.
// ignore_for_file: number-of-imports

import 'package:archway/src/inspection/dart_adapter.dart';

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:archway/src/cli/cli.dart';
import 'package:archway/src/inspection/inspection.dart';
import 'package:archway/src/plan/policy_definition.dart';
import 'package:test/test.dart';

import 'support/dart_fixture.dart'
    show dartFixture, dartPolicy, siblingContextFixture;
import 'support/dart_part_budget_fixture.dart';
import 'support/json_values.dart';

// Rejected siblings, inactive URI closure and conflicting package contexts must
// preserve proved forward facts without inventing a unique part owner. Exact
// range controls distinguish budget exhaustion from unrelated owner uncertainty.
// ignore: source-lines-of-code, halstead-volume, maintainability-index
void main() {
  test(
    'analyzer-excluded named owner outside lib keeps membership unproved',
    () async {
      final root = await dartFixture(
        main: "library shared; part 'piece.dart';",
      );
      await File.fromUri(root.uri.resolve('lib/app/piece.dart'))
          .writeAsString('part of shared;');
      final second = File.fromUri(root.uri.resolve('bin/alternate.dart'));
      await second.create(recursive: true);
      await second.writeAsString(
        "library shared; part '../lib/app/piece.dart';",
      );
      final options = File.fromUri(root.uri.resolve('analysis_options.yaml'));
      await options.writeAsString('analyzer:\n  exclude: []\n');
      final selection = RepositorySelection(root.path);
      final control = await Inspection(adapter: dartAdapterBinding)
          .check(selection);
      expect(control.status, 'incomplete');
      await options.writeAsString(
        'analyzer:\n  exclude: [bin/alternate.dart]\n',
      );
      final excluded = await Inspection(adapter: dartAdapterBinding)
          .check(selection);
      expect(excluded.status, 'incomplete');
      expect(excluded.payload['facts'], control.payload['facts']);
      expect(
        jsonObjects(excluded.payload['unknowns']).map((issue) => issue['code']),
        contains('DART_PART_OWNER_UNPROVEN'),
      );
    },
  );

  test('rejected sibling refuses URI ownership without losing the proved forward target', () async {
    final root = await siblingContextFixture();
    await File('${root.path}/z/analysis_options.yaml').writeAsString(
      'plugins:\n  custom_analyzer:\n    path: tools/custom_analyzer\n',
    );
    final report = await Inspection(adapter: dartAdapterBinding)
        .check(RepositorySelection(root.path));
    expect(report.status, 'incomplete');
    final edges = jsonObjects(jsonObject(report.payload['facts'])['edges']);
    final forward = edges.singleWhere(
      (edge) => edge['source'] == 'a/lib/entry.dart' && edge['kind'] == 'part',
    );
    final reverse = edges.singleWhere(
      (edge) =>
          edge['source'] == 'a/lib/helper.dart' && edge['kind'] == 'part_of',
    );
    expect(jsonObject(forward['resolution'])['kind'], 'local');
    expect(jsonObject(forward['resolution'])['path'], 'a/lib/helper.dart');
    expect(jsonObject(reverse['resolution'])['kind'], 'unresolved');
    final unproved = jsonObjects(report.payload['unknowns'])
        .where((issue) => issue['code'] == 'DART_PART_OWNER_UNPROVEN');
    expect(unproved.map((issue) => issue['path']).toSet(), {
      'a/lib/entry.dart',
      'a/lib/helper.dart',
    });
    expect(
      jsonObjects(report.payload['violations']).map((issue) => issue['path']),
      containsAll(['a/lib/entry.dart', 'm/lib/entry.dart']),
    );
    expect(jsonObject(report.payload['input_identity'])['rechecked'], true);
  });
  test('inactive conditional file-URI closure participates in named-part uniqueness', () async {
    final root = await dartFixture();
    final outside = await Directory(
      await Directory.systemTemp.resolveSymbolicLinks(),
    ).createTemp('archway-owner-closure-');
    addTearDown(() => outside.delete(recursive: true));
    final part = File('${root.path}/lib/core/private.dart');
    await part.writeAsString('part of named_app; class Thing {}');
    await File('${root.path}/lib/core/fallback.dart')
        .writeAsString('class Fallback {}');
    await File('${outside.path}/bridge.dart')
        .writeAsString("export 'owner.dart';");
    await File('${outside.path}/owner.dart')
        .writeAsString("library named_app; part '${part.uri}';");
    await File('${root.path}/lib/app/main.dart').writeAsString(
      "library named_app; export '../core/fallback.dart' if (dart.library.html) '${File('${outside.path}/bridge.dart').uri}'; part '../core/private.dart';",
    );
    final report = await Inspection(adapter: dartAdapterBinding)
        .check(RepositorySelection(root.path));
    expect(report.status, 'incomplete');
    final edges = jsonObjects(jsonObject(report.payload['facts'])['edges']);
    expect(edges.singleWhere((e) => e['kind'] == 'part_of')['resolution'], {
      'kind': 'unresolved',
    });
    expect(
      jsonObject(
        edges.singleWhere((e) => e['kind'] == 'part')['resolution'],
      )['path'],
      'lib/core/private.dart',
    );
    final inputs = jsonObjects(
      jsonObject(report.payload['input_identity'])['inputs'],
    );
    expect(
      inputs.any(
        (i) =>
            jsonObject(i['location'])['canonical_file_uri'] ==
            File('${outside.path}/owner.dart').uri.toString(),
      ),
      true,
    );

    // The part target is still compiler-known when its origin join fails.
    // Keep that failure separate from the already ambiguous owner discovery.
    final configFile = File('${root.path}/.dart_tool/package_config.json');
    final config = jsonObject(jsonDecode(await configFile.readAsString()));
    jsonObjects(config['packages']).add({
      'name': 'pretender',
      'rootUri': '../lib/core/',
      'packageUri': '',
      'languageVersion': '3.13',
    });
    await configFile.writeAsString(jsonEncode(config));
    await File('${root.path}/lib/orphan.dart').writeAsString('class Orphan {}');
    await File('${root.path}/lib/app/main.dart').writeAsString(
      "library named_app; import '../orphan.dart'; export '../core/fallback.dart' if (dart.library.html) '${File('${outside.path}/bridge.dart').uri}'; part '../core/private.dart';",
    );
    final damaged = await Inspection(adapter: dartAdapterBinding)
        .check(RepositorySelection(root.path));
    expect(damaged.status, 'incomplete');
    final damagedEdges = jsonObjects(
      jsonObject(damaged.payload['facts'])['edges'],
    );
    expect(
      damagedEdges,
      isNotEmpty,
      reason: jsonEncode({
        'unknowns': jsonObjects(damaged.payload['unknowns']).take(5).toList(),
        'tool_errors': damaged.payload['tool_errors'],
      }),
    );
    final partEdge = damagedEdges.singleWhere((e) => e['kind'] == 'part');
    expect(partEdge['resolution'], {'kind': 'unresolved'});
    expect(
      jsonObject(
        damagedEdges.singleWhere(
          (e) => e['specifier'] == '../orphan.dart',
        )['resolution'],
      )['kind'],
      'local',
    );
    final mainUnknowns = jsonObjects(damaged.payload['unknowns'])
        .where(
          (u) =>
              u['path'] == 'lib/app/main.dart' &&
              jsonEncode(u['source_range']) ==
                  jsonEncode(partEdge['source_range']),
        )
        .map((u) => u['code']);
    expect(
      mainUnknowns,
      containsAll(['UNRESOLVED_IMPORT', 'DART_PART_OWNER_UNPROVEN']),
    );
    expect(
      jsonObjects(damaged.payload['violations']).map((v) => v['code']),
      contains('LOCAL_TARGET_UNOWNED'),
    );
  });

  // _budgetReportWitness asserts the real CLI report and both evidence groups.
  // ignore: missing-test-assertion
  test(
    'small count exhaustion retains the matched import denial and distinct owner reasons',
    () => _budgetReportWitness(literalScale: false),
  );

  // Reuse the same CLI report assertions at the literal candidate limit.
  // ignore: missing-test-assertion
  test(
    'count exhaustion reports named uncertainty while retaining independent evidence',
    () => _budgetReportWitness(literalScale: true),
    skip: Platform.environment['ARCHWAY_PART_BUDGET'] == '1'
        ? false
        : 'opt-in 100001-file report case',
    timeout: const Timeout(Duration(minutes: 3)),
  );

  test('URI parts cannot choose between conflicting context-specific package owners', () async {
    final root = await dartFixture(
      policy: dartPolicy.replaceFirst(
        'package_roots: [./]',
        'package_roots: [lib/app, lib/core]',
      ),
    );
    final part = File('${root.path}/lib/core/private.dart');
    await part.writeAsString("part of 'package:owner/main.dart';");
    for (final name in ['app', 'core']) {
      await Directory('${root.path}/lib/$name/.dart_tool').create();
      await File('${root.path}/lib/$name/.dart_tool/package_config.json')
          .writeAsString(
            jsonEncode({
              'configVersion': 2,
              'packages': [
                {
                  'name': 'owner',
                  'rootUri': '../',
                  'packageUri': './',
                  'languageVersion': '3.13',
                },
              ],
            }),
          );
      await File('${root.path}/lib/$name/main.dart')
          .writeAsString("part '${part.uri}';");
    }
    final report = await Inspection(adapter: dartAdapterBinding)
        .check(RepositorySelection(root.path));
    expect(report.status, 'incomplete');
    final edges = jsonObjects(jsonObject(report.payload['facts'])['edges']);
    expect(edges.singleWhere((e) => e['kind'] == 'part_of')['resolution'], {
      'kind': 'unresolved',
    });
    expect(
      jsonObjects(report.payload['unknowns']).map((u) => u['code']),
      contains('DART_PART_OWNER_UNPROVEN'),
    );
  });
}

// Both candidate limits exercise one real CLI invocation and the same report
// envelope and retained evidence. Keep preparation and limit selection together
// with that shared invocation so both scales reach the same assertion groups.
// ignore: halstead-volume
Future<void> _budgetReportWitness({required bool literalScale}) async {
  final root = await dartFixture(
    main: "library budgeted;\nimport '../core/private.dart';\npart '../core/member.dart';\n",
  );
  await File('${root.path}/lib/core/member.dart')
      .writeAsString('part of budgeted; class Member {}');
  await File('${root.path}/lib/core/uri_orphan.dart')
      .writeAsString("part of '../app/missing.dart';\n");
  if (literalScale) {
    final external = await createExternalBudgetPackage(100001);
    addTearDown(() => external.delete(recursive: true));
    await selectBudgetPackage(root, external);
  }

  final out = StringBuffer();
  final err = StringBuffer();
  Future<int> check() =>
      CLI().run(['check', '--root', root.path], CliStreams(out, err));
  final exit = literalScale
      ? await check()
      : await runZoned(check, zoneValues: {#archwayDartPartCandidateLimit: 2});
  final report = jsonObject(jsonDecode(out.toString()));
  expect(err.toString(), '');
  expect(exit, 2);
  expect(report['exit_code'], exit);
  expect(report['status'], 'incomplete');
  final payload = jsonObject(report['payload']);
  _expectRetainedImportDenial(payload);
  _expectPartOwnerUncertainty(payload, literalScale ? 100000 : 2);
}

// Keep the literal import range with its project, path and local resolution
// assertions and its matched denial. An unrelated diagnostic cannot establish
// retained evidence for that fact.
// ignore: halstead-volume
void _expectRetainedImportDenial(Map<String, Object?> payload) {
  final edges = jsonObjects(jsonObject(payload['facts'])['edges']);
  final imported = edges.singleWhere(
    (edge) =>
        edge['source'] == 'lib/app/main.dart' &&
        edge['kind'] == 'import' &&
        edge['specifier'] == '../core/private.dart',
  );
  const importRange = {
    'path': 'lib/app/main.dart',
    'start': {'line': 2, 'column': 1},
    'end': {'line': 2, 'column': 31},
  };
  expect(imported['project_id'], 'app');
  expect(imported['source_range'], importRange);
  expect(jsonObject(imported['resolution'])['kind'], 'local');
  expect(jsonObject(imported['resolution'])['path'], 'lib/core/private.dart');
  final matchedDenials = jsonObjects(payload['violations']).where(
    (violation) =>
        violation['code'] == 'DEPENDENCY_NOT_ALLOWED' &&
        violation['path'] == imported['source'] &&
        violation['project_id'] == imported['project_id'] &&
        jsonEncode(violation['source_range']) == jsonEncode(importRange),
  );
  expect(matchedDenials, hasLength(1));
}

// Named discovery exhaustion and the unrelated URI orphan have distinct reasons.
void _expectPartOwnerUncertainty(
  Map<String, Object?> payload,
  int candidateLimit,
) {
  final ownerUnknowns = jsonObjects(payload['unknowns'])
      .where((issue) => issue['code'] == 'DART_PART_OWNER_UNPROVEN');
  final namedIssue = ownerUnknowns.singleWhere(
    (issue) =>
        issue['path'] == 'lib/app/main.dart' &&
        jsonEncode(issue['source_range']) ==
            jsonEncode({
              'path': 'lib/app/main.dart',
              'start': {'line': 3, 'column': 1},
              'end': {'line': 3, 'column': 28},
            }),
  );
  expect(namedIssue['project_id'], 'app');
  expect(
    namedIssue['message'],
    contains(
      'Part-owner discovery candidate budget exhausted ($candidateLimit context-path candidates).',
    ),
  );
  final uriIssue = ownerUnknowns.singleWhere(
    (issue) => issue['path'] == 'lib/core/uri_orphan.dart',
  );
  expect(uriIssue['project_id'], 'app');
  expect(uriIssue['source_range'], {
    'path': 'lib/core/uri_orphan.dart',
    'start': {'line': 1, 'column': 1},
    'end': {'line': 1, 'column': 31},
  });
  expect(uriIssue['message'], isNot(contains('budget exhausted')));
}
