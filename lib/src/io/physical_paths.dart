import 'dart:io';

import 'package:path/path.dart' as p;

const _aliasHopLimit = 40;

/// Exact spelling for which native joins and file URI projection are lexical.
bool isPlainAbsolutePosixPath(String path, {bool allowPlus = false}) {
  if (Platform.isWindows) return false;
  if (path == '/') return true;
  if (path.isEmpty || path.codeUnitAt(0) != 47) return false;
  var segmentStart = 1;
  for (var i = 1; i < path.length; i++) {
    final code = path.codeUnitAt(i);
    if (code == 47) {
      if (!_ordinarySegment(path, segmentStart, i)) return false;
      segmentStart = i + 1;
      continue;
    }
    if (!_plainPosixCharacter(code, allowPlus)) return false;
  }
  return _ordinarySegment(path, segmentStart, path.length);
}

bool _plainPosixCharacter(int code, bool allowPlus) {
  final lower = code | 32;
  return (lower >= 97 && lower <= 122) ||
      (code >= 48 && code <= 57) ||
      code == 46 ||
      code == 95 ||
      code == 126 ||
      code == 45 ||
      (allowPlus && code == 43);
}

bool _ordinarySegment(String path, int start, int end) {
  final length = end - start;
  if (length == 0) return false;
  if (length > 2 || path.codeUnitAt(start) != 46) return true;
  return length == 2 && path.codeUnitAt(start + 1) != 46;
}

String _appendSegment(String parent, String segment) {
  if (Platform.isWindows || parent.isEmpty) return p.join(parent, segment);
  return parent == '/' ? '/$segment' : '$parent/$segment';
}

/// Classification-local lexical data only; native observations never enter it.
class PhysicalPathPrefixes {
  final _paths = <String, ({List<String> segments, List<String> prefixes})>{};

  ({List<String> segments, List<String> prefixes})? forPath(String path) {
    if (path.length >= 1024) return null;
    final retained = _paths[path];
    if (retained != null) return retained;
    if (!isPlainAbsolutePosixPath(path, allowPlus: true)) return null;
    final segments = path == '/'
        ? <String>[]
        : path.split('/').skip(1).toList();
    if (segments.length > 32 || _paths.length >= 128) return null;
    var current = '';
    final prefixes = <String>[];
    for (final segment in segments) {
      current = '$current/$segment';
      prefixes.add(current);
    }
    final result = (
      segments: List<String>.unmodifiable(segments),
      prefixes: List<String>.unmodifiable(prefixes),
    );
    _paths[path] = result;
    return result;
  }

  void clear() => _paths.clear();
}

