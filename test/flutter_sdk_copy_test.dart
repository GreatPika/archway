import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import 'support/flutter_sdk_copy.dart';

// One copy must isolate later writes and replacement, preserve ordinary links, omit Git metadata, and refuse an existing destination without effects.
// ignore: halstead-volume
void main() {
  test('Flutter copy isolates file changes and preserves ordinary links', () {
    final base = Directory.systemTemp.createTempSync('flutter-copy-test-');
    addTearDown(() => base.deleteSync(recursive: true));
    final source = Directory(p.join(base.path, 'source'))..createSync();
    final original = File(p.join(source.path, 'dart'))
      ..writeAsStringSync('original');
    Directory(p.join(source.path, '.git')).createSync();
    File(p.join(source.path, '.git', 'config')).writeAsStringSync('ignored');
    // Windows symlink creation requires an independently enabled host capability.
    if (!Platform.isWindows) {
      Link(p.join(source.path, 'alias')).createSync('dart');
    }
    final copy = Directory(p.join(base.path, 'Flutter café SDK'));
    copyFlutterSdk(source, copy);
    final duplicate = File(p.join(copy.path, 'dart'));
    expect(
      FileSystemEntity.typeSync(duplicate.path, followLinks: false),
      FileSystemEntityType.file,
    );
    duplicate.writeAsStringSync('linked');
    expect(original.readAsStringSync(), 'original');
    duplicate.deleteSync();
    duplicate.writeAsStringSync('replacement');
    expect(original.readAsStringSync(), 'original');
    expect(Directory(p.join(copy.path, '.git')).existsSync(), false);
    if (!Platform.isWindows) {
      expect(Link(p.join(copy.path, 'alias')).targetSync(), 'dart');
      makeFlutterLauncherExecutable(duplicate);
      expect(duplicate.statSync().mode & 0x1ff, 0x1ed);
    }
    final existing = Directory(p.join(base.path, 'existing'))..createSync();
    expect(
      () => copyFlutterSdk(source, existing),
      throwsA(isA<FileSystemException>()),
    );
    expect(existing.listSync(), isEmpty);
  });
}
