import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:unorm_dart/unorm_dart.dart' as unicode;

import '../io/physical_paths.dart';
import '../plan/repository_path.dart';

List<Map<String, String>> symlinkHops(String native) =>
    PhysicalPaths.trace(native).hops;

String? publicPhysicalPath(String? relative) {
  if (relative == null) return null;
  try {
    return normalizeRepositoryPath(relative) == relative ? relative : null;
  } on FormatException {
    return null;
  }
}

// repositoryRelativePath supplies normalized root-relative syntax. Input evidence describes
// actual names, not Plan operands: literal '*', brackets, and device names are
// still representable. Preserve other names as absolute URIs rather than
// rewriting a backslash or a non-NFC physical identity into another pathname.
String? inputPhysicalPath(String? relative) {
  if (relative == null ||
      relative.contains('\\') ||
      relative.contains('\x00') ||
      RegExp(r'^[A-Za-z]:').hasMatch(relative) ||
      unicode.nfc(relative) != relative) {
    return null;
  }
  return relative;
}

String fileUri(String native) => File(native).uri.toString();

String absoluteObservationPath(String native) => p.isAbsolute(native)
    ? native
    : '${Directory.current.path}${p.separator}$native';

// A lexical route key equates Windows separator spellings only. Case, dots,
// Unicode spelling and POSIX backslashes continue to identify original routes.
String nativePathSeparators(String native) =>
    Platform.isWindows ? native.replaceAll('/', r'\') : native;

bool hasNativeDotSegments(String native) =>
    p.split(native).any((segment) => segment == '.' || segment == '..');

// File.uri normalizes dot segments. Encode each native segment separately so
// output/conflict keys preserve the original spelling without becoming replay.
String observedFileUri(String native) {
  if (!hasNativeDotSegments(native)) return fileUri(native);
  final root = fileUri(p.rootPrefix(native));
  return '$root${p.split(native).skip(1).map(Uri.encodeComponent).join('/')}';
}

String? repositoryRelativePath(String root, String native) {
  if (native == root) return './';
  if (!p.isWithin(root, native)) return null;
  return p.relative(native, from: root).split(p.separator).join('/');
}

/// Only opted-in native declaration paths apply these platform spelling limits.
/// POSIX backslash is a literal name; unconstrained provenance remains unchanged.
bool isConstrainedNativePath(String path) =>
    !Platform.isWindows ||
    (!path.startsWith(r'\') &&
        !path.startsWith('/') &&
        !RegExp(r'^[A-Za-z]:(?![\\/])').hasMatch(path));

/// Project an already proved canonical target without native acquisition.
/// Native spelling must already be a portable exact file; never rewrite it.
String? entryPhysicalFile(String namespace, String target) {
  final relative = repositoryRelativePath(namespace, target);
  if (relative == null) return null;
  try {
    return normalizeRepositoryPath(relative, file: true) == relative
        ? relative
        : null;
  } on FormatException {
    return null;
  }
}