/// Private filesystem reader shared by root selection and input observation.
/// Link witnesses use the text exposed by dart:io, not raw OS bytes.
// One private namespace owns lossless URI decoding and link-witness acquisition.
// ignore: avoid_classes_with_only_static_members
class PhysicalPaths {
  static String fromFileUri(Uri uri) {
    if (!Platform.isWindows) {
      // Uri.toFilePath decodes each segment with BOM stripping. Preserve path
      // scalars by decoding the entire escaped path after an ASCII prefix.
      return Uri.decodeComponent('x${uri.path}').replaceRange(0, 1, '');
    }
    // Retain the SDK's Windows URI/character validation, but not its decoded
    // segments: decoding each segment strips a leading literal U+FEFF.
    uri.toFilePath();
    var path = Uri.decodeComponent('x${uri.path}')
        .replaceRange(0, 1, '')
        .replaceAll('/', r'\');
    if (uri.host.isNotEmpty) {
      path = '\\\\${uri.host}$path';
    } else if (path.length >= 3 && path[0] == r'\' && path[2] == ':') {
      path = path.replaceRange(
        0,
        1,
        '',
      ); // /D:/... is a drive path, not a rooted path.
    }
    if (File(path).uri != uri) {
      throw FileSystemException(
        'File URI cannot be decoded losslessly',
        uri.toString(),
      );
    }
    return path;
  }

  static String readLinkTarget(String link) => Link(link).targetSync();

  static Future<String> canonical(String native) async {
    // Preserve the OS error for a failed native root lookup. A successful
    // lookup still requires verification of the original alias route.
    final resolved = await File(native).resolveSymbolicLinks();
    trace(native);
    return resolved;
  }

  // On macOS, an existing plain absolute path that equals its real path
  // already identifies the endpoint. Keep the component walk for any alias,
  // absent or unsupported leaf, or unsuccessful qualification.
  static PhysicalPathTrace? directRoute(
    String path, {
    required bool forFileRead,
  }) {
    if (!Platform.isMacOS ||
        IOOverrides.current != null ||
        !isPlainAbsolutePosixPath(path, allowPlus: true)) {
      return null;
    }
    final type = FileSystemEntity.typeSync(path, followLinks: false);
    if (type != FileSystemEntityType.file &&
        type != FileSystemEntityType.directory) {
      return null;
    }
    try {
      if (File(path).resolveSymbolicLinksSync() != path) return null;
    } on FileSystemException {
      return null;
    }
    if (forFileRead && type == FileSystemEntityType.file) {
      return PhysicalFileTrace(path, const [], path);
    }
    return PhysicalPathTrace(path, type, const []);
  }

  // Alias witnesses and the recursive walk share one hop budget and cycle set
  // for the selected physical route. Dot segments, cycle refusal, hop witnesses
  // and admission before target lookup follow that same filesystem order.
  // Keep this route transaction together with its shared cycle/hop state.
  // Lexical scratch cannot replace the callback, refused terminal sample or read purpose.
  // ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index, number-of-parameters
  static PhysicalPathTrace trace(
    String native, {
    void Function(String)? onLink,
    // Only the synchronous refused-read transaction supplies this already
    // acquired sample; it is never applied to a recursive expansion.
    FileSystemEntityType? terminalNoFollowType,
    bool forFileRead = false,
    PhysicalPathPrefixes? prefixes,
  }) {
    final aliases = <Map<String, String>>[];
    final active = <String>{};
    var hops = 0;
    String? readPath;
    // Resolve path segments in kernel order while updating the enclosing
    // hop/cycle witnesses. The recursive continuation must preserve the same
    // transient type and first-prefix evidence before any subsequent segment.
    // File-read route capture shares that walk instead of retracing its parent.
    // ignore: halstead-volume, source-lines-of-code, cyclomatic-complexity, maintainability-index
    ({String path, FileSystemEntityType type, PhysicalParentInventory? parent})
    walk(
      String path, {
      FileSystemEntityType? terminalType,
      bool original = false,
    }) {
      // The Dart filesystem API canonicalizes Windows dots before opening,
      // including expanded link targets. POSIX resolves each link first.
      if (Platform.isWindows) path = p.normalize(path);
      var current = p.rootPrefix(path);
      var type = FileSystemEntity.typeSync(current, followLinks: false);
      PhysicalParentInventory? parent;
      var lexical = original ? prefixes?.forPath(path) : null;
      final segments = lexical?.segments ?? p.split(path).skip(1).toList();
      for (var index = 0; index < segments.length; index++) {
        final segment = segments[index];
        if (type != FileSystemEntityType.directory) {
          throw InvalidIntermediate(
            current,
            type,
            aliases,
            parent,
            targetFailure: active.isNotEmpty,
          );
        }
        if (segment == '.') continue;
        if (segment == '..') {
          current = p.dirname(current);
          continue;
        }
        current = lexical?.prefixes[index] ?? _appendSegment(current, segment);
        // Capture the expanded parent plus original leaf before expanding a
        // terminal alias. Only synchronous content acquisition requests this.
        if (original && forFileRead && index == segments.length - 1) {
          readPath = current;
        }
        // A refused analyzer read can supply its already acquired no-follow
        // terminal sample. Expanded targets and every intermediate stay native.
        type = index == segments.length - 1 && terminalType != null
            ? terminalType
            : FileSystemEntity.typeSync(current, followLinks: false);
        parent = type == FileSystemEntityType.notFound
            ? _confirmMissing(current, aliases)
            : null;
        if (type != FileSystemEntityType.link) {
          continue;
        }
        if (++hops > _aliasHopLimit) {
          throw AliasHopLimitExceeded(current, _aliasHopLimit);
        }
        if (!active.add(current)) throw CyclicAliasChain(current);
        final link = current;
        lexical = null;
        // Admit the original link before acquiring any target information.
        onLink?.call(link);
        final target = readLinkTarget(link);
        aliases.add({
          'observed_uri': File(link).uri.toString(),
          'target': target,
        });
        final expanded = p.isAbsolute(target)
            ? target
            : '${p.dirname(link)}${p.separator}$target';
        final targetRoute = walk(expanded);
        current = targetRoute.path;
        type = targetRoute.type;
        parent = targetRoute.parent;
        // A missing link target cannot certify absence of the original route.
        // POSIX dot continuations also retain every traversed prefix above.
        if (type == FileSystemEntityType.notFound) {
          throw InvalidIntermediate(
            current,
            type,
            aliases,
            parent,
            targetFailure: true,
          );
        }
        active.remove(link);
      }
      return (path: current, type: type, parent: parent);
    }

    final result = walk(
      p.isAbsolute(native)
          ? native
          : '${Directory.current.path}${p.separator}$native',
      terminalType: terminalNoFollowType,
      original: true,
    );
    final fileReadPath = readPath;
    if (result.type == FileSystemEntityType.file && fileReadPath != null) {
      return PhysicalFileTrace(result.path, aliases, fileReadPath);
    }
    final parent = result.parent;
    return parent == null
        ? PhysicalPathTrace(result.path, result.type, aliases)
        : TerminalAbsent(result.path, aliases, parent);
  }

  static PhysicalParentInventory _confirmMissing(
    String path,
    List<Map<String, String>> hops,
  ) {
    final parent = p.dirname(path);
    // Listing alone can succeed with read permission but no search permission.
    // Keep the dot lookup native so path joining cannot erase this access check.
    if (FileSystemEntity.typeSync('$parent${p.separator}.') !=
        FileSystemEntityType.directory) {
      throw UnconfirmedAbsence(path, hops, null);
    }
    try {
      final names = Directory(parent)
          .listSync(followLinks: false)
          .map((entry) => p.basename(entry.path))
          .toList();
      if (!names.contains(p.basename(path))) {
        return (path: parent, names: List.unmodifiable(names));
      }
    } on FileSystemException catch (error, stack) {
      Error.throwWithStackTrace(
        UnconfirmedAbsence(path, hops, error.osError),
        stack,
      );
    }
    throw UnconfirmedAbsence(path, hops, null);
  }
}

/// Completed native walk; an absent terminal is distinct from an invalid prefix.
class PhysicalPathTrace {
  final String path;
  final FileSystemEntityType type;
  final List<Map<String, String>> hops;

