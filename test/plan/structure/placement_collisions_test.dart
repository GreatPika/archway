import 'package:archway/src/inspection/dart_project_format.dart';
import 'package:test/test.dart';

import 'placement_fixture.dart';

// Independent address claims and their original pointers stay together
// in the callbacks registered for both policy dialects.
// ignore: halstead-volume, source-lines-of-code, maintainability-index
void main() {
  for (final version in [1, 2]) {
    group('policy version $version', () {
      test(
        'duplicate rows report every original while a special path is distinct',
        () async {
          final fixture = await createPlacementFixture(version);
          fixture.rows.add({...fixture.row, 'special_path': 'null'});
          expect((await fixture.admit(format: dartProjectFormat)).status, 'ok');
          fixture.rows[1] = Map<String, Object?>.of(fixture.row);
          fixture.rows.add(Map<String, Object?>.of(fixture.row));
          fixture.routes['alias'] = {'path': 'src/a_b/', 'match': 'subtree'};
          fixture.ownerRoutes.add('alias');
          fixture.rows.add({'owner': 'app', 'route': 'alias'});
          final duplicate = await fixture.admit(format: dartProjectFormat);
          expect(duplicate.status, 'invalid_policy');
          expect(
            duplicate.diagnostics.map(
              (finding) => (finding.code, finding.rulePointer),
            ),
            [
              ('STRUCTURE_PLACEMENT_COLLISION', firstRowPointer),
              ('STRUCTURE_PLACEMENT_COLLISION', secondRowPointer),
              (
                'STRUCTURE_PLACEMENT_COLLISION',
                '/structure/discovery/workspace/membership/placements/0/rows/2',
              ),
              (
                'STRUCTURE_PLACEMENT_COLLISION',
                '/structure/discovery/workspace/membership/placements/0/rows/3',
              ),
            ],
          );
        },
      );

      test('canonically equivalent special templates collide', () async {
        final fixture = await createPlacementFixture(version);
        fixture.row['special_template'] = 'é{package.name}.dart';
        fixture.rows.add({
          ...fixture.row,
          'special_template': 'e\u0301{package.name}.dart',
        });
        final duplicate = await fixture.admit(format: dartProjectFormat);
        expect(duplicate.status, 'invalid_policy');
        expect(
          duplicate.diagnostics.map(
            (finding) => (finding.code, finding.rulePointer),
          ),
          [
            ('STRUCTURE_PLACEMENT_COLLISION', firstRowPointer),
            ('STRUCTURE_PLACEMENT_COLLISION', secondRowPointer),
          ],
        );
        fixture.rows.last['special_template'] = 'other{package.name}.dart';
        expect((await fixture.admit(format: dartProjectFormat)).status, 'ok');
      });

      test(
        'route aliases collide after finite coordinate substitution',
        () async {
          final fixture = await createPlacementFixture(version);
          fixture.route['template'] = 'src/{area}/{package.name}/{slot}/';
          fixture.routes['alias'] = {
            ...fixture.route,
            'template': 'a_b/./{package.name}/',
          };
          fixture.ownerRoutes.add('alias');
          fixture.rows.add({
            ...fixture.row,
            'route': 'alias',
            'source_root': 'src/',
          });

          final duplicate = await fixture.admit(format: dartProjectFormat);
          expect(duplicate.status, 'invalid_policy');
          expect(
            duplicate.diagnostics.map(
              (finding) => (finding.code, finding.rulePointer),
            ),
            [
              ('STRUCTURE_PLACEMENT_COLLISION', firstRowPointer),
              ('STRUCTURE_PLACEMENT_COLLISION', secondRowPointer),
            ],
          );

          fixture.routes['alias']!['template'] = 'a_b/actual/';
          expect((await fixture.admit(format: dartProjectFormat)).status, 'ok');
        },
      );

      test(
        'a skipped optional segment can collide with a fixed route',
        () async {
          final fixture = await createPlacementFixture(version);
          fixture.routes['fixed'] = {'path': 'src/a_b/', 'match': 'subtree'};
          fixture.ownerRoutes.add('fixed');
          fixture.rows.add({'owner': 'app', 'route': 'fixed'});
          expect(
            (await fixture.admit(format: dartProjectFormat)).diagnostics
                .map((finding) => finding.rulePointer),
            [firstRowPointer, secondRowPointer],
          );
        },
      );

      test(
        'distinct coordinate tuples can collide at the same address',
        () async {
          final fixture = await createPlacementFixture(version);
          fixture.routes['unused'] = {
            'template': 'src/',
            'match': 'parent',
            'coordinates': {'choice': fixture.coordinateFormat},
            'shapes': {
              'one': {
                'required': ['choice'],
                'optional': <String>[],
                'absent': <String>[],
              },
            },
          };
          fixture.ownerRoutes.add('unused');
          fixture.rows
            ..clear()
            ..addAll([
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
          final collision = await fixture.admit(format: dartProjectFormat);
          expect(collision.status, 'invalid_policy');
          expect(
            collision.diagnostics.map(
              (finding) => (finding.code, finding.rulePointer),
            ),
            [
              ('STRUCTURE_PLACEMENT_COLLISION', firstRowPointer),
              ('STRUCTURE_PLACEMENT_COLLISION', secondRowPointer),
            ],
          );

          fixture.rows.removeLast();
          expect((await fixture.admit(format: dartProjectFormat)).status, 'ok');
        },
      );
    });
  }
}
