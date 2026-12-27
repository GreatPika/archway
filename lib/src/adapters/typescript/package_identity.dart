import 'package:path/path.dart' as p;

import 'npm_constraints.dart';

enum TypeScriptOrigin { local, external }

/// The selected physical instance, before Inspection applies location rules.
typedef TypeScriptPackage = ({
  TypeScriptOrigin origin,
  String provenance,
  String packageName,
  String dependencyKey,
  String packageRoot,
  String target,
  String? entryFile,
});

typedef TypeScriptPackageSelection = ({String target, String originalPath});
String? installedPackageDirectory(String path, String name) {
  if (p.posix.isAbsolute(path) ||
      p.posix.normalize(path) != path ||
      path.contains('\\')) {
    return null;
  }
  final needle = 'node_modules/$name/';
  final start = path.lastIndexOf(needle);
  if (start < 0 || (start != 0 && path[start - 1] != '/')) return null;
  // The index is computed from ASCII separators in the same UTF-16 string.
  // ignore: avoid-substring
  return path.substring(0, start + needle.length - 1);
}

String packageVersionConstraint(String constraint) {
  if (!constraint.startsWith('workspace:')) {
    return npmRegistryConstraint(constraint);
  }
  final workspace = constraint.replaceFirst('workspace:', '');
  final range = workspace.contains('@')
      ? npmRegistryConstraint('npm:$workspace')
      : workspace;
  return range == '^' || range == '~' ? '*' : range;
}

// Repository URI equivalence and the immutable revision are one identity.
// Keep transport/host restrictions beside their canonicalization.
// ignore: cyclomatic-complexity, halstead-volume
String? immutableGitIdentity(String text) {
  final uri = Uri.tryParse(text.replaceFirst(RegExp(r'^git\+'), ''));
  if (uri == null || !RegExp(r'^[0-9a-fA-F]{40}$').hasMatch(uri.fragment)) {
    return null;
  }
  if (uri.scheme == 'github') {
    final path = uri.path.replaceFirst(RegExp(r'\.git$'), '');
    return 'github.com/$path#${uri.fragment.toLowerCase()}';
  }
  if (!{'https', 'ssh', 'git'}.contains(uri.scheme) || uri.host.isEmpty) {
    return null;
  }
  if (uri.host == 'github.com' &&
      !uri.hasPort &&
      uri.query.isEmpty &&
      (uri.userInfo.isEmpty || uri.userInfo == 'git')) {
    return 'github.com${uri.path.replaceFirst(RegExp(r'\.git$'), '')}#${uri.fragment.toLowerCase()}';
  }
  return uri
      .replace(
        path: uri.path.replaceFirst(RegExp(r'\.git$'), ''),
        fragment: uri.fragment.toLowerCase(),
      )
      .toString();
}

/// Accepted lock integrity syntax, shared by both prepared package managers.
bool validPackageIntegrity(String value) => RegExp(
  r'^(sha512-[A-Za-z0-9+/]{86}==|sha384-[A-Za-z0-9+/]{64}|sha256-[A-Za-z0-9+/]{43}=|sha1-[A-Za-z0-9+/]{27}=)$',
).hasMatch(value);
