import 'package:path/path.dart' as p;

import '../../core/assessment/project_evidence.dart';
import '../../inspection/origin_proof.dart';
import '../../observations/physical_paths.dart';
import 'manifest_inputs.dart';
import 'manifests.dart';
import 'npm_instances.dart';
import 'package_identity.dart';
import 'pnpm_instances.dart';
import 'use_catalogs.g.dart';

/// The compiler selects endpoints; this supplier proves their physical origin.
// This supplier joins native endpoints, manager proof and physical projection.
// A facade over those distinct factual types would duplicate the same boundary.
// ignore: coupling-between-object-classes, weighted-methods-per-class
class TypeScriptTargets {
  final ProjectEvidence evidence;
  final bool Function() cancelled;
  final TypeScriptManifestInputs inputs;
  final bool builtinSelectionComplete;
  // Each use root is an immutable provenance view, acquired once on demand.
  // The original journal detects disagreement with declaration admission.
  final _sources = <String, TypeScriptManifestRoot?>{};
  // Root selection depends only on this immutable request. Resolve it once per
  // source, avoiding another package-root scan for each dependency occurrence.
  final _sourceRoots = <String, String?>{};
  TypeScriptTargets(
    this.evidence,
    this.cancelled, {
    required this.builtinSelectionComplete,
  }) : inputs = TypeScriptManifestInputs(
         evidence.request.selection.root,
         evidence.request.project.id,
         cancelled,
       );

  // Native endpoint selection precedes the single reduction of manager proofs.
  // keeping this transaction together prevents a failed facet escaping as local.
  // ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code, maintainability-index
  Future<DirectTarget> resolve(String source, Map<String, Object?> site) async {
    final specifier = site['specifier'];
    if (specifier is! String) return const DirectUnresolvedTarget();
    final target = site['target'];
    final original = site['original_path'];
    if (site['reference'] == 'lib' &&
        target is String &&
        target == 'bundled:///libs/lib.${specifier.toLowerCase()}.d.ts' &&
        typescriptLibraryNames.contains(specifier.toLowerCase())) {
      return DirectNamedTarget(
        DirectNamedTargetKind.builtin,
        specifier.toLowerCase(),
        'ts_lib:${specifier.toLowerCase()}',
      );
    }
    final builtin = nodeBuiltinSpecifiers[specifier];
    if (target == null) {
      if (builtin != null &&
          builtinSelectionComplete &&
          site['gap'] == 'unresolved' &&
          site['reference'] == null) {
        return DirectNamedTarget(
          DirectNamedTargetKind.builtin,
          builtin.replaceFirst('node:', ''),
          builtin,
        );
      }
      return const DirectUnresolvedTarget();
    }
    if (target is! String ||
        original is! String ||
        !target.startsWith('/project/') ||
        !original.startsWith('/project/')) {
      return const DirectUnresolvedTarget();
    }
    final selected = (
      target: target.replaceFirst('/project/', ''),
      originalPath: original.replaceFirst('/project/', ''),
    );
    final head = specifier
        .split('/')
        .take(specifier.startsWith('@') ? 2 : 1)
        .join('/');
    final selectedPackage = _selectedPackage(selected.originalPath);
    // This endpoint alone cannot distinguish a default typing shim from an
    // explicit paths mapping to the same file. Neither route may be inferred
    // from an @types pathname or turned into positive package authorization.
    if (builtin != null &&
        site['reference'] == null &&
        selectedPackage?.startsWith('@types/') == true &&
        installedPackageDirectory(selected.originalPath, head) == null) {
      return const DirectUnresolvedTarget();
    }
    // Types directives and library replacements name a logical resource.
    // The selected installed package supplies its independently proved key.
    final name = installedPackageDirectory(selected.originalPath, head) == null
        ? selectedPackage
        : head;
    if (name == null) {
      return _local(selected.target, selected.originalPath);
    }
    final root = await _source(source);
    if (root == null) return const DirectUnresolvedTarget();
    final entry = evidence.request.entryFileKeys.contains('npm:$name');
    final attempts = <OriginProof<TypeScriptPackage, String>>[
      await TypeScriptNpmInstances(inputs)
          .prove(root, name, selected, entryFile: entry),
      await TypeScriptPnpmInstances(inputs)
          .prove(root, name, selected, entryFile: entry),
    ];
    final proofs = attempts.where((proof) => !proof.notApplicable);
    final values = proofs.map((proof) => proof.value).nonNulls.toList();
    if (values.length != 1 || proofs.any((proof) => proof.value == null)) {
      return const DirectUnresolvedTarget();
    }
    final value = values.single;
    if (value.origin == TypeScriptOrigin.local) {
      return _local(selected.target, selected.originalPath);
    }
    final projected = entry ? projectEntryFile(value.entryFile) : null;
    return DirectNamedTarget(
      DirectNamedTargetKind.external,
      value.packageName,
      value.dependencyKey,
      entryFile: projected?.file,
      entryFileFailure: projected?.failure,
    );
  }

  Future<DirectTarget> _local(String target, String original) async {
    final canonical = await inputs.file(target);
    final route = original == target ? canonical : await inputs.file(original);
    if (canonical == null || route != canonical) {
      return const DirectUnresolvedTarget();
    }
    final path = publicPhysicalPath(
      repositoryRelativePath(inputs.root, p.fromUri(canonical)),
    );
    final originalUri = fileUri(
      p.joinAll([inputs.root, ...original.split('/')]),
    );
    return DirectLocalTarget(
      canonicalFileUri: canonical,
      path: path,
      viaPath: originalUri == canonical ? null : originalUri,
    );
  }

  Future<TypeScriptManifestRoot?> _source(String file) async {
    final root = _sourceRoots.putIfAbsent(file, () {
      String? selected;
      for (final candidate in evidence.request.project.packageRoots) {
        if ((candidate == './' || file.startsWith(candidate)) &&
            (selected == null || candidate.length > selected.length)) {
          selected = candidate;
        }
      }
      return selected;
    });
    if (root == null) return null;
    if (_sources.containsKey(root)) return _sources[root];
    final admission = await readTypeScriptUseManifest(
      evidence.request,
      root,
      cancelled,
    );
    evidence.observations.addAll(admission.observations);
    final source = admission.index[root] as TypeScriptManifestRoot?;
    _sources[root] = source;
    return source;
  }
}

String? _selectedPackage(String path) {
  final segments = path.split('/');
  final index = segments.lastIndexOf('node_modules') + 1;
  if (index == 0 || index >= segments.length) return null;
  if (!segments[index].startsWith('@')) return segments[index];
  return index + 1 < segments.length
      ? '${segments[index]}/${segments[index + 1]}'
      : null;
}
