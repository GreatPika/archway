// Native policy bytes, typed streams and cancellation require the Dart I/O,
// async, conversion and byte APIs. Crypto supplies independent policy hashes
// alongside the test API at the Plan loading boundary.
// Inspection supplies the direct consumer cancellation control of static usage.
// ignore_for_file: number-of-external-imports, number-of-imports

import 'dart:async';
import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:archway/src/plan/policy_definition.dart';
import 'package:archway/src/plan/plan.dart';
import 'package:archway/src/plan/policy_loader.dart';
import 'package:archway/src/inspection/inspection.dart';
import 'package:test/test.dart';

import '../contracts/json/entrypoint_oracle.dart' as reference;

// Independent callbacks isolate policy bytes, I/O overrides and teardown while
// checking immutable publication, permissions, original diagnostics and hashes.
// Cancellation cases protect the same Plan loading and publication boundary.
// ignore: source-lines-of-code, halstead-volume, maximum-nesting-level, cyclomatic-complexity, maintainability-index
void main() {
  test('finite route shapes and coordinate formats reject at original pointers', () async {
    for (final version in [1, 2]) {
      final coordinate = <String, Object?>{
        'format': {
          'first': ['a-z'],
          'rest': ['a-z', '0-9'],
          'segments': {
            'separator': '_',
            'first': ['a-z'],
            'rest': ['a-z', '0-9'],
          },
        },
        'forbidden': ['reserved'],
      };
      final route = <String, Object?>{
        'template': 'src/{area}/{slot}/',
        'match': 'parent',
        'coordinates': {'area': coordinate, 'slot': coordinate},
        'shapes': {
          'full': {
            'required': ['area'],
            'optional': ['slot'],
            'absent': <String>[],
          },
          'entry': {
            'required': <String>[],
            'optional': <String>[],
            'absent': ['area', 'slot'],
          },
        },
        'allowed_tuples': [
          {'area': 'a_b'},
          {'area': 'a_b', 'slot': 'core'},
          <String, String>{},
        ],
      };
      final row = <String, Object?>{
        'occupied': true,
        'owner': 'app',
        'route': 'area',
        'shape': 'full',
        'coordinates': {'area': 'a_b'},
      };
      final profile = <String, Object?>{
        'project': 'app',
        'bindings': ['pkg/'],
        'scope': ['./'],
        'exclude': <String>[],
        'source_roots': ['src/'],
        'name_format': {
          'first': ['a-z'],
          'rest': ['a-z', '_'],
        },
        'membership': {
          'placements': [
            {
              'root': 'pkg/',
              'rows': [row],
            },
          ],
        },
      };
      final policy = <String, Object?>{
        'version': version,
        'projects': [
          {
            'id': 'app',
            'adapter': 'dart',
            'package_roots': ['./'],
          },
        ],
        'scope': ['./'],
        'exclude': <String>[],
        'nodes': [
          {
            'id': 'app',
            'responsibility': 'App',
            'owns': ['pkg/'],
            'allows': <String>[],
            'public': <String>[],
            'routes': ['area'],
            'contracts': ['missing-proof.md'],
          },
        ],
        if (version == 2) 'subsystems': <Object?>[],
        'external_dependencies': {
          'packages': [
            {'project': 'app', 'root': 'pkg/'},
          ],
        },
        'structure': {
          'routes': {'area': route},
          'discovery': {'workspace': profile},
        },
      };
      final placementGroup =
          ((profile['membership'] as Map)['placements'] as List).single as Map;
      final root = await Directory.systemTemp.createTemp('archway-leaf-plan-');
      addTearDown(() => root.delete(recursive: true));
      final attempts = <String>[];
      final native = _NativeFiles();
      Future<PlanLoad> admission() async {
        attempts.clear();
        await File('${root.path}/architecture.yaml')
            .writeAsString(jsonEncode(policy));
        final loaded = await IOOverrides.runZoned(
          () => loadPlan(RepositorySelection(root.path)),
          createFile: (path) => path.endsWith('/missing-proof.md')
              ? _ContractProbeFile(() => attempts.add(path))
              : native.createFile(path),
        );
        if (loaded.status == 'invalid_policy') expect(attempts, isEmpty);
        return loaded;
      }

      final published = await admission();
      final frozen = published.plan?.structure.discovery['workspace'];
      expect(frozen?.nameFormat?.accepts('a_'), isTrue);
      expect(frozen?.nameFormat?.accepts('a__b'), isTrue);
      route['leaf'] = 'slot';
      expect((await admission()).status, 'ok');
      for (final leaf in ['unknown', 'package.name', '', 1, null]) {
        route['leaf'] = leaf;
        expect(
          (await admission()).diagnostics.single.rulePointer,
          '/structure/routes/area/leaf',
        );
      }
      route['leaf'] = 'slot';
      route['template'] = 'src/{area}/';
      expect(
        (await admission()).diagnostics.single.rulePointer,
        '/structure/routes/area/leaf',
      );
      route['template'] = '{slot}/src/{area}/{slot}/';
      expect((await admission()).status, 'ok');
      route['template'] = 'src/{area}/{slot}/';
      route.remove('leaf');
      expect((await admission()).status, 'ok');
      row['coordinates'] = {'area': 'a_b', 'slot': 'core'};
      expect((await admission()).status, 'ok');
      row['shape'] = 'entry';
      row['coordinates'] = <String, String>{};
      expect((await admission()).status, 'ok');
      row['shape'] = 'full';
      const pointer =
          '/structure/discovery/workspace/membership/placements/0/rows/0';
      route['leaf'] = 'area';
      placementGroup['leaf_exceptions'] = [
        {
          'owner': 'app',
          'route': 'area',
          'shape': 'full',
          'coordinates': {'area': 'a_b'},
        },
      ];
      row['coordinates'] = {'area': 'a_b'};
      expect((await admission()).status, 'ok');
      for (final (values, suffix) in <(Map<String, String>, String)>[
        ({}, '/coordinates/area'),
        ({'area': 'a_'}, '/coordinates/area'),
        ({'area': 'a__b'}, '/coordinates/area'),
        ({'area': 'A'}, '/coordinates/area'),
        ({'area': '../escape'}, '/coordinates/area'),
        ({'area': 'reserved'}, '/coordinates/area'),
        ({'area': 'other'}, '/coordinates'),
        ({'area': 'a_b', 'unknown': 'x'}, '/coordinates/unknown'),
      ]) {
        row['coordinates'] = values;
        final invalid = await admission();
        expect(invalid.status, 'invalid_policy', reason: '$values');
        expect(invalid.diagnostics.single.rulePointer, '$pointer$suffix');
      }
      route.remove('leaf');
      placementGroup.remove('leaf_exceptions');
      row['shape'] = 'entry';
      row['coordinates'] = {'area': 'a_b'};
      expect(
        (await admission()).diagnostics.single.rulePointer,
        '$pointer/coordinates/area',
      );
      row['shape'] = 'missing';
      row['coordinates'] = <String, String>{};
      expect(
        (await admission()).diagnostics.single.rulePointer,
        '$pointer/shape',
      );
      row['shape'] = 'entry';
      row['resolved_placement'] = 'area';
      expect(
        (await admission()).diagnostics.single.rulePointer,
        '$pointer/resolved_placement',
      );
      row.remove('resolved_placement');
      profile['when'] = {'package.name': 'guessed'};
      expect(
        (await admission()).diagnostics.single.rulePointer,
        '/structure/discovery/workspace/when',
      );
      profile.remove('when');
      ((policy['structure'] as Map)['routes'] as Map)['undeclared'] = {
        'path': 'other/',
        'match': 'parent',
      };
      for (final id in ['missing_catalogue', 'undeclared']) {
        row['route'] = id;
        expect(
          (await admission()).diagnostics.single.rulePointer,
          '$pointer/route',
        );
      }
      row['route'] = 'area';
      row['special_template'] = './';
      final invalidSpecial = await admission();
      expect(invalidSpecial.status, 'invalid_policy');
      expect(
        invalidSpecial.diagnostics.single.rulePointer,
        '$pointer/special_template',
      );
      row.remove('special_template');
      for (final text in ['.', './', 'src/', 'src/x/']) {
        route['template'] = text;
        expect((await admission()).status, 'ok');
      }
      for (final text in [
        '',
        'src//x/',
        'src//',
        'src/{unknown}/',
        'src/pre{area}/',
        'src/{area}/../',
        'src/{area',
        '../{area}/',
      ]) {
        route['template'] = text;
        expect(
          (await admission()).diagnostics.single.rulePointer,
          '/structure/routes/area/template',
        );
      }
      route['template'] = 'src/{area}/{slot}/';

      final rows = placementGroup['rows'] as List;
      row['shape'] = 'full';
      row['coordinates'] = {'area': 'a_b'};
      rows.add(Map<String, Object?>.from(row)..['special_path'] = 'null');
      expect((await admission()).status, 'ok');
      rows.removeLast();
      rows.add(Map<String, Object?>.from(row));
      final duplicate = await admission();
      expect(duplicate.status, 'invalid_policy');
      expect(duplicate.diagnostics.map((finding) => finding.rulePointer), [
        pointer,
        pointer.replaceFirst('/rows/0', '/rows/1'),
      ]);
      rows.removeLast();
      row['special_template'] = 'é{package.name}.dart';
      rows.add(
        Map<String, Object?>.from(row)
          ..['special_template'] = 'e\u0301{package.name}.dart',
      );
      final canonicalDuplicate = await admission();
      expect(canonicalDuplicate.status, 'invalid_policy');
      expect(
        canonicalDuplicate.diagnostics.map(
          (finding) => (finding.code, finding.rulePointer),
        ),
        [
          ('STRUCTURE_PLACEMENT_COLLISION', pointer),
          (
            'STRUCTURE_PLACEMENT_COLLISION',
            pointer.replaceFirst('/rows/0', '/rows/1'),
          ),
        ],
      );
      (rows.last as Map)['special_template'] = 'other{package.name}.dart';
      expect((await admission()).status, 'ok');
      rows.removeLast();
      row.remove('special_template');
      final routeMap = ((policy['structure'] as Map)['routes'] as Map);
      routeMap['fixed'] = {'path': 'src/a_b/', 'match': 'subtree'};
      (((policy['nodes'] as List).single as Map)['routes'] as List).add(
        'fixed',
      );
      rows.add({'owner': 'app', 'route': 'fixed'});
      expect(
        (await admission()).diagnostics.map((finding) => finding.rulePointer),
        [pointer, pointer.replaceFirst('/rows/0', '/rows/1')],
      );
      rows.removeLast();
      // Different coordinate assignments can claim the same rendered address.
      routeMap['unused'] = {
        'template': 'src/',
        'match': 'parent',
        'coordinates': {'choice': coordinate},
        'shapes': {
          'one': {
            'required': ['choice'],
            'optional': <String>[],
            'absent': <String>[],
          },
        },
      };
      (((policy['nodes'] as List).single as Map)['routes'] as List).add(
        'unused',
      );
      rows.clear();
      rows.addAll(<Map<String, Object?>>[
        {
          'owner': 'app',
          'route': 'unused',
          'shape': 'one',
          'coordinates': {'choice': 'a'},
        },
        {
          'owner': 'app',
          'route': 'unused',
          'shape': 'one',
          'coordinates': {'choice': 'b'},
        },
      ]);
      expect((await admission()).status, 'invalid_policy');
      expect(
        frozen?.membership?.placements.single.rows.single
            .renderAddress('pkg/', null)
            .value,
        'pkg/src/a_b/',
      );
      final alternate = <String, Object?>{
        'format': {
          'first': ['A-Z'],
          'rest': ['A-Z', '0-9'],
          'segments': {
            'separator': '-',
            'first': ['0-9'],
            'rest': ['0-9'],
          },
        },
        'forbidden': ['NO'],
        'values': ['YES-7'],
      };
      routeMap['unused'] = {
        'template': '{choice}/',
        'match': 'parent',
        'leaf': 'choice',
        'coordinates': {'choice': alternate},
        'shapes': {
          'one': {
            'required': ['choice'],
            'optional': <String>[],
            'absent': <String>[],
          },
        },
      };
      rows.removeLast();
      final alternateRow = rows.single as Map;
      alternateRow['coordinates'] = {'choice': 'YES-7'};
      placementGroup['leaf_exceptions'] = [
        {
          'owner': 'app',
          'route': 'unused',
          'shape': 'one',
          'coordinates': {'choice': 'YES-7'},
        },
      ];
      expect((await admission()).status, 'ok');
      for (final value in ['YES-', 'YES--7', 'yes-7', 'NO', 'OTHER-7']) {
        alternateRow['coordinates'] = {'choice': value};
        expect(
          (await admission()).diagnostics.single.rulePointer,
          '$pointer/coordinates/choice',
        );
      }
      placementGroup.remove('leaf_exceptions');
      // Static leaf declarations use the existing placement admission seam.
      route.remove('allowed_tuples');
      route['leaf'] = 'slot';
      routeMap['area'] = route;
      rows.clear();
      rows.addAll(<Map<String, Object?>>[
        {
          'owner': 'app',
          'route': 'area',
          'shape': 'full',
          'coordinates': {'area': 'a_b'},
        },
        {
          'owner': 'app',
          'route': 'area',
          'shape': 'full',
          'coordinates': {'area': 'a_b', 'slot': 'core'},
        },
      ]);
      for (final directory in ['pkg/src/a_b/', 'pkg/src/a_b/core/']) {
        await Directory('${root.path}/$directory').create(recursive: true);
        await File('${root.path}/${directory}present.dart')
            .writeAsString('void f() {}');
      }
      final inconsistent = await admission();
      expect(inconsistent.status, 'invalid_policy');
      expect(inconsistent.diagnostics.map((finding) => finding.code), [
        'STRUCTURE_OWNER_LEAF_CONFLICT',
        'STRUCTURE_OWNER_LEAF_CONFLICT',
      ]);
      expect(inconsistent.diagnostics.map((finding) => finding.rulePointer), [
        pointer,
        pointer.replaceFirst('/rows/0', '/rows/1'),
      ]);
      rows.removeAt(0);
      final singular = await admission();
      expect(singular.status, 'invalid_policy');
      expect(singular.diagnostics.single.code, 'STRUCTURE_OWNER_LEAF_INVALID');
      expect(singular.diagnostics.single.rulePointer, pointer);
      final exceptions = <Map<String, Object?>>[
        Map<String, Object?>.from(rows.single as Map<String, Object?>),
      ];
      placementGroup['leaf_exceptions'] = exceptions;
      expect((await admission()).status, 'ok');
      final nodes = policy['nodes'] as List;
      (nodes.single as Map)['owns'] = ['pkg/one/'];
      nodes.add({
        'id': 'peer',
        'responsibility': 'Peer',
        'owns': ['pkg/two/'],
        'allows': <String>[],
        'public': <String>[],
        'routes': ['area'],
      });
      exceptions.clear();
      rows.add({
        'owner': 'peer',
        'route': 'area',
        'shape': 'full',
        'coordinates': {'area': 'a_b', 'slot': 'peer'},
      });
      expect((await admission()).status, 'ok');
      for (final coordinates in [
        {'area': 'a_b'},
        {'area': 'a_b', 'slot': 'core'},
      ]) {
        (rows.last as Map)['coordinates'] = coordinates;
        final shared = await admission();
        expect(shared.status, 'invalid_policy');
        expect(
          shared.diagnostics.every(
            (finding) => finding.code == 'STRUCTURE_OWNER_LEAF_INVALID',
          ),
          isTrue,
        );
        expect(
          shared.diagnostics.map((finding) => finding.rulePointer),
          contains(pointer.replaceFirst('/rows/0', '/rows/1')),
        );
      }
      (rows.last as Map)['coordinates'] = {'area': 'a_b', 'slot': 'peer'};
      exceptions.add(
        Map<String, Object?>.from(rows.first as Map<String, Object?>),
      );
      final unused = await admission();
      expect(unused.status, 'invalid_policy');
      expect(unused.diagnostics.single.code, 'STRUCTURE_LEAF_EXCEPTION_UNUSED');
      expect(
        unused.diagnostics.single.rulePointer,
        pointer.replaceFirst('/rows/0', '/leaf_exceptions/0'),
      );
      const exceptionPointer =
          '/structure/discovery/workspace/membership/placements/0/leaf_exceptions/0';
      rows.clear();
      expect(
        (await admission()).diagnostics.single.rulePointer,
        exceptionPointer,
      );
      rows.addAll(<Map<String, Object?>>[
        Map<String, Object?>.from(exceptions.single),
        {
          ...exceptions.single,
          'coordinates': {'area': 'a_b', 'slot': 'peer'},
        },
      ]);
      final conflictingException = await admission();
      expect(conflictingException.diagnostics.map((finding) => finding.code), [
        'STRUCTURE_OWNER_LEAF_CONFLICT',
        'STRUCTURE_OWNER_LEAF_CONFLICT',
        'STRUCTURE_LEAF_EXCEPTION_UNUSED',
      ]);
      expect(
        conflictingException.diagnostics.map((finding) => finding.rulePointer),
        [pointer, pointer.replaceFirst('/rows/0', '/rows/1'), exceptionPointer],
      );
      // A special row and another shape label still belong to the same group.
      (route['shapes'] as Map)['alias'] = (route['shapes'] as Map)['full'];
      (rows.last as Map)['shape'] = 'alias';
      (rows.last as Map)['special_path'] = 'entry.dart';
      expect((await admission()).diagnostics.map((finding) => finding.code), [
        'STRUCTURE_OWNER_LEAF_CONFLICT',
        'STRUCTURE_OWNER_LEAF_CONFLICT',
        'STRUCTURE_LEAF_EXCEPTION_UNUSED',
      ]);
      final discovery = (policy['structure'] as Map)['discovery'] as Map;
      final secondProfile = <String, Object?>{
        ...profile,
        'membership': {
          'placements': [
            {
              'root': 'pkg/',
              'rows': [rows.removeLast()],
            },
          ],
        },
      };
      discovery['second'] = secondProfile;
      final crossProfile = await admission();
      expect(crossProfile.diagnostics.map((finding) => finding.rulePointer), [
        pointer,
        '/structure/discovery/second/membership/placements/0/rows/0',
        exceptionPointer,
      ]);
      discovery.remove('second');
      // Exact exceptions do not allow another leaf, owner or coordinate group.
      (rows.single as Map)['coordinates'] = {'area': 'a_b', 'slot': 'peer'};
      expect((await admission()).diagnostics.map((finding) => finding.code), [
        'STRUCTURE_OWNER_LEAF_INVALID',
        'STRUCTURE_LEAF_EXCEPTION_UNUSED',
      ]);
      (rows.single as Map)['coordinates'] = {'area': 'a_b', 'slot': 'core'};
      final used = await admission();
      expect(used.status, 'ok');
      final immutableExceptions = used
          .plan
          ?.structure
          .discovery['workspace']
          ?.membership
          ?.placements
          .single
          .leafExceptions;
      expect(() => immutableExceptions?.clear(), throwsUnsupportedError);
      expect(
        () => immutableExceptions?.single.coordinates.clear(),
        throwsUnsupportedError,
      );
      // Removing actual sources cannot unconsume this static declaration.
      await Directory('${root.path}/pkg').delete(recursive: true);
      expect((await admission()).status, 'ok');
      await Directory('${root.path}/pkg/src').create(recursive: true);
      await File('${root.path}/pkg/pubspec.yaml')
          .writeAsString('name: actual_pkg');
      await File('${root.path}/pubspec.yaml').writeAsString('name: root_pkg');
      final cancellation = Completer<void>();
      var sdkStarts = 0;
      final cancelledReport = await Inspection(
        cancelled: cancellation.future,
        startProcess:
            (
              command,
              arguments, {
              required workingDirectory,
              required environment,
            }) async {
              sdkStarts++;
              cancellation.complete();
              throw ProcessException(
                command,
                arguments,
                'Delivered SDK cancellation',
              );
            },
      ).check(RepositorySelection(root.path));
      expect(sdkStarts, 1);
      expect(cancelledReport.status, 'incomplete');
      expect(cancelledReport.payload['policy_valid'], isTrue);
      // Canonical source selection, route, binding and all non-leaf values
      // distinguish groups; shape/profile labels above do not.
      final base = Map<String, Object?>.from(
        rows.single as Map<String, Object?>,
      );
      exceptions.clear();
      (rows.single as Map)['coordinates'] = {'area': 'a_b'};
      final independent = Map<String, Object?>.from(base);
      rows.add(independent);
      exceptions.add(Map<String, Object?>.from(independent));
      for (final dimension in ['coordinate', 'source', 'route', 'binding']) {
        independent.remove('source_root');
        independent['route'] = 'area';
        independent['coordinates'] = {'area': 'a_b', 'slot': 'core'};
        if (dimension == 'coordinate') {
          independent['coordinates'] = {'area': 'other', 'slot': 'core'};
        } else if (dimension == 'source') {
          independent['source_root'] = 'src/';
        } else if (dimension == 'route') {
          routeMap['other'] = {...route, 'template': 'other/{area}/{slot}/'};
          ((nodes.first as Map)['routes'] as List).add('other');
          independent['route'] = 'other';
        }
        exceptions[0] = Map<String, Object?>.from(independent);
        if (dimension == 'binding') {
          (profile['bindings'] as List).add('second/');
          (((policy['external_dependencies'] as Map)['packages']) as List).add({
            'project': 'app',
            'root': 'second/',
          });
          rows.removeLast();
          ((profile['membership'] as Map)['placements'] as List).add({
            'root': 'second/',
            'rows': [independent],
            'leaf_exceptions': [exceptions.removeLast()],
          });
        }
        expect((await admission()).status, 'ok', reason: dimension);
      }
      // Exception fields remain closed; the core row admission owns references.
      final selectedGroups =
          (profile['membership'] as Map)['placements'] as List;
      selectedGroups.removeLast();
      rows.clear();
      rows.add(base);
      exceptions.add(Map<String, Object?>.from(base));
      for (final (field, value, suffix) in <(String, Object?, String)>[
        ('owner', 'missing', '/owner'),
        ('route', 'missing', '/route'),
        ('source_root', 'unknown/', '/source_root'),
        ('shape', 'missing', '/shape'),
        ('coordinates', {'area': 'a_b'}, ''),
        ('special_path', 'entry.dart', '/special_path'),
        ('special_template', 'entry.dart', '/special_template'),
        ('occupied', true, '/occupied'),
      ]) {
        exceptions[0] = {...base, field: value};
        final malformed = await admission();
        expect(malformed.status, 'invalid_policy');
        expect(
          malformed.diagnostics.single.rulePointer,
          '$exceptionPointer$suffix',
        );
      }
      exceptions[0] = Map<String, Object?>.from(base);
      rows.add(Map<String, Object?>.from(base));
      final repeatedLeaf = await admission();
      expect(repeatedLeaf.diagnostics.map((finding) => finding.code), [
        'STRUCTURE_PLACEMENT_COLLISION',
        'STRUCTURE_PLACEMENT_COLLISION',
      ]);
      rows.removeLast();
      route.remove('leaf');
      expect(
        (await admission()).diagnostics.single.rulePointer,
        exceptionPointer,
      );
      route['leaf'] = 'slot';
      (route['shapes'] as Map)['optional'] = {
        'required': <String>[],
        'optional': ['area', 'slot'],
        'absent': <String>[],
      };
      rows[0] = {
        ...base,
        'shape': 'optional',
        'coordinates': {'slot': 'core'},
      };
      rows.add({
        ...base,
        'coordinates': {'area': 'a_b'},
      });
      exceptions[0] = Map<String, Object?>.from(
        rows.first as Map<String, Object?>,
      );
      expect((await admission()).status, 'ok');
      // An invalid unused-exception Plan never reaches native or SDK work.
      rows.clear();
      final noRows = await admission();
      expect(noRows.diagnostics.single.rulePointer, exceptionPointer);
      var invalidSdkStarts = 0;
      final nativeAttempts = <String>[];
      final invalidReport = await IOOverrides.runZoned(
        () => Inspection(
          startProcess:
              (
                command,
                arguments, {
                required workingDirectory,
                required environment,
              }) async {
                invalidSdkStarts++;
                throw ProcessException(command, arguments, 'Must not start');
              },
        ).check(RepositorySelection(root.path)),
        createFile: (path) {
          if (path.endsWith('/pubspec.yaml') || path.endsWith('.dart')) {
            nativeAttempts.add(path);
          }
          return native.createFile(path);
        },
      );
      expect(invalidReport.status, 'invalid_policy');
      expect(invalidSdkStarts, 0);
      expect(nativeAttempts, isEmpty);
    }
  });
  test(
    'both dialects resolve bounded discovery references before acquisition',
    () async {
      for (final version in [1, 2]) {
        final profile = <String, Object?>{
          'project': 'app',
          'bindings': ['./', 'packages/a/'],
          'scope': ['./'],
          'exclude': ['vendor/'],
          'source_roots': ['lib/'],
          'membership': <String, Object?>{},
        };
        final required = <String, Object?>{
          'project': 'app',
          'root': 'packages/a/',
          'path': 'LICENSE',
        };
        final forbidden = <String, Object?>{
          'profile': 'workspace',
          'select': [
            <String, Object?>{
              'kind': 'source',
              'root': 'packages/a/',
              'owner': 'app',
              'path': {
                'prefix': 'packages/a/',
                'immediate_tokens': ['blocked'],
                'suffix': '.dart',
              },
            },
          ],
          'exempt': ['packages/a/blocked/allowed.dart'],
        };
        final policy = <String, Object?>{
          'version': version,
          'projects': [
            {
              'id': 'app',
              'adapter': 'dart',
              'package_roots': ['./'],
            },
          ],
          'scope': <Object?>[],
          'exclude': <Object?>[],
          'nodes': [
            {
              'id': 'app',
              'responsibility': 'App',
              'owns': <Object?>[],
              'allows': <Object?>[],
              'public': <Object?>[],
              'contracts': ['missing-proof.md'],
            },
          ],
          if (version == 2) 'subsystems': <Object?>[],
          'external_dependencies': {
            'packages': [
              {'project': 'app', 'root': './'},
              {'project': 'app', 'root': 'packages/a/'},
            ],
          },
          'structure': {
            'discovery': {'workspace': profile},
            'required_files': [required],
            'forbidden_paths': [forbidden],
          },
        };
        final loaded = await loadPolicy(policy);
        expect(loaded.status, 'ok');
        final plan = loaded.plan ?? fail('Expected required-file Plan.');
        final paths = plan.structure.forbiddenPaths;
        expect(
          paths.single.profile,
          same(plan.structure.discovery['workspace']),
        );
        expect(() => paths.clear(), throwsUnsupportedError);
        expect(() => paths.single.select.clear(), throwsUnsupportedError);
        expect(() => paths.single.exempt.clear(), throwsUnsupportedError);
        final predicate =
            paths.single.select.single.path ??
            fail('Expected finite path predicate.');
        expect(() => predicate.immediateTokens.clear(), throwsUnsupportedError);
        final rules = plan.structure.requiredFiles;
        expect(identical(rules.single.project, plan.projects.single), isTrue);
        expect(() => rules.clear(), throwsUnsupportedError);
        final branch =
            (forbidden['select'] as List).single as Map<String, Object?>;
        for (final (key, value, pointer) in <(String, Object?, String)>[
          ('owner', 'missing', '/owner'),
          ('root', 'missing/', '/root'),
          ('route', 'missing', '/route'),
          ('placement', '/not/an/original/row', '/placement'),
          ('occupied', true, '/occupied'),
          ('required', true, '/required'),
        ]) {
          final original = Map<String, Object?>.of(branch);
          branch[key] = value;
          final invalid = await loadPolicy(policy);
          expect(invalid.status, 'invalid_policy');
          expect(
            invalid.diagnostics.single.rulePointer,
            '/structure/forbidden_paths/0/select/0$pointer',
          );
          branch
            ..clear()
            ..addAll(original);
        }
        forbidden['profile'] = 'missing';
        final unknownProfile = await loadPolicy(policy);
        expect(
          unknownProfile.diagnostics.single.rulePointer,
          '/structure/forbidden_paths/0/profile',
        );
        forbidden['profile'] = 'workspace';
        expect(predicate.immediateTokens, {'blocked'});
        for (final (patch, pointer) in <(Map<String, Object?>, String)>[
          ({'project': 'missing'}, '/project'),
          ({'root': 'missing/'}, '/root'),
          ({'owner': 'missing'}, '/owner'),
          ({'public': true}, '/owner'),
          ({'path': null, 'template': '{coordinate}'}, '/template'),
          (
            {
              'when': {
                'has_current_owned_source': {
                  'profile': 'missing',
                  'owner': 'app',
                },
              },
            },
            '/when/has_current_owned_source/profile',
          ),
          (
            {
              'when': {
                'has_current_owned_source': {
                  'profile': 'workspace',
                  'owner': 'missing',
                },
              },
            },
            '/when/has_current_owned_source/owner',
          ),
        ]) {
          final original = Map<String, Object?>.of(required);
          required.addAll(patch);
          required.removeWhere((key, value) => value == null);
          final invalid = await loadPolicy(policy);
          expect(invalid.status, 'invalid_policy', reason: '$patch');
          expect(
            invalid.diagnostics.single.rulePointer,
            '/structure/required_files/0$pointer',
          );
          required
            ..clear()
            ..addAll(original);
        }

        for (final (key, value, pointer) in <(String, Object?, String)>[
          ('project', 'missing', '/project'),
          ('bindings', ['missing/'], '/bindings/0'),
          ('scope', ['exact.dart'], '/scope/0'),
          ('source_roots', <Object?>[], '/source_roots'),
          ('extra', true, '/extra'),
        ]) {
          final old = profile[key];
          profile[key] = value;
          final attempts = <String>[];
          final native = _NativeFiles();
          final invalid = await IOOverrides.runZoned(
            () => loadPolicy(policy),
            createFile: (path) => path.endsWith('/missing-proof.md')
                ? _ContractProbeFile(() => attempts.add(path))
                : native.createFile(path),
          );
          expect(invalid.status, 'invalid_policy');
          expect(attempts, isEmpty);
          expect(
            invalid.diagnostics.single.rulePointer,
            '/structure/discovery/workspace$pointer',
          );
          old == null ? profile.remove(key) : profile[key] = old;
        }
      }
    },
  );
  test(
    'both dialects admit selected occupancy and reject exact bad references',
    () async {
      for (final version in [1, 2]) {
        final policy = <String, Object?>{
          'version': version,
          'projects': <Object?>[],
          'scope': ['lib/'],
          'exclude': <Object?>[],
          'nodes': [
            {
              'id': 'app',
              'responsibility': 'App',
              'owns': ['lib/'],
              'allows': <Object?>[],
              'public': <Object?>[],
            },
          ],
          if (version == 2) 'subsystems': <Object?>[],
          'structure': {
            'occupancy': {
              'nodes': ['app', 'app'],
              'owns': ['app', 'app'],
            },
          },
        };
        final loaded = await loadPolicy(policy);
        expect(loaded.status, 'ok');
        policy['structure'] = {
          'occupancy': {
            'nodes': ['missing'],
          },
        };
        final invalid = await loadPolicy(policy);
        expect(invalid.status, 'invalid_policy');
        expect(invalid.diagnostics.single.code, 'UNKNOWN_NODE_ID');
        expect(
          invalid.diagnostics.single.rulePointer,
          '/structure/occupancy/nodes/0',
        );
        policy['structure'] = {
          'occupancy': {'extra': true},
        };
        final unknown = await loadPolicy(policy);
        expect(
          unknown.diagnostics.single.rulePointer,
          '/structure/occupancy/extra',
        );
      }
    },
  );
  test(
    'both dialects admit exact main override name rules before acquisition',
    () async {
      for (final version in [1, 2]) {
        final policy = <String, Object?>{
          'version': version,
          'projects': [
            {
              'id': 'app',
              'adapter': 'dart',
              'package_roots': ['./'],
            },
          ],
          'scope': <Object?>[],
          'exclude': <Object?>[],
          'nodes': <Object?>[],
          if (version == 2) 'subsystems': <Object?>[],
          'external_dependencies': {
            'packages': [
              {
                'project': 'app',
                'root': './',
                'dependency_overrides': {
                  'deny': ['blocked', 'blocked'],
                },
              },
            ],
          },
        };
        final loaded = await loadPolicy(policy);
        expect(loaded.status, 'ok');
        final plan = loaded.plan ?? fail('Expected immutable Plan.');
        expect(
          plan
              .declarationPermission(
                'app',
                './',
                'dependency_overrides',
                'blocked',
              )
              .rulePointer,
          '/external_dependencies/packages/0/dependency_overrides/deny/0',
        );
        expect(
          plan
              .declarationPermission(
                'app',
                './',
                'dependency_overrides',
                'other',
              )
              .decision,
          'allowed',
        );
      }
    },
  );
  test(
    'static manifest roles use only scope-aware modules before any acquisition',
    () async {
      final native = _NativeFiles();
      for (final version in [1, 2]) {
        for (final (owner, scope, exclude, requiredNames, pointer)
            in <(String?, List<String>, List<String>, List<String>, String?)>[
              (null, ['packages/'], [], ['http'], null),
              ('app', [], [], ['http'], null),
              ('app', ['packages/'], ['packages/'], ['http'], null),
              (null, [], [], [], null),
              (
                null,
                ['packages/'],
                ['packages/'],
                ['http'],
                'dependencies/required/0',
              ),
              (null, [], [], ['http'], 'dependencies/required/0'),
              ('other', ['packages/'], [], ['http'], 'owner'),
              ('missing', [], [], [], 'owner'),
              ('group', [], [], [], 'owner'),
            ]) {
          final attempts = <String>[];
          final policy = <String, Object?>{
            'version': version,
            'projects': [
              {
                'id': 'p',
                'adapter': 'dart',
                'package_roots': ['./'],
              },
            ],
            'scope': scope,
            'exclude': exclude,
            'nodes': [
              {
                'id': 'app',
                'responsibility': 'App',
                'owns': ['packages/'],
                'allows': <Object?>[],
                'public': <Object?>[],
              },
              {
                'id': 'other',
                'responsibility': 'Other',
                'owns': ['other/'],
                'allows': <Object?>[],
                'public': <Object?>[],
              },
            ],
            if (version == 2)
              'subsystems': [
                {'id': 'group', 'responsibility': 'Group'},
              ],
            'external_dependencies': {
              'packages': [
                {
                  'project': 'p',
                  'root': 'packages/',
                  'owner': ?owner,
                  'dependencies': {'required': requiredNames},
                },
              ],
            },
          };
          final loaded = await IOOverrides.runZoned(
            () => loadPolicy(policy),
            createFile: (path) {
              if (!path.endsWith('/architecture.yaml')) attempts.add(path);
              return native.createFile(path);
            },
          );
          expect(
            loaded.status,
            pointer == null ? 'ok' : 'invalid_policy',
            reason: '$owner $scope $exclude $requiredNames',
          );
          expect(attempts, isEmpty);
          expect(
            () => reference.validatePolicy(policy),
            pointer == null ? returnsNormally : throwsFormatException,
          );
          if (pointer != null) {
            expect(loaded.plan, isNull);
            expect(
              loaded.diagnostics.single.rulePointer,
              '/external_dependencies/packages/0/$pointer',
            );
          }
        }
      }
    },
  );
  test('path references normalize immutably and reject invalid refs before acquisition', () async {
    final roots = {('p', 'target/'): '/constraints/core/roots/0'};
    final snapshot = DependencyPathConstraint(
      '/constraints/core',
      roots,
      'lib/api.dart',
    );
    roots.clear();
    expect(snapshot.roots, {('p', 'target/'): '/constraints/core/roots/0'});
    expect(() => snapshot.roots.clear(), throwsUnsupportedError);
    final native = _NativeFiles();
    for (final (project, root, role, entry, pointer)
        in <(String, String, String?, String, String?)>[
          ('p', 'target/./', 'app', 'lib/api.dart', null),
          ('missing', 'target/', 'app', 'lib/api.dart', '/roots/0/project'),
          ('q', 'target/', 'app', 'lib/api.dart', '/roots/0/root'),
          ('p', 'missing/', 'app', 'lib/api.dart', '/roots/0/root'),
          ('p', '../target/', 'app', 'lib/api.dart', '/roots/0/root'),
          ('p', 'target/', null, 'lib/api.dart', '/roots/0'),
          ('p', 'target/', 'app', 'lib/../api.dart', '/entrypoint'),
          ('p', 'target/', 'app', 'lib/', '/entrypoint'),
          ('p', 'target/', 'app', '../escape.api', '/entrypoint'),
        ]) {
      final policy = <String, Object?>{
        'version': 1,
        'projects': [
          {
            'id': 'q',
            'adapter': 'dart',
            'package_roots': ['./'],
          },
          {
            'id': 'p',
            'adapter': 'dart',
            'package_roots': ['./'],
          },
        ],
        'scope': <String>[],
        'exclude': <String>[],
        'nodes': [
          {
            'id': 'app',
            'responsibility': 'App',
            'owns': <String>[],
            'public': <String>[],
            'allows': <String>[],
          },
        ],
        'external_dependencies': {
          'packages': [
            {
              'project': 'p',
              'root': 'selected/',
              'owner': 'app',
              'dependencies': {
                'constraints': {
                  'core': {
                    'source': 'path',
                    'roots': [
                      {'project': project, 'root': root},
                    ],
                    'entrypoint': entry,
                  },
                },
              },
            },
            {'project': 'p', 'root': 'target/', 'owner': ?role},
          ],
        },
      };
      final attempts = <String>[];
      final loaded = await IOOverrides.runZoned(
        () => loadPolicy(policy),
        createFile: (path) {
          if (!path.endsWith('/architecture.yaml')) attempts.add(path);
          return native.createFile(path);
        },
      );
      expect(
        loaded.status,
        pointer == null ? 'ok' : 'invalid_policy',
        reason: root,
      );
      expect(attempts, isEmpty);
      expect(
        () => reference.validatePolicy(policy),
        pointer == null ? returnsNormally : throwsFormatException,
        reason: entry,
      );
      if (pointer != null) {
        expect(loaded.plan, isNull);
        expect(
          loaded.diagnostics.single.rulePointer,
          '/external_dependencies/packages/0/dependencies/constraints/core$pointer',
        );
      } else {
        final plan = loaded.plan ?? fail('Expected path Plan.');
        final constraint =
            plan.declarationConstraint(
              'p',
              'selected/',
              'dependencies',
              'core',
            ) ??
            fail('Expected normalized immutable path requirement.');
        expect(constraint.roots, {
          ('p', 'target/'): '/external_dependencies/packages/0/dependencies/constraints/core/roots/0',
        });
        expect(() => constraint.roots.clear(), throwsUnsupportedError);
        expect(
          () => plan.selectedDependencies('p').single.constraints.clear(),
          throwsUnsupportedError,
        );
        expect(constraint.entrypoint, 'lib/api.dart');
        final projected =
            plan
                .selectedDependencies('p')
                .single
                .constraints['dependencies']?['core'] ??
            fail('Expected acquisition semantics.');
        expect(projected.roots, {
          ('p', 'target/'): '/external_dependencies/packages/0/dependencies/constraints/core/roots/0',
        });
        expect(projected.entrypoint, 'lib/api.dart');
        expect(plan.selectedDependencies('p').single.root, 'selected/');
      }
    }
  });
  test('central references and required placement reject before publication without acquisition', () async {
    final native = _NativeFiles();
    for (final version in [1, 2]) {
      for (final (references, role, required, pointer)
          in <(List<Object?>, String?, bool, String?)>[
            (
              [
                {'project': 'p', 'root': 'selected/./'},
                {'project': 'p', 'root': 'selected/'},
              ],
              'app',
              true,
              null,
            ),
            (
              [
                {'project': 'missing', 'root': 'selected/'},
              ],
              'app',
              false,
              '/external_dependencies/declarations/package:http/0/project',
            ),
            (
              [
                {'project': 'p', 'root': 'missing/'},
              ],
              'app',
              false,
              '/external_dependencies/declarations/package:http/0/root',
            ),
            (
              [
                {'project': 'p', 'root': 'selected/'},
              ],
              null,
              false,
              '/external_dependencies/declarations/package:http/0',
            ),
            (
              [],
              'app',
              true,
              '/external_dependencies/packages/0/dependencies/required/0',
            ),
          ]) {
        final policy = <String, Object?>{
          'version': version,
          'projects': [
            {
              'id': 'p',
              'adapter': 'dart',
              'package_roots': ['./'],
            },
          ],
          'scope': [],
          'exclude': [],
          'nodes': [
            {
              'id': 'app',
              'responsibility': 'App',
              'owns': <Object?>[],
              'public': <Object?>[],
              'allows': <Object?>[],
            },
          ],
          if (version == 2) 'subsystems': [],
          'external_dependencies': {
            'declarations': {'package:http': references},
            'packages': [
              {
                'project': 'p',
                'root': 'selected/',
                'owner': ?role,
                if (required)
                  'dependencies': {
                    'required': ['http', 'http'],
                  },
              },
            ],
          },
        };
        final attempts = <String>[];
        final loaded = await IOOverrides.runZoned(
          () => loadPolicy(policy),
          createFile: (path) {
            if (!path.endsWith('/architecture.yaml')) attempts.add(path);
            return native.createFile(path);
          },
        );
        expect(loaded.status, pointer == null ? 'ok' : 'invalid_policy');
        expect(attempts, isEmpty);
        expect(
          () => reference.validatePolicy(policy),
          pointer == null ? returnsNormally : throwsFormatException,
        );
        if (pointer != null) {
          expect(loaded.plan, isNull);
          expect(loaded.diagnostics.single.rulePointer, pointer);
        } else {
          expect(
            (loaded.plan ?? fail('Expected validated Plan.'))
                .declarationPermission(
                  'p',
                  'selected/',
                  'dependency_overrides',
                  'http',
                )
                .decision,
            'allowed',
          );
        }
      }
    }
  });
  test('impossible required names reject their first original element before publication', () async {
    for (final version in [1, 2]) {
      for (final section in ['dependencies', 'dev_dependencies']) {
        for (final rules in [
          {
            'required': ['http', 'http'],
            'deny': ['http'],
          },
          {
            'required': ['http'],
            'allow': <String>[],
          },
          {
            'required': ['safe', 'http', 'http'],
            'allow': ['safe'],
          },
        ]) {
          final policy = <String, Object?>{
            'version': version,
            'projects': [
              {
                'id': 'p',
                'adapter': 'dart',
                'package_roots': ['./'],
              },
            ],
            'scope': <Object?>[],
            'exclude': <Object?>[],
            'nodes': [
              {
                'id': 'app',
                'responsibility': 'App',
                'owns': <Object?>[],
                'allows': <Object?>[],
                'public': <Object?>[],
              },
            ],
            if (version == 2) 'subsystems': <Object?>[],
            'external_dependencies': {
              'packages': [
                {'project': 'p', 'root': './', 'owner': 'app', section: rules},
              ],
            },
          };
          final loaded = await loadPolicy(policy);
          expect(() => reference.validatePolicy(policy), throwsFormatException);
          expect(loaded.status, 'invalid_policy', reason: '$rules');
          expect(loaded.plan, isNull);
          expect(
            loaded.diagnostics.single.rulePointer,
            '/external_dependencies/packages/0/$section/required/${(rules['required'] as List).indexOf('http')}',
          );
        }
      }
    }
  });
  test('explicit package bindings normalize within their named inclusion roots before acquisition', () async {
    for (final version in [1, 2]) {
      for (final (bindings, pointer, code)
          in <(List<Object?>, String?, String?)>[
            (
              [
                {
                  'project': 'a',
                  'root': 'packages/nested/./',
                  'dependencies': <String, Object?>{},
                },
              ],
              null,
              null,
            ),
            (
              [
                {
                  'project': 'a',
                  'root': 'packages/',
                  'dependencies': <String, Object?>{},
                },
              ],
              null,
              null,
            ),
            (
              [
                {
                  'project': 'a',
                  'root': 'packages/alias/',
                  'dependencies': <String, Object?>{},
                },
                {
                  'project': 'b',
                  'root': 'packages/alias/',
                  'dependencies': <String, Object?>{},
                },
              ],
              null,
              null,
            ),
            (
              [
                {
                  'project': 'a',
                  'root': 'packages/a/',
                  'dependencies': <String, Object?>{},
                },
                {
                  'project': 'a',
                  'root': r'packages\a/./',
                  'dependencies': <String, Object?>{},
                },
              ],
              '/external_dependencies/packages/1/root',
              'DUPLICATE_PACKAGE_BINDING',
            ),
            (
              [
                {
                  'project': 'missing',
                  'root': 'packages/',
                  'dependencies': <String, Object?>{},
                },
              ],
              '/external_dependencies/packages/0/project',
              'UNKNOWN_PROJECT_ID',
            ),
            (
              [
                {
                  'project': 'a',
                  'root': 'outside/',
                  'dependencies': <String, Object?>{},
                },
              ],
              '/external_dependencies/packages/0/root',
              'PACKAGE_ROOT_OUTSIDE_PROJECT',
            ),
            (
              [
                {
                  'project': 'a',
                  'root': '../../outside/',
                  'dependencies': <String, Object?>{},
                },
              ],
              '/external_dependencies/packages/0/root',
              'POLICY_PATH_INVALID',
            ),
          ]) {
        final policy = <String, Object?>{
          'version': version,
          'projects': [
            for (final id in ['a', 'b'])
              {
                'id': id,
                'adapter': 'dart',
                'package_roots': ['packages/'],
              },
          ],
          'scope': [],
          'exclude': [],
          'nodes': [],
          if (version == 2) 'subsystems': [],
          'external_dependencies': {'packages': bindings},
        };
        final native = _NativeFiles();
        final attempts = <String>[];
        final loaded = await IOOverrides.runZoned(
          () => loadPolicy(policy),
          createFile: (path) {
            if (!path.endsWith('/architecture.yaml')) attempts.add(path);
            return native.createFile(path);
          },
        );
        expect(
          loaded.status,
          pointer == null ? 'ok' : 'invalid_policy',
          reason: '$bindings',
        );
        expect(attempts, isEmpty);
        if (pointer != null) {
          expect(loaded.diagnostics.single.rulePointer, pointer);
          expect(loaded.diagnostics.single.code, code);
          expect(() => reference.validatePolicy(policy), throwsFormatException);
        }
      }
    }
    final wrongAdapter = await loadPolicy({
      'version': 1,
      'projects': [
        {
          'id': 'a',
          'adapter': 'other',
          'package_roots': ['./'],
        },
      ],
      'scope': [],
      'exclude': [],
      'nodes': [],
      'external_dependencies': {
        'packages': [
          {'project': 'a', 'root': './', 'dependencies': <String, Object?>{}},
        ],
      },
    });
    expect(wrongAdapter.diagnostics.single.rulePointer, '/projects/0/adapter');
  });
  test('external rules reject unknown module and owner references before contract probes', () async {
    for (final version in [1, 2]) {
      for (final (block, pointer) in <(Map<String, Object?>, String)>[
        (
          {
            'modules': {
              'missing/route~': {
                'deny': ['package:river'],
              },
            },
          },
          '/external_dependencies/modules/missing~1route~0',
        ),
        (
          {
            'owners': {'package:river': 'missing'},
          },
          '/external_dependencies/owners/package:river',
        ),
        if (version == 2)
          (
            {
              'owners': {'package:river': 'z'},
            },
            '/external_dependencies/owners/package:river',
          ),
      ]) {
        final policy = layerPolicy();
        if (version == 1) {
          policy['version'] = 1;
          policy.remove('subsystems');
          for (final node in policy['nodes'] as List<Map<String, Object?>>) {
            node.remove('parent');
          }
        }
        policy['external_dependencies'] = block;
        final node = (policy['nodes'] as List<Map<String, Object?>>).first;
        node['contracts'] = ['missing-proof.md'];
        final attempts = <String>[];
        final native = _NativeFiles();
        final loaded = await IOOverrides.runZoned(
          () => loadPolicy(policy),
          createFile: (path) => path.endsWith('/missing-proof.md')
              ? _ContractProbeFile(() => attempts.add(path))
              : native.createFile(path),
        );
        expect(loaded.status, 'invalid_policy');
        expect(attempts, isEmpty);
        expect(loaded.plan, isNull);
        expect(loaded.diagnostics.single.code, 'UNKNOWN_NODE_ID');
        expect(loaded.diagnostics.single.rulePointer, pointer);
        expect(() => reference.validatePolicy(policy), throwsFormatException);
      }
    }
  });
  test('package owners precede deny and allow without granting access', () async {
    for (final owner in <String?>['b', 'a', null]) {
      for (final (rule, expectedReason, expectedPointer)
          in <(Map<String, Object?>, String, String?)>[
            ({}, 'external_unrestricted', null),
            (
              {'allow': <String>[]},
              'external_not_allowed',
              '/external_dependencies/modules/a/allow',
            ),
            (
              {
                'allow': ['package:river'],
              },
              'external_unrestricted',
              null,
            ),
            (
              {
                'deny': ['package:river', 'package:river'],
              },
              'external_denied',
              '/external_dependencies/modules/a/deny/0',
            ),
            (
              {
                'allow': <String>[],
                'deny': ['package:river'],
              },
              'external_denied',
              '/external_dependencies/modules/a/deny/0',
            ),
            (
              {
                'allow': ['package:river'],
                'deny': ['package:river'],
              },
              'external_denied',
              '/external_dependencies/modules/a/deny/0',
            ),
          ]) {
        final policy = layerPolicy();
        policy['external_dependencies'] = {
          'modules': {'a': rule},
          'owners': {'package:river': ?owner},
        };
        final loaded = await loadPolicy(policy);
        expect(loaded.status, 'ok', reason: 'owner=$owner rule=$rule');
        final plan = loaded.plan ?? fail('Expected package-owner Plan.');
        final decision = plan.nonlocalUse('a', 'package:river');
        final reason = owner == 'b'
            ? 'external_owned_by_other'
            : expectedReason;
        final pointer = owner == 'b'
            ? '/external_dependencies/owners/package:river'
            : expectedPointer;
        expect(
          (decision.decision, decision.reason, decision.rulePointer),
          (pointer == null ? 'allowed' : 'denied', reason, pointer),
          reason: 'owner=$owner rule=$rule',
        );
        // Siblings and descendants do not inherit the assigned module's access.
        if (owner == 'a') {
          for (final module in ['b', 'grandchild']) {
            final foreign = plan.nonlocalUse(module, 'package:river');
            expect(
              (foreign.decision, foreign.reason, foreign.rulePointer),
              (
                'denied',
                'external_owned_by_other',
                '/external_dependencies/owners/package:river',
              ),
            );
          }
        }
        expect(plan.nonlocalUse('b', 'package:River').decision, 'allowed');
        expect(plan.nonlocalUse('b', 'dart:river').decision, 'allowed');
        expect(
          plan.nonlocalUse('b', 'dart:nonstandard/key').decision,
          'allowed',
        );
      }
    }
  });
  test('package target entries keep normalized first pointers and independent uncertainty', () async {
    const prefix = '/external_dependencies/modules/a';
    const target = '$prefix/entrypoints/package:river/targets';
    const literal = '$prefix/entrypoints/package:river/specifiers';
    for (final version in [1, 2]) {
      final policy = layerPolicy();
      if (version == 1) {
        policy['version'] = 1;
        policy.remove('subsystems');
        for (final node in policy['nodes'] as List<Map<String, Object?>>) {
          node.remove('parent');
        }
      }
      for (final (files, file, spelling, expected, pointer, unknown)
          in <(Map<String, Object?>, String?, String, String, String?, bool)>[
            (
              {
                'deny': ['a/../private.dart', 'private.dart'],
              },
              'private.dart',
              'public',
              'denied',
              '$target/deny/0',
              false,
            ),
            (
              {
                'allow': ['api.dart'],
              },
              'api.dart',
              'public',
              'allowed',
              null,
              false,
            ),
            (
              {
                'allow': ['api.dart'],
              },
              'API.dart',
              'public',
              'denied',
              '$target/allow',
              false,
            ),
            (
              {
                'allow': ['api.dart'],
              },
              null,
              'public',
              'undetermined',
              null,
              true,
            ),
            (
              {
                'deny': ['private.dart'],
              },
              null,
              'blocked',
              'denied',
              '$literal/deny/0',
              true,
            ),
            (
              {
                'deny': ['private.dart'],
              },
              'private.dart',
              'blocked',
              'denied',
              '$target/deny/0',
              false,
            ),
            (
              {'allow': <String>[]},
              null,
              'blocked',
              'denied',
              '$target/allow',
              false,
            ),
            (
              {
                'allow': <String>[],
                'deny': ['private.dart'],
              },
              null,
              'blocked',
              'denied',
              '$target/allow',
              false,
            ),
            (
              {
                'allow': <String>[],
                'deny': ['private.dart'],
              },
              'private.dart',
              'blocked',
              'denied',
              '$target/deny/0',
              false,
            ),
            (
              {
                'deny': ['é.dart', 'e\u0301.dart'],
              },
              'é.dart',
              'public',
              'denied',
              '$target/deny/0',
              false,
            ),
            (
              {
                'deny': [r'src\private.dart', 'src/private.dart'],
              },
              'src/private.dart',
              'public',
              'denied',
              '$target/deny/0',
              false,
            ),
          ]) {
        policy['external_dependencies'] = {
          'modules': {
            'a': {
              'entrypoints': {
                'package:river': {
                  'targets': files,
                  'specifiers': {
                    'deny': ['blocked'],
                  },
                },
              },
            },
          },
        };
        final loaded = await loadPolicy(policy);
        expect(loaded.status, 'ok');
        final plan = loaded.plan ?? fail('Expected package target Plan.');
        final verdict = plan.nonlocalUseVerdicts(
          'a',
          'package:river',
          specifier: spelling,
          targetFile: file,
        );
        expect(
          (
            verdict.decision.decision,
            verdict.decision.rulePointer,
            verdict.fileUnknown,
          ),
          (expected, pointer, unknown),
          reason: '$files $file $spelling',
        );
        expect(
          plan
              .nonlocalUse(
                'a',
                'package:river',
                specifier: spelling,
                targetFile: file,
              )
              .decision,
          expected,
        );
        expect(
          plan.nonlocalUse('b', 'package:river', specifier: spelling).decision,
          'allowed',
        );
        final captured =
            (files['allow'] as List<Object?>?)?.isNotEmpty == true ||
            (files['deny'] as List<Object?>? ?? const []).isNotEmpty;
        expect(plan.entryFileKeys, {if (captured) 'package:river'});
        expect(
          () => plan.entryFileKeys.add('package:other'),
          throwsUnsupportedError,
        );
        files.clear();
        expect(
          plan
              .nonlocalUse(
                'a',
                'package:river',
                specifier: spelling,
                targetFile: file,
              )
              .rulePointer,
          pointer,
        );
      }
      for (final path in ['../api.dart', 'lib/', '.', 'CON.dart']) {
        policy['external_dependencies'] = {
          'modules': {
            'a': {
              'entrypoints': {
                'package:river': {
                  'targets': {
                    'deny': [path],
                  },
                },
              },
            },
          },
        };
        final invalid = await loadPolicy(policy);
        expect(invalid.status, 'invalid_policy');
        expect(invalid.diagnostics.single.rulePointer, '$target/deny/0');
      }
    }
  });
  test(
    'literal entry rules use exact spellings after owner and name permission',
    () async {
      final root = await Directory.systemTemp.createTemp(
        'archway-literal-rules-',
      );
      addTearDown(() => root.delete(recursive: true));
      const prefix = '/external_dependencies/modules/a';
      const literals = '$prefix/entrypoints/package:river/specifiers';
      for (final version in [1, 2]) {
        final policy = layerPolicy();
        if (version == 1) {
          policy['version'] = 1;
          policy.remove('subsystems');
          for (final node in policy['nodes'] as List<Map<String, Object?>>) {
            node.remove('parent');
          }
        }
        for (final (rule, owner, key, literal, pointer)
            in <(Map<String, Object?>, String?, String, String, String?)>[
              (
                {
                  'deny': ['package:river'],
                },
                null,
                'package:river',
                'api.dart',
                '$prefix/deny/0',
              ),
              (
                {'allow': <String>[]},
                null,
                'package:river',
                'api.dart',
                '$prefix/allow',
              ),
              (
                {},
                'b',
                'package:river',
                'api.dart',
                '/external_dependencies/owners/package:river',
              ),
              ({}, null, 'package:river', 'api.dart', '$literals/deny/0'),
              ({}, null, 'package:river', 'a/../api.dart', null),
              ({}, null, 'package:river', r'a\api.dart', null),
              ({}, null, 'package:river', '%61pi.dart', null),
              ({}, null, 'package:river', 'e\u0301.dart', null),
              ({}, null, 'dart:io', 'api.dart', null),
            ]) {
          policy['external_dependencies'] = {
            if (owner != null) 'owners': {'package:river': owner},
            'modules': {
              'a': {
                ...rule,
                'entrypoints': {
                  'package:river': {
                    'specifiers': {
                      'deny': ['api.dart', 'api.dart', 'é.dart'],
                    },
                  },
                },
              },
            },
          };
          await File('${root.path}/architecture.yaml')
              .writeAsString(jsonEncode(policy));
          final plan =
              (await loadPlan(RepositorySelection(root.path))).plan ??
              fail('Expected literal Plan.');
          final decision = plan.nonlocalUse('a', key, specifier: literal);
          expect(
            (decision.decision, decision.rulePointer),
            (pointer == null ? 'allowed' : 'denied', pointer),
            reason: '$version $rule $literal',
          );
          expect(
            plan.nonlocalUse('grandchild', key, specifier: literal).decision,
            owner == null ? 'allowed' : 'denied',
          );
        }
      }
      final allow = ['package:river/api.dart'];
      final deny = ['package:river/blocked.dart', 'package:river/blocked.dart'];
      final entries = {
        'package:river': DependencyEntryRules(
          specifiers: DependencyNameRules(
            pointer: literals,
            allow: allow,
            deny: deny,
          ),
        ),
      };
      final modules = {
        'a': DependencyUseRules(pointer: prefix, entrypoints: entries),
      };
      final plan = Plan.validated([], [], [], [], externalRules: modules);
      allow.clear();
      deny.clear();
      entries.clear();
      modules.clear();
      expect(plan.hasNonlocalConstraints, true);
      for (final (literal, pointer) in [
        ('package:river/api.dart', null),
        ('package:river/blocked.dart', '$literals/deny/0'),
        ('package:river/other.dart', '$literals/allow'),
      ]) {
        expect(
          plan
              .nonlocalUse('a', 'package:river', specifier: literal)
              .rulePointer,
          pointer,
        );
      }
      expect(plan.nonlocalUse('a', 'package:river').decision, 'allowed');
    },
  );
  test('nonlocal allow algebra keeps exact principal decisions', () async {
    for (final (rule, key, verdict, reason, pointer)
        in <(Map<String, Object?>, String, String, String, String?)>[
          ({}, 'package:river', 'allowed', 'external_unrestricted', null),
          (
            {'allow': <String>[]},
            'package:river',
            'denied',
            'external_not_allowed',
            '/external_dependencies/modules/a/allow',
          ),
          (
            {
              'allow': ['package:River', 'dart:io'],
            },
            'package:River',
            'allowed',
            'external_unrestricted',
            null,
          ),
          (
            {
              'allow': ['package:River', 'dart:io'],
            },
            'package:river',
            'denied',
            'external_not_allowed',
            '/external_dependencies/modules/a/allow',
          ),
          (
            {
              'allow': ['dart:io'],
            },
            'dart:io',
            'allowed',
            'external_unrestricted',
            null,
          ),
          (
            {'allow': <String>[]},
            'dart:nonstandard/key',
            'denied',
            'external_not_allowed',
            '/external_dependencies/modules/a/allow',
          ),
          (
            {
              'allow': ['package:river'],
              'deny': ['package:river', 'package:river'],
            },
            'package:river',
            'denied',
            'external_denied',
            '/external_dependencies/modules/a/deny/0',
          ),
          (
            {
              'allow': <String>[],
              'deny': ['dart:io', 'dart:io'],
            },
            'dart:io',
            'denied',
            'external_denied',
            '/external_dependencies/modules/a/deny/0',
          ),
        ]) {
      final policy = layerPolicy();
      policy['external_dependencies'] = {
        'modules': {'a': rule},
      };
      final loaded = await loadPolicy(policy);
      expect(loaded.status, 'ok');
      final plan = loaded.plan ?? fail('Expected loaded Plan.');
      final decision = plan.nonlocalUse('a', key);
      expect(
        (decision.decision, decision.reason, decision.rulePointer),
        (verdict, reason, pointer),
        reason: '$rule / $key',
      );
      expect(plan.nonlocalUse('b', key).decision, 'allowed');
      expect(plan.nonlocalUse('grandchild', key).decision, 'allowed');
    }
  });
  test(
    'nonlocal generations survive real file and caller container mutation',
    () async {
      final root = await Directory.systemTemp.createTemp(
        'archway-rule-generation-',
      );
      addTearDown(() => root.delete(recursive: true));
      final file = File('${root.path}/architecture.yaml');
      final policy = layerPolicy();
      policy['external_dependencies'] = {
        'owners': {'package:river': 'a'},
        'modules': {
          'a': {
            'allow': ['package:river', 'package:river'],
            'deny': ['dart:io', 'dart:io'],
          },
        },
      };
      await file.writeAsString(jsonEncode(policy));
      final old =
          (await loadPlan(RepositorySelection(root.path))).plan ??
          fail('Expected original Plan.');
      policy['external_dependencies'] = {
        'owners': {'package:river': 'b'},
        'modules': {
          'a': {'allow': <String>[]},
        },
      };
      await file.writeAsString(jsonEncode(policy));
      final fresh =
          (await loadPlan(RepositorySelection(root.path))).plan ??
          fail('Expected fresh Plan.');
      expect(old.nonlocalUse('a', 'package:river').decision, 'allowed');
      expect(
        old.nonlocalUse('b', 'package:river').rulePointer,
        '/external_dependencies/owners/package:river',
      );
      expect(fresh.nonlocalUse('b', 'package:river').decision, 'allowed');
      expect(
        old.nonlocalUse('a', 'dart:io').rulePointer,
        '/external_dependencies/modules/a/deny/0',
      );
      expect(
        fresh.nonlocalUse('a', 'package:river').rulePointer,
        '/external_dependencies/owners/package:river',
      );
      final allow = ['package:river', 'package:river'];
      final deny = ['dart:io', 'dart:io'];
      final rules = DependencyUseRules(
        allow: allow,
        deny: deny,
        pointer: '/external_dependencies/modules/a~1b~0',
      );
      final bareAllow = ['safe'];
      final bareDeny = ['unused', 'unused'];
      final bareRequired = ['safe', 'safe'];
      final collections = {
        'dependencies': DependencyDeclarationRules(
          pointer: '/external_dependencies/packages/7/dependencies',
          allow: bareAllow,
          deny: bareDeny,
          required: bareRequired,
        ),
        'dependency_overrides': DependencyDeclarationRules(
          pointer: '/external_dependencies/packages/7/dependency_overrides',
          deny: ['replacement', 'replacement'],
        ),
      };
      final bindings = {
        'project': {
          'foreign/': PackageDependencyBinding('foreign/', '/foreign', {}),
          'nested/': PackageDependencyBinding(
            'nested/',
            '/external_dependencies/packages/7',
            collections,
          ),
        },
      };
      final modules = {'a/b~': rules};
      final owners = <String, DependencyOwner>{
        'package:river': (
          moduleId: 'a/b~',
          pointer: '/external_dependencies/owners/package:river',
        ),
      };
      final placementReferences = <(String, String), String>{
        ('project', 'nested/'): '/central/0',
      };
      final placements = {
        'package:safe': DependencyPlacementRule(
          '/central',
          placementReferences,
        ),
      };
      final plan = Plan.validated(
        [],
        [],
        [],
        [],
        packageBindings: bindings,
        declarationPlacements: placements,
        externalRules: modules,
        externalOwners: owners,
      );
      final selected = plan.selectedDependencies('project');
      expect(
        plan
            .declarationPermission(
              'project',
              'nested/',
              'dependency_overrides',
              'replacement',
            )
            .rulePointer,
        '/external_dependencies/packages/7/dependency_overrides/deny/0',
      );
      expect(
        plan
            .requiredDeclarationPermission(
              'project',
              'nested/',
              'dependencies',
              'safe',
              present: false,
              namesComplete: true,
            )
            .rulePointer,
        '/external_dependencies/packages/7/dependencies/required/0',
      );
      final requiredView = plan.requiredDependencies('project');
      expect(() => requiredView.clear(), throwsUnsupportedError);
      try {
        requiredView.single.names.clear();
        // A caller may attempt mutation of the public shared view.
        // ignore: avoid_catching_errors
      } on UnsupportedError {
        /* Immutable public view. */
      }
      bareRequired.clear();
      collections.clear();
      expect(
        plan
            .declarationPermission(
              'project',
              'nested/',
              'dependency_overrides',
              'replacement',
            )
            .rulePointer,
        '/external_dependencies/packages/7/dependency_overrides/deny/0',
      );

      bareAllow.clear();
      bareDeny.clear();
      bindings['project']!.clear();
      bindings.clear();
      expect(
        plan
            .requiredDeclarationPermission(
              'project',
              'nested/',
              'dependencies',
              'safe',
              present: false,
              namesComplete: true,
            )
            .rulePointer,
        '/external_dependencies/packages/7/dependencies/required/0',
      );
      expect(
        selected.map((binding) => binding.root),
        unorderedEquals(['nested/', 'foreign/']),
      );
      expect(() => selected.clear(), throwsUnsupportedError);
      expect(
        plan
            .declarationPermission(
              'project',
              'nested/',
              'dependencies',
              'unused',
            )
            .rulePointer,
        '/external_dependencies/packages/7/dependencies/deny/0',
      );
      expect(
        plan
            .declarationPermission(
              'project',
              'nested/',
              'dependencies',
              'other',
            )
            .rulePointer,
        '/external_dependencies/packages/7/dependencies/allow',
      );
      expect(
        plan
            .declarationPermission('project', 'nested/', 'dependencies', 'safe')
            .decision,
        'allowed',
      );
      expect(
        plan
            .declarationPermission('missing', 'nested/', 'dependencies', 'safe')
            .decision,
        'undetermined',
      );
      allow.clear();
      deny.clear();
      modules.clear();
      placementReferences.clear();
      placements.clear();
      expect(
        plan
            .declarationPermission('project', 'nested/', 'dependencies', 'safe')
            .decision,
        'allowed',
      );
      expect(
        plan
            .declarationPermission(
              'project',
              'foreign/',
              'dependencies',
              'safe',
            )
            .rulePointer,
        '/central',
      );
      owners.clear();
      expect(plan.nonlocalUse('a/b~', 'package:river').decision, 'allowed');
      expect(
        plan.nonlocalUse('other', 'package:river').rulePointer,
        '/external_dependencies/owners/package:river',
      );
      expect(
        plan.nonlocalUse('a/b~', 'dart:io').rulePointer,
        '/external_dependencies/modules/a~1b~0/deny/0',
      );
      expect(
        plan.nonlocalUse('a/b~', 'package:other').rulePointer,
        '/external_dependencies/modules/a~1b~0/allow',
      );
    },
  );
  test('nonlocal deny keeps first pointers and exact module rules', () async {
    for (final (module, prefix, package) in [
      ('a', 'package', 'River'),
      ('root_module', 'package', '_ordinary7'),
      ('a', 'dart', 'River'),
      ('root_module', 'dart', '_ordinary7'),
    ]) {
      final policy = layerPolicy();
      policy['external_dependencies'] = {
        'modules': {
          module: {
            'deny': ['$prefix:$package', '$prefix:other', '$prefix:$package'],
          },
        },
      };
      final loaded = await loadPolicy(policy);
      expect(loaded.status, 'ok');
      final plan = loaded.plan ?? fail('Expected a loaded Plan.');
      expect(plan.nonlocalUse(module, '$prefix:$package').decision, 'denied');
      expect(
        plan.nonlocalUse(module, '$prefix:$package').rulePointer,
        '/external_dependencies/modules/$module/deny/0',
      );
      for (final (source, key) in [
        ('b', '$prefix:$package'),
        (module, '$prefix:${package.toLowerCase()}x'),
        (module, 'dart:io'),
      ]) {
        expect(plan.nonlocalUse(source, key).decision, 'allowed');
      }
      if (prefix == 'package') {
        final external =
            policy['external_dependencies'] as Map<String, Object?>;
        policy['external_dependencies'] = <String, Object?>{
          ...external,
          'owners': {'$prefix:$package': module},
        };
        final assigned =
            (await loadPolicy(policy)).plan ?? fail('Expected assigned Plan.');
        expect(
          assigned.nonlocalUse(module, '$prefix:$package').rulePointer,
          '/external_dependencies/modules/$module/deny/0',
        );
        final foreign = assigned.nonlocalUse('b', '$prefix:$package');
        expect(
          (foreign.decision, foreign.reason, foreign.rulePointer),
          (
            'denied',
            'external_owned_by_other',
            '/external_dependencies/owners/$prefix:$package',
          ),
        );
      }
    }
  });
  test(
    'local layers partition immediate children before Plan publication',
    () async {
      final policy = layerPolicy();
      final loaded = await loadPolicy(policy);
      expect(loaded.status, 'ok');
      expect(loaded.plan?.node('a')?['ancestor_ids'], ['z']);
      for (final (groups, code, pointer) in <(Object?, String, String)>[
        ([], 'POLICY_SCHEMA_INVALID', '/subsystems/0/layers'),
        (
          [
            {'id': 'one', 'members': <Object?>[]},
          ],
          'POLICY_SCHEMA_INVALID',
          '/subsystems/0/layers/0/members',
        ),
        (
          [
            {
              'id': 'one',
              'members': ['a'],
              'extra': true,
            },
          ],
          'POLICY_SCHEMA_INVALID',
          '/subsystems/0/layers/0/extra',
        ),
        (
          [
            {'id': 'one'},
          ],
          'POLICY_SCHEMA_INVALID',
          '/subsystems/0/layers/0/members',
        ),
        (
          [
            {
              'id': '1bad',
              'members': ['a'],
            },
          ],
          'POLICY_SCHEMA_INVALID',
          '/subsystems/0/layers/0/id',
        ),
        (
          [
            {
              'id': 'one',
              'members': [null],
            },
          ],
          'POLICY_SCHEMA_INVALID',
          '/subsystems/0/layers/0/members/0',
        ),
        (
          [
            {
              'id': 'one',
              'members': ['a'],
            },
            {
              'id': 'one',
              'members': ['b', 'empty'],
            },
          ],
          'DUPLICATE_LAYER_ID',
          '/subsystems/0/layers/1/id',
        ),
        (
          [
            {
              'id': 'one',
              'members': ['a', 'absent'],
            },
          ],
          'UNKNOWN_ARCHITECTURE_ID',
          '/subsystems/0/layers/0/members/1',
        ),
        (
          [
            {
              'id': 'one',
              'members': ['z'],
            },
          ],
          'LAYER_MEMBER_NOT_CHILD',
          '/subsystems/0/layers/0/members/0',
        ),
        (
          [
            {
              'id': 'one',
              'members': ['root_module'],
            },
          ],
          'LAYER_MEMBER_NOT_CHILD',
          '/subsystems/0/layers/0/members/0',
        ),
        (
          [
            {
              'id': 'one',
              'members': ['grandchild'],
            },
          ],
          'LAYER_MEMBER_NOT_CHILD',
          '/subsystems/0/layers/0/members/0',
        ),
        (
          [
            {
              'id': 'one',
              'members': ['b', 'a', 'b'],
            },
          ],
          'DUPLICATE_LAYER_MEMBER',
          '/subsystems/0/layers/0/members/2',
        ),
        (
          [
            {
              'id': 'one',
              'members': ['b'],
            },
            {
              'id': 'two',
              'members': ['b', 'a', 'empty'],
            },
          ],
          'DUPLICATE_LAYER_MEMBER',
          '/subsystems/0/layers/1/members/0',
        ),
        (
          [
            {
              'id': 'one',
              'members': ['a', 'b'],
            },
          ],
          'LAYER_MEMBERSHIP_INCOMPLETE',
          '/subsystems/0/layers',
        ),
      ]) {
        final candidate = layerPolicy();
        (candidate['subsystems'] as List<Map<String, Object?>>)
                .first['layers'] =
            groups;
        final result = await loadPolicy(candidate);
        expect(result.status, 'invalid_policy', reason: '$groups');
        expect(result.plan, isNull);
        expect(result.diagnostics.single.code, code);
        expect(result.diagnostics.single.rulePointer, pointer);
        if (code != 'POLICY_SCHEMA_INVALID') {
          expect(
            () => reference.validatePolicy(candidate),
            throwsA(
              isA<FormatException>().having(
                (e) => e.message,
                'partition diagnostic',
                '$code: $pointer',
              ),
            ),
          );
        }
      }
      final originalOrder = layerPolicy();
      final ordered = originalOrder['subsystems'] as List<Map<String, Object?>>;
      ordered.first['layers'] = [
        {
          'id': 'one',
          'members': ['absent'],
        },
      ];
      ordered.last['layers'] = [
        {
          'id': 'one',
          'members': ['other_absent'],
        },
      ];
      final firstError = await loadPolicy(originalOrder);
      expect(firstError.diagnostics.single.code, 'UNKNOWN_ARCHITECTURE_ID');
      expect(
        firstError.diagnostics.single.rulePointer,
        '/subsystems/0/layers/0/members/0',
      );
      final invalidForest = layerPolicy();
      final subsystems =
          invalidForest['subsystems'] as List<Map<String, Object?>>;
      subsystems.first['layers'] = [
        {
          'id': 'one',
          'members': ['absent'],
        },
      ];
      subsystems.last['parent'] = 'missing';
      final rejected = await loadPolicy(invalidForest);
      expect(rejected.plan, isNull);
      expect(rejected.diagnostics.single.code, 'UNKNOWN_SUBSYSTEM_ID');
      expect(rejected.diagnostics.single.rulePointer, '/subsystems/1/parent');
    },
  );
  test(
    'direct grant local order and exact public compose in both modes',
    () async {
      // Hand-enumerated conjunction; ID decisions do not inspect target publicity.
      for (final (grant, order, public, idReason, pathReason, pointer) in [
        (false, false, false, 'not_allowed', 'not_allowed', '/nodes/1/allows'),
        (false, false, true, 'not_allowed', 'not_allowed', '/nodes/1/allows'),
        (false, true, false, 'not_allowed', 'not_allowed', '/nodes/1/allows'),
        (false, true, true, 'not_allowed', 'not_allowed', '/nodes/1/allows'),
        (
          true,
          false,
          false,
          'layer_not_allowed',
          'layer_not_allowed',
          '/subsystems/0/layers',
        ),
        (
          true,
          false,
          true,
          'layer_not_allowed',
          'layer_not_allowed',
          '/subsystems/0/layers',
        ),
        (
          true,
          true,
          false,
          'declared_allow',
          'target_not_public',
          '/nodes/0/public',
        ),
        (true, true, true, 'declared_allow', 'declared_allow', null),
      ]) {
        final policy = layerPolicy();
        final nodes = policy['nodes'] as List<Map<String, Object?>>;
        nodes[1]['allows'] = grant ? ['b'] : <Object?>[];
        nodes[0]['public'] = public ? ['src/b/api'] : <Object?>[];
        (policy['subsystems'] as List<Map<String, Object?>>).first['layers'] = [
          {
            'id': 'first',
            'members': [order ? 'a' : 'b', 'empty'],
          },
          {
            'id': 'last',
            'members': [order ? 'b' : 'a'],
          },
        ];
        final loaded = await loadPolicy(policy);
        expect(loaded.status, 'ok');
        final plan = loaded.plan ?? fail('Expected a complete partition.');
        expect(
          loaded.diagnostics.map((d) => d.code),
          grant ? ['POLICY_CYCLE'] : isEmpty,
        );
        final ids = plan.allows('a', 'b');
        final paths = plan.allowsPaths('src/a/future', 'src/b/api');
        expect(
          (ids.decision, ids.reason, ids.rulePointer),
          (
            idReason == 'declared_allow' ? 'allowed' : 'denied',
            idReason,
            idReason == 'declared_allow' ? null : pointer,
          ),
        );
        expect(
          (paths.decision, paths.reason, paths.rulePointer),
          (
            pathReason == 'declared_allow' ? 'allowed' : 'denied',
            pathReason,
            pointer,
          ),
        );
        expect(reference.decide(policy, 'a', 'b', mode: 'ids'), (
          ids.decision,
          ids.reason,
          ids.rulePointer,
        ));
        expect(reference.decide(policy, 'src/a/future', 'src/b/api'), (
          paths.decision,
          paths.reason,
          paths.rulePointer,
        ));
        expect(
          (plan.allows('a', 'a').reason, plan.allows('a', 'a').rulePointer),
          ('same_owner', null),
        );
        expect(
          plan.allowsPaths('src/a/one', 'src/a/private').reason,
          'same_owner',
        );
        expect(() => plan.allows('a', 'z'), throwsArgumentError);
        final unknown = plan.allowsPaths('src/unowned', 'src/b/api');
        expect(
          (unknown.decision, unknown.reason, unknown.rulePointer),
          ('undetermined', 'ownership_unknown', null),
        );
      }
    },
  );
  test(
    'nested layers use only the LCA including equal skipped and moved branches',
    () async {
      for (final (move, pairs) in <(String, List<(String, String, String?)>)>[
        (
          'original',
          [
            ('detail', 'base', '/subsystems/1/layers'),
            ('detail', 'y', null),
            ('y', 'detail', '/subsystems/0/layers'),
            ('peer', 'detail', null),
            ('root', 'detail', null),
            ('detail', 'root', null),
          ],
        ),
        (
          'within',
          [
            ('detail', 'base', '/subsystems/1/layers'),
            ('detail', 'y', null),
            ('y', 'detail', '/subsystems/0/layers'),
          ],
        ),
        (
          'across',
          [
            ('detail', 'base', '/subsystems/0/layers'),
            ('detail', 'y', null),
            ('y', 'detail', null),
            ('base', 'detail', null),
          ],
        ),
        (
          'unlayered',
          [('y', 'detail', null), ('detail', 'base', '/subsystems/1/layers')],
        ),
      ]) {
        final policy = nestedLayerPolicy(move);
        final loaded = await loadPolicy(policy);
        expect(loaded.status, 'ok');
        final plan = loaded.plan ?? fail('Expected a valid moved partition.');
        for (final (from, to, pointer) in pairs) {
          expect(
            reference.decide(policy, from, to, mode: 'ids'),
            pointer == null
                ? ('allowed', 'declared_allow', null)
                : ('denied', 'layer_not_allowed', pointer),
          );
          for (final decision in [
            plan.allows(from, to),
            plan.allowsPaths('src/$from/private', 'src/$to/api'),
          ]) {
            expect(
              (decision.decision, decision.reason, decision.rulePointer),
              pointer == null
                  ? ('allowed', 'declared_allow', null)
                  : ('denied', 'layer_not_allowed', pointer),
              reason: '$move: $from -> $to',
            );
          }
        }
      }
    },
  );
  test(
    'unlayered hierarchy preserves module ownership and node ancestry',
    () async {
      final result = await loadPolicy({
        'version': 2,
        'projects': [
          {
            'id': 'root',
            'adapter': 'dart',
            'package_roots': ['future/'],
          },
        ],
        'scope': ['src/'],
        'exclude': ['src/app/generated/'],
        'nodes': [
          {
            'id': 'app',
            'responsibility': 'App',
            'owns': ['src/app/'],
            'public': <Object?>[],
            'allows': ['core'],
            'parent': 'inner',
          },
          {
            'id': 'core',
            'responsibility': 'Core',
            'owns': ['src/core/'],
            'public': ['src/core/api'],
            'allows': <Object?>[],
          },
        ],
        'subsystems': [
          {'id': 'inner', 'responsibility': 'Inner', 'parent': 'root'},
          {'id': 'root', 'responsibility': 'Outer'},
          {'id': 'empty', 'responsibility': 'Empty'},
        ],
      });
      expect(result.status, 'ok');
      final plan = result.plan ?? fail('Expected a published hierarchy.');
      expect(plan.nodeCount, 2);
      expect(plan.projectCount, 1);
      expect(plan.node('app')?['parent_id'], 'inner');
      expect(plan.node('app')?['ancestor_ids'], ['root', 'inner']);
      expect(plan.node('core')?['ancestor_ids'], isEmpty);
      expect(plan.node('root'), isNull);
      expect(plan.owner('src/app/future.dart').ownerId, 'app');
      expect(plan.owner('src/future.dart').ownership, 'unowned');
      expect(plan.owner('src/app/generated/future.dart').ownership, 'excluded');
      expect(plan.owner('outside/future.dart').ownership, 'outside_scope');
      expect(
        plan.allowsPaths('src/app/future.dart', 'src/core/private').reason,
        'target_not_public',
      );
      expect(plan.allows('app', 'core').reason, 'declared_allow');
      expect(
        plan.allowsPaths('src/app/future.dart', 'src/core/api').decision,
        'allowed',
      );
      expect(() => plan.allows('app', 'root'), throwsArgumentError);
    },
  );
  test(
    'hierarchy rejects IDs parents and every cycle at original locations',
    () async {
      Map<String, Object?> subsystem(String id, [String? parent]) => {
        'id': id,
        'responsibility': id,
        'parent': ?parent,
      };
      final module = {
        'id': 'app',
        'responsibility': 'App',
        'owns': <Object?>[],
        'public': <Object?>[],
        'allows': <Object?>[],
      };
      for (final (changes, code, pointer)
          in <(Map<String, Object?>, String, String)>[
            (
              {
                'subsystems': [subsystem('app')],
              },
              'DUPLICATE_ARCHITECTURE_ID',
              '/subsystems/0/id',
            ),
            (
              {
                'nodes': [module, module],
                'subsystems': [subsystem('app')],
              },
              'DUPLICATE_NODE_ID',
              '/nodes/1/id',
            ),
            (
              {
                'subsystems': [subsystem('z'), subsystem('z')],
              },
              'DUPLICATE_ARCHITECTURE_ID',
              '/subsystems/1/id',
            ),
            (
              {
                'subsystems': [subsystem('z', 'absent')],
              },
              'UNKNOWN_SUBSYSTEM_ID',
              '/subsystems/0/parent',
            ),
            (
              {
                'nodes': [
                  {...module, 'id': 'z', 'parent': 'absent'},
                  {...module, 'id': 'a', 'parent': 'z'},
                ],
                'subsystems': [subsystem('root', 'root')],
              },
              'UNKNOWN_SUBSYSTEM_ID',
              '/nodes/0/parent',
            ),
            (
              {
                'nodes': [
                  {...module, 'id': 'z', 'parent': 'a'},
                  {...module, 'id': 'a', 'parent': 'absent'},
                ],
                'subsystems': [subsystem('root', 'absent')],
              },
              'PARENT_NOT_SUBSYSTEM',
              '/nodes/0/parent',
            ),
            (
              {
                'subsystems': [subsystem('z', 'absent'), subsystem('a', 'app')],
              },
              'UNKNOWN_SUBSYSTEM_ID',
              '/subsystems/0/parent',
            ),
            (
              {
                'subsystems': [subsystem('z', 'app'), subsystem('a', 'absent')],
              },
              'PARENT_NOT_SUBSYSTEM',
              '/subsystems/0/parent',
            ),
            (
              {
                'nodes': [
                  {...module, 'parent': 'absent'},
                ],
              },
              'UNKNOWN_SUBSYSTEM_ID',
              '/nodes/0/parent',
            ),
            (
              {
                'nodes': [
                  {...module, 'parent': 'app'},
                ],
              },
              'PARENT_NOT_SUBSYSTEM',
              '/nodes/0/parent',
            ),
            (
              {
                'subsystems': [subsystem('z', 'app')],
              },
              'PARENT_NOT_SUBSYSTEM',
              '/subsystems/0/parent',
            ),
            (
              {
                'subsystems': [subsystem('z', 'z')],
              },
              'SUBSYSTEM_PARENT_CYCLE',
              '/subsystems/0/parent',
            ),
            // The first walk reaches a later cycle; the second contains index one.
            (
              {
                'subsystems': [
                  subsystem('a', 'd'),
                  subsystem('b', 'c'),
                  subsystem('c', 'b'),
                  subsystem('d', 'e'),
                  subsystem('e', 'd'),
                ],
              },
              'SUBSYSTEM_PARENT_CYCLE',
              '/subsystems/1/parent',
            ),
            (
              {
                'subsystems': [subsystem('a', 'a'), subsystem('b', 'absent')],
              },
              'UNKNOWN_SUBSYSTEM_ID',
              '/subsystems/1/parent',
            ),
          ]) {
        final policy = <String, Object?>{
          'version': 2,
          'projects': <Object?>[],
          'scope': <Object?>[],
          'exclude': <Object?>[],
          'nodes': [module],
          'subsystems': <Object?>[],
          ...changes,
        };
        final result = await loadPolicy(policy);
        expect(result.status, 'invalid_policy', reason: changes.toString());
        expect(result.plan, isNull);
        expect(result.diagnostics.single.code, code);
        expect(result.diagnostics.single.rulePointer, pointer);
        expect(
          () => reference.validatePolicy(policy),
          throwsA(
            isA<FormatException>().having(
              (error) => error.message,
              'code and original pointer',
              '$code: $pointer',
            ),
          ),
        );
      }
    },
  );
  test(
    'published hierarchy survives alias mutation and later policy bytes',
    () async {
      final root = await Directory.systemTemp.createTemp('archway-generation-');
      addTearDown(() => root.delete(recursive: true));
      final file = File('${root.path}/architecture.yaml');
      final policy = layerPolicy();
      await file.writeAsString(jsonEncode(policy));
      final loaded = await loadPlan(RepositorySelection(root.path));
      expect(loaded.status, 'ok');
      final plan = loaded.plan ?? fail('Expected a published hierarchy.');
      expect(plan.allows('a', 'b').decision, 'allowed');
      expect(
        (plan.allows('b', 'a').reason, plan.allows('b', 'a').rulePointer),
        ('layer_not_allowed', '/subsystems/0/layers'),
      );
      final original = jsonEncode(plan.node('a'));
      final context = plan.node('a') ?? fail('Expected module context.');
      for (final mutate in <void Function()>[
        () => plan.subsystems.singleWhere((s) => s.id == 'z').layers?.clear(),
        () => plan.subsystems
            .singleWhere((s) => s.id == 'z')
            .layers
            ?.first
            .members
            .clear(),
        () => plan.childrenByParent['z']?.clear(),
        () => plan.nodes.clear(),
        () => plan.nodes.first.allows.clear(),
        () => (context['ancestor_ids'] as List<String>).clear(),
        () => (context['owns'] as List<String>).clear(),
      ]) {
        try {
          mutate();
        } on Object catch (error) {
          expect(error, isA<UnsupportedError>());
          /* Immutable aliases may reject mutation. */
        }
      }
      expect(plan.subsystem('z')?['children'], [
        {'id': 'a', 'kind': 'module', 'responsibility': 'a'},
        {'id': 'b', 'kind': 'module', 'responsibility': 'b'},
        {'id': 'empty', 'kind': 'subsystem', 'responsibility': 'Empty'},
      ]);
      context['parent_id'] = null;
      final layers =
          (policy['subsystems'] as List<Map<String, Object?>>).first['layers']
              as List<Map<String, Object?>>;
      (layers[0]['members'] as List<String>)[0] = 'b';
      (layers[1]['members'] as List<String>)[0] = 'a';
      final definitions = policy['nodes'] as List<Map<String, Object?>>;
      definitions[1]['owns'] = ['src/moved/'];
      definitions[1]['public'] = ['src/moved/api'];
      definitions.last['parent'] = 'empty';
      await file.writeAsString(jsonEncode(policy));
      expect(jsonEncode(plan.node('a')), original);
      expect(plan.owner('src/a/future').ownerId, 'a');
      expect(
        plan.subsystems.singleWhere((s) => s.id == 'z').layers?.first.members,
        ['a'],
      );
      expect(plan.allowsPaths('src/a/future', 'src/b/api').decision, 'allowed');
      expect(
        (plan.allows('b', 'a').reason, plan.allows('b', 'a').rulePointer),
        ('layer_not_allowed', '/subsystems/0/layers'),
      );
      final fresh = await loadPlan(RepositorySelection(root.path));
      expect(fresh.policyHash, isNot(loaded.policyHash));
      expect(plan.node('root_module')?['ancestor_ids'], isEmpty);
      expect(fresh.plan?.node('root_module')?['ancestor_ids'], ['z', 'empty']);
      expect(fresh.plan?.owner('src/a/future').ownership, 'unowned');
      expect(
        (
          fresh.plan?.allows('a', 'b').reason,
          fresh.plan?.allows('a', 'b').rulePointer,
        ),
        ('layer_not_allowed', '/subsystems/0/layers'),
      );
      expect(fresh.plan?.allows('b', 'a').reason, 'declared_allow');
    },
  );
  test('pre-completed load cancellation starts no policy admission', () async {
    final root = await Directory.systemTemp.createTemp(
      'archway-cancel-before-',
    );
    addTearDown(() => root.delete(recursive: true));
    var typeRequests = 0;
    final result = await IOOverrides.runZoned(
      () => loadPlan(RepositorySelection(root.path), cancelled: Future.value()),
      fseGetType: (path, followLinks) {
        typeRequests++;
        return Future.value(FileSystemEntityType.file);
      },
    );
    expect(typeRequests, 0);
    expect(result.status, 'error');
    expect(result.policyHash, isNull);
    expect(result.plan, isNull);
    expect(result.diagnostics.single.code, 'POLICY_LOAD_CANCELLED');
  });

  for (final order in [
    'accepted first',
    'cancel first',
    'completed before handler',
  ]) {
    test('cancelled byte acquisition keeps the right hash: $order', () async {
      final root = await Directory.systemTemp.createTemp(
        'archway-cancel-order-',
      );
      addTearDown(() => root.delete(recursive: true));
      final policy =
          'version: 1\nprojects: []\nscope: []\nexclude: []\nnodes: []\n';
      final bytes = Uint8List.fromList(utf8.encode(policy));
      await File('${root.path}/architecture.yaml').writeAsBytes(bytes);
      final cancellation = Completer<void>();
      final read = Completer<Uint8List>();
      final active = Completer<void>();
      final resultFuture = IOOverrides.runZoned(
        () => loadPlan(
          RepositorySelection(root.path),
          cancelled: cancellation.future,
        ),
        createFile: (path) => path == '${root.path}/architecture.yaml'
            ? _ControlledReadFile(path, () {
                if (!active.isCompleted) active.complete();
                if (order == 'completed before handler') {
                  final completed = Completer<Uint8List>.sync()
                    ..complete(bytes);
                  cancellation.complete();
                  return completed.future;
                }
                return read.future;
              })
            : Zone.root.run(() => File(path)),
      );
      await active.future;
      if (order == 'accepted first') {
        read.complete(bytes);
        cancellation.complete();
      } else if (order == 'cancel first') {
        cancellation.complete();
        read.complete(bytes);
      }
      final result = await resultFuture;
      expect(result.status, 'error');
      expect(result.plan, isNull);
      expect(result.diagnostics.single.code, 'POLICY_LOAD_CANCELLED');
      expect(
        result.policyHash,
        order == 'accepted first' ? 'sha256:${sha256.convert(bytes)}' : null,
      );
    });
  }

  for (final lateError in [false, true]) {
    test(
      'cancelled loading retires later I/O and consumes late ${lateError ? 'error' : 'success'}',
      () async {
        final root = await Directory.systemTemp.createTemp(
          'archway-cancel-late-',
        );
        addTearDown(() => root.delete(recursive: true));
        final policy =
            'version: 1\nprojects: []\nscope: []\nexclude: []\nnodes:\n  - id: app\n    responsibility: App\n    owns: [src/]\n    public: []\n    allows: []\n    contracts: [reference.md]\n';
        final bytes = Uint8List.fromList(utf8.encode(policy));
        await File('${root.path}/architecture.yaml').writeAsBytes(bytes);
        final cancellation = Completer<void>();
        var referenceProbes = 0;
        final uncaught = <Object>[];
        final pending = runZonedGuarded<Future<PlanLoad>>(() async {
          final read = Completer<Uint8List>();
          final active = Completer<void>();
          final loading = IOOverrides.runZoned(
            () => loadPlan(
              RepositorySelection(root.path),
              cancelled: cancellation.future,
            ),
            createFile: (path) {
              if (path == '${root.path}/architecture.yaml') {
                return _ControlledReadFile(path, () {
                  active.complete();
                  return read.future;
                });
              }
              if (path == '${root.path}/reference.md') referenceProbes++;
              return Zone.root.run(() => File(path));
            },
          );
          await active.future;
          cancellation.complete();
          final result = await loading;
          if (lateError) {
            read.completeError(StateError('late read failure'));
          } else {
            read.complete(bytes);
          }
          await Future<void>.delayed(Duration.zero);
          return result;
        }, (error, stack) => uncaught.add(error));
        final result =
            await (pending ?? fail('Expected a guarded asynchronous load.'));
        expect(result.status, 'error');
        expect(result.plan, isNull);
        expect(result.policyHash, isNull);
        expect(referenceProbes, 0);
        expect(uncaught, isEmpty);
        final next = await loadPlan(RepositorySelection(root.path));
        expect(next.status, 'ok');
        expect(next.plan, isNotNull);
      },
    );
  }
  test('loads exact empty policy bytes with counts and EMPTY_PLAN warning', () async {
    final root = await Directory.systemTemp.createTemp('archway-plan-');
    addTearDown(() => root.delete(recursive: true));
    await File('${root.path}/architecture.yaml').writeAsString(
      'version: 1\nprojects: []\nscope: []\nexclude: []\nnodes: []\n',
    );
    final result = await loadPlan(RepositorySelection(root.path));
    expect(
      result.status,
      'ok',
      reason: result.diagnostics
          .map((d) => '${d.code}:${d.message}:${d.rulePointer}')
          .join(';'),
    );
    expect((result.plan ?? fail('Expected a loaded Plan.')).projectCount, 0);
    expect((result.plan ?? fail('Expected a loaded Plan.')).nodeCount, 0);
    expect(
      result.policyHash,
      'sha256:dd24d440ea8b75a3cce173d5740155e0f2e9d8387fd9c0410b5a5664ad23c95b',
    );
    expect(result.diagnostics.single.code, 'EMPTY_PLAN');
    expect(result.diagnostics.single.severity, 'warning');
  });
  test(
    'owns future paths lexically with exclusion and scope precedence',
    () async {
      final result = await loadPolicy({
        'version': 1,
        'projects': <Object?>[],
        'scope': ['src/'],
        'exclude': ['src/app/generated/'],
        'nodes': [
          {
            'id': 'app',
            'responsibility': 'Compose app',
            'owns': ['src/app/', 'outside/'],
            'public': <Object?>[],
            'allows': <Object?>[],
          },
        ],
      });
      expect(
        result.status,
        'ok',
        reason: result.diagnostics
            .map((d) => '${d.code}:${d.message}:${d.rulePointer}')
            .join(';'),
      );
      expect(
        (result.plan ?? fail('Expected a loaded Plan.'))
            .owner(r'./src\app\future.ts')
            .toJson(),
        {'path': 'src/app/future.ts', 'ownership': 'owned', 'owner_id': 'app'},
      );
      expect(
        (result.plan ?? fail('Expected a loaded Plan.'))
            .owner('src/app/generated/a.ts')
            .ownership,
        'excluded',
      );
      expect(
        (result.plan ?? fail('Expected a loaded Plan.'))
            .owner('outside/a.ts')
            .ownership,
        'outside_scope',
      );
      expect(
        (result.plan ?? fail('Expected a loaded Plan.'))
            .owner('src/app2/a.ts')
            .ownership,
        'unowned',
      );
      expect(result.diagnostics, isEmpty);
    },
  );
  test('rejects overlapping future ownership even when excluded', () async {
    final result = await loadPolicy({
      'version': 1,
      'projects': <Object?>[],
      'scope': <Object?>[],
      'exclude': ['./'],
      'nodes': [
        {
          'id': 'app',
          'responsibility': 'App',
          'owns': ['src/'],
          'public': <Object?>[],
          'allows': <Object?>[],
        },
        {
          'id': 'core',
          'responsibility': 'Core',
          'owns': ['src/future.ts'],
          'public': <Object?>[],
          'allows': <Object?>[],
        },
      ],
    });
    expect(result.status, 'invalid_policy');
    expect(result.diagnostics.single.code, 'OWNERSHIP_OVERLAP');
    expect(result.diagnostics.single.rulePointer, '/nodes/1/owns/0');
  });
  test(
    'node detail returns normalized direct context without transitive grants',
    () async {
      final result = await loadPolicy({
        'version': 1,
        'projects': <Object?>[],
        'scope': ['./'],
        'exclude': <Object?>[],
        'nodes': [
          {
            'id': 'app',
            'responsibility': 'App',
            'owns': ['src/app/', 'src/app/a.ts', 'src/app/'],
            'public': ['src/app/index.ts'],
            'allows': ['core', 'app', 'core'],
          },
          {
            'id': 'core',
            'responsibility': 'Core',
            'owns': ['src/core/'],
            'public': <Object?>[],
            'allows': ['data'],
          },
          {
            'id': 'data',
            'responsibility': 'Data',
            'owns': <Object?>[],
            'public': <Object?>[],
            'allows': <Object?>[],
          },
        ],
      });
      expect(result.status, 'ok');
      expect((result.plan ?? fail('Expected a loaded Plan.')).node('app'), {
        'id': 'app',
        'responsibility': 'App',
        'parent_id': null,
        'ancestor_ids': <Object?>[],
        'owns': ['src/app/'],
        'public': ['src/app/index.ts'],
        'contracts': <Object?>[],
        'allows': [
          {'id': 'core', 'responsibility': 'Core'},
        ],
        'allowed_dependents': <Object?>[],
      });
      expect(
        ((result.plan ?? fail('Expected a loaded Plan.')).node('data') ??
            fail('Expected a declared node.'))['allowed_dependents'],
        [
          {'id': 'core', 'responsibility': 'Core'},
        ],
      );
      expect(
        (result.plan ?? fail('Expected a loaded Plan.')).node('absent'),
        isNull,
      );
    },
  );
  test(
    'public declarations reject directory intent before lexical normalization',
    () async {
      final result = await loadPolicy({
        'version': 1,
        'projects': <Object?>[],
        'scope': ['./'],
        'exclude': <Object?>[],
        'nodes': [
          {
            'id': 'app',
            'responsibility': 'App',
            'owns': ['src/'],
            'public': ['src/a/..'],
            'allows': <Object?>[],
          },
        ],
      });
      expect(result.status, 'invalid_policy');
      expect(result.diagnostics.single.code, 'PUBLIC_PATH_NOT_FILE');
      expect(result.diagnostics.single.rulePointer, '/nodes/0/public/0');
    },
  );
  test(
    'public files must be owned in scope and exclusion has precedence',
    () async {
      for (final entry in {
        'src/private/a.ts': 'PUBLIC_PATH_EXCLUDED',
        'outside/a.ts': 'PUBLIC_PATH_OUTSIDE_SCOPE',
        'src/other/a.ts': 'PUBLIC_PATH_NOT_OWNED',
      }.entries) {
        final result = await loadPolicy({
          'version': 1,
          'projects': <Object?>[],
          'scope': ['src/'],
          'exclude': ['src/private/'],
          'nodes': [
            {
              'id': 'app',
              'responsibility': 'App',
              'owns': ['src/app/'],
              'public': [entry.key],
              'allows': <Object?>[],
            },
          ],
        });
        expect(result.status, 'invalid_policy');
        expect(result.diagnostics.single.code, entry.value);
        expect(result.diagnostics.single.rulePointer, '/nodes/0/public/0');
      }
    },
  );
  test(
    'invalid nested lexical paths report their original policy pointer',
    () async {
      final result = await loadPolicy({
        'version': 1,
        'projects': [
          {
            'id': 'app',
            'adapter': 'dart',
            'package_roots': ['a/../../'],
          },
        ],
        'scope': <Object?>[],
        'exclude': <Object?>[],
        'nodes': <Object?>[],
      });
      expect(result.status, 'invalid_policy');
      expect(result.diagnostics.single.code, 'POLICY_PATH_INVALID');
      expect(
        result.diagnostics.single.rulePointer,
        '/projects/0/package_roots/0',
      );
    },
  );
  test(
    'file permission needs a direct grant and exact target public file',
    () async {
      final result = await loadPolicy({
        'version': 1,
        'projects': <Object?>[],
        'scope': ['src/'],
        'exclude': <Object?>[],
        'nodes': [
          {
            'id': 'core',
            'responsibility': 'Core',
            'owns': ['src/core/'],
            'public': ['src/core/api'],
            'allows': ['data'],
          },
          {
            'id': 'data',
            'responsibility': 'Data',
            'owns': ['src/data/'],
            'public': ['src/data/api'],
            'allows': <Object?>[],
          },
          {
            'id': 'app',
            'responsibility': 'App',
            'owns': ['src/app/'],
            'public': <Object?>[],
            'allows': ['core'],
          },
        ],
      });
      final plan = (result.plan ?? fail('Expected a loaded Plan.'));
      expect(plan.allows('app', 'data').reason, 'not_allowed');
      expect(plan.allows('app', 'data').rulePointer, '/nodes/2/allows');
      expect(plan.allows('core', 'data').reason, 'declared_allow');
      expect(plan.allows('core', 'data').rulePointer, isNull);
      expect(plan.allows('app', 'app').reason, 'same_owner');
      expect(plan.allows('app', 'app').rulePointer, isNull);
      expect(
        plan.allowsPaths('src/app/new', 'src/core/api').decision,
        'allowed',
      );
      expect(
        plan.allowsPaths('src/app/new', 'src/core/api').rulePointer,
        isNull,
      );
      expect(
        plan.allowsPaths('src/app/new', 'src/core/private').reason,
        'target_not_public',
      );
      expect(
        plan.allowsPaths('src/app/new', 'src/core/private').rulePointer,
        '/nodes/0/public',
      );
      expect(
        plan.allowsPaths('src/core/a', 'src/core/private').reason,
        'same_owner',
      );
      expect(
        plan.allowsPaths('src/core/a', 'src/core/private').rulePointer,
        isNull,
      );
      expect(
        plan.allowsPaths('src/app/a', 'src/data/private').reason,
        'not_allowed',
      );
      expect(
        plan.allowsPaths('src/app/a', 'src/data/private').rulePointer,
        '/nodes/2/allows',
      );
      expect(
        plan.allowsPaths('src/unowned/a', 'src/core/api').decision,
        'undetermined',
      );
      expect(
        plan.allowsPaths('src/unowned/a', 'src/core/api').rulePointer,
        isNull,
      );
      expect(
        plan.allowsPaths('src/app/a', 'src/unowned/api').rulePointer,
        isNull,
      );
    },
  );
  test(
    'unknown permission targets fail at the original allows pointer',
    () async {
      final result = await loadPolicy({
        'version': 1,
        'projects': <Object?>[],
        'scope': <Object?>[],
        'exclude': <Object?>[],
        'nodes': [
          {
            'id': 'app',
            'responsibility': 'App',
            'owns': <Object?>[],
            'public': <Object?>[],
            'allows': ['missing'],
          },
        ],
      });
      expect(result.status, 'invalid_policy');
      expect(result.diagnostics.single.code, 'UNKNOWN_NODE_ID');
      expect(result.diagnostics.single.rulePointer, '/nodes/0/allows/0');
    },
  );
  test('duplicate IDs fail independently within each namespace', () async {
    for (final kind in ['projects', 'nodes']) {
      final item = kind == 'projects'
          ? {
              'id': 'app',
              'adapter': 'dart',
              'package_roots': ['./'],
            }
          : {
              'id': 'app',
              'responsibility': 'App',
              'owns': <Object?>[],
              'public': <Object?>[],
              'allows': <Object?>[],
            };
      final result = await loadPolicy({
        'version': 1,
        'projects': <Object?>[],
        'scope': <Object?>[],
        'exclude': <Object?>[],
        'nodes': <Object?>[],
        kind: [item, item],
      });
      expect(result.status, 'invalid_policy');
      expect(
        result.diagnostics.single.code,
        kind == 'nodes' ? 'DUPLICATE_NODE_ID' : 'DUPLICATE_PROJECT_ID',
      );
      expect(result.diagnostics.single.rulePointer, '/$kind/1/id');
    }
  });
  test(
    'missing local contracts warn while remote references remain metadata',
    () async {
      final requests = <Uri>[];
      final result = await HttpOverrides.runZoned(
        () => loadPolicy({
          'version': 1,
          'projects': <Object?>[],
          'scope': <Object?>[],
          'exclude': <Object?>[],
          'nodes': [
            {
              'id': 'app',
              'responsibility': 'App',
              'owns': <Object?>[],
              'public': <Object?>[],
              'allows': <Object?>[],
              'contracts': [
                'docs/./missing.md',
                'https://invalid.example/never-fetch',
                'docs/missing.md',
              ],
            },
          ],
        }),
        createHttpClient: (_) => _RecordingHttpClient(requests),
      );
      expect(result.status, 'ok');
      expect(
        ((result.plan ?? fail('Expected a loaded Plan.')).node('app') ??
            fail('Expected a declared node.'))['contracts'],
        ['docs/missing.md', 'https://invalid.example/never-fetch'],
      );
      expect(result.diagnostics.single.code, 'CONTRACT_NOT_FOUND');
      expect(result.diagnostics.single.severity, 'warning');
      expect(result.diagnostics.single.rulePointer, '/nodes/0/contracts/0');
      expect(result.diagnostics.single.path, 'docs/missing.md');
      expect(requests, isEmpty, reason: 'Remote contracts remain metadata.');
    },
  );
  test(
    'declared dependency cycles warn without invalidating the plan',
    () async {
      final result = await loadPolicy({
        'version': 1,
        'projects': <Object?>[],
        'scope': <Object?>[],
        'exclude': <Object?>[],
        'nodes': [
          {
            'id': 'app',
            'responsibility': 'App',
            'owns': <Object?>[],
            'public': <Object?>[],
            'allows': ['core'],
          },
          {
            'id': 'core',
            'responsibility': 'Core',
            'owns': <Object?>[],
            'public': <Object?>[],
            'allows': ['app'],
          },
        ],
      });
      expect(result.status, 'ok');
      expect(result.diagnostics.single.code, 'POLICY_CYCLE');
      expect(result.diagnostics.single.severity, 'warning');
      expect(
        (result.plan ?? fail('Expected a loaded Plan.'))
            .allows('app', 'core')
            .decision,
        'allowed',
      );
    },
  );
  test(
    'unknown mapping keys identify their RFC6901 escaped property',
    () async {
      final result = await loadPolicy({
        'version': 1,
        'projects': <Object?>[],
        'scope': <Object?>[],
        'exclude': <Object?>[],
        'nodes': [
          {
            'id': 'app',
            'responsibility': 'App',
            'owns': <Object?>[],
            'public': <Object?>[],
            'allows': <Object?>[],
            'extra/~': true,
          },
        ],
      });
      expect(result.status, 'invalid_policy');
      expect(result.diagnostics.single.code, 'POLICY_SCHEMA_INVALID');
      expect(result.diagnostics.single.rulePointer, '/nodes/0/extra~1~0');
    },
  );
  test('original owns keeps every normalized declaration beside minimized ownership', () async {
    for (final version in [1, 2]) {
      final result = await loadPolicy({
        'version': version,
        'projects': <Object?>[],
        'scope': ['./'],
        'exclude': <Object?>[],
        'nodes': [
          {
            'id': 'app',
            'responsibility': 'App',
            'owns': ['a/', 'a/./b/', r'a\b\', 'a/exact.dart', '..foo/'],
            'public': <Object?>[],
            'allows': <Object?>[],
          },
        ],
        if (version == 2) 'subsystems': <Object?>[],
        'structure': {
          'occupancy': {
            'owns': ['app', 'app'],
          },
        },
      });
      expect(result.status, 'ok');
      final plan = result.plan ?? fail('Expected a loaded Plan.');
      final node = plan.nodes.single;
      expect(node.originalOwns.map((own) => (own.path, own.pointer)), [
        ('a/', '/nodes/0/owns/0'),
        ('a/b/', '/nodes/0/owns/1'),
        ('a/b/', '/nodes/0/owns/2'),
        ('a/exact.dart', '/nodes/0/owns/3'),
        ('..foo/', '/nodes/0/owns/4'),
      ]);
      expect(node.owns, ['..foo/', 'a/']);
      expect(plan.owner('a/b/future.dart').ownerId, 'app');
      expect(plan.owner('a/exact.dart/child.dart').ownerId, 'app');
      expect(plan.structure.occupiedOwns, {'app'});
      expect(() => node.originalOwns.clear(), throwsUnsupportedError);
      expect(() => plan.structure.occupiedOwns.clear(), throwsUnsupportedError);
      final supplied = [const OriginalOwnsOccurrence('z/', '/original/0')];
      final frozen = PlanNode(
        'z',
        'Z',
        ['z/'],
        [],
        [],
        [],
        0,
        null,
        [],
        supplied,
      );
      supplied.clear();
      expect(frozen.originalOwns.single.path, 'z/');
    }
  });
  test(
    'normalizes the whole plan before evaluating ownership overlaps',
    () async {
      final result = await loadPolicy({
        'version': 1,
        'projects': <Object?>[],
        'scope': ['./'],
        'exclude': <Object?>[],
        'nodes': [
          {
            'id': 'a',
            'responsibility': 'A',
            'owns': ['src/'],
            'public': <Object?>[],
            'allows': <Object?>[],
          },
          {
            'id': 'b',
            'responsibility': 'B',
            'owns': ['src/'],
            'public': <Object?>[],
            'allows': <Object?>[],
          },
          {
            'id': 'c',
            'responsibility': 'C',
            'owns': ['../escape'],
            'public': <Object?>[],
            'allows': <Object?>[],
          },
        ],
      });
      expect(result.status, 'invalid_policy');
      expect(result.diagnostics.single.code, 'POLICY_PATH_INVALID');
      expect(result.diagnostics.single.rulePointer, '/nodes/2/owns/0');
    },
  );
  test('normalized path sets are ordered by Unicode code point', () async {
    final result = await loadPolicy({
      'version': 1,
      'projects': <Object?>[],
      'scope': ['src/'],
      'exclude': <Object?>[],
      'nodes': [
        {
          'id': 'app',
          'responsibility': 'App',
          'owns': ['src/'],
          'public': ['src/😀', 'src/\ue000'],
          'allows': <Object?>[],
        },
      ],
    });
    expect(
      ((result.plan ?? fail('Expected a loaded Plan.')).node('app') ??
          fail('Expected a declared node.'))['public'],
      ['src/\ue000', 'src/😀'],
    );
  });
  test('malformed bytes retain their real hash and return invalid_policy', () async {
    final root = await Directory.systemTemp.createTemp('archway-bad-policy-');
    addTearDown(() => root.delete(recursive: true));
    await File('${root.path}/architecture.yaml').writeAsString('[');
    final result = await loadPlan(RepositorySelection(root.path));
    expect(result.status, 'invalid_policy');
    expect(result.plan, isNull);
    expect(
      result.policyHash,
      'sha256:245843abef9e72e7efac30138a994bf6301e7e1d7d7042a33d42e863d2638811',
    );
    expect(result.diagnostics.single.code, 'POLICY_PARSE_ERROR');
  });

  test('missing policy is a read error with no invented hash', () async {
    final root = await Directory.systemTemp.createTemp(
      'archway-missing-policy-',
    );
    addTearDown(() => root.delete(recursive: true));
    final result = await loadPlan(RepositorySelection(root.path));
    expect(result.status, 'error');
    expect(result.policyHash, isNull);
    expect(result.diagnostics.single.code, 'POLICY_READ_FAILED');
  });

  test(
    'empty policy still requires the closed typed versioned root shape',
    () async {
      final root = await Directory.systemTemp.createTemp('archway-shape-');
      addTearDown(() => root.delete(recursive: true));
      await File('${root.path}/architecture.yaml')
          .writeAsString('projects: []\nscope: []\nexclude: []\nnodes: []\n');
      final result = await loadPlan(RepositorySelection(root.path));
      expect(result.status, 'invalid_policy');
      expect(result.diagnostics.single.code, 'POLICY_SCHEMA_INVALID');
      expect(result.diagnostics.single.rulePointer, '/version');
    },
  );

  test(
    'scope-only empty plan validates without inspecting future source files',
    () async {
      final root = await Directory.systemTemp.createTemp('archway-not-yet-');
      addTearDown(() => root.delete(recursive: true));
      await File('${root.path}/architecture.yaml').writeAsString(
        'version: 1\nprojects: []\nscope: [src/]\nexclude: []\nnodes: []\n',
      );
      final result = await loadPlan(RepositorySelection(root.path));
      expect(
        result.status,
        'ok',
        reason: result.diagnostics
            .map((d) => '${d.code}:${d.message}:${d.rulePointer}')
            .join(';'),
      );
      expect((result.plan ?? fail('Expected a loaded Plan.')).nodeCount, 0);
      expect(result.diagnostics.single.code, 'EMPTY_PLAN');
    },
  );
}

Future<PlanLoad> loadPolicy(Map<String, Object?> policy) async {
  final root = await Directory.systemTemp.createTemp('archway-policy-');
  addTearDown(() => root.delete(recursive: true));
  await File('${root.path}/architecture.yaml')
      .writeAsString(jsonEncode(policy));
  return loadPlan(RepositorySelection(root.path));
}

class _ControlledReadFile implements File {
  @override
  final String path;
  final Future<Uint8List> Function() read;

  _ControlledReadFile(this.path, this.read);

  @override
  Future<Uint8List> readAsBytes() => read();

  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// Observe requests, not harmless client construction, without opening a socket.
class _RecordingHttpClient implements HttpClient {
  _RecordingHttpClient(this.requests);

  final List<Uri> requests;

  @override
  Future<HttpClientRequest> getUrl(Uri url) => openUrl('GET', url);

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) {
    requests.add(url);
    return Future.error(StateError('Unexpected contract request: $url'));
  }

  @override
  // This networkless recorder owns no connection or socket to release.
  // ignore: no-empty-block
  void close({bool force = false}) {}

  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Map<String, Object?> layerPolicy() => {
  'version': 2,
  'projects': <Object?>[],
  'scope': ['src/'],
  'exclude': <Object?>[],
  'nodes': [
    for (final id in ['b', 'a', 'grandchild', 'root_module'])
      {
        'id': id,
        'responsibility': id,
        'owns': ['src/$id/'],
        'public': ['src/$id/api'],
        'allows': ['a', 'b'],
        if (id != 'root_module') 'parent': id == 'grandchild' ? 'empty' : 'z',
      },
  ],
  'subsystems': <Map<String, Object?>>[
    {
      'id': 'z',
      'responsibility': 'Z',
      'layers': [
        {
          'id': 'upper',
          'members': ['a'],
        },
        {
          'id': 'lower',
          'members': ['b', 'empty'],
        },
      ],
    },
    {'id': 'empty', 'responsibility': 'Empty', 'parent': 'z'},
  ],
};

// One declarative fixture expresses the hand-specified within/across moves.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity
Map<String, Object?> nestedLayerPolicy(String move) => {
  'version': 2,
  'projects': <Object?>[],
  'scope': ['src/'],
  'exclude': <Object?>[],
  'nodes': [
    for (final id in ['base', 'detail', 'peer', 'y', 'root'])
      {
        'id': id,
        'responsibility': id,
        'owns': ['src/$id/'],
        'public': ['src/$id/api'],
        'allows': ['base', 'detail', 'peer', 'y', 'root'],
        if (id != 'root')
          'parent': id == 'y' || (id == 'detail' && move == 'across')
              ? 'Y'
              : id == 'detail' && move == 'within'
              ? 'Q'
              : 'X',
      },
  ],
  'subsystems': [
    {
      'id': 'S',
      'responsibility': 'S',
      if (move != 'unlayered')
        'layers': [
          {
            'id': 'first',
            'members': ['X'],
          },
          {
            'id': 'gap',
            'members': ['empty'],
          },
          {
            'id': 'last',
            'members': ['Y'],
          },
        ],
    },
    {
      'id': 'X',
      'responsibility': 'X',
      'parent': 'S',
      'layers': [
        {
          'id': 'first',
          'members': ['base'],
        },
        {
          'id': 'last',
          'members': [
            'peer',
            if (move != 'across') move == 'within' ? 'Q' : 'detail',
          ],
        },
      ],
    },
    {'id': 'Y', 'responsibility': 'Y', 'parent': 'S'},
    {'id': 'empty', 'responsibility': 'Empty', 'parent': 'S'},
    if (move == 'within') {'id': 'Q', 'responsibility': 'Q', 'parent': 'X'},
  ],
};

final class _NativeFiles extends IOOverrides {}

final class _ContractProbeFile implements File {
  final void Function() _probe;
  _ContractProbeFile(this._probe);
  @override
  Future<bool> exists() async {
    _probe();
    return false;
  }

  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
