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
          (await fixture.admit()).diagnostics.single.rulePointer,
          '$firstRowPointer/coordinates/area',
        );
        fixture.row
          ..['shape'] = 'missing'
          ..['coordinates'] = <String, String>{};
        expect(
          (await fixture.admit()).diagnostics.single.rulePointer,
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
            (await fixture.admit()).diagnostics.single.rulePointer,
            '$firstRowPointer/resolved_placement',
          );
          fixture.row.remove('resolved_placement');
          fixture.profile['when'] = {'package.name': 'guessed'};
          expect(
            (await fixture.admit()).diagnostics.single.rulePointer,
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
            (await fixture.admit()).diagnostics.single.rulePointer,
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
        final invalid = await fixture.admit();
        expect(invalid.status, 'invalid_policy');
        expect(
          invalid.diagnostics.single.rulePointer,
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
            expect((await fixture.admit()).status, 'ok');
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
              (await fixture.admit()).diagnostics.single.rulePointer,
              '/structure/routes/area/template',
            );
          }
        },
      );
    });
  }
}
