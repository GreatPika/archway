import 'package:archway/src/inspection/inspection_adapter_binding.dart';
// Explicit composition and direct owning seams require these imports; a barrel would obscure dependency direction.
// ignore_for_file: number-of-imports

import 'package:archway/src/adapters/dart/dart_adapter.dart';

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:archway/src/cli/cli.dart';
import 'package:archway/src/inspection/inspection.dart';
import 'package:archway/src/core/plan/policy_definition.dart';
import 'package:test/test.dart';

import 'support/dart_fixture.dart'
    show dartFixture, dartPolicy, siblingContextFixture;
import 'support/dart_part_budget_fixture.dart';
import 'support/json_values.dart';

// Rejected siblings, inactive URI closure and conflicting package contexts must
// preserve proved forward facts without inventing a unique part owner. Exact
// range controls distinguish budget exhaustion from unrelated owner uncertainty.
// ignore: source-lines-of-code, halstead-volume, maintainability-index, cyclomatic-complexity
void main() {
  test(
    'complete named inventory with no reciprocal owner reports no candidate',
    () async {
      final root = await dartFixture(main: 'library app;');
      await File('${root.path}/lib/core/private.dart')
          .writeAsString('part of absent;');
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      final issue = jsonObjects(report.payload['unknowns'])
          .singleWhere((issue) => issue['code'] == 'DART_PART_OWNER_UNPROVEN');
      expect(issue['path'], 'lib/core/private.dart');
      expect(issue['project_id'], 'app');
      expect(issue['source_range'], {
        'path': 'lib/core/private.dart',
        'start': {'line': 1, 'column': 1},
        'end': {'line': 1, 'column': 16},
      });
      expect(
        issue['message'],
        'A unique compatible physical part owner is not proven. Complete owner discovery found no compatible reciprocal library.',
      );
      expect(issue['recovery_hints'], [
        'Make the part declaration and reciprocal includes identify one compatible physical library.',
      ]);
      final edge = jsonObjects(jsonObject(report.payload['facts'])['edges'])
          .single;
      expect(edge['resolution'], {'kind': 'unresolved'});
      expect(report.payload['tool_errors'], isEmpty);
    },
  );

  test('incomplete named index reports parsed source gap and preserves forward target', () async {
    final root = await dartFixture(
      main: "library named; part '../core/member.dart';",
    );
    await File('${root.path}/lib/core/member.dart')
        .writeAsString('part of named;');
    await File('${root.path}/lib/core/private.dart').writeAsString('class {');
    final report = await Inspection(
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
    final issues = jsonObjects(report.payload['unknowns'])
        .where((issue) => issue['code'] == 'DART_PART_OWNER_UNPROVEN');
    expect(issues, hasLength(2));
    for (final issue in issues) {
      expect(
        issue['message'],
        'A unique compatible physical part owner is not proven. Owner discovery could not parse ${File('${root.path}/lib/core/private.dart').uri}.',
      );
      expect(issue['recovery_hints'], [
        'Repair the reported owner-discovery input or inventory gap, then rerun inspection.',
      ]);
    }
    final edges = jsonObjects(jsonObject(report.payload['facts'])['edges']);
    expect(edges.singleWhere((edge) => edge['kind'] == 'part')['resolution'], {
      'kind': 'local',
      'path': 'lib/core/member.dart',
      'canonical_file_uri': File('${root.path}/lib/core/member.dart').uri
          .toString(),
      'via_path': null,
    });
    expect(
      edges.singleWhere((edge) => edge['kind'] == 'part_of')['resolution'],
      {'kind': 'unresolved'},
    );
  });

  for (final imported in [false, true]) {
    test(
      '${imported ? 'imported' : 'inventoried'} undecodable owner source stays unavailable without losing forward facts',
      () async {
        final root = await dartFixture(
          main:
              "library named; ${imported ? "import 'package:budget_package/c000000.dart'; " : ''}import '../core/private.dart'; part '../core/member.dart';",
        );
        await File('${root.path}/lib/core/member.dart')
            .writeAsString('part of named;');
        final external = await createExternalBudgetPackage(1);
        addTearDown(() => external.delete(recursive: true));
        final undecodable = File('${external.path}/lib/c000000.dart');
        await undecodable.writeAsBytes([0xff]);
        await selectBudgetPackage(root, external);
        expect(await undecodable.exists(), true);
        final report = await Inspection(
          bindings: InspectionBindings([dartAdapterBinding]),
        ).check(RepositorySelection(root.path));
        expect(await undecodable.exists(), true);
        expect(report.status, 'incomplete');
        final issues = jsonObjects(report.payload['unknowns'])
            .where((issue) => issue['code'] == 'DART_PART_OWNER_UNPROVEN');
        expect(issues, hasLength(2));
        for (final issue in issues) {
          expect(issue['project_id'], 'app');
          expect(
            issue['message'],
            'A unique compatible physical part owner is not proven. ${imported ? 'Reachable' : 'Discovered'} physical owner source is unavailable at ${undecodable.uri}.',
          );
          expect(issue['recovery_hints'], [
            'Repair the reported owner-discovery input or inventory gap, then rerun inspection.',
          ]);
        }
        final edges = jsonObjects(jsonObject(report.payload['facts'])['edges']);
        expect(
          edges.singleWhere((edge) => edge['kind'] == 'part')['resolution'],
          {
            'kind': 'local',
            'path': 'lib/core/member.dart',
            'canonical_file_uri': File('${root.path}/lib/core/member.dart').uri
                .toString(),
            'via_path': null,
          },
        );
        expect(
          edges.singleWhere((edge) => edge['kind'] == 'part_of')['resolution'],
          {'kind': 'unresolved'},
        );
        final independent = edges.singleWhere(
          (edge) => edge['specifier'] == '../core/private.dart',
        );
        expect(independent['project_id'], 'app');
        expect(independent['source'], 'lib/app/main.dart');
        expect(independent['kind'], 'import');
        expect(jsonObject(independent['resolution'])['kind'], 'local');
        expect(
          jsonObject(independent['resolution'])['path'],
          'lib/core/private.dart',
        );
        expect(
          jsonObjects(report.payload['violations']).where(
            (issue) =>
                issue['code'] == 'DEPENDENCY_NOT_ALLOWED' &&
                issue['path'] == 'lib/app/main.dart' &&
                issue['project_id'] == 'app' &&
                jsonEncode(issue['source_range']) ==
                    jsonEncode(independent['source_range']),
          ),
          hasLength(1),
        );
      },
    );
  }

  test('owner package inventory refusal retains native directory and independent provenance', () async {
    final root = await dartFixture(
      main: "library named; part '../core/member.dart';",
    );
    await File('${root.path}/lib/core/member.dart')
        .writeAsString('part of named;');
    final external = await createExternalBudgetPackage(1);
    addTearDown(() => external.delete(recursive: true));
    await selectBudgetPackage(root, external);
    final folder = '${external.path}/lib';
    final originalMode = (Directory(folder).statSync().mode & 0x1ff)
        .toRadixString(8);
    FileSystemException? listingFailure;
    try {
      expect(Process.runSync('chmod', ['000', folder]).exitCode, 0);
      try {
        Directory(folder).listSync();
      } on FileSystemException catch (error) {
        listingFailure = error;
      }
    } finally {
      expect(Process.runSync('chmod', [originalMode, folder]).exitCode, 0);
    }
    if (listingFailure == null) {
      markTestSkipped('Current privileges can list a mode-000 directory.');
      return;
    }
    var refused = false;
    final report =
        await runZoned(
          () =>
              Inspection(bindings: InspectionBindings([dartAdapterBinding]))
                  .check(RepositorySelection(root.path)),
          zoneValues: {
            #archwayDartContextUse:
                (
                  String project,
                  String file,
                  Object context,
                  Object parsedContext,
                ) {
                  if (!refused) {
                    refused = true;
                    expect(
                      Process.runSync('chmod', ['000', folder]).exitCode,
                      0,
                    );
                  }
                },
          },
        ).whenComplete(() {
          expect(Process.runSync('chmod', ['700', folder]).exitCode, 0);
        });
    expect(refused, true);
    final issues = jsonObjects(report.payload['unknowns'])
        .where((issue) => issue['code'] == 'DART_PART_OWNER_UNPROVEN');
    expect(issues, hasLength(2));
    for (final issue in issues) {
      expect(
        issue['message'],
        allOf(
          contains('Package inventory'),
          contains(File(folder).uri.toString()),
          contains('FileSystemException'),
          isNot(contains('absent')),
        ),
      );
      expect(issue['recovery_hints'], [
        'Restore readable owner-discovery inputs for the reported operation, then rerun inspection.',
      ]);
    }
    final mainIssue = issues.singleWhere(
      (issue) => issue['path'] == 'lib/app/main.dart',
    );
    const mainRange = {
      'path': 'lib/app/main.dart',
      'start': {'line': 1, 'column': 16},
      'end': {'line': 1, 'column': 43},
    };
    expect(mainIssue['project_id'], 'app');
    expect(mainIssue['source_range'], mainRange);
    expect(
      issues.singleWhere(
        (issue) => issue['path'] == 'lib/core/member.dart',
      )['source_range'],
      {
        'path': 'lib/core/member.dart',
        'start': {'line': 1, 'column': 1},
        'end': {'line': 1, 'column': 15},
      },
    );
    final provenance = jsonObjects(report.payload['unknowns'])
        .singleWhere((issue) => issue['code'] == 'UNRESOLVED_IMPORT');
    expect(provenance['path'], 'lib/app/main.dart');
    expect(provenance['source_range'], mainRange);
    expect(provenance['recovery_hints'], isNotEmpty);
    final edges = jsonObjects(jsonObject(report.payload['facts'])['edges']);
    expect(edges.singleWhere((edge) => edge['kind'] == 'part')['resolution'], {
      'kind': 'unresolved',
    });
    expect(
      edges.singleWhere((edge) => edge['kind'] == 'part_of')['resolution'],
      {'kind': 'unresolved'},
    );
  }, skip: Platform.isWindows ? 'POSIX directory permission witness.' : false);

  test('URI reciprocal owner parse gap names the actual library', () async {
    final root = await dartFixture(main: 'library app;');
    final owner = File('${root.path}/lib/core/owner.dart');
    await owner.writeAsString("part 'private.dart'; class {");
    await File('${root.path}/lib/core/private.dart')
        .writeAsString("part of 'owner.dart';");
    final report = await Inspection(
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
    final issue = jsonObjects(report.payload['unknowns']).singleWhere(
      (issue) =>
          issue['code'] == 'DART_PART_OWNER_UNPROVEN' &&
          issue['path'] == 'lib/core/private.dart',
    );
    expect(
      issue['message'],
      'A unique compatible physical part owner is not proven. The reciprocal URI owner could not be parsed at ${owner.uri}.',
    );
    expect(issue['source_range'], {
      'path': 'lib/core/private.dart',
      'start': {'line': 1, 'column': 1},
      'end': {'line': 1, 'column': 22},
    });
    expect(issue['recovery_hints'], [
      'Repair the reported owner-discovery input or inventory gap, then rerun inspection.',
    ]);
  });

  test('incompatible part shape explains reciprocal refusal without inventing a forward target', () async {
    final root = await dartFixture(main: "part '../core/private.dart';");
    final report = await Inspection(
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
    final issue = jsonObjects(report.payload['unknowns'])
        .singleWhere((issue) => issue['code'] == 'DART_PART_OWNER_UNPROVEN');
    expect(
      issue['message'],
      'A unique compatible physical part owner is not proven. The compiler did not establish a compatible reciprocal part include.',
    );
    expect(issue['source_range'], {
      'path': 'lib/app/main.dart',
      'start': {'line': 1, 'column': 1},
      'end': {'line': 1, 'column': 29},
    });
    expect(issue['recovery_hints'], [
      'Make the part declaration and reciprocal includes identify one compatible physical library.',
    ]);
    final edge = jsonObjects(jsonObject(report.payload['facts'])['edges'])
        .single;
    expect(edge['resolution'], {'kind': 'unresolved'});
    expect(
      jsonObjects(report.payload['unknowns']).map((issue) => issue['code']),
      isNot(contains('UNRESOLVED_IMPORT')),
    );
  });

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
      final control = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(selection);
      expect(control.status, 'incomplete');
      await options.writeAsString(
        'analyzer:\n  exclude: [bin/alternate.dart]\n',
      );
      final excluded = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(selection);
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
    final report = await Inspection(
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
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
    for (final issue in unproved) {
      expect(
        issue['message'],
        'A unique compatible physical part owner is not proven. Own-project context admission is incomplete.',
      );
      expect(issue['recovery_hints'], [
        'Repair the reported unsupported or incomplete project contexts, then rerun inspection.',
      ]);
    }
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
    final report = await Inspection(
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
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
    final ownershipIssues = jsonObjects(report.payload['unknowns'])
        .where((issue) => issue['code'] == 'DART_PART_OWNER_UNPROVEN');
    expect(ownershipIssues, hasLength(2));
    for (final issue in ownershipIssues) {
      expect(
        issue['message'],
        'A unique compatible physical part owner is not proven. Multiple compatible physical owners were discovered (2).',
      );
      expect(issue['recovery_hints'], [
        'Make the part declaration and reciprocal includes identify one compatible physical library.',
      ]);
    }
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
    final damaged = await Inspection(
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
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
    () => _budgetReportWitness(_PartBudget.smallCount),
  );

  // Reuse the same CLI report assertions at the literal candidate limit.
  // ignore: missing-test-assertion
  test(
    'count exhaustion reports named uncertainty while retaining independent evidence',
    () => _budgetReportWitness(_PartBudget.candidateLimit),
    skip: Platform.environment['ARCHWAY_PART_BUDGET'] == '1'
        ? false
        : 'opt-in 100001-file report case',
    timeout: const Timeout(Duration(minutes: 3)),
  );

  // The same CLI oracle distinguishes the actual 120-second time allowance
  // from candidate exhaustion without changing either production bound.
  // ignore: missing-test-assertion
  test(
    'time exhaustion reports the actual 120-second owner limit and retains independent evidence',
    () => _budgetReportWitness(_PartBudget.timeLimit),
    skip: Platform.environment['ARCHWAY_PART_BUDGET'] == '1' ? false : 'Set ARCHWAY_PART_BUDGET=1 for a real 121-second owner inventory wait.',
    timeout: const Timeout(Duration(minutes: 4)),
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
    final report = await Inspection(
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
    expect(report.status, 'incomplete');
    final edges = jsonObjects(jsonObject(report.payload['facts'])['edges']);
    expect(edges.singleWhere((e) => e['kind'] == 'part_of')['resolution'], {
      'kind': 'unresolved',
    });
    final issue = jsonObjects(report.payload['unknowns']).singleWhere(
      (issue) =>
          issue['code'] == 'DART_PART_OWNER_UNPROVEN' &&
          issue['path'] == 'lib/core/private.dart',
    );
    expect(
      issue['message'],
      'A unique compatible physical part owner is not proven. Multiple compatible physical owners were discovered (2).',
    );
    expect(issue['recovery_hints'], [
      'Make the part declaration and reciprocal includes identify one compatible physical library.',
    ]);
  });
}

enum _PartBudget { smallCount, candidateLimit, timeLimit }

// All budget limits exercise one real CLI invocation and the same report
// envelope and retained evidence. Keep preparation and limit selection together
// with that invocation so each bound reaches the same assertion groups.
// Splitting preparation from execution would scatter this shared test scenario.
// ignore: halstead-volume, source-lines-of-code
Future<void> _budgetReportWitness(_PartBudget budget) async {
  final root = await dartFixture(
    main: "library budgeted;\nimport '../core/private.dart';\npart '../core/member.dart';\n",
  );
  await File('${root.path}/lib/core/member.dart')
      .writeAsString('part of budgeted; class Member {}');
  await File('${root.path}/lib/core/uri_orphan.dart')
      .writeAsString("part of '../app/missing.dart';\n");
  PartOwnerInventoryDelay? delay;
  if (budget != _PartBudget.smallCount) {
    final external = await createExternalBudgetPackage(
      budget == _PartBudget.candidateLimit ? 100001 : 1,
    );
    addTearDown(() => external.delete(recursive: true));
    await selectBudgetPackage(root, external);
    if (budget == _PartBudget.timeLimit) {
      delay = PartOwnerInventoryDelay(external);
    }
  }

  final out = StringBuffer();
  final err = StringBuffer();
  Future<int> check() => CLI().run([
    'check',
    '--detail',
    'full',
    '--root',
    root.path,
  ], CliStreams(out, err));
  final exit = switch (budget) {
    _PartBudget.smallCount => await runZoned(
      check,
      zoneValues: {#archwayDartPartCandidateLimit: 2},
    ),
    _PartBudget.candidateLimit => await check(),
    _PartBudget.timeLimit =>
      await (delay ?? (throw StateError('Missing inventory delay.'))).run(
        check,
      ),
  };
  if (delay != null) {
    expect(delay.listings, 1, reason: 'Owner discovery must not restart.');
  }
  final report = jsonObject(jsonDecode(out.toString()));
  expect(err.toString(), '');
  expect(exit, 2);
  expect(report['exit_code'], exit);
  expect(report['status'], 'incomplete');
  final payload = jsonObject(report['payload']);
  _expectRetainedImportDenial(payload);
  _expectPartOwnerUncertainty(payload, budget);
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
// Keep their complete original spans, different actions and independent channels
// in this CLI-result oracle for candidate and actual elapsed-time bounds.
// The forward fact, unresolved reverse fact and their matched diagnostics must
// stay adjacent to show which original directives retain or lack owner proof.
// ignore: halstead-volume, source-lines-of-code
void _expectPartOwnerUncertainty(
  Map<String, Object?> payload,
  _PartBudget budget,
) {
  final (detail, hint) = switch (budget) {
    _PartBudget.smallCount => (
      'Part-owner discovery candidate budget exhausted (2 context-path candidates).',
      'Reduce or partition the declared owner-discovery inputs, then rerun inspection within the candidate allowance.',
    ),
    _PartBudget.candidateLimit => (
      'Part-owner discovery candidate budget exhausted (100000 context-path candidates).',
      'Reduce or partition the declared owner-discovery inputs, then rerun inspection within the candidate allowance.',
    ),
    _PartBudget.timeLimit => (
      'Part-owner discovery time budget exhausted (120 seconds).',
      'Reduce or partition the declared owner-discovery work, then rerun inspection within the elapsed-time allowance.',
    ),
  };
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
  expect(namedIssue['message'], contains(detail));
  expect(namedIssue['recovery_hints'], [hint]);
  final edges = jsonObjects(jsonObject(payload['facts'])['edges']);
  final forward = edges.singleWhere((edge) => edge['kind'] == 'part');
  expect(forward['source_range'], namedIssue['source_range']);
  expect(jsonObject(forward['resolution'])['kind'], 'local');
  expect(jsonObject(forward['resolution'])['path'], 'lib/core/member.dart');
  final reverse = edges.singleWhere(
    (edge) => edge['source'] == 'lib/core/member.dart',
  );
  expect(reverse['kind'], 'part_of');
  expect(reverse['resolution'], {'kind': 'unresolved'});
  const memberRange = {
    'path': 'lib/core/member.dart',
    'start': {'line': 1, 'column': 1},
    'end': {'line': 1, 'column': 18},
  };
  expect(reverse['source_range'], memberRange);
  final memberIssue = ownerUnknowns.singleWhere(
    (issue) => issue['path'] == 'lib/core/member.dart',
  );
  expect(memberIssue['project_id'], 'app');
  expect(memberIssue['source_range'], memberRange);
  expect(memberIssue['message'], contains(detail));
  expect(memberIssue['recovery_hints'], [hint]);
  final uriIssue = ownerUnknowns.singleWhere(
    (issue) => issue['path'] == 'lib/core/uri_orphan.dart',
  );
  expect(uriIssue['project_id'], 'app');
  expect(uriIssue['source_range'], {
    'path': 'lib/core/uri_orphan.dart',
    'start': {'line': 1, 'column': 1},
    'end': {'line': 1, 'column': 31},
  });
  expect(
    uriIssue['message'],
    'A unique compatible physical part owner is not proven. The URI part has no reciprocal direct-library include.',
  );
  expect(uriIssue['recovery_hints'], [
    'Make the part declaration and reciprocal includes identify one compatible physical library.',
  ]);
}
