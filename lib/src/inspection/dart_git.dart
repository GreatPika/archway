import 'dart:convert';

import 'package:path/path.dart' as p;

import 'dart_provenance.dart';
import 'dart_provenance_inputs.dart';
import 'dart_resources.dart';

// Checkout, subpath, detached HEAD and origin evidence must agree before a Git target is classified external.
// ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code
DartProvenance gitPackageInstance(
  Map<Object?, Object?> description,
  String root,
  String lockPath,
  DartResources resources,
) {
  DartProvenance conflict(ProvenanceOwner owner, String path) =>
      DartProvenance.unresolved([
        ProvenanceCause(owner, ProvenanceFailure.mappingConflict, path),
      ]);
  final url = description['url'];
  final commit = description['resolved-ref'];
  final path = description['path'];
  // Pub lock subpaths are portable slash-separated metadata, not native
  // Windows paths. Apply host path operations only when locating the checkout.
  if (!_isGitRemote(url) ||
      commit is! String ||
      !RegExp(r'^[a-f0-9]{40}$').hasMatch(commit) ||
      path is! String ||
      path.contains(r'\') ||
      p.posix.isAbsolute(path) ||
      p.windows.rootPrefix(path).isNotEmpty ||
      p.posix.normalize(path) != path ||
      p.posix.split(path).contains('..')) {
    return conflict(ProvenanceOwner.lock, lockPath);
  }
  var checkout = root;
  if (path != '.') {
    for (final _ in p.posix.split(path)) {
      checkout = p.dirname(checkout);
    }
  }
  if (canonicalProvenanceFolder(
        p.normalize(p.join(checkout, path)),
        ProvenanceOwner.gitMetadata,
        resources,
      ) !=
      root) {
    return conflict(ProvenanceOwner.lock, lockPath);
  }
  final git = p.join(checkout, '.git');
  final headPath = p.join(git, 'HEAD');
  final head = readProvenanceText(
    headPath,
    ProvenanceOwner.gitMetadata,
    resources,
  );
  if (head.trim() != commit) {
    return conflict(ProvenanceOwner.gitMetadata, headPath);
  }
  final configPath = p.join(git, 'config');
  final origin = _gitOrigin(configPath, resources);
  if (origin == url) return const DartProvenance.proven(DartOrigin.external);
  // Pub's ordinary prepared clone points to its local bare cache. Join that
  // cache's declared remote without invoking Git or trusting directory names.
  if (origin == null || !p.isAbsolute(origin)) {
    return conflict(ProvenanceOwner.gitMetadata, configPath);
  }
  final bareConfigPath = p.normalize(p.join(origin, 'config'));
  return _gitOrigin(bareConfigPath, resources) == url
      ? const DartProvenance.proven(DartOrigin.external)
      : conflict(ProvenanceOwner.gitMetadata, bareConfigPath);
}

bool _isGitRemote(Object? value) {
  final uri = value is String ? Uri.tryParse(value) : null;
  return (uri != null &&
          ['https', 'http', 'ssh', 'git'].contains(uri.scheme) &&
          uri.host.isNotEmpty) ||
      (value is String &&
          RegExp(r'^[^/@:\s]+@[^/:\s]+:[^\s]+$').hasMatch(value));
}

String? _gitOrigin(String configPath, DartResources resources) {
  final text = readProvenanceText(
    configPath,
    ProvenanceOwner.gitMetadata,
    resources,
  );
  String? section, origin;
  for (final line in const LineSplitter().convert(text)) {
    final value = line.trim();
    if (value.startsWith('[')) {
      if (value.toLowerCase().startsWith('[include')) return null;
      section = value;
    } else if (section == '[remote "origin"]' && value.startsWith('url')) {
      final match = RegExp(r'^url\s*=\s*(\S+)$').firstMatch(value);
      if (match == null || origin != null) return null;
      origin = match[1];
    }
  }
  return origin;
}
