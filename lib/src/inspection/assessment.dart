import '../plan/plan.dart';
import '../plan/policy_definition.dart';
import '../plan/repository_path.dart';
import 'project_evidence.dart';
import 'report.dart';

/// One pure pre-extraction assignment, then evidence and conflict projection.
/// Late input changes do not erase independently retained facts.
// These phases append to one aggregate: coverage includes conflicted projects,
// while fact admission suppresses only their evidence without reassigning files.
// ignore: weighted-methods-per-class
class InspectionAssessment {
  final files = <Map<String, Object?>>[];
  final projects = <Map<String, Object?>>[];
  final facts = <Map<String, Object?>>[];
  final violations = <Map<String, Object?>>[];
  final unknowns = <Map<String, Object?>>[];

  // Candidate discovery, assignment precedence, and uncertainty form one pass.
  // Splitting their mutable candidates would duplicate assignment state.
  // ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index
  void _assignFiles(
    Plan plan,
    List<String> corpus,
    Map<String, ProjectEvidence> evidence,
  ) {
    for (final file in corpus) {
      final language = sourceLanguage(file);
      final relevant = plan.projects.where((p) => p.adapter == language);
      final candidates = <Map<String, Object?>>[];
      final unresolved = <String>[];
      for (final project in relevant) {
        final result = evidence[project.id];
        if (result == null || !result.discoveryComplete) {
          unresolved.add(project.id);
        }
        for (final membership in result?.memberships(file) ?? <SourceCell>[]) {
          candidates.add({
            'project_id': project.id,
            'context_id': membership.contextId,
          });
        }
      }
      unresolved.sort(comparePlanText);
      candidates.sort((a, b) {
        final project = comparePlanText(
          a['project_id'] as String,
          b['project_id'] as String,
        );
        return project != 0
            ? project
            : comparePlanText(
                a['context_id'] as String,
                b['context_id'] as String,
              );
      });
      final assignment = unresolved.isNotEmpty
          ? 'failed'
          : candidates.isEmpty
          ? 'missing'
          : candidates.length > 1
          ? 'ambiguous'
          : 'assigned';
      files.add({
        'path': file,
        'project_id': assignment == 'assigned'
            ? candidates.single['project_id']
            : null,
        'context_id': assignment == 'assigned'
            ? candidates.single['context_id']
            : null,
        'candidates': List<Map<String, Object?>>.unmodifiable(
          candidates.map(Map<String, Object?>.unmodifiable),
        ),
        'assignment': assignment,
        'analysis': 'not_attempted',
        'discovery_complete': unresolved.isEmpty,
        'unresolved_project_ids': unresolved,
      });
      if (plan.owner(file).ownerId == null) {
        violations.add(
          inspectionDiagnostic(
            'SOURCE_UNOWNED',
            'Source has no declared owner.',
            path: file,
          ),
        );
      }
    }
  }

