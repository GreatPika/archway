import 'package:archway/src/inspection/dart_project_format.dart';

import 'dart:io';

import 'package:test/test.dart';

import 'placement_fixture.dart';

// The dialect and dimension loops register independent tests. Each
// claim case shows its fixture changes beside its expected verdict.
// ignore: halstead-volume, source-lines-of-code, maintainability-index, maximum-nesting-level
void main() {
  for (final version in [1, 2]) {
    group('policy version $version', () {
      test(
        'native sources cannot validate leaf conflicts or replace an exception',
        () async {
          final fixture = await createLeafRouteFixture(version);
          fixture.rows.add(rowWithLeaf(fixture.row, 'core'));
          await _writeLeafSources(fixture.root);

          final inconsistent = await fixture.admit(format: dartProjectFormat);
          expect(inconsistent.status, 'invalid_policy');
          expect(inconsistent.diagnostics.map((finding) => finding.code), [
            'STRUCTURE_OWNER_LEAF_CONFLICT',
            'STRUCTURE_OWNER_LEAF_CONFLICT',
          ]);
          expect(
            inconsistent.diagnostics.map((finding) => finding.rulePointer),
            [firstRowPointer, secondRowPointer],
          );

          fixture.rows.removeAt(0);
          final singular = await fixture.admit(format: dartProjectFormat);
          expect(singular.status, 'invalid_policy');
          expect(
            singular.diagnostics.single.code,
            'STRUCTURE_OWNER_LEAF_INVALID',
          );
          expect(singular.diagnostics.single.rulePointer, firstRowPointer);
        },
      );

      test('a consumed singular exception stays valid after removing native sources', () async {
        final fixture = await createLeafRouteFixture(version);
        final leaf = rowWithLeaf(fixture.row, 'core');
        fixture.rows[0] = leaf;
        fixture.placement['leaf_exceptions'] = [Map<String, Object?>.of(leaf)];
        await _writeLeafSources(fixture.root);
        expect((await fixture.admit(format: dartProjectFormat)).status, 'ok');
        await Directory('${fixture.root.path}/pkg').delete(recursive: true);
        expect((await fixture.admit(format: dartProjectFormat)).status, 'ok');
      });

      test(
        'owners sharing a claim group require distinct non-null leaves',
        () async {
          final fixture = await createSharedClaimFixture(version);
          expect((await fixture.admit(format: dartProjectFormat)).status, 'ok');
          for (final (coordinates, pointers) in [
            ({'area': 'a_b'}, [secondRowPointer]),
            (
              {'area': 'a_b', 'slot': 'core'},
              [firstRowPointer, secondRowPointer],
            ),
          ]) {
            fixture.rows.last['coordinates'] = coordinates;
            final shared = await fixture.admit(format: dartProjectFormat);
            expect(shared.status, 'invalid_policy');
            expect(
              shared.diagnostics.map(
                (finding) => (finding.code, finding.rulePointer),
              ),
              unorderedEquals([
                for (final pointer in pointers)
                  ('STRUCTURE_OWNER_LEAF_INVALID', pointer),
              ]),
            );
          }
        },
      );

      for (final dimension in ['coordinate', 'source', 'route', 'binding']) {
        test('$dimension distinguishes owner leaf claim groups', () async {
          final fixture = await createLeafRouteFixture(version);
          final leaf = rowWithLeaf(fixture.row, 'core');
          switch (dimension) {
            case 'coordinate':
              leaf['coordinates'] = {'area': 'other', 'slot': 'core'};
            case 'source':
              leaf['source_root'] = 'src/';
            case 'route':
              fixture.routes['other'] = {
                ...fixture.route,
                'template': 'other/{area}/{slot}/',
              };
              fixture.ownerRoutes.add('other');
              leaf['route'] = 'other';
            case 'binding':
              fixture.bindings.add('second/');
              fixture.packages.add({'project': 'app', 'root': 'second/'});
          }
          final placement = dimension == 'binding'
              ? <String, Object?>{
                  'root': 'second/',
                  'rows': <PolicyFields>[leaf],
                }
              : fixture.placement;
          if (dimension == 'binding') {
            fixture.placements.add(placement);
          } else {
            fixture.rows.add(leaf);
          }
          placement['leaf_exceptions'] = [Map<String, Object?>.of(leaf)];
          expect(
            (await fixture.admit(format: dartProjectFormat)).status,
            'ok',
            reason: dimension,
          );
        });
      }

      test(
        'an absent non-leaf coordinate differs from a present coordinate',
        () async {
          final fixture = await createLeafRouteFixture(version);
          fixture.shapes['optional'] = {
            'required': <String>[],
            'optional': ['area', 'slot'],
            'absent': <String>[],
          };
          final leaf = {
            ...fixture.row,
            'shape': 'optional',
            'coordinates': {'slot': 'core'},
          };
          fixture.rows.insert(0, leaf);
          fixture.placement['leaf_exceptions'] = [
            Map<String, Object?>.of(leaf),
          ];
          expect((await fixture.admit(format: dartProjectFormat)).status, 'ok');
        },
      );
    });
  }
}

Future<void> _writeLeafSources(Directory root) async {
  for (final directory in ['pkg/src/a_b/', 'pkg/src/a_b/core/']) {
    await Directory('${root.path}/$directory').create(recursive: true);
    await File('${root.path}/${directory}present.dart')
        .writeAsString('void f() {}');
  }
}
