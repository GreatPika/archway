import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import '../../bin/archway.dart' as archway;

// Test-only SDK faults around the real executable entrypoint and SIGINT owner.
// The signal driver keeps readiness delivery and the blocked policy-read lifetime in one process.
// ignore: source-lines-of-code, halstead-volume
Future<void> main(List<String> args) async {
  final mode = args[0];
  final root = Directory(args[1]).resolveSymbolicLinksSync();
  final marker = File(args[2]);
  final policy = '$root/architecture.yaml';
  final reference = '$root/reference.md';
  final fifo = File('$root/pending-read');
  final wait = Completer<void>();
  void active() => marker.writeAsStringSync('active');

  await IOOverrides.runZoned(
    () => archway.main(['--root', root, ...args.skip(3)]),
    fseGetType: (path, followLinks) {
      if (mode == 'type' && path == policy) {
        active();
        return Completer<FileSystemEntityType>().future;
      }
      return Future.value(
        FileSystemEntity.typeSync(path, followLinks: followLinks),
      );
    },
    createFile: (path) {
      if (mode == 'read' && path == policy) {
        return _FaultFile(
          path,
          read: () {
            final pending = fifo.readAsBytes();
            active();
            return pending;
          },
        );
      }
      if (mode == 'reference' && path == reference) {
        return _FaultFile(
          path,
          exists: () {
            active();
            return wait.future.then((_) => true);
          },
        );
      }
      return Zone.root.run(() => File(path));
    },
  );
}

class _FaultFile implements File {
  @override
  final String path;
  final Future<Uint8List> Function()? read;
  final Future<bool> Function()? existsFault;

  _FaultFile(this.path, {this.read, Future<bool> Function()? exists})
    : existsFault = exists;

  @override
  Future<Uint8List> readAsBytes() => (read as Future<Uint8List> Function())();

  @override
  Future<bool> exists() => (existsFault as Future<bool> Function())();

  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
