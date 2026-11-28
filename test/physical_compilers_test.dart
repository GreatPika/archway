import 'dart:async';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import 'dart_inspection_test.dart' show dartFixture;
import 'physical_paths_test.dart' show checkPhysical;
import 'support/json_values.dart';

// Keep compiler-input alias and recheck scenarios together for native path comparisons.
// ignore: source-lines-of-code, halstead-volume, maintainability-index
void main() {
  test(
    'non-policy physical inputs retain repository locations and changes',
    () async {
      final root = await dartFixture(main: "import '../ignored/[bad].dart';");
      final policy = File('${root.path}/architecture.yaml');
      await policy.writeAsString(
        (await policy.readAsString()).replaceFirst(
          'exclude: []',
          'exclude: [lib/ignored/]',
        ),
      );
      final source = File('${root.path}/lib/ignored/[bad].dart');
      await source.parent.create();
      await source.writeAsString('class Odd {}');
      final report = await runZoned(
        () => checkPhysical(root, 2),
        zoneValues: {
          #archwayBeforeInputRecheck: () =>
              source.writeAsStringSync('class Changed {}'),
        },
      );
      final payload = jsonObject(report['payload']);
      expect(
        jsonObjects(jsonObject(payload['facts'])['edges']).single['resolution'],
        {'kind': 'unresolved'},
      );
      final identity = jsonObject(payload['input_identity']);
      final location = {'kind': 'repository', 'path': 'lib/ignored/[bad].dart'};
      expect(identity['inputs'], contains(containsPair('location', location)));
      expect(identity['changed_inputs'], contains(equals(location)));
      expect(identity['rechecked'], true);
    },
  );

  test('one unreadable alias cannot prevent other recorded mappings from being rechecked', () async {
    final root = await dartFixture();
    await File('${root.path}/options.actual.yaml').writeAsString('{}');
    await File('${root.path}/options.other.yaml').writeAsString('{}');
    await Link('${root.path}/options.hop.yaml').create('options.actual.yaml');
    await Link('${root.path}/analysis_options.yaml').create('options.hop.yaml');
    final report = await runZoned(
      () => checkPhysical(root, 2),
      zoneValues: {
        #archwayBeforeInputRecheck: () {
          Link('${root.path}/analysis_options.yaml')
              .updateSync('analysis_options.yaml');
          Link('${root.path}/options.hop.yaml')
              .updateSync('options.other.yaml');
        },
      },
    );
    expect(jsonObject(report['payload'])['analysis_complete'], false);
    expect(
      jsonObject(jsonObject(report['payload'])['input_identity'])['rechecked'],
      false,
    );
    expect(
      jsonObject(
        jsonObject(report['payload'])['input_identity'],
      )['changed_inputs'],
      contains(equals({'kind': 'repository', 'path': 'options.hop.yaml'})),
    );
    expect(
      jsonObjects(jsonObject(report['payload'])['tool_errors'])
          .map((d) => d['code']),
      contains('INPUT_RECHECK_FAILED'),
    );
    expect(
      jsonObjects(jsonObject(report['payload'])['violations']).single['code'],
      'DEPENDENCY_NOT_ALLOWED',
    );
  });

  test('Dart config aliases retain every intermediate mapping for independent revalidation', () async {
    final root = await dartFixture();
    await File('${root.path}/options.actual.yaml')
        .writeAsString('analyzer:\n  language:\n    strict-casts: true\n');
    await Link('${root.path}/options.hop.yaml').create('options.actual.yaml');
    await Link('${root.path}/analysis_options.yaml').create('options.hop.yaml');
    final report = await checkPhysical(root, 1);
    final aliases = jsonObjects(
      jsonObject(jsonObject(report['payload'])['input_identity'])['aliases'],
    );
    for (final name in ['analysis_options.yaml', 'options.hop.yaml']) {
      expect(
        aliases,
        contains(
          equals({
            'observed_file_uri': File('${root.path}/$name').uri.toString(),
            'canonical_file_uri': File('${root.path}/options.actual.yaml').uri
                .toString(),
          }),
        ),
      );
    }
  });

  for (final language in ['dart']) {
    test(
      '$language checks native alias semantics with a missing component before dot-dot',
      () async {
        final root = await dartFixture();
        final target = 'actual.yaml';
        await File('${root.path}/$target').writeAsString('{}');
        final alias = Link('${root.path}/analysis_options.yaml');
        final rawTarget = [
          'missing',
          '..',
          target,
        ].join(Platform.pathSeparator);
        await alias.create(rawTarget);
        expect(await alias.target(), rawTarget);
        final selected = File(alias.path);
        if (Platform.isWindows) {
          // Establish native readability independently of Archway's tracer.
          expect(await selected.readAsString(), '{}');
          expect(
            await selected.resolveSymbolicLinks(),
            await File('${root.path}/$target').resolveSymbolicLinks(),
          );
        } else {
          await expectLater(
            selected.readAsString(),
            throwsA(isA<FileSystemException>()),
          );
        }
        final report = await checkPhysical(root, Platform.isWindows ? 1 : 2);
        if (Platform.isWindows) {
          final payload = jsonObject(report['payload']);
          expect(report['status'], 'negative');
          expect(payload['analysis_complete'], true);
          expect(payload['tool_errors'], isEmpty);
          expect(jsonObject(payload['input_identity'])['rechecked'], true);
          expect(
            jsonObject(payload['input_identity'])['changed_inputs'],
            isEmpty,
          );
          expect(
            jsonObject(payload['input_identity'])['inputs'],
            contains(
              allOf(
                containsPair('location', {
                  'kind': 'repository',
                  'path': target,
                }),
                containsPair('presence', 'present'),
                containsPair(
                  'hash',
                  'sha256:44136fa355b3678a1146ad16f7e8649e94fb4fc21fe77e8310c060f61caaff8a',
                ),
              ),
            ),
          );
          expect(
            jsonObject(payload['input_identity'])['aliases'],
            contains(
              equals({
                'observed_file_uri': selected.uri.toString(),
                'canonical_file_uri': File('${root.path}/$target').uri
                    .toString(),
              }),
            ),
          );
          expect(payload['violations'], isNotEmpty);
        } else {
          expect(report['status'], 'incomplete');
          expect(jsonObject(report['payload'])['tool_errors'], isNotEmpty);
        }
      },
    );

    test(
      '$language preserves a leading BOM as literal alias-target and filename text',
      () async {
        final root = await dartFixture();
        final target = '\uFEFFconfig.yaml';
        await File('${root.path}/$target').writeAsString('{}');
        await Link('${root.path}/analysis_options.yaml').create(target);
        final report = await checkPhysical(root, 1);
        expect(jsonObject(report['payload'])['analysis_complete'], true);
        expect(
          jsonObjects(jsonObject(report['payload'])['violations'])
              .single['code'],
          'DEPENDENCY_NOT_ALLOWED',
        );
      },
    );

    test(
      '$language absent probes retain and revalidate directory alias routes',
      () async {
        final root = await dartFixture();
        final directory = 'lib';
        final extension = 'dart';
        await Directory('${root.path}/probeA').create();
        await Directory('${root.path}/probeB').create();
        final link = Link('${root.path}/$directory/app/probes');
        final firstTarget = p.join('..', '..', 'probeA');
        final secondTarget = p.join('..', '..', 'probeB');
        await link.create(firstTarget);
        // Raw Windows link targets use native separators. Establish a usable
        // directory route independently before testing absent compiler probes.
        expect(await link.target(), firstTarget);
        expect(
          await Directory(link.path).resolveSymbolicLinks(),
          await Directory('${root.path}/probeA').resolveSymbolicLinks(),
        );
        final policy = File('${root.path}/architecture.yaml');
        await policy.writeAsString(
          (await policy.readAsString()).replaceFirst(
            'exclude: []',
            'exclude: [$directory/app/probes/]',
          ),
        );
        final source = File('${root.path}/$directory/app/main.$extension');
        await source.writeAsString(
          "import './probes/missing.$extension';\n",
          mode: FileMode.append,
        );
        final report = await runZoned(
          () => checkPhysical(root, 2),
          zoneValues: {
            #archwayBeforeInputRecheck: () {
              link.updateSync(secondTarget);
              expect(link.targetSync(), secondTarget);
              expect(
                Directory(link.path).resolveSymbolicLinksSync(),
                Directory('${root.path}/probeB').resolveSymbolicLinksSync(),
              );
            },
          },
        );
        expect(
          jsonObject(
            jsonObject(report['payload'])['input_identity'],
          )['rechecked'],
          true,
        );
        final changed = jsonObjects(
          jsonObject(
            jsonObject(report['payload'])['input_identity'],
          )['changed_inputs'],
        );
        expect(
          changed.any(
            (value) =>
                (value['path'] as String? ?? '').contains('/probes/missing'),
          ),
          true,
        );
        expect(
          jsonObjects(jsonObject(report['payload'])['violations'])
              .single['code'],
          'DEPENDENCY_NOT_ALLOWED',
        );
      },
    );

    test(
      '$language segment containment keeps a root-prefix sibling outside scope',
      () async {
        final root = await dartFixture();
        final outside = await Directory('${root.path}2').create();
        addTearDown(() => outside.delete(recursive: true));
        final extension = 'dart';
        final target = File('${outside.path}/private.$extension');
        await target.writeAsString('class Thing {}');
        final source = File('${root.path}/${'lib'}/app/main.$extension');
        await source.writeAsString("import '${target.uri}';\n");
        final report = await checkPhysical(root, 1);
        expect(report['status'], 'negative');
        final resolution = jsonObjects(
          jsonObject(jsonObject(report['payload'])['facts'])['edges'],
        ).single['resolution'];
        expect(resolution, {
          'kind': 'local',
          'path': null,
          'canonical_file_uri': target.uri.toString(),
          'via_path': null,
        });
        expect(
          jsonObjects(jsonObject(report['payload'])['violations'])
              .single['code'],
          'LOCAL_TARGET_OUTSIDE_SCOPE',
        );
      },
    );

    test('$language detects stable same-target alias route changes', () async {
      final root = await dartFixture();
      final alias = 'analysis_options.yaml';
      final extension = 'yaml';
      final content = '{}';
      await File('${root.path}/actual.$extension').writeAsString(content);
      await Link('${root.path}/first.$extension').create('actual.$extension');
      await Link('${root.path}/second.$extension').create('actual.$extension');
      await Link('${root.path}/$alias').create('first.$extension');
      final report = await runZoned(
        () => checkPhysical(root, 2),
        zoneValues: {
          #archwayBeforeInputRecheck: () =>
              Link('${root.path}/$alias').updateSync('second.$extension'),
        },
      );
      expect(report['status'], 'incomplete');
      expect(
        jsonObject(
          jsonObject(report['payload'])['input_identity'],
        )['rechecked'],
        true,
      );
      expect(
        jsonObject(
          jsonObject(report['payload'])['input_identity'],
        )['changed_inputs'],
        contains(equals({'kind': 'repository', 'path': alias})),
      );
      expect(
        jsonObjects(jsonObject(report['payload'])['unknowns'])
            .map((d) => d['code']),
        contains('INPUT_CHANGED'),
      );
      expect(
        jsonObjects(jsonObject(report['payload'])['violations']).single['code'],
        'DEPENDENCY_NOT_ALLOWED',
      );
    });

    test(
      '$language hardlinks retain pathname owners and exact boundary decisions',
      () async {
        final root = await dartFixture(
          main: "import './shared.dart';\nimport '../core/private.dart';\n",
        );
        final directory = 'lib';
        final extension = 'dart';
        final linked = await Process.run('/bin/ln', [
          '${root.path}/$directory/core/private.$extension',
          '${root.path}/$directory/app/shared.$extension',
        ]);
        expect(linked.exitCode, 0);
        final report = await checkPhysical(root, 1);
        expect(report['status'], 'negative');
        expect(jsonObject(report['payload'])['analysis_complete'], true);
        final edges = jsonObjects(
          jsonObject(jsonObject(report['payload'])['facts'])['edges'],
        );
        expect(edges.map((e) => jsonObject(e['resolution'])['path']), [
          '$directory/app/shared.$extension',
          '$directory/core/private.$extension',
        ]);
        expect(
          jsonObjects(jsonObject(report['payload'])['violations'])
              .single['code'],
          'DEPENDENCY_NOT_ALLOWED',
        );
        expect(
          jsonObject(
            jsonObject(report['payload'])['input_identity'],
          )['aliases'],
          isEmpty,
        );
      },
      skip: !Platform.isLinux,
    );
  }
}
