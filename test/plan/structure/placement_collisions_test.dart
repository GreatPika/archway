import 'package:test/test.dart';

import 'placement_fixture.dart';

// Independent address claims and their original pointers stay together
// in the callbacks registered for both policy dialects.
// ignore: halstead-volume, source-lines-of-code, maintainability-index
void main() {
  for (final version in [1, 2]) {
    group('policy version $version', () {
      test(
        'duplicate rows report both originals while a special path is distinct',
        () async {
          final fixture = await createPlacementFixture(version);
          fixture.rows.add({...fixture.row, 'special_path': 'null'});
          expect((await fixture.admit()).status, 'ok');
          fixture.rows[1] = Map<String, Object?>.of(fixture.row);
          final duplicate = await fixture.admit();
          expect(duplicate.status, 'invalid_policy');
          expect(duplicate.diagnostics.map((finding) => finding.rulePointer), [
            firstRowPointer,
            secondRowPointer,
          ]);
        },
      );

      test('canonically equivalent special templates collide', () async {
        final fixture = await createPlacementFixture(version);
        fixture.row['special_template'] = 'é{package.name}.dart';
        fixture.rows.add({
          ...fixture.row,
          'special_template': 'e\u0301{package.name}.dart',
        });
        final duplicate = await fixture.admit();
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
        expect((await fixture.admit()).status, 'ok');
      });

      test(
        'a skipped optional segment can collide with a fixed route',
        () async {
          final fixture = await createPlacementFixture(version);
          fixture.routes['fixed'] = {'path': 'src/a_b/', 'match': 'subtree'};
          fixture.ownerRoutes.add('fixed');
          fixture.rows.add({'owner': 'app', 'route': 'fixed'});
          expect(
            (await fixture.admit()).diagnostics.map(
              (finding) => finding.rulePointer,
            ),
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
          expect((await fixture.admit()).status, 'invalid_policy');
        },
      );
    });
  }
}
