import 'package:archway/src/inspection/dart_project_format.dart';
import 'package:test/test.dart';

import 'placement_fixture.dart';

// The independent usage tests keep their exact diagnostic codes and
// pointers beside each mutation for both policy dialects.
// ignore: halstead-volume, source-lines-of-code, maintainability-index
void main() {
  for (final version in [1, 2]) {
    group('policy version $version', () {
      test('shared claims do not consume a singular leaf exception', () async {
        final fixture = await createSharedClaimFixture(version);
        fixture.placement['leaf_exceptions'] = [
          Map<String, Object?>.of(fixture.rows.first),
        ];
        final unused = await fixture.admit(format: dartProjectFormat);
        expect(unused.status, 'invalid_policy');
        expect(
          unused.diagnostics.single.code,
          'STRUCTURE_LEAF_EXCEPTION_UNUSED',
        );
        expect(
          unused.diagnostics.single.rulePointer,
          firstLeafExceptionPointer,
        );
      });

      test(
        'a leaf exception is unused without a matching declaration',
        () async {
          final fixture = await createLeafRouteFixture(version);
          fixture.placement['leaf_exceptions'] = [
            rowWithLeaf(fixture.row, 'core'),
          ];
          fixture.rows.clear();
          expect(
            (await fixture.admit(format: dartProjectFormat))
                .diagnostics
                .single
                .rulePointer,
            firstLeafExceptionPointer,
          );
        },
      );

      test('conflicting claims do not consume a leaf exception across shapes or profiles', () async {
        final fixture = await createLeafRouteFixture(version);
        final leaf = rowWithLeaf(fixture.row, 'core');
        fixture.rows
          ..[0] = leaf
          ..add(rowWithLeaf(fixture.row, 'peer'));
        fixture.placement['leaf_exceptions'] = [Map<String, Object?>.of(leaf)];
        final conflicting = await fixture.admit(format: dartProjectFormat);
        const conflictCodes = [
          'STRUCTURE_OWNER_LEAF_CONFLICT',
          'STRUCTURE_OWNER_LEAF_CONFLICT',
          'STRUCTURE_LEAF_EXCEPTION_UNUSED',
        ];
        expect(
          conflicting.diagnostics.map((finding) => finding.code),
          conflictCodes,
        );
        expect(conflicting.diagnostics.map((finding) => finding.rulePointer), [
          firstRowPointer,
          secondRowPointer,
          firstLeafExceptionPointer,
        ]);

        fixture.shapes['alias'] = fixture.shapes['full']!;
        fixture.rows.last
          ..['shape'] = 'alias'
          ..['special_path'] = 'entry.dart';
        expect(
          (await fixture.admit(format: dartProjectFormat)).diagnostics
              .map((finding) => finding.code),
          conflictCodes,
        );

        fixture.discovery['second'] = {
          ...fixture.profile,
          'membership': {
            'placements': [
              {
                'root': 'pkg/',
                'rows': [fixture.rows.removeLast()],
              },
            ],
          },
        };
        final crossProfile = await fixture.admit(format: dartProjectFormat);
        expect(crossProfile.diagnostics.map((finding) => finding.rulePointer), [
          firstRowPointer,
          '/structure/discovery/second/membership/placements/0/rows/0',
          firstLeafExceptionPointer,
        ]);
      });

      test(
        'an exact leaf exception admits only its leaf and is immutable',
        () async {
          final fixture = await createLeafRouteFixture(version);
          final leaf = rowWithLeaf(fixture.row, 'core');
          fixture.placement['leaf_exceptions'] = [
            Map<String, Object?>.of(leaf),
          ];
          fixture.rows[0] = rowWithLeaf(fixture.row, 'peer');
          expect(
            (await fixture.admit(format: dartProjectFormat)).diagnostics
                .map((finding) => finding.code),
            ['STRUCTURE_OWNER_LEAF_INVALID', 'STRUCTURE_LEAF_EXCEPTION_UNUSED'],
          );

          fixture.rows[0] = leaf;
          final used = await fixture.admit(format: dartProjectFormat);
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
        },
      );

      test(
        'exception fields stay closed and retain reference pointers',
        () async {
          final fixture = await createLeafRouteFixture(version);
          final leaf = rowWithLeaf(fixture.row, 'core');
          fixture.rows[0] = leaf;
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
            fixture.placement['leaf_exceptions'] = [
              {...leaf, field: value},
            ];
            final malformed = await fixture.admit(format: dartProjectFormat);
            expect(malformed.status, 'invalid_policy');
            expect(
              malformed.diagnostics.single.rulePointer,
              '$firstLeafExceptionPointer$suffix',
            );
          }
        },
      );

      test('a leaf exception cannot excuse duplicate placement rows', () async {
        final fixture = await createLeafRouteFixture(version);
        final leaf = rowWithLeaf(fixture.row, 'core');
        fixture.rows
          ..[0] = leaf
          ..add(Map<String, Object?>.of(leaf));
        fixture.placement['leaf_exceptions'] = [Map<String, Object?>.of(leaf)];
        final repeatedLeaf = await fixture.admit(format: dartProjectFormat);
        expect(repeatedLeaf.diagnostics.map((finding) => finding.code), [
          'STRUCTURE_PLACEMENT_COLLISION',
          'STRUCTURE_PLACEMENT_COLLISION',
        ]);
      });

      test(
        'a leaf exception must refer to a route that declares a leaf',
        () async {
          final fixture = await createLeafRouteFixture(version);
          final leaf = rowWithLeaf(fixture.row, 'core');
          fixture.rows[0] = leaf;
          fixture.placement['leaf_exceptions'] = [
            Map<String, Object?>.of(leaf),
          ];
          fixture.route.remove('leaf');
          expect(
            (await fixture.admit(format: dartProjectFormat))
                .diagnostics
                .single
                .rulePointer,
            firstLeafExceptionPointer,
          );
        },
      );
    });
  }
}
