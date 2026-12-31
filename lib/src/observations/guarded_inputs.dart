import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

import '../io/guarded_path.dart';

class GuardedInputs {
  // The compact success envelope, excluding the decimal receipt count.
  static const _framing = 33;
  static const envelopeLimit = _framing + 9;
  static const fileLimit = 16 << 20;
  final String root;
  final int limit;
  final List<String> closedSearchSuffixes;
  final _first = <String, ({String payload, bool changed})>{};

  var _bytes = 0;
  var _phases = 0;
  var _accepted = true;
  GuardedInputs(
    this.root, {
    this.limit = 16 << 20,
    List<String> closedSearchSuffixes = const [],
  }) : closedSearchSuffixes = List.unmodifiable(closedSearchSuffixes);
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
    var start = 0;
    final keys = <String>{};
    for (var i = 0; i < response.length; i++) {
      if (response[i] != 10) continue;
      final cost = i - start + 1;
      if (i >= limit) {
        _accepted = false;
        return null;
      }
      try {
        final line = utf8.decoder.convert(response, start, i);
        if (!keys.add(_record(line, cost))) _accepted = false;
      } on FormatException {
        // Reject the batch but keep independent later receipts for replay.
        _accepted = false;
      }
      start = i + 1;
    }
    final end = _envelope(response, start, resultLimit, keys.length);
    if (end.valid && _accepted) return end.value;
    _accepted = false;
    return null;
  }

  String _record(String line, int cost) {
    final row = jsonDecode(line);
    if (row case [
      [final String op, final String file, final Map<String, Object?> options],
      [final String resolved, final List<Object?> hops, final value],
      final int conflict,
    ]) {
      _checkOptions(op, options);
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
      return key;
    }
    throw const FormatException();
  }

  ({Uint8List bytes, String hash}) readSource(
    String route,
    String physical,
    int remaining,
  ) {
    final (bytes, hops) = _readSource(root, route, physical, remaining);
    final hash = sha256.convert(bytes).toString();
    final row = jsonEncode([
      [
        'readFileSync',
        route,
        {'encoding': null},
      ],
      [physical, hops, hash],
      0,
    ]);
    final cost = utf8.encode(row).length + 1;
    if (_bytes + cost > _phases * limit) {
      throw const FormatException('Source receipts');
    }
    _record(row, cost);
    return (bytes: bytes.asUnmodifiableView(), hash: hash);
  }

  Set<String> recheck({GuardedReplay? report}) {
    final stable = _sameRoot(root);
    final changed = <String>{};
    for (final entry in _first.entries) {
      final key = jsonDecode(entry.key) as List<Object?>;
      final file = key[1] as String;
      if (entry.value.changed) {
        changed.add(file);
        report?.earlier.add(file);
      }
      if (_matches(stable ? this : null, key, entry.value.payload, report)) {
        continue;
      }
      changed.add(file);
      _first[entry.key] = (payload: entry.value.payload, changed: true);
    }
    if (changed.isNotEmpty) _accepted = false;
    return Set.unmodifiable(changed);
  }
}

extension GuardedPathEvidence on GuardedInputs {
  /// Successful canonicalization and entity kinds from the original receipts.
  Iterable<(String, String)> get pathEvidence sync* {
    for (final entry in _first.entries) {
      if (entry.value.changed) continue;
      final key = entry.key;
      if (!key.startsWith('["realpathSync",') &&
          !key.startsWith('["statSync",') &&
          !key.startsWith('["lstatSync",')) {
        continue;
      }
      final payload = jsonDecode(entry.value.payload);
      if (payload case [final String path, _, final String value]
          when value == path && key.startsWith('["realpathSync",')) {
        yield (path, 'realpath');
      } else if (payload case [
        final String path,
        _,
        [final String kind, _, _, _],
      ]) {
        yield (path, kind);
      }
    }
  }
}

