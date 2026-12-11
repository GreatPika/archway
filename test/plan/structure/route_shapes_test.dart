import 'package:archway/src/inspection/dart_project_format.dart';
import 'package:test/test.dart';

import 'placement_fixture.dart';

// Both dialects run the same literal input tables. The registration
// function includes the independent shape, format and publication checks.
// ignore: halstead-volume, source-lines-of-code, maintainability-index, cyclomatic-complexity
void main() {
  for (final version in [1, 2]) {
    group('policy version $version', () {
      test(
        'finite shapes admit present, optional and absent coordinates',
        () async {
          final fixture = await createPlacementFixture(version);
          final published = await fixture.admit(format: dartProjectFormat);
          final frozen = published.plan?.structure.discovery['workspace'];
          expect(frozen?.nameFormat?.accepts('a_'), isTrue);
          expect(frozen?.nameFormat?.accepts('a__b'), isTrue);

          fixture.row['coordinates'] = {'area': 'a_b', 'slot': 'core'};
          expect((await fixture.admit(format: dartProjectFormat)).status, 'ok');
          fixture.row['shape'] = 'entry';
          fixture.row['coordinates'] = <String, String>{};
          expect((await fixture.admit(format: dartProjectFormat)).status, 'ok');
          expect(
            frozen?.membership?.placements.single.rows.single
                .renderAddress('pkg/', null)
                .value,
            'pkg/src/a_b/',
          );
        },
      );

      test(
        'a route leaf must name a coordinate used in its template',
        () async {
          final fixture = await createPlacementFixture(version);
          fixture.route['leaf'] = 'slot';
          expect((await fixture.admit(format: dartProjectFormat)).status, 'ok');
          for (final leaf in ['unknown', 'package.name', '', 1, null]) {
            fixture.route['leaf'] = leaf;
            expect(
              (await fixture.admit(format: dartProjectFormat))
                  .diagnostics
                  .single
                  .rulePointer,
              '/structure/routes/area/leaf',
            );
          }
          fixture.route
            ..['leaf'] = 'slot'
            ..['template'] = 'src/{area}/';
          expect(
            (await fixture.admit(format: dartProjectFormat))
                .diagnostics
                .single
                .rulePointer,
            '/structure/routes/area/leaf',
          );
          fixture.route['template'] = '{slot}/src/{area}/{slot}/';
          expect((await fixture.admit(format: dartProjectFormat)).status, 'ok');
          fixture.route
            ..['template'] = 'src/{area}/{slot}/'
            ..remove('leaf');
          expect((await fixture.admit(format: dartProjectFormat)).status, 'ok');
        },
      );

      test(
        'coordinates enforce shape, segmented format and allowed tuples',
        () async {
          final fixture = await createPlacementFixture(version);
          fixture.route['leaf'] = 'area';
          fixture.placement['leaf_exceptions'] = [
            {
              'owner': 'app',
              'route': 'area',
              'shape': 'full',
              'coordinates': {'area': 'a_b'},
            },
          ];
          expect((await fixture.admit(format: dartProjectFormat)).status, 'ok');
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
            fixture.row['coordinates'] = values;
            final invalid = await fixture.admit(format: dartProjectFormat);
            expect(invalid.status, 'invalid_policy', reason: '$values');
            expect(
              invalid.diagnostics.single.rulePointer,
              '$firstRowPointer$suffix',
            );
          }
        },
      );

      test(
        'configured coordinates support a different segmented vocabulary',
        () async {
          final fixture = await createPlacementFixture(version);
          fixture.routes['unused'] = _alternateRoute();
          fixture.ownerRoutes.add('unused');
          final row = fixture.row
            ..remove('occupied')
            ..['route'] = 'unused'
            ..['shape'] = 'one'
            ..['coordinates'] = {'choice': 'YES-7'};
          fixture.placement['leaf_exceptions'] = [Map<String, Object?>.of(row)];
          expect((await fixture.admit(format: dartProjectFormat)).status, 'ok');
          for (final value in ['YES-', 'YES--7', 'yes-7', 'NO', 'OTHER-7']) {
            row['coordinates'] = {'choice': value};
            fixture.placement['leaf_exceptions'] = [
              Map<String, Object?>.of(row),
            ];
            final invalid = await fixture.admit(format: dartProjectFormat);
            expect(invalid.status, 'invalid_policy', reason: value);
            expect(
              invalid.diagnostics.single.rulePointer,
              '$firstRowPointer/coordinates/choice',
            );
          }
        },
      );
    });
  }
}

PolicyFields _alternateRoute() => {
  'template': '{choice}/',
  'match': 'parent',
  'leaf': 'choice',
  'coordinates': {
    'choice': {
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
      'values': ['YES-7', 'YES-', 'YES--7', 'yes-7', 'NO'],
    },
  },
  'shapes': {
    'one': {
      'required': ['choice'],
      'optional': <String>[],
      'absent': <String>[],
    },
  },
};
