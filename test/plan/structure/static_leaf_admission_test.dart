import 'package:archway/src/inspection/dart_project_format.dart';
import 'package:archway/src/inspection/dart_adapter.dart';

import 'dart:async';
import 'dart:io';

import 'package:archway/src/inspection/inspection.dart';
import 'package:test/test.dart';

import '../../support/json_values.dart';
import 'placement_fixture.dart';

// The two Inspection callbacks keep their process and filesystem guards
// local to each scenario. The nesting includes dialect registration and
// the callback that delivers or guards against an actual SDK start.
// ignore: halstead-volume, source-lines-of-code, maintainability-index, maximum-nesting-level
void main() {
  for (final version in [1, 2]) {
    group('policy version $version', () {
      test(
        'Inspection retains valid static admission after SDK cancellation',
        () async {
          final fixture = await createLeafRouteFixture(version);
          final leaf = rowWithLeaf(fixture.row, 'core');
          fixture.rows[0] = leaf;
          fixture.placement['leaf_exceptions'] = [
            Map<String, Object?>.of(leaf),
          ];
          await fixture.writePolicy();
          await _writePackageManifests(fixture.root);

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
            adapter: dartAdapterBinding,
          ).check(fixture.selection);
          expect(sdkStarts, 1);
          expect(cancelledReport.status, 'incomplete');
          expect(cancelledReport.payload['policy_valid'], isTrue);
          expect(
            jsonObjects(cancelledReport.payload['tool_errors'])
                .map((finding) => finding['code']),
            contains('INSPECTION_CANCELLED'),
          );
        },
      );

      test('Inspection refuses an unused static exception before native or SDK work', () async {
        final fixture = await createLeafRouteFixture(version);
        fixture.shapes['optional'] = {
          'required': <String>[],
          'optional': ['area', 'slot'],
          'absent': <String>[],
        };
        fixture.placement['leaf_exceptions'] = [
          {
            ...fixture.row,
            'shape': 'optional',
            'coordinates': {'slot': 'core'},
          },
        ];
        fixture.rows.clear();
        await _writePackageManifests(fixture.root);

        final noRows = await fixture.admit(format: dartProjectFormat);
        expect(
          noRows.diagnostics.single.rulePointer,
          firstLeafExceptionPointer,
        );
        var sdkStarts = 0;
        final nativeAttempts = <String>[];
        final native = NativeFileFactory();
        void recordType(String path) {
          if (path != '${fixture.root.path}/architecture.yaml') {
            nativeAttempts.add(path);
          }
        }

        final invalidReport = await IOOverrides.runZoned(
          () => Inspection(
            startProcess:
                (
                  command,
                  arguments, {
                  required workingDirectory,
                  required environment,
                }) async {
                  sdkStarts++;
                  throw ProcessException(command, arguments, 'Must not start');
                },
            adapter: dartAdapterBinding,
          ).check(fixture.selection),
          createFile: (path) {
            if (path.endsWith('/pubspec.yaml') || path.endsWith('.dart')) {
              nativeAttempts.add(path);
            }
            return native.createFile(path);
          },
          createDirectory: (path) {
            nativeAttempts.add(path);
            return native.createDirectory(path);
          },
          fseGetType: (path, followLinks) {
            recordType(path);
            return native.fseGetType(path, followLinks);
          },
          fseGetTypeSync: (path, followLinks) {
            recordType(path);
            return native.fseGetTypeSync(path, followLinks);
          },
        );
        expect(invalidReport.status, 'invalid_policy');
        expect(sdkStarts, 0);
        expect(nativeAttempts, isEmpty);
      });
    });
  }
}

Future<void> _writePackageManifests(Directory root) async {
  await Directory('${root.path}/pkg/src').create(recursive: true);
  await File('${root.path}/pkg/pubspec.yaml').writeAsString('name: actual_pkg');
  await File('${root.path}/pubspec.yaml').writeAsString('name: root_pkg');
}
