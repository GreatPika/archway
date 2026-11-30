import 'dart:collection';

import 'package:path/path.dart' as p;

import '../plan/policy_definition.dart';
import '../plan/repository_path.dart';
import 'input_observation.dart';

/// Frozen lexical paths admitted independently of compiler membership.
final class CanonicalCorpus {
  final List<String> files;
  Map<String, List<String>>? _selections;
  CanonicalCorpus._(this.files);

  /// Trusts Stage A admission; classification remains request-specific.
  factory CanonicalCorpus.fromAdmitted(Set<String> admitted) {
    final files = admitted.toList()..sort(comparePlanText);
    return CanonicalCorpus._(UnmodifiableListView(files));
  }

  List<String> _forAdapter(String adapter) {
    final selections = _selections ??= <String, List<String>>{};
    return selections.putIfAbsent(adapter, () {
      if (files.every((file) => sourceLanguage(file) == adapter)) {
        return files;
      }
      return UnmodifiableListView(
        files.where((file) => sourceLanguage(file) == adapter).toList(),
      );
    });
  }
}

/// Owned by Inspection; adapters receive the complete relevant corpus.
class ProjectRequest {
  final RepositorySelection selection;
  final PlanProject project;
  final List<String> expectedFiles;
  ProjectRequest(this.selection, this.project, CanonicalCorpus corpus)
    : expectedFiles = corpus._forAdapter(project.adapter);
}

/// One compiler-proved positive. Identity never changes after admission;
/// acquisition records only the work actually performed on this same cell.
class SourceCell {
  final String file;
  final String contextId;
  String coverage = 'not_attempted';
  SourceCell(this.file, this.contextId);
}

/// An atomic admission: descriptor and every membership are published together.
/// No compiler object crosses this compiler-neutral evidence boundary.
class ContextAdmission {
  final String contextId;
  final Map<String, Object?> descriptor;
  final List<SourceCell> cells;
  final List<String> nonmembers;
  ContextAdmission(
    this.contextId,
    Map<String, Object?> descriptor,
    List<SourceCell> cells,
    List<String> nonmembers,
  ) : descriptor = Map.unmodifiable({
        for (final entry in descriptor.entries)
          entry.key: entry.value is List<Object?>
              ? List<Object?>.unmodifiable(entry.value as List<Object?>)
              : entry.value,
      }),
      cells = List.unmodifiable(cells),
      nonmembers = List.unmodifiable(nonmembers);
}

/// Frozen factual admission, followed by independently recorded acquisition.
class ProjectEvidence {
  final ProjectRequest request;
  final bool discoveryComplete;
  final List<ContextAdmission> admission;
  late final Map<String, List<SourceCell>> _byFile;
  final List<Map<String, Object?>> facts = [];
  final List<InputObservation> observations;
  final List<Map<String, Object?>> unknowns = [];
  final List<Map<String, Object?>> toolErrors;
  ProjectEvidence(
    this.request,
    List<ContextAdmission> admission,
    this.observations,
    this.toolErrors, {
    required this.discoveryComplete,
  }) : admission = List.unmodifiable(admission) {
    final index = <String, List<SourceCell>>{};
    for (final cell in cells) {
      index.putIfAbsent(cell.file, () => []).add(cell);
    }
    _byFile = Map.unmodifiable({
      for (final entry in index.entries)
        entry.key: List<SourceCell>.unmodifiable(entry.value),
    });
  }

  Iterable<SourceCell> get cells =>
      admission.expand((context) => context.cells);
  Iterable<SourceCell> memberships(String file) =>
      _byFile[file] ?? const <SourceCell>[];
  List<Map<String, Object?>> get contexts =>
      [
        for (final context in admission)
          {'context_id': context.contextId, 'descriptor': context.descriptor},
      ]..sort(
        (a, b) => comparePlanText(
          a['context_id'] as String,
          b['context_id'] as String,
        ),
      );
  String get status {
    if (discoveryComplete &&
        toolErrors.isEmpty &&
        unknowns.isEmpty &&
        cells.every((cell) => cell.coverage == 'complete')) {
      return 'complete';
    }
    if (admission.isNotEmpty || discoveryComplete) return 'partial';
    return 'failed';
  }
}

String? sourceLanguage(String file) {
  final ext = p.extension(file);
  if (ext == '.dart') return 'dart';
  return null;
}
