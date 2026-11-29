import 'dart:convert';
import 'dart:io';

import 'package:archway/src/inspection/inspection.dart';
import 'package:archway/src/plan/policy_definition.dart';
import 'package:test/test.dart';

import 'dart_inspection_test.dart' show dartFixture, dartPolicy;
import 'support/dart_part_budget_fixture.dart';
import 'support/json_values.dart';

// Keep part-owner ambiguity and discovery exhaustion together at the Inspection seam.
// ignore: source-lines-of-code, halstead-volume, maintainability-index
void main() {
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
    final report = await Inspection().check(RepositorySelection(root.path));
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
    final damaged = await Inspection().check(RepositorySelection(root.path));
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

  test(
    'count exhaustion reports named uncertainty while retaining independent evidence',
    () async {
      final root = await dartFixture(
        main: "library budgeted; import '../core/private.dart'; part '../core/member.dart';\n",
      );
      await File('${root.path}/lib/core/member.dart')
          .writeAsString('part of budgeted; class Member {}');
      await File('${root.path}/lib/core/uri_orphan.dart')
          .writeAsString("part of '../app/missing.dart';");
      final external = await createExternalBudgetPackage(100001);
      addTearDown(() => external.delete(recursive: true));
      await selectBudgetPackage(root, external);

      final report = await Inspection().check(RepositorySelection(root.path));
      expect(report.status, 'incomplete');
      expect(report.exitCode, 2);
      final edges = jsonObjects(jsonObject(report.payload['facts'])['edges']);
      expect(
        jsonObject(
          edges.singleWhere(
            (edge) => edge['specifier'] == '../core/private.dart',
          )['resolution'],
        )['path'],
        'lib/core/private.dart',
      );
      expect(
        jsonObjects(report.payload['violations']).map((v) => v['code']),
        contains('DEPENDENCY_NOT_ALLOWED'),
      );
      final ownerUnknowns = jsonObjects(report.payload['unknowns'])
          .where((issue) => issue['code'] == 'DART_PART_OWNER_UNPROVEN')
          .toList();
      expect(
        ownerUnknowns
            .where((issue) => issue['path'] == 'lib/app/main.dart')
            .map((issue) => issue['message']),
        contains(contains('candidate budget exhausted')),
      );
      final uriIssue = ownerUnknowns.singleWhere(
        (issue) => issue['path'] == 'lib/core/uri_orphan.dart',
      );
      expect(uriIssue['message'], isNot(contains('budget exhausted')));
    },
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
    final report = await Inspection().check(RepositorySelection(root.path));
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
