import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:unorm_dart/unorm_dart.dart' as unicode;

import '../plan/plan.dart';
import '../plan/repository_path.dart';
import 'observations.dart';
import 'physical_paths.dart';
import 'project_evidence.dart';
import 'report.dart';

// Prefix admission and traversal record their observations in invocation order.
// Failed observations remain available in the returned corpus result.
// The local recursive visitor retains one files/visited lifetime and its failures.
// Plan, recorder, unknowns, warnings and cancellation have independent roles.
// A parameter holder would only obscure this invocation boundary.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index, number-of-parameters
Future<CanonicalCorpus> enumerateCorpus(
  Plan plan,
  ObservedInputs inputs,
  List<Map<String, Object?>> unknowns,
  List<Map<String, Object?>> warnings, {
  required bool Function() isCancelled,
}) async {
  final files = <String>{};
  final visited = <String>{};
  final recordCoverage = plan.occupiedNodes.isNotEmpty;
  final completedScopes = <String>[];
  final sourceGaps = <String>{};
  bool excluded(String path) =>
      plan.exclude.any((pattern) => repositoryPathMatches(pattern, path));
  // Keep physical-kind admission, its source/inventory observation and descent
  // in one ordered walk, so linked or failed inputs cannot look clean and the
  // observation cannot be separated from the branch that admits its kind.
  // ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index
  Future<void> visit(
    String relative, {
    bool descend = true,
    FileSystemEntityType? admittedType,
    String? admissionScope,
  }) async {
    if (!visited.add('$relative|$descend')) return;
    final coverageStart = completedScopes.length;
    final native = p.join(
      inputs.root,
      repositoryPathKind(relative) == RepositoryPathKind.root ? '' : relative,
    );
    try {
      if (normalizeRepositoryPath(relative) != relative ||
          unicode.nfc(relative) != relative) {
        throw const FormatException('Noncanonical source spelling.');
      }
      final type = await FileSystemEntity.type(native, followLinks: false);
      if (type == FileSystemEntityType.link) {
        // A link can hide either a source file or a container of descendants.
        // Prune only when both lexical possibilities are outside the corpus.
        if (_excludedDirectory(plan.exclude, relative) &&
            (excluded(relative) ||
                (sourceLanguage(relative) == null &&
                    !plan.scope.contains(relative)))) {
          return;
        }
        if (recordCoverage) sourceGaps.add(relative);
        unknowns.add(
          inspectionDiagnostic(
            'SOURCE_SYMLINK',
            'Selected source paths must not traverse a symlink.',
            path: admissionScope ?? relative,
          ),
        );
        return;
      }
      // Known noncontainers share lexical selection before kind-specific reads
      // or refusal; missing paths still retain their resolution observation.
      if (type != FileSystemEntityType.directory &&
          type != FileSystemEntityType.notFound &&
          {
            'excluded',
            'outside_scope',
          }.contains(plan.owner(relative).ownership)) {
        return;
      }
      if (type == FileSystemEntityType.directory &&
          _excludedDirectory(plan.exclude, relative)) {
        return;
      }
      if (admittedType != null) requireCorpusKind(native, admittedType, type);
      if (type == FileSystemEntityType.directory) {
        if (isCancelled()) return;
        final acquired = await observeCorpusInput(
          native,
          'inventory',
          inputs.root,
          type,
        );
        inputs.add(acquired.observation);
        if (!descend || isCancelled()) return;
        final entries = acquired.entries.toList()
          ..sort((a, b) => comparePlanText(a.path, b.path));
        for (final entry in entries) {
          if (isCancelled()) break;
          await visit(
            repositoryRelativePath(inputs.root, entry.path) as String,
            admittedType: entry.type,
          );
        }
      } else if (type == FileSystemEntityType.file) {
        if (sourceLanguage(relative) != null) {
          if (isCancelled()) return;
          final acquired = await observeCorpusInput(
            native,
            'source',
            inputs.root,
            type,
          );
          inputs.add(acquired.observation);
          files.add(relative);
        } else if (plan.scope.contains(relative)) {
          warnings.add(
            inspectionDiagnostic(
              'UNSUPPORTED_SCOPE_FILE',
              'The explicitly selected file is not a recognized source kind.',
              path: relative,
              severity: 'warning',
            ),
          );
        }
      } else if (type == FileSystemEntityType.notFound) {
        if (isCancelled()) return;
        final acquired = await observeCorpusInput(
          native,
          'resolution',
          inputs.root,
          type,
        );
        inputs.add(acquired.observation);
      } else {
        throw FileSystemException(
          'Selected path is not a regular file.',
          native,
        );
      }
      if (recordCoverage && !isCancelled()) {
        // Completed parents replace their transient child completion prefixes.
        // Cancellation retains already-finished independent siblings.
        completedScopes.removeRange(coverageStart, completedScopes.length);
        completedScopes.add(
          descend && type != FileSystemEntityType.file
              ? (relative == './' ? relative : '$relative/')
              : relative,
        );
      }
    } on Object catch (error) {
      if (recordCoverage) sourceGaps.add(relative);
      unknowns.add(
        inspectionDiagnostic(
          'CORPUS_ENUMERATION_FAILED',
          'Cannot enumerate selected input $relative: $error',
          path: admissionScope ?? publicPhysicalPath(relative),
        ),
      );
    }
  }

  for (final scope in plan.scope) {
    if (isCancelled()) break;
    if (excluded(scope)) continue;
    try {
      final admission = await _admitScope(
        scope,
        plan.exclude,
        inputs,
        unknowns,
        isCancelled,
      );
      if (admission.admitted && !isCancelled()) {
        await visit(
          repositoryPathKind(scope) == RepositoryPathKind.root
              ? './'
              : scope.replaceFirst(RegExp(r'/$'), ''),
          descend: repositoryPathKind(scope) != RepositoryPathKind.exact,
          admittedType: admission.type,
          admissionScope: scope,
        );
      } else {
        if (recordCoverage) sourceGaps.add(scope);
      }
    } on Object catch (error) {
      if (recordCoverage) sourceGaps.add(scope);
      unknowns.add(
        inspectionDiagnostic(
          'CORPUS_ENUMERATION_FAILED',
          'Cannot inspect selected prefix: $error',
          path: scope,
        ),
      );
    }
  }
  return CanonicalCorpus.fromAdmitted(
    files,
    completedScopes: completedScopes,
    sourceGaps: sourceGaps,
  );
}

