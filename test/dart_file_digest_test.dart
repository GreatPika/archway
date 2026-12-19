import 'dart:io';
import 'dart:typed_data';

import 'package:archway/src/adapters/dart/resources.dart';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  test('repeated reads journal changes within and after full words', () async {
    final file = _temporaryFile();
    final resources = DartResources('app');
    final versions = await _changedBytes(file, resources);
    final reads = resources.observations.where(
      (row) => row.native == file.path && row.kind == 'file',
    );
    expect(reads.map((row) => row.hash), versions.map(_digest));
  });
  test(
    'unchanged length and timestamp do not hide a changed Pub input',
    () async {
      final file = _temporaryFile('pubspec.lock');
      final resources = DartResources('app');
      final original = Uint8List(28039);
      final changed = Uint8List.fromList(original)..last = 42;
      final stamp = DateTime.utc(2020);
      await resources.withExtractionDerivations(() async {
        for (final bytes in [original, original, changed]) {
          file.writeAsBytesSync(bytes);
          file.setLastModifiedSync(stamp);
          expect(
            resources.getFile(file.path).readAsBytesSync(),
            orderedEquals(bytes),
          );
        }
      });
      expect(
        resources.observations
            .where((row) => row.native == file.path)
            .map((row) => row.hash),
        [_digest(original), _digest(changed)],
      );
    },
  );
  test(
    'small pubspec observes same-size changes after repeated reads',
    () async {
      final file = _temporaryFile('pubspec.yaml');
      final resources = DartResources('app');
      final original = Uint8List.fromList('name: example\n# one\n'.codeUnits);
      final changed = Uint8List.fromList('name: example\n# two\n'.codeUnits);
      expect(changed.length, original.length);
      await resources.withExtractionDerivations(() async {
        for (final bytes in [original, original, changed, changed]) {
          file.writeAsBytesSync(bytes);
          final observed = resources.getFile(file.path).readAsBytesSync();
          expect(observed, orderedEquals(bytes));
        }
      });
      final rows = resources.observations.where(
        (row) => row.native == file.path,
      );
      expect(rows.map((row) => row.hash), [
        _digest(original),
        _digest(changed),
      ]);
    },
  );
  _linkTest();
}

void _linkTest() {
  test(
    'a cached file replaced by an equal-content link records its new route',
    () async {
      final file = _temporaryFile();
      final bytes = Uint8List(48 * 1024);
      final resources = DartResources('app');
      await _recordRoutes(resources, file, bytes);
      final routes = resources.observations.where(
        (row) => row.native == file.path && row.kind == 'file',
      );
      expect(routes.map((row) => row.hash), List.filled(2, _digest(bytes)));
      expect(routes.map((row) => row.symlinkHops.isNotEmpty), [false, true]);
    },
    skip: Platform.isWindows ? 'Requires native symlink creation.' : false,
  );
}

File _temporaryFile([String basename = 'a.dart']) {
  final temporary = Directory.systemTemp.createTempSync('archway-digests-');
  addTearDown(() => temporary.deleteSync(recursive: true));
  return File(p.join(temporary.resolveSymbolicLinksSync(), basename));
}

String _digest(Uint8List bytes) => sha256.convert(bytes).toString();

Future<List<Uint8List>> _changedBytes(
  File file,
  DartResources resources,
) async {
  final original = Uint8List(48 * 1024 + 3);
  final middle = Uint8List.fromList(original)..[original.length ~/ 2] = 1;
  final end = Uint8List.fromList(original)..last = 1;
  final first = Uint8List.fromList(original)..first = 99;
  await resources.withExtractionDerivations(() async {
    for (final bytes in [
      original,
      original,
      first,
      middle,
      original,
      end,
      original,
    ]) {
      _readAndMutate(resources, file, bytes);
    }
  });
  return [original, first, middle, end];
}

void _readAndMutate(DartResources resources, File file, Uint8List bytes) {
  file.writeAsBytesSync(bytes);
  final actual = resources.getFile(file.path).readAsBytesSync();
  expect(actual, orderedEquals(bytes));
  // A subsequent read of the mutated bytes must get a new digest.
  actual[0] = 99;
}

void _replaceWithLink(
  DartResources resources,
  File file,
  File other,
  Uint8List bytes,
) {
  String observe() =>
      resources.recordInput(file.path).canonicalPath(expectedKind: 'file');
  expect(observe(), file.resolveSymbolicLinksSync());
  file.deleteSync();
  final link = Link(file.path)..createSync(other.path);
  expect(observe(), other.resolveSymbolicLinksSync());
  link.deleteSync();
  file.writeAsBytesSync(bytes);
  expect(observe(), file.resolveSymbolicLinksSync());
}

Future<void> _recordRoutes(
  DartResources resources,
  File file,
  Uint8List bytes,
) async {
  file.writeAsBytesSync(bytes);
  final other = File(p.join(file.parent.path, 'b.dart'))
    ..writeAsBytesSync(bytes);
  await resources.withExtractionDerivations(() async {
    _replaceWithLink(resources, file, other, bytes);
  });
}