  /// F consumes the once-decided D rows. Contradictions only downgrade them;
  /// progress never discovers candidates or promotes an assignment.
  void projectEvidence(
    Plan plan,
    Map<String, ProjectEvidence> evidence,
    Set<String> conflictedProjects,
  ) {
    final coverage = <String, ({int files, int analyzedFiles})>{};
    for (final row in files) {
      final file = row['path'] as String;
      final unresolved = (row['unresolved_project_ids'] as List<String>)
          .toSet();
      for (final project in plan.projects) {
        if (project.adapter == sourceLanguage(file) &&
            conflictedProjects.contains(project.id)) {
          unresolved.add(project.id);
        }
      }
      row['unresolved_project_ids'] = unresolved.toList()
        ..sort(comparePlanText);
      if (unresolved.isNotEmpty) {
        row['assignment'] = 'failed';
        row['discovery_complete'] = false;
        row['project_id'] = null;
        row['context_id'] = null;
      }
      final analyses = [
        for (final result in evidence.values)
          for (final cell in result.memberships(file)) cell.coverage,
      ];
      final attempted = analyses.where((s) => s != 'not_attempted').toList();
      row['analysis'] = attempted.isEmpty
          ? 'not_attempted'
          : row['assignment'] == 'assigned'
          ? attempted.single
          : attempted.any((s) => s == 'complete' || s == 'partial')
          ? 'partial'
          : 'failed';
      final analyzed =
          row['analysis'] == 'complete' || row['analysis'] == 'partial';
      String? previousProjectId;
      for (final candidate in row['candidates'] as List<Map<String, Object?>>) {
        final projectId = candidate['project_id'] as String;
        if (projectId == previousProjectId) continue;
        previousProjectId = projectId;
        final current = coverage[projectId] ?? (files: 0, analyzedFiles: 0);
        coverage[projectId] = (
          files: current.files + 1,
          analyzedFiles: current.analyzedFiles + (analyzed ? 1 : 0),
        );
      }
      final code = switch (row['assignment']) {
        'missing' => 'ANALYSIS_CONTEXT_MISSING',
        'ambiguous' => 'ANALYSIS_CONTEXT_AMBIGUOUS',
        'failed' => 'ANALYSIS_CONTEXT_DISCOVERY_FAILED',
        _ => null,
      };
      if (code != null) {
        unknowns.add(
          inspectionDiagnostic(
            code,
            'Source assignment is ${row['assignment']}.',
            path: file,
          ),
        );
      }
    }
    final ordered = plan.projects.toList()
      ..sort((a, b) => comparePlanText(a.id, b.id));
    for (final project in ordered) {
      final acquired = evidence[project.id];
      final conflict = conflictedProjects.contains(project.id);
      _recordProjectCoverage(
        project,
        acquired,
        conflict,
        coverage[project.id] ?? (files: 0, analyzedFiles: 0),
      );
      if (acquired != null && !conflict) {
        _admitProjectFacts(plan, project.id, acquired);
      }
    }
  }

  void _recordProjectCoverage(
    PlanProject project,
    ProjectEvidence? result,
    bool conflict,
    ({int files, int analyzedFiles}) coverage,
  ) {
    final status = conflict ? 'partial' : result?.status ?? 'failed';
    projects.add({
      'project_id': project.id,
      'adapter': project.adapter,
      'status': status,
      'contexts': result?.contexts ?? [],
      'files': coverage.files,
      'analyzed_files': coverage.analyzedFiles,
    });
  }

  void _admitProjectFacts(Plan plan, String projectId, ProjectEvidence result) {
    for (final raw in result.facts) {
      final edge = <String, Object?>{
        'project_id': projectId,
        'context_id': raw['context_id'],
        for (final key in [
          'source',
          'source_range',
          'kind',
          'specifier',
          'type_only',
          'resolution',
        ])
          key: raw[key],
      };
      facts.add(edge);
      final violation = _boundary(plan, edge);
      if (violation != null) violations.add(violation);
    }
  }
}

InspectionAssessment assignEvidence(
  Plan plan,
  List<String> corpus,
  Map<String, ProjectEvidence> evidence,
) {
  final result = InspectionAssessment();
  result._assignFiles(plan, corpus, evidence);
  return result;
}

// Local-target precedence selects one diagnostic; Plan owns denial provenance.
// Keeping these branches together prevents independent boundary decisions.
// ignore: halstead-volume, cyclomatic-complexity
Map<String, Object?>? _boundary(Plan plan, Map<String, Object?> edge) {
  final target = edge['resolution'] as Map<String, Object?>;
  if (target['kind'] != 'local') return null;
  final source = edge['source'] as String;
  final path = target['path'] as String?;
  final pair = path == null ? null : plan.localPathPermission(source, path);
  final ownership = pair?.target.ownership ?? 'outside_scope';
  String? code, pointer;
  if (ownership != 'owned') {
    code = switch (ownership) {
      'excluded' => 'LOCAL_TARGET_EXCLUDED',
      'outside_scope' => 'LOCAL_TARGET_OUTSIDE_SCOPE',
      _ => 'LOCAL_TARGET_UNOWNED',
    };
  } else if (pair?.decision case final decision?
      when decision.decision == 'denied') {
    code = switch (decision.reason) {
      'target_not_public' => 'TARGET_NOT_PUBLIC',
      'layer_not_allowed' => 'LAYER_DEPENDENCY_NOT_ALLOWED',
      _ => 'DEPENDENCY_NOT_ALLOWED',
    };
    pointer = decision.rulePointer;
  }
  return code == null
      ? null
      : inspectionDiagnostic(
          code,
          'Local dependency violates the declared boundary.',
          path: source,
          project: edge['project_id'] as String,
          range: edge['source_range'],
          pointer: pointer,
        );
}
