import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

import '../io/guarded_path.dart';

class GuardedInputs {
  static const fileLimit = 16 << 20;
  final String root;
  final int limit;
  final _first = <String, ({String payload, bool changed})>{};

  var _bytes = 0;
  var _phases = 0;
  var _accepted = true;
  GuardedInputs(this.root, {this.limit = 16 << 20});
  int get bytes => _bytes;
  bool get accepted => _accepted;

  Object? admit(List<int> response, {required int resultLimit}) {
    try {
      return _decode(response, resultLimit);
    } on FormatException {
      _accepted = false;
      rethrow;
    }
  }

  Object? _decode(List<int> response, int resultLimit) {
    if (++_phases > 3) throw const FormatException();
    var remaining = limit;
    var start = 0;
    for (var i = 0; i < response.length; i++) {
      if (response[i] != 10) continue;
      final cost = i - start + 1;
      if (cost > remaining) {
        _accepted = false;
        return null;
      }
      remaining -= cost;
      final line = utf8.decode(response.sublist(start, i));
      start = i + 1;
      _record(line, cost);
    }
    if (response.length - start <= resultLimit + 21) {
      final end = jsonDecode(utf8.decode(response.sublist(start)));
      if (end case {'ok': true, 'result': final Object? result}) {
        if (_accepted) return result;
      }
    }
    _accepted = false;
    return null;
  }

  void _record(String line, int cost) {
    final row = jsonDecode(line);
    if (row case [
      [final String op, final String file, final Map<String, Object?> options],
      [final String resolved, final List<Object?> hops, final value],
      final int conflict,
    ]) {
      final key = jsonEncode([op, file, options]);
      final payload = jsonEncode([resolved, hops, value]);
      final prior = _first[key];
      if (prior == null) _bytes += cost;
      final changed =
          conflict != 0 ||
          value == 'refused' ||
          (prior != null && (prior.changed || prior.payload != payload));
      _first[key] = (payload: prior?.payload ?? payload, changed: changed);
      if (changed) _accepted = false;
    } else {
      _accepted = false;
    }
  }

  Set<String> recheck() {
    final stable = _sameRoot(root);
    final changed = <String>{};
    for (final entry in _first.entries) {
      final key = jsonDecode(entry.key) as List<Object?>;
      final file = key[1] as String;
      if (entry.value.changed) changed.add(file);
      try {
        if (!stable) throw const FormatException();
        final value = _replay(
          root,
          key.first as String,
          file,
          key.last as Map<String, Object?>,
        );
        if (jsonEncode(value) == entry.value.payload) continue;
      } on FileSystemException {
        // A failed replay must remain visible even after recovery.
      } on FormatException {
        // A refused route also invalidates the original result.
      }
      changed.add(file);
      _first[entry.key] = (payload: entry.value.payload, changed: true);
    }
    if (changed.isNotEmpty) _accepted = false;
    return Set.unmodifiable(changed);
  }
}

bool _sameRoot(String root) {
  try {
    return Directory(root).resolveSymbolicLinksSync() == root;
  } on FileSystemException {
    return false;
  }
}

List<Object> _replay(
  String root,
  String op,
  String file,
  Map<String, Object?> options,
) {
  if (op == 'statSync' && _closedSearch(root, file, options)) {
    return [file, [], 'closed'];
  }
  final route = guardedPath(
    root,
    file,
    follow: op != 'lstatSync' && op != 'readlinkSync',
  );
  final resolved = route.path;
  final type = route.type;
  final value = type == FileSystemEntityType.notFound
      ? 'missing'
      : _read(op, resolved, type.toString(), options);
  return [resolved, route.hops, value];
}

bool _closedSearch(String root, String file, Map<String, Object?> options) {
  if (options.length != 1 ||
      options['throwIfNoEntry'] != false ||
      file == root ||
      p.isWithin(root, file) ||
      !p.isAbsolute(file) ||
      p.normalize(file) != file) {
    return false;
  }
  final modules = p.basename(file) == '@types' ? p.dirname(file) : file;
  return p.isWithin(file, root) ||
      p.basename(modules) == 'node_modules' &&
          p.isWithin(p.dirname(modules), root);
}

Object _read(
  String op,
  String resolved,
  String kind,
  Map<String, Object?> options,
) {
  return switch (op) {
    'readFileSync' => _digest(resolved),
    'statSync' || 'lstatSync' => _metadata(resolved, kind),
    'readdirSync' => _listing(resolved),
    'accessSync' => _access(resolved, kind, options),
    'existsSync' => kind,
    'realpathSync' || 'native' => File(resolved).resolveSymbolicLinksSync(),
    'readlinkSync' => Link(resolved).targetSync(),
    _ => throw const FormatException(),
  };
}

String _digest(String path) {
  final file = File(path);
  if (FileSystemEntity.typeSync(path, followLinks: false) !=
          FileSystemEntityType.file ||
      file.lengthSync() > GuardedInputs.fileLimit) {
    throw const FormatException();
  }
  return sha256.convert(file.readAsBytesSync()).toString();
}

List<Object> _metadata(String path, String kind) {
  if (kind == 'link') return [kind, Link(path).targetSync()];
  final stat = FileStat.statSync(path);
  return [
    kind,
    stat.size,
    stat.mode & 511,
    stat.modified.millisecondsSinceEpoch,
  ];
}

List<List<String>> _listing(String path) {
  final entries = Directory(path)
      .listSync(followLinks: false)
      .map(
        (item) => [
          p.basename(item.path),
          FileSystemEntity.typeSync(item.path, followLinks: false).toString(),
        ],
      )
      .toList();
  entries.sort((a, b) => a.first.compareTo(b.first));
  return entries;
}

String _access(String resolved, String kind, Map<String, Object?> options) {
  if (options['mode'] == 4) {
    if (kind != 'file') throw const FormatException();
    File(resolved).openSync().closeSync();
  }
  return kind;
}
