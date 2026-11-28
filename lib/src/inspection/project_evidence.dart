import 'package:path/path.dart' as p;

import '../plan/policy_definition.dart';
import 'input_observation.dart';

/// Owned by Inspection; adapters receive the complete relevant corpus.
class ProjectRequest {
  final String requestId;
  final RepositorySelection selection;
  final PlanProject project;
  final List<String> expectedFiles;
  ProjectRequest(
    this.requestId,
    this.selection,
    this.project,
    List<String> expectedFiles,
  ) : expectedFiles = List.unmodifiable(expectedFiles);
}

/// Validated factual evidence, never policy decisions or a CLI envelope.
class ProjectEvidence {
  final ProjectRequest request;
  final String status;
  final List<Map<String, Object?>> contexts;
  final Map<String, Map<String, Object?>> files;
  final List<Map<String, Object?>> facts;
  final List<InputObservation> observations;
  final List<Map<String, Object?>> unknowns;
  final List<Map<String, Object?>> toolErrors;
  ProjectEvidence(
    this.request,
    this.status,
    this.contexts,
    this.files,
    this.facts,
    List<InputObservation> observations,
    this.unknowns,
    this.toolErrors,
  ) : observations = List.unmodifiable(observations);
  bool get discoveryComplete =>
      toolErrors.isEmpty &&
      files.values.every((f) => f['membership'] != 'unknown');
  List<Map<String, Object?>> memberships(String file) {
    final row = files[file];
    if (row == null || row['membership'] != 'member') return [];
    final associations = row['contexts'];
    return associations is List<Object?>
        ? associations.cast<Map<String, Object?>>()
        : [
            {'context_id': contextId, 'coverage': row['coverage']},
          ];
  }

  String get contextId => contexts.single['context_id'] as String;
}

String? sourceLanguage(String file) {
  final ext = p.extension(file);
  if (ext == '.dart') return 'dart';
  return null;
}
