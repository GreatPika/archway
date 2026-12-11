import 'package:archway/src/inspection/dart_project_format.dart';
import 'package:test/test.dart';

import 'placement_fixture.dart';

// The route admission callbacks keep literal syntax controls and their
// independent expected pointers visible at registration for both dialects.
// ignore: halstead-volume, source-lines-of-code, maintainability-index
void main() {
  for (final version in [1, 2]) {
    group('policy version $version', () {
      test('rows reject absent coordinates and unknown shapes', () async {
        final fixture = await createPlacementFixture(version);
        fixture.row['shape'] = 'entry';
        expect(
          (await fixture.admit(format: dartProjectFormat))
              .diagnostics
              .single
              .rulePointer,
          '$firstRowPointer/coordinates/area',
        );
        fixture.row
          ..['shape'] = 'missing'
          ..['coordinates'] = <String, String>{};
        expect(
          (await fixture.admit(format: dartProjectFormat))
              .diagnostics
              .single
              .rulePointer,
          '$firstRowPointer/shape',
        );
      });

      test(
        'admission rejects name-dependent selection and self-placement',
        () async {
          final fixture = await createPlacementFixture(version);
          fixture.row
            ..['shape'] = 'entry'
            ..['coordinates'] = <String, String>{}
            ..['resolved_placement'] = 'area';
          expect(
            (await fixture.admit(format: dartProjectFormat))
                .diagnostics
                .single
                .rulePointer,
            '$firstRowPointer/resolved_placement',
          );
          fixture.row.remove('resolved_placement');
          fixture.profile['when'] = {'package.name': 'guessed'};
          expect(
            (await fixture.admit(format: dartProjectFormat))
                .diagnostics
                .single
                .rulePointer,
            '/structure/discovery/workspace/when',
          );
        },
      );

      test('rows require a catalogued route declared by the owner', () async {
        final fixture = await createPlacementFixture(version);
        fixture.row
          ..['shape'] = 'entry'
          ..['coordinates'] = <String, String>{};
        fixture.routes['undeclared'] = {'path': 'other/', 'match': 'parent'};
        for (final route in ['missing_catalogue', 'undeclared']) {
          fixture.row['route'] = route;
          expect(
            (await fixture.admit(format: dartProjectFormat))
                .diagnostics
                .single
                .rulePointer,
            '$firstRowPointer/route',
          );
        }
      });

      test('special templates cannot select the package root', () async {
        final fixture = await createPlacementFixture(version);
        fixture.row
          ..['shape'] = 'entry'
          ..['coordinates'] = <String, String>{}
          ..['special_template'] = './';
        final invalid = await fixture.admit(format: dartProjectFormat);
        expect(invalid.status, 'invalid_policy');
        expect(
          invalid.diagnostics.single.rulePointer,
          '$firstRowPointer/special_template',
        );
      });

      test('device names are checked on the rendered component', () async {
        final fixture = await createPlacementFixture(version);
        fixture.row['special_template'] = 'AU{package.name}.dart';
        final loaded = await fixture.admit(format: dartProjectFormat);
        expect(loaded.status, 'ok');
        final row = loaded
            .plan
            ?.structure
            .discovery['workspace']
            ?.membership
            ?.placements
            .single
            .rows
            .single;
        expect(
          row?.renderAddress('pkg/', 'actual').value,
          'pkg/src/a_b/AUactual.dart',
        );
        expect(row?.renderAddress('pkg/', 'x').reason, isNotNull);

        fixture.row['special_template'] = 'AUV.{package.name}.dart';
        expect((await fixture.admit(format: dartProjectFormat)).status, 'ok');
        fixture.row['special_template'] = 'AUX.{package.name}.dart';
        final reserved = await fixture.admit(format: dartProjectFormat);
        expect(reserved.status, 'invalid_policy');
        expect(
          reserved.diagnostics.single.rulePointer,
          '$firstRowPointer/special_template',
        );

        fixture.route['template'] = 'src/AU{package.name}.log/';
        fixture.row.remove('special_template');
        expect((await fixture.admit(format: dartProjectFormat)).status, 'ok');

        fixture.row['special_template'] = '{package.name}.';
        expect(
          (await fixture.admit(format: dartProjectFormat))
              .diagnostics
              .single
              .rulePointer,
          '$firstRowPointer/special_template',
        );
      });

      test(
        'route templates accept whole path segments and reject invalid syntax',
        () async {
          final fixture = await createPlacementFixture(version);
          fixture.row
            ..['shape'] = 'entry'
            ..['coordinates'] = <String, String>{};
          for (final template in ['.', './', 'src/', 'src/x/']) {
            fixture.route['template'] = template;
            expect(
              (await fixture.admit(format: dartProjectFormat)).status,
              'ok',
            );
          }
          for (final template in [
            '',
            'src//x/',
            'src//',
            'src/{unknown}/',
            'src/pre{area}/',
            'src/{area}/../',
            'src/{area',
            '../{area}/',
          ]) {
            fixture.route['template'] = template;
            expect(
              (await fixture.admit(format: dartProjectFormat))
                  .diagnostics
                  .single
                  .rulePointer,
              '/structure/routes/area/template',
            );
          }
        },
      );
    });
  }
}
