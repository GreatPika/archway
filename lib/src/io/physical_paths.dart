import 'dart:io';

import 'package:path/path.dart' as p;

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

  // Alias witnesses and the recursive walk share one hop budget and cycle set
  // for the selected physical route. Dot segments, cycle refusal, hop witnesses
  // and onLink-before-expansion admission follow that same filesystem order.
  // ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity
  static ({String path, List<Map<String, String>> hops}) trace(
    String native, {
    void Function(String)? onLink,
  }) {
    final aliases = <Map<String, String>>[];
    final active = <String>{};
    var hops = 0;
    // Resolve path segments in kernel order while updating the enclosing
    // hop/cycle witnesses.
    // ignore: halstead-volume
    String walk(String path) {
      var current = p.rootPrefix(path);
      for (final segment in p.split(path).skip(1)) {
        if (segment == '.') continue;
        if (segment == '..') {
          current = p.dirname(current);
          continue;
        }
        current = p.join(current, segment);
        if (FileSystemEntity.typeSync(current, followLinks: false) !=
            FileSystemEntityType.link) {
          continue;
        }
        if (++hops > 40 || !active.add(current)) {
          throw FileSystemException(
            'Cannot verify cyclic alias chain',
            current,
          );
        }
        final link = current;
        final target = readLinkTarget(link);
        aliases.add({
          'observed_uri': File(link).uri.toString(),
          'target': target,
        });
        // Callers may refuse an observed lexical hop before any work on its
        // expanded target. With no callback, ordinary resolver tracing is intact.
        onLink?.call(link);
        final expanded = p.isAbsolute(target)
            ? target
            : '${p.dirname(link)}${p.separator}$target';
        current = walk(expanded);
        // Check the original route: missing/../exists and file/../exists are
        // invalid kernel walks even if lexical collapse ends at a real entry.
        if (FileSystemEntity.typeSync(expanded) ==
            FileSystemEntityType.notFound) {
          throw FileSystemException('Broken symbolic link', link);
        }
        active.remove(link);
      }
      return current;
    }

    final result = walk(
      p.isAbsolute(native)
          ? native
          : '${Directory.current.path}${p.separator}$native',
    );
    return (path: result, hops: aliases);
  }
}
