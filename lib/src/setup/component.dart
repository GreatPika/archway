import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

import 'typescript_release.g.dart';

export 'typescript_release.g.dart' show candidateHosts, requiredNode;

const typeScriptComponent = Component(
  archiveDigest,
  archiveSize,
  componentFiles,
);

Directory userStore() {
  final home =
      Platform.environment[Platform.isWindows ? 'LOCALAPPDATA' : 'HOME'];
  if (home == null || !p.isAbsolute(home)) {
    throw const FormatException('missing user directory');
  }
  return Directory(p.join(home, '.archway', 'components'));
}

class Component {
  final String digest;
  final int size;
  final Map<String, (int, String)> files;
  const Component(this.digest, this.size, this.files);

  Directory destination(Directory store, String root) {
    final path = store.path;
    if (!p.isAbsolute(path) ||
        path != p.normalize(path) ||
        !RegExp(r'^[0-9a-f]{64}$').hasMatch(digest)) {
      throw const FormatException('invalid store or digest');
    }
    final project = Directory(root).resolveSymbolicLinksSync();
    if (p.equals(project, path) || p.isWithin(project, path)) {
      throw const FormatException('store inside project');
    }
    _checkRoute(store, project);
    return Directory(p.join(path, digest));
  }

  Map<String, String> get digests => {
    for (final e in files.entries) e.key: e.value.$2,
  };

  bool installed(Directory directory) {
    final type = FileSystemEntity.typeSync(directory.path, followLinks: false);
    if (type == FileSystemEntityType.notFound) return false;
    if (type != FileSystemEntityType.directory) {
      throw const FormatException('corrupt component directory');
    }
    verifyComponent(directory, digests);
    return true;
  }
}

void _checkRoute(Directory directory, String project) {
  var current = directory;
  while (FileSystemEntity.typeSync(current.path, followLinks: false) ==
      FileSystemEntityType.notFound) {
    if (current.parent.path == current.path) {
      throw const FormatException('missing store volume');
    }
    current = current.parent;
  }
  final resolved = current.resolveSymbolicLinksSync();
  if (!p.equals(resolved, current.path) ||
      p.equals(project, resolved) ||
      p.isWithin(project, resolved)) {
    throw const FormatException('linked or unsafe component store');
  }
}

void verifyComponent(Directory directory, Map<String, String> digests) {
  final files = directory.listSync(followLinks: false);
  if (files.length != digests.length) {
    throw const FormatException('corrupt component inventory');
  }
  for (final file in files) {
    final expected = digests[p.basename(file.path)];
    if (file is! File || expected == null) {
      throw const FormatException('corrupt component entry');
    }
    // Directory listings also represent named pipes as File.
    final stat = file.statSync();
    if (stat.type != FileSystemEntityType.file ||
        stat.size > 32 << 20 ||
        expected != sha256.convert(file.readAsBytesSync()).toString()) {
      throw const FormatException('corrupt component file');
    }
  }
}
