import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

import '../core/assessment/input_observation.dart';
import '../io/physical_paths.dart';
import 'observations.dart';
import 'physical_paths.dart';

/// A read-only operation's detached proof; response content is never journaled.
class ObservedAccess extends InputObservation {
  final String operation;
  final String root;
  final String resultIdentity;
  final InputRefusal? refusal;
  final ({int fileBytes, int responseBytes}) limits;
  ObservedAccess(
    InputObservation input,
    this.operation,
    this.root,
    this.resultIdentity,
    this.refusal,
    this.limits,
  ) : super(
        input.native,
        input.kind,
        input.observed,
        input.canonical,
        input.hash,
        input.role,
        input.project,
        input.symlinkHops,
      );

  @override
  String get identity =>
      jsonEncode([super.identity, operation, resultIdentity]);

  @override
  InputObservation forProject(String project) => ObservedAccess(
    super.forProject(project),
    operation,
    root,
    resultIdentity,
    refusal,
    limits,
  );
}

typedef AccessResult = ({
  ObservedAccess observation,
  Map<String, Object?> response,
});

/// Demand-only access and its route brackets share one transaction.
/// All operations, including failed attempts, produce replayable typed evidence.
// The before/after physical-route brackets, response acquisition and failure
// evidence form one publication transaction. Splitting these steps would expose
// a partial proof or lose the route already reached on an unsuccessful read.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index, number-of-parameters
Future<AccessResult> observeAccess(
  String native,
  String root,
  String operation,
  String project,
  ({int fileBytes, int responseBytes}) limits,
) async {
  final hops = <Map<String, String>>[];
  String? canonical;
  var kind = 'unsupported';
  String? hash;
  InputRefusal? refusal;
  String? failedPrefix;
  Map<String, Object?> response;
  try {
    final before = _accessRoute(native, root, hops);
    canonical = fileUri(before.path);
    kind = observationKind(before.type);
    if (kind == 'absent') {
      response = const {'status': 'absent'};
    } else {
      requireSupportedObservation(kind, native);
      response = await _accessResponse(
        before,
        (native: native, root: root),
        operation,
        limits,
      );
      if (operation == 'read_file' && response['content'] is String) {
        hash = sha256
            .convert(utf8.encode(response['content']! as String))
            .toString();
      } else if (operation == 'read_directory' && response['status'] == 'ok') {
        hash = _accessInventoryHash(
          native,
          response['entries']! as List<Map<String, Object?>>,
        );
      }
    }
    final after = _accessRoute(native, root, []);
    if (before.path != after.path ||
        before.type != after.type ||
        jsonEncode(before.hops) != jsonEncode(after.hops)) {
      throw FileSystemException('Physical route changed during access', native);
    }
  } on InvalidIntermediate catch (error) {
    hops
      ..clear()
      ..addAll(error.hops);
    failedPrefix = error.path;
    if (error.kind == FileSystemEntityType.notFound &&
        !error.targetFailure &&
        error.parentInventory != null) {
      // A readable parent proves this missing prefix, never a canonical leaf.
      // Keep the original continuation private and replay it independently.
      kind = 'absent';
      response = const {'status': 'absent'};
    } else {
      refusal = inputRefusal(operation, native, root, error);
      response = const {'status': 'refused'};
    }
  } on FileSystemException catch (error) {
    refusal = inputRefusal(operation, native, root, error);
    response = const {'status': 'refused'};
    // A failed operation cannot supply ordinary content or absence evidence.
    kind = 'unsupported';
    hash = null;
  } on FormatException catch (error) {
    refusal = InputRefusal(
      operation,
      repositoryRelativePath(root, native) ?? '<external>',
      error.message,
      'Restore supported prepared inputs and run check again.',
    );
    response = const {'status': 'refused'};
    kind = 'unsupported';
    hash = null;
  }
  final input = InputObservation(
    native,
    kind,
    observedFileUri(native),
    canonical,
    hash,
    operation == 'read_file'
        ? (_sourcePath(native) ? 'source' : 'config')
        : 'resolution',
    project,
    hops,
  );
  return (
    observation: ObservedAccess(
      input,
      operation,
      root,
      sha256
          .convert(
            utf8.encode(jsonEncode([response, refusal?.reason, failedPrefix])),
          )
          .toString(),
      refusal,
      limits,
    ),
    response: response,
  );
}

// Endpoint gates, the pre-follow read and the completed trace form one route
// admission. Keeping their failure hops here prevents a partial proof escaping.
// ignore: halstead-volume
PhysicalPathTrace _accessRoute(
  String native,
  String root,
  List<Map<String, String>> hops,
) {
  bool allowed(String path) => p.equals(path, root) || p.isWithin(root, path);
  if (!allowed(native)) {
    throw const FormatException('Unapproved prepared endpoint');
  }
  final route = PhysicalPaths.trace(
    native,
    onLink: (link) {
      final target = PhysicalPaths.readLinkTarget(link);
      hops.add({'observed_uri': fileUri(link), 'target': target});
      final expanded = p.normalize(
        p.isAbsolute(target) ? target : p.join(p.dirname(link), target),
      );
      if (!allowed(expanded)) {
        throw const FormatException('Unapproved prepared endpoint');
      }
    },
  );
  if (!allowed(route.path)) {
    throw const FormatException('Unapproved prepared endpoint');
  }
  // The admission read and trace must agree before any content effect. Retain
  // both actual versions on failure so the original ledger also sees conflict.
  if (hops.isNotEmpty && jsonEncode(hops) != jsonEncode(route.hops)) {
    hops.addAll(route.hops);
    throw FileSystemException('Link target changed during admission', native);
  }
  hops
    ..clear()
    ..addAll(route.hops);
  return route;
}

