// Physical input, native workspace and detached core evidence are distinct owners.
// ignore_for_file: number-of-imports
import 'package:path/path.dart' as p;

import '../../core/assessment/input_observation.dart';
import '../../core/assessment/project_evidence.dart';
import '../../core/plan/policy_definition.dart';
import '../../core/plan/repository_path.dart';
import '../../observations/physical_paths.dart';
import 'manifest_inputs.dart';
import 'npm_constraints.dart';
import 'package_identity.dart';
import 'project_format.dart';
import 'workspace_manifest.dart';

typedef TypeScriptDeclarationSource = ({
  String name,
  String logical,
  String section,
  String constraint,
  String effective,
  String directory,
  String origin,
  String? failure,
});

/// A declaration selects its source before policy roots judge that source.
Future<DeclarationPathDetail> readTypeScriptDeclarationPath(
  TypeScriptManifestInputs inputs,
  TypeScriptDeclarationSource declaration,
  TypeScriptWorkspace? workspace,
  DependencyPathConstraint constraint,
) => _PathDemand(inputs, declaration, workspace, constraint).resolve();

// These are detached acquisition stages. Assessment alone judges registered
// roles, ownership and entry permission from the resulting physical proof.
// One demand retains its source, stage, role candidates and refusal until the
// complete detached proof is published; separate coordinators would split it.
// ignore: weighted-methods-per-class
class _PathDemand {
  final TypeScriptManifestInputs inputs;
  final TypeScriptDeclarationSource declaration;
  final TypeScriptWorkspace? workspace;
  final DependencyPathConstraint constraint;
  final targets = <(String, String)>[];
  String stage = 'source';
  bool candidatesComplete = true;
  DeclarationInputRefusal? refusal;
  ({String canonical, String? path})? manifest;
  _PathDemand(this.inputs, this.declaration, this.workspace, this.constraint);

  DeclarationPathDetail result(String status, {String? entry}) =>
      DeclarationPathDetail(
        stage,
        status,
        targets: targets,
        manifest: manifest,
        entry: entry,
        rootCandidatesComplete: candidatesComplete,
        refusal: refusal,
      );

  void retain(InputRefusal? failure) {
    if (failure == null) return;
    refusal ??= DeclarationInputRefusal(
      failure.resource,
      failure.operation,
      failure.reason,
      failure.recoveryHint,
    );
  }

  // Source, physical roots, manifest identity and entry guards are ordered.
  // none may publish a partial path proof to Assessment.
  // ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code, maintainability-index
  Future<DeclarationPathDetail> resolve() async {
    if (declaration.failure != null) return result('unknown');
    final selected = await source();
    final route = selected.path;
    if (route == null) return result(selected.status);
    stage = 'roots';
    final actual = await inputs.inspectPath(route, 'directory');
    retain(actual.refusal);
    final canonical = actual.canonical;
    if (canonical == null) return result(_failureStatus(actual.status));
    final native = p.fromUri(canonical);
    for (final ref in constraint.roots.keys) {
      final candidate = await inputs.inspectPath(ref.$2, 'directory');
      retain(candidate.refusal);
      if (candidate.canonical == canonical) targets.add(ref);
      if (candidate.canonical == null &&
          _failureStatus(candidate.status) == 'unknown') {
        candidatesComplete = false;
      }
    }
    if (targets.isEmpty) {
      return result(candidatesComplete ? 'invalid' : 'unknown');
    }
    stage = 'name';
    final document = await inputs.read(p.posix.join(route, 'package.json'));
    retain(document.refusal);
    final name = document.value?['name'];
    final canonicalManifest = document.canonical;
    if (canonicalManifest == null || document.value == null) {
      return result(_failureStatus(document.status));
    }
    final value =
        document.value ?? (throw StateError('Validated manifest disappeared.'));
    final physicalManifest = p.fromUri(canonicalManifest);
    final physicalPath = publicPhysicalPath(
      repositoryRelativePath(inputs.root, physicalManifest),
    );
    manifest = (canonical: physicalManifest, path: physicalPath);
    if (p.dirname(physicalManifest) != native ||
        !typescriptProjectFormat.nativeNames.admits(name) ||
        (declaration.origin != 'path' && name != declaration.name)) {
      return result('invalid');
    }
    if (declaration.origin != 'path') {
      final authority = await readTypeScriptWorkspace(
        inputs,
        physicalPath,
        value,
      );
      final version = document.value?['version'];
      if (authority.workspace?.root != workspace?.root ||
          authority.workspace?.manager != workspace?.manager) {
        return result('unknown');
      }
      if (version is! String) return result('invalid');
      final comparison = matchNpmVersion(
        version,
        packageVersionConstraint(declaration.effective),
      );
      if (comparison == NpmVersionMatch.unsupported) return result('unknown');
      if (comparison == NpmVersionMatch.unsatisfied) return result('invalid');
    }
    stage = 'entrypoint';
    final entry = await inputs.inspectPath(
      p.posix.join(route, constraint.entrypoint),
      'file',
    );
    retain(entry.refusal);
    final canonicalEntry = entry.canonical;
    if (canonicalEntry == null) return result(_failureStatus(entry.status));
    final nativeEntry = p.fromUri(canonicalEntry);
    final relative = repositoryRelativePath(inputs.root, nativeEntry);
    final portable = publicPhysicalPath(relative);
    if (!p.isWithin(native, nativeEntry) ||
        portable == null ||
        normalizeRepositoryPath(portable, file: true) != relative) {
      return result('invalid');
    }
    return result('valid', entry: portable);
  }

