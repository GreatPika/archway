import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import 'support/physical_check.dart' show checkPhysical, inertDartBindings;
import 'support/json_values.dart';

// Scope and descent must expose the same canonical long-path corpus, exact byte hashes and source-alias rejection after native readability calibration.
// ignore: source-lines-of-code, halstead-volume, maintainability-index
void main() {
  for (final explicit in [false, true]) {
    test(
      'long directory ${explicit ? "scope prefixes" : "descent"} retain corpus identity',
      () async {
        final temporary = await Directory.systemTemp.createTemp(
          'archway-long-',
        );
        final root = Directory(await temporary.resolveSymbolicLinks());
        // Fixture creation/cleanup uses the OS extended spelling independently.
        String fixturePath(String path) => Platform.isWindows
            ? (path.startsWith(r'\\')
                  ? '\\\\?\\UNC\\${path.replaceFirst(RegExp(r'^\\\\'), '')}'
                  : '\\\\?\\$path')
            : path;
        addTearDown(
          () => Directory(fixturePath(root.path)).delete(recursive: true),
        );
        final relative = 'src/${'a' * 190}/${'b' * 190}/${'c' * 190}';
        final directory = p.joinAll([root.path, ...relative.split('/')]);
        expect(directory.length, greaterThan(260));
        await Directory(fixturePath(p.join(directory, 'nested')))
            .create(recursive: true);
        final paths = ['$relative/café.dart', '$relative/nested/other.dart'];
        const contents = 'class Fixture {}';
        for (final path in paths) {
          final file = File(
            fixturePath(p.joinAll([root.path, ...path.split('/')])),
          );
          await file.writeAsString(contents);
          expect(await file.readAsString(), contents);
        }
        await File(p.join(root.path, 'architecture.yaml'))
            .writeAsString('''version: 4
subsystems: []
projects: [{id: app, adapter: dart, package_roots: [./]}]
scope: [${explicit ? '$relative/' : 'src/'}]
exclude: []
nodes: []
''');
        final report = await checkPhysical(
          root,
          2,
          bindings: inertDartBindings,
        );
        final payload = jsonObject(report['payload']);
        expect(
          jsonObjects(jsonObject(payload['coverage'])['files'])
              .map((row) => row['path']),
          paths,
        );
        expect(
          jsonObjects(payload['unknowns']).map((row) => row['code']),
          everyElement('ANALYSIS_CONTEXT_MISSING'),
        );
        expect(payload['tool_errors'], isEmpty);
        final identity = jsonObject(payload['input_identity']);
        expect(identity['rechecked'], true);
        expect(identity['changed_inputs'], isEmpty);
        expect(identity['aliases'], isEmpty);
        for (final path in paths) {
          expect(
            identity['inputs'],
            contains(
              allOf(
                containsPair('kind', 'source'),
                containsPair('location', {'kind': 'repository', 'path': path}),
                containsPair(
                  'hash',
                  'sha256:${sha256.convert(utf8.encode(contents))}',
                ),
              ),
            ),
          );
        }
        final alias = Link(fixturePath(p.join(directory, 'alias.dart')));
        await alias.create('café.dart');
        expect(await alias.target(), 'café.dart');
        final linked = await checkPhysical(
          root,
          2,
          bindings: inertDartBindings,
        );
        expect(
          jsonObjects(
            jsonObject(jsonObject(linked['payload'])['coverage'])['files'],
          ).map((row) => row['path']),
          paths,
        );
        expect(
          jsonObjects(jsonObject(linked['payload'])['unknowns'])
              .where((row) => row['code'] == 'SOURCE_SYMLINK')
              .map((row) => row['path']),
          ['$relative/alias.dart'],
        );
        expect(
          jsonObject(
            jsonObject(linked['payload'])['input_identity'],
          )['rechecked'],
          true,
        );
        expect(
          jsonObject(
            jsonObject(linked['payload'])['input_identity'],
          )['changed_inputs'],
          isEmpty,
        );
        expect(jsonEncode(report), isNot(contains(r'\\\\?\\')));
      },
    );
  }
}