  PhysicalPathTrace(this.path, this.type, List<Map<String, String>> hops)
    : hops = List.unmodifiable(hops.map(Map<String, String>.unmodifiable));
}

/// Transient synchronous read route from the same walk. Default observations
/// never retain this subtype, and no input observation stores its derived path.
class PhysicalFileTrace extends PhysicalPathTrace {
  final String readPath;
  PhysicalFileTrace(String path, List<Map<String, String>> hops, this.readPath)
    : super(path, FileSystemEntityType.file, hops);
}

final class CyclicAliasChain extends FileSystemException {
  CyclicAliasChain(String path)
    : super('Cannot verify cyclic alias chain', path);
}

final class AliasHopLimitExceeded extends FileSystemException {
  final int limit;

  AliasHopLimitExceeded(String path, this.limit)
    : super('Cannot verify alias chain beyond $limit links', path);
}

/// First non-directory prefix encountered before a native continuation.
class InvalidIntermediate extends FileSystemException {
  final FileSystemEntityType kind;
  final List<Map<String, String>> hops;
  final PhysicalParentInventory? parentInventory;
  final bool targetFailure;

  // Keep the prefix facts together with the alias-expansion stage so negative
  // existence queries cannot admit unresolved alias targets.
  // ignore: number-of-parameters
  InvalidIntermediate(
    String path,
    this.kind,
    List<Map<String, String>> hops,
    this.parentInventory, {
    this.targetFailure = false,
  }) : hops = List.unmodifiable(hops.map(Map<String, String>.unmodifiable)),
       super('Invalid intermediate filesystem component', path);
}

/// Minimal readable-parent evidence for an otherwise ambiguous notFound sample.
typedef PhysicalParentInventory = ({String path, List<String> names});

class TerminalAbsent extends PhysicalPathTrace {
  final PhysicalParentInventory parentInventory;

  TerminalAbsent(
    String path,
    List<Map<String, String>> hops,
    this.parentInventory,
  ) : super(path, FileSystemEntityType.notFound, hops);
}

/// Native notFound could not be confirmed by an accessible parent inventory.
class UnconfirmedAbsence extends FileSystemException {
  final List<Map<String, String>> hops;

  UnconfirmedAbsence(
    String path,
    List<Map<String, String>> hops,
    OSError? cause,
  ) : hops = List.unmodifiable(hops.map(Map<String, String>.unmodifiable)),
      super('Cannot confirm absent filesystem entry', path, cause);
}