  // Native source kinds and exact importer metadata form one authority table.
  // Policy candidates never participate in selecting the dependency.
  // ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code, maintainability-index
  Future<({String? path, String status})> source() async {
    if (declaration.origin == 'path') {
      final text = declaration.effective.replaceFirst(
        RegExp(r'^(file:|link:)'),
        '',
      );
      return _relative(text)
          ? (
              path: p.posix.normalize(
                p.posix.join(declaration.directory, text),
              ),
              status: 'valid',
            )
          : (path: null, status: 'unknown');
    }
    if (declaration.origin != 'workspace' && declaration.origin != 'registry') {
      return (
        path: null,
        status: declaration.origin == 'git' ? 'invalid' : 'unknown',
      );
    }
    final authority = workspace;
    if (authority == null) return (path: null, status: 'unknown');
    final lock = await inputs.read(authority.lockfile);
    retain(lock.refusal);
    final rows =
        lock.value?[authority.manager == 'npm' ? 'packages' : 'importers'];
    if (rows is! Map<Object?, Object?>) return (path: null, status: 'unknown');
    final importer =
        rows[authority.manager == 'npm' && authority.importer == '.'
            ? ''
            : authority.importer];
    final section = importer is Map<Object?, Object?>
        ? authority.manager == 'pnpm'
              ? pnpmImporterSection(importer, declaration.section)
              : importer[declaration.section]
        : null;
    final edge = section is Map<Object?, Object?>
        ? section[declaration.logical]
        : null;
    if (authority.manager == 'pnpm') {
      if (edge is! Map<Object?, Object?> ||
          edge['specifier'] != declaration.constraint) {
        return (path: null, status: 'unknown');
      }
      final version = edge['version'];
      if (version is! String || !version.startsWith('link:')) {
        return (
          path: null,
          status: declaration.origin == 'workspace' ? 'unknown' : 'invalid',
        );
      }
      final target = version.replaceFirst('link:', '');
      return _relative(target)
          ? (
              path: p.posix.normalize(
                p.posix.join(authority.root, authority.importer, target),
              ),
              status: 'valid',
            )
          : (path: null, status: 'unknown');
    }
    if (edge != declaration.constraint) return (path: null, status: 'unknown');
    return npmLink(authority, rows);
  }

  // Lock links, observed routes and member ambiguity are checked in one pass.
  // ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code
  Future<({String? path, String status})> npmLink(
    TypeScriptWorkspace authority,
    Map<Object?, Object?> rows,
  ) async {
    final destinations = <String>{};
    var member = false;
    for (final entry in rows.entries) {
      final row = entry.value;
      if (entry.key is! String || row is! Map<Object?, Object?>) continue;
      final key = entry.key as String;
      if (!key.contains('node_modules/') && row['name'] == declaration.name) {
        member = true;
      }
      if (row['link'] != true) continue;
      if (!_npmLinkForImporter(key, declaration.logical, authority.importer)) {
        continue;
      }
      final resolved = row['resolved'];
      if (resolved is! String || !_relative(resolved)) {
        return (path: null, status: 'unknown');
      }
      final selected = p.posix.normalize(
        p.posix.join(authority.root, resolved),
      );
      final actual = await inputs.inspectPath(
        p.posix.join(authority.root, key),
        'directory',
      );
      final expected = await inputs.inspectPath(selected, 'directory');
      retain(actual.refusal);
      retain(expected.refusal);
      if (actual.canonical == null || expected.canonical != actual.canonical) {
        return (path: null, status: 'unknown');
      }
      destinations.add(selected);
    }
    if (destinations.length == 1) {
      return (path: destinations.single, status: 'valid');
    }
    return (
      path: null,
      status:
          declaration.origin == 'registry' && !member && destinations.isEmpty
          ? 'invalid'
          : 'unknown',
    );
  }
}

// This filters recorded install anchors; it does not search for a Node resolution.
bool _npmLinkForImporter(String key, String logical, String importer) {
  final suffix = 'node_modules/$logical';
  if (key != suffix && !key.endsWith('/$suffix')) return false;
  final anchor = p.posix.normalize(
    p.posix.dirname(
      p.posix.dirname(logical.startsWith('@') ? p.posix.dirname(key) : key),
    ),
  );
  return anchor == '.' ||
      anchor == importer ||
      p.posix.isWithin(anchor, importer);
}

bool _relative(String path) =>
    path.isNotEmpty &&
    !p.posix.isAbsolute(path) &&
    !path.contains('\\') &&
    !path.contains(':');

String _failureStatus(String status) =>
    status == 'absent' || status == 'invalid' ? 'invalid' : 'unknown';
