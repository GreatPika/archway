import 'dart:io';

import 'package:path/path.dart' as p;

// Unlike unrestricted path tracing, stop before inspecting any external hop.
// A missing intermediate also terminates a compiler lookup.
({String path, List<List<String>> hops, FileSystemEntityType type}) guardedPath(
  String root,
  String path, {
  required bool follow,
}) {
  _requireInside(root, path);
  final hops = <List<String>>[];
  var current = root;
  final parts = p.split(p.relative(path, from: root)).reversed.toList();
  var type = FileSystemEntityType.directory;
  do {
    current = p.normalize(p.join(current, parts.removeLast()));
    type = _probe(current);
    if (type == FileSystemEntityType.notFound) {
      current = p.joinAll([current, ...parts.reversed]);
      break;
    }
    if (type != FileSystemEntityType.link || (!follow && parts.isEmpty)) {
      continue;
    }
    final destination = _destination(root, current, hops);
    current = root;
    parts.addAll(p.split(p.relative(destination, from: root)).reversed);
  } while (parts.isNotEmpty);
  return (path: current, hops: hops, type: type);
}

void _requireInside(String root, String path) {
  if (!p.equals(root, path) && !p.isWithin(root, path)) {
    throw const FormatException();
  }
  if (!p.isAbsolute(path) || p.normalize(path) != path) {
    throw const FormatException();
  }
}

FileSystemEntityType _probe(String current) {
  final type = FileSystemEntity.typeSync(current, followLinks: false);
  // typeSync also reports notFound on access errors. Confirm the OS error
  // directly so every miss remains independent of other directory probes.
  if (type == FileSystemEntityType.notFound) {
    try {
      File(current).resolveSymbolicLinksSync();
      throw const FormatException();
    } on FileSystemException catch (error) {
      final code = error.osError?.errorCode;
      if (code != 2 && !(Platform.isWindows && code == 3)) rethrow;
    }
  }
  return type;
}

String _destination(String root, String current, List<List<String>> hops) {
  final target = Link(current).targetSync();
  if (target.endsWith(p.separator) || target.endsWith('${p.separator}.')) {
    throw const FormatException();
  }
  hops.add([current, target]);
  final destination = p.normalize(p.join(p.dirname(current), target));
  _requireInside(root, destination);
  if (hops.length > 40) {
    throw const FormatException();
  }
  return destination;
}