Future<Map<String, Object?>> _accessResponse(
  PhysicalPathTrace route,
  ({String native, String root}) paths,
  String operation,
  ({int fileBytes, int responseBytes}) limits,
) async {
  final kind = observationKind(route.type);
  switch (operation) {
    case 'read_file':
      return _readAccessFile(route, limits.fileBytes);
    case 'file_exists':
      return {'status': 'ok', 'value': kind == 'file'};
    case 'directory_exists':
      return {'status': 'ok', 'value': kind == 'directory'};
    case 'kind':
      return {'status': 'ok', 'value': kind};
    case 'realpath':
      return {'status': 'ok', 'path': route.path};
    case 'read_link':
      if (FileSystemEntity.typeSync(paths.native, followLinks: false) !=
          FileSystemEntityType.link) {
        return const {'status': 'absent'};
      }
      return {
        'status': 'ok',
        'target': PhysicalPaths.readLinkTarget(paths.native),
      };
    case 'case_sensitive':
      return _accessCaseSensitive(paths.root);
    case 'read_directory':
      return _readAccessDirectory(route, paths.root, limits.responseBytes);
    default:
      throw const FormatException('Unknown read-only operation');
  }
}

bool _sourcePath(String path) =>
    const ['.ts', '.tsx', '.mts', '.cts'].any(path.endsWith);

Future<Map<String, Object?>> _readAccessFile(
  PhysicalPathTrace route,
  int limit,
) async {
  if (route.type != FileSystemEntityType.file) {
    return const {'status': 'absent'};
  }
  final native = route.path;
  final file = await File(native).open();
  try {
    // Check size before allocating; read only the legal budget plus one byte
    // to detect concurrent growth without ever materializing the full file.
    final size = await file.length();
    if (size > limit) {
      throw const FormatException('Compiler file limit exceeded');
    }
    final bytes = await file.read(size + 1);
    if (bytes.length > limit) {
      throw const FormatException('Compiler file limit exceeded');
    }
    if (bytes.length != size) {
      throw FileSystemException('File changed during access', native);
    }
    return {'status': 'ok', 'content': utf8.decode(bytes)};
  } finally {
    await file.close();
  }
}

Map<String, Object?> _accessCaseSensitive(String root) {
  final leaf = p.basename(root);
  final index = leaf.indexOf(RegExp('[a-zA-Z]'));
  if (index < 0) {
    throw const FormatException('Cannot establish filesystem case rules');
  }
  final letter = leaf[index];
  final alternate = leaf.replaceRange(
    index,
    index + 1,
    letter == letter.toUpperCase()
        ? letter.toLowerCase()
        : letter.toUpperCase(),
  );
  final candidate = p.join(p.dirname(root), alternate);
  return {
    'status': 'ok',
    'value':
        FileSystemEntity.typeSync(candidate, followLinks: false) ==
            FileSystemEntityType.notFound ||
        !FileSystemEntity.identicalSync(root, candidate),
  };
}

Future<Map<String, Object?>> _readAccessDirectory(
  PhysicalPathTrace route,
  String root,
  int limit,
) async {
  if (route.type != FileSystemEntityType.directory) {
    return const {'status': 'absent'};
  }
  final native = route.path;
  var bytes = 2;
  final entries = <Map<String, Object?>>[];
  await for (final entry in Directory(native).list(followLinks: false)) {
    final value = _accessEntry(entry, root);
    bytes += utf8.encode(jsonEncode(value)).length + (entries.isEmpty ? 0 : 1);
    if (bytes > limit) {
      throw const FormatException('Compiler response limit exceeded');
    }
    entries.add(value);
  }
  entries.sort(
    (a, b) => (a['name']! as String).compareTo(b['name']! as String),
  );
  return {'status': 'ok', 'entries': entries};
}

String _accessInventoryHash(String native, List<Map<String, Object?>> entries) {
  final inventory = ObservationInventory(native);
  for (final entry in entries) {
    final path = p.join(native, entry['name']! as String);
    final kind = entry['link'] == true
        ? FileSystemEntityType.link
        : entry['kind'] == 'directory'
        ? FileSystemEntityType.directory
        : FileSystemEntityType.file;
    final entity = switch (kind) {
      FileSystemEntityType.link => Link(path),
      FileSystemEntityType.directory => Directory(path),
      _ => File(path),
    };
    inventory.add(entity, kind);
  }
  return inventory.completeHash();
}

Map<String, Object?> _accessEntry(FileSystemEntity entry, String root) {
  final child = _accessRoute(entry.path, root, []);
  if (!listedEntryMatches(
    entry,
    entry is Link ? FileSystemEntityType.link : child.type,
  )) {
    throw FileSystemException(
      'Directory entry changed during access',
      entry.path,
    );
  }
  return {
    'name': p.basename(entry.path),
    'kind': observationKind(child.type),
    'link': entry is Link,
  };
}