// Check the guard's normalized keys before replay, including negative probes.
// A missing route never reaches the operation-specific reader.
void _checkOptions(String op, Map<String, Object?> options) {
  final valid = switch ((op, options.length, options)) {
    ('existsSync', 0, _) => true,
    ('accessSync', 1, {'mode': final int mode}) => const {0, 4}.contains(mode),
    ('statSync' || 'lstatSync', 1, {'throwIfNoEntry': bool _}) => true,
    ('readdirSync', 2, {'encoding': 'utf8', 'withFileTypes': bool _}) =>
      options.keys.first == 'encoding',
    ('readFileSync', 1, {'encoding': null}) => true,
    (_, 1, {'encoding': 'utf8'}) => const {
      'readFileSync',
      'realpathSync',
      'native',
      'readlinkSync',
    }.contains(op),
    _ => false,
  };
  if (!valid) throw const FormatException();
}

/// Separate prior instability, new differences and failed operations for the
/// final ledger. Pre-publication checks need only the union of affected paths.
final class GuardedReplay {
  final earlier = <String>{};
  final changed = <String>{};
  final failures =
      <({String file, String operation, Exception error, StackTrace stack})>[];
}

bool _matches(
  GuardedInputs? inputs,
  List<Object?> key,
  String payload,
  GuardedReplay? report,
) {
  final file = key[1] as String;
  try {
    if (inputs == null) throw const FormatException();
    final value = _replay(
      inputs,
      key.first as String,
      file,
      key.last as Map<String, Object?>,
    );
    if (jsonEncode(value) == payload) return true;
    report?.changed.add(file);
  } on Exception catch (error, stack) {
    report?.failures.add((
      file: file,
      operation: key.first as String,
      error: error,
      stack: stack,
    ));
  }
  return false;
}

bool _sameRoot(String root) {
  try {
    return Directory(root).resolveSymbolicLinksSync() == root;
  } on FileSystemException {
    return false;
  }
}

List<Object> _replay(
  GuardedInputs inputs,
  String op,
  String file,
  Map<String, Object?> options,
) {
  final root = inputs.root;
  if (op == 'statSync' && _closedSearch(inputs, file, options)) {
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

bool _closedSearch(
  GuardedInputs inputs,
  String file,
  Map<String, Object?> options,
) {
  final root = inputs.root;
  if (options.length != 1 ||
      options['throwIfNoEntry'] != false ||
      file == root ||
      p.isWithin(root, file) ||
      !p.isAbsolute(file) ||
      p.normalize(file) != file) {
    return false;
  }
  return p.isWithin(file, root) || _ancestorProbe(inputs, file);
}

bool _ancestorProbe(GuardedInputs inputs, String file) {
  for (final suffix in inputs.closedSearchSuffixes) {
    if (!file.endsWith(p.separator + suffix)) continue;
    var ancestor = file;
    for (final _ in p.split(suffix)) {
      ancestor = p.dirname(ancestor);
    }
    if (p.isWithin(ancestor, inputs.root)) return true;
  }
  return false;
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
    'readlinkSync' => ['link', Link(resolved).targetSync()],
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
    // libuv reports zero for Windows directories. GetFileAttributesEx
    // leaves the two size fields used by FileStat undefined for directories.
    Platform.isWindows && kind == 'directory' ? 0 : stat.size,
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

({bool valid, Object? value}) _envelope(
  List<int> response,
  int start,
  int resultLimit,
  int count,
) {
  if (response.length - start <= resultLimit + GuardedInputs.envelopeLimit) {
    final end = jsonDecode(utf8.decode(response.sublist(start)));
    if (end case {
      'receipts': final int entries,
      'ok': true,
      'result': final Object? result,
    }) {
      if (entries == count &&
          end.length == 3 &&
          response.length - start <=
              resultLimit + GuardedInputs._framing + count.toString().length) {
        return (valid: true, value: result);
      }
    }
  }

  return (valid: false, value: null);
}

(Uint8List, List<List<String>>) _readSource(
  String root,
  String route,
  String physical,
  int remaining,
) {
  final observed = guardedPath(root, route, follow: true);
  final source = File(physical);
  if (observed.path != physical || observed.type != FileSystemEntityType.file) {
    throw const FormatException('Source identity or capacity');
  }
  final length = source.lengthSync();
  if (length > remaining || length > GuardedInputs.fileLimit) {
    throw const FormatException();
  }
  final bytes = source.readAsBytesSync();

  return (bytes, observed.hops);
}
