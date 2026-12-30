import 'dart:io';
import 'dart:isolate';

import 'package:archway/src/setup/component.dart';
import 'package:archway/src/setup/installation.dart';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

String _hash(List<int> bytes) => sha256.convert(bytes).toString();

final bytes = [1, 2, 3, 4];
final release = Component('sample', _hash(bytes), 4, {
  'a': (2, _hash([1, 2])),
  'b': (2, _hash([3, 4])),
});
void main() => _Publication().register();

class _Publication {
  late Directory store;
  late String root;
  late File archive;
  late Directory installed;
  late File first;
  void _prepare() {
    final temp = Directory.systemTemp.createTempSync();
    addTearDown(() => temp.deleteSync(recursive: true));
    final base = temp.resolveSymbolicLinksSync();
    root = (Directory(p.join(base, 'project'))..createSync()).path;
    store = Directory(p.join(base, 'store'));
    archive = File(p.join(base, 'archive'))..writeAsBytesSync(bytes);
    installed = Directory(p.join(store.path, release.digest));
    first = File(p.join(installed.path, 'a'));
  }

  Future<void> publish() =>
      installComponent(release, store, root, offline: archive);

  void register() {
    setUp(_prepare);
    test('rejects a FIFO even when it supplies the expected bytes', () async {
      await publish();
      await _replaceWithFifo(first, archive);
      await expectLater(publish(), throwsFormatException);
    }, skip: Platform.isWindows);
    _concurrentPublication();
    _interruption();
    _corruption();
    _placement();
    _linkedDestination();
  }

  void _concurrentPublication() {
    test(
      'competing publishers expose both files together and reuse the winner',
      () async {
        await _publishConcurrently();
        expect(installed.existsSync(), isTrue);
        observe();
        final stamp = first.lastModifiedSync();
        archive.deleteSync();
        await publish();
        expect(first.lastModifiedSync(), stamp);
      },
    );
  }

  Future<void> _publishConcurrently() async {
    final destination = store;
    final project = root;
    final source = archive;
    var done = false;
    final results = Future.wait([
      for (var i = 0; i < 4; i++)
        Isolate.run(
          () =>
              installComponent(release, destination, project, offline: source),
        ),
    ]).whenComplete(() => done = true);
    while (!done) {
      observe();
      await Future<void>.delayed(Duration.zero);
    }
    await results;
  }

  void _interruption() {
    test('interrupted extraction leaves the previous release usable', () async {
      store.createSync();
      final prior = File(p.join(store.path, 'old'))
        ..writeAsStringSync('previous');
      final inconsistent = Component('sample', release.digest, 4, {
        ...release.files,
        'b': (2, _hash([4, 3])),
      });
      await expectLater(
        installComponent(inconsistent, store, root, offline: archive),
        throwsFormatException,
      );
      expect(installed.existsSync(), isFalse);
      expect(store.listSync().whereType<Directory>(), isEmpty);
      await publish();
      expect(first.readAsBytesSync(), [1, 2]);
      expect(prior.readAsStringSync(), 'previous');
    });
  }

  void _corruption() {
    test('corrupt destination is never replaced', () async {
      installed.createSync(recursive: true);
      first.writeAsStringSync('damaged');
      await expectLater(publish(), throwsFormatException);
      expect(first.readAsStringSync(), 'damaged');
    });
    for (final invalid in [
      [1, 2, 3],
      [4, 3, 2, 1],
      [...bytes, 5],
    ]) {
      test('rejects invalid archive $invalid', () async {
        archive.writeAsBytesSync(invalid);
        await expectLater(publish(), throwsFormatException);
        expect(installed.existsSync(), isFalse);
      });
    }
  }

  void _placement() {
    test('refuses a store inside the project', () async {
      final nested = Directory(p.join(root, 'store'));
      await expectLater(
        installComponent(release, nested, root, offline: archive),
        throwsFormatException,
      );
      expect(nested.existsSync(), isFalse);
    });
  }

  void _linkedDestination() {
    test('refuses a linked destination', () async {
      final target = Directory(p.join(store.parent.path, 'valid'))
        ..createSync();
      File(p.join(target.path, 'a')).writeAsBytesSync([1, 2]);
      File(p.join(target.path, 'b')).writeAsBytesSync([3, 4]);
      store.createSync();
      Link(installed.path).createSync(target.path);
      await expectLater(publish(), throwsFormatException);
      observe();
      Link(installed.path).deleteSync();
      target.renameSync(installed.path);
      archive.deleteSync();
      await publish();
      observe();
    }, skip: Platform.isWindows);
  }

  void observe() {
    if (!installed.existsSync()) return;
    expect(first.readAsBytesSync(), [1, 2]);
    expect(File(p.join(installed.path, 'b')).readAsBytesSync(), [3, 4]);
  }
}

Future<void> _replaceWithFifo(File first, File archive) async {
  first.deleteSync();
  final fifo = await Process.run('mkfifo', [first.path]);
  expect(fifo.exitCode, 0, reason: fifo.stderr.toString());
  // Unblock a regressed reader without making the digest fail.
  final writer = await Process.start('dd', [
    'if=${archive.path}',
    'of=${first.path}',
    'bs=2',
    'count=1',
  ]);
  addTearDown(() async {
    writer.kill();
    await writer.exitCode;
  });
}