bool _excludedDirectory(List<String> exclude, String path) => exclude.any(
  (pattern) =>
      repositoryPathKind(pattern) != RepositoryPathKind.exact &&
      repositoryPathMatches(
        pattern,
        repositoryPathKind(path) != RepositoryPathKind.exact ? path : '$path/',
      ),
);

// Inventory each selected prefix before accepting its physical spelling.
// Keep inventory, kind admission and refusal precedence in the same ordered walk
// before advancing, preserving absent-prefix evidence and pruning known directories.
// NFC equality cannot silently substitute a different directory entry. Scope,
// exclusions, recorder, diagnostics and cancellation remain explicit inputs.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, number-of-parameters, maintainability-index
Future<({bool admitted, FileSystemEntityType? type})> _admitScope(
  String scope,
  List<String> exclude,
  ObservedInputs inputs,
  List<Map<String, Object?>> unknowns,
  bool Function() isCancelled,
) async {
  var prefix = inputs.root;
  String? refusal;
  FileSystemEntityType? admittedType;
  for (final segment
      in scope.split('/').where((s) => s.isNotEmpty && s != '.')) {
    if (isCancelled()) return (admitted: false, type: null);
    final headType = await FileSystemEntity.type(prefix, followLinks: false);
    if (admittedType != null) requireCorpusKind(prefix, admittedType, headType);
    if (headType != FileSystemEntityType.directory) {
      // No child was sampled under a first-seen noncontainer. Its kind cannot
      // become an expectation for the different, full requested pathname.
      admittedType = null;
      break;
    }
    if (isCancelled()) return (admitted: false, type: null);
    final acquired = await observeCorpusInput(
      prefix,
      'inventory',
      inputs.root,
      headType,
    );
    inputs.add(acquired.observation);
    final entries = acquired.entries;
    final matches = entries.where(
      (entry) => unicode.nfc(p.basename(entry.path)) == segment,
    );
    if (matches.length > 1 ||
        (matches.isNotEmpty && p.basename(matches.single.path) != segment)) {
      refusal = 'PHYSICAL_PATH_AMBIGUOUS';
      break;
    }
    if (isCancelled()) return (admitted: false, type: null);
    prefix = p.join(prefix, segment);
    final type = await FileSystemEntity.type(prefix, followLinks: false);
    if (type == FileSystemEntityType.directory &&
        _excludedDirectory(
          exclude,
          repositoryRelativePath(inputs.root, prefix) as String,
        )) {
      return (admitted: false, type: null);
    }
    if (type == FileSystemEntityType.link) {
      refusal = 'SOURCE_SYMLINK';
      break;
    }
    if (matches.isNotEmpty) {
      requireCorpusKind(prefix, matches.single.type, type);
    }
    admittedType = type;
    if (type != FileSystemEntityType.notFound && matches.isEmpty) {
      refusal = 'PHYSICAL_PATH_AMBIGUOUS';
      break;
    }
  }
  if (refusal != null) {
    unknowns.add(
      inspectionDiagnostic(
        refusal,
        'Selected scope has an unsafe physical identity.',
        path: scope,
      ),
    );
    return (admitted: false, type: null);
  }
  return (admitted: true, type: admittedType);
}
