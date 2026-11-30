import '../plan/plan.dart';
import '../plan/policy_definition.dart';
import '../plan/repository_path.dart';
import 'project_evidence.dart';
import 'report.dart';

typedef _FileCandidate = ({String projectId, String contextId});

enum _Assignment { assigned, missing, ambiguous, failed }

class _FileAssessment {
  _FileAssessment(this.path, this.candidates, this.assignment, this.unresolved);

  final String path;
  // D sorts and transfers the only backing list; later phases only iterate.
  final Iterable<_FileCandidate> candidates;
  _Assignment assignment;
  List<String> unresolved;
  WorkCoverage analysis = WorkCoverage.notAttempted;

  Map<String, Object?> toWire() {
    final selected = assignment == _Assignment.assigned
        ? candidates.first
        : null;
    return {
      'path': path,
      'project_id': selected?.projectId,
      'context_id': selected?.contextId,
      'candidates': List<Map<String, Object?>>.unmodifiable(
        candidates.map(
          (pair) => Map<String, Object?>.unmodifiable({
            'project_id': pair.projectId,
            'context_id': pair.contextId,
          }),
        ),
      ),
      'assignment': assignment.name,
      'analysis': switch (analysis) {
        WorkCoverage.notAttempted => 'not_attempted',
        WorkCoverage.failed => 'failed',
        WorkCoverage.partial => 'partial',
        WorkCoverage.complete => 'complete',
      },
      'discovery_complete': unresolved.isEmpty,
      'unresolved_project_ids': unresolved.toList(),
    };
  }
}

/// One pure pre-extraction assignment, then evidence and conflict projection.
/// Late input changes do not erase independently retained facts.
// These phases append to one aggregate: coverage includes conflicted projects,
// while fact admission suppresses only their evidence without reassigning files.
// ignore: weighted-methods-per-class
class InspectionAssessment {
  final _files = <_FileAssessment>[];

  Iterable<Map<String, Object?>> get files => _files.map((row) => row.toWire());

  // Publish at the terminal handoff, then release the private rows before G.
  void appendFilesTo(List<Map<String, Object?>> destination) {
    destination.addAll(files);
    _files.clear();
  }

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
      final candidates = <_FileCandidate>[];
      final unresolved = <String>[];
      for (final project in relevant) {
        final result = evidence[project.id];
        if (result == null || !result.discoveryComplete) {
          unresolved.add(project.id);
        }
        for (final contextId in result?.candidates(file) ?? <String>[]) {
          candidates.add((projectId: project.id, contextId: contextId));
        }
      }
      unresolved.sort(comparePlanText);
      candidates.sort((a, b) {
        final project = comparePlanText(a.projectId, b.projectId);
        return project != 0
            ? project
            : comparePlanText(a.contextId, b.contextId);
      });
      final assignment = unresolved.isNotEmpty
          ? _Assignment.failed
          : candidates.isEmpty
          ? _Assignment.missing
          : candidates.length > 1
          ? _Assignment.ambiguous
          : _Assignment.assigned;
      _files.add(_FileAssessment(file, candidates, assignment, unresolved));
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
  int projectEvidence(
    Plan plan,
    Map<String, ProjectEvidence> evidence,
    Set<String> conflictedProjects,
  ) {
    // These invocation-local projections are consumed here, after raw dissent,
    // and never transferred to the independent recheck or Report.
    final groupCoverage = <SourceCell, WorkCoverage>{};
    final withheld = <Map<String, Object?>>{};
    final partialProjects = <String>{};
    for (final entry in evidence.entries) {
      for (final group in entry.value.takeRepeatedGroups()) {
        if (conflictedProjects.contains(entry.key)) {
          for (final cell in group) {
            cell.takeOperands();
          }
          continue;
        }
        final verdict = _reconcile(group);
        withheld.addAll(verdict.withheld);
        for (final cell in group) {
          groupCoverage[cell] = verdict.coverage;
        }
        if (verdict.coverage != WorkCoverage.complete) {
          partialProjects.add(entry.key);
        }
        if (verdict.disagreement) {
          unknowns.add(
            inspectionDiagnostic(
              'DART_ANALYSIS_FAILED',
              'Dart context ${group.first.contextId} has inconsistent repeated evidence.',
              project: entry.key,
              path: group.first.file,
            ),
          );
        }
      }
    }
    final coverage = <String, ({int files, int analyzedFiles})>{};
    var analyzedFiles = 0;
    final hasRawAdditions =
        conflictedProjects.isNotEmpty && plan.projects.isNotEmpty;
    for (final row in _files) {
      final file = row.path;
      final unresolved = row.unresolved.toSet();
      if (hasRawAdditions) {
        final language = sourceLanguage(file);
        for (final project in plan.projects) {
          if (project.adapter == language &&
              conflictedProjects.contains(project.id)) {
            unresolved.add(project.id);
          }
        }
      }
      row.unresolved = unresolved.toList()..sort(comparePlanText);
      if (unresolved.isNotEmpty) row.assignment = _Assignment.failed;
      final analysis = _workCoverage(
        evidence.values
            .expand((result) => result.memberships(file))
            .map((cell) => groupCoverage[cell] ?? cell.coverage),
      );
      row.analysis =
          analysis == WorkCoverage.complete &&
              row.assignment != _Assignment.assigned
          ? WorkCoverage.partial
          : analysis;
      final analyzed =
          row.analysis == WorkCoverage.complete ||
          row.analysis == WorkCoverage.partial;
      if (analyzed) analyzedFiles++;
      String? previousProjectId;
      for (final candidate in row.candidates) {
        final projectId = candidate.projectId;
        if (projectId == previousProjectId) continue;
        previousProjectId = projectId;
        final current = coverage[projectId] ?? (files: 0, analyzedFiles: 0);
        coverage[projectId] = (
          files: current.files + 1,
          analyzedFiles: current.analyzedFiles + (analyzed ? 1 : 0),
        );
      }
      final code = switch (row.assignment) {
        _Assignment.missing => 'ANALYSIS_CONTEXT_MISSING',
        _Assignment.ambiguous => 'ANALYSIS_CONTEXT_AMBIGUOUS',
        _Assignment.failed => 'ANALYSIS_CONTEXT_DISCOVERY_FAILED',
        _Assignment.assigned => null,
      };
      if (code != null) {
        unknowns.add(
          inspectionDiagnostic(
            code,
            'Source assignment is ${row.assignment.name}.',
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
        conflict || partialProjects.contains(project.id),
        coverage[project.id] ?? (files: 0, analyzedFiles: 0),
      );
      if (acquired != null && !conflict) {
        _admitProjectFacts(
          plan,
          project.id,
          acquired.facts.where((raw) => !withheld.contains(raw)),
        );
      }
    }
    return analyzedFiles;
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

  void _admitProjectFacts(
    Plan plan,
    String projectId,
    Iterable<Map<String, Object?>> surviving,
  ) {
    for (final raw in surviving) {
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

// Terminal repeated-cell reconciliation stays at the existing fact/policy owner.
// Facts are original append references, not another raw-evidence authority.
({WorkCoverage coverage, bool disagreement, Set<Map<String, Object?>> withheld})
_reconcile(List<SourceCell> group) {
  final slots = <(int, int), List<DartOperand>>{};
  final withheld = <Map<String, Object?>>{};
  Set<Object>? completeInventory;
  var disagreement = false;
  for (final cell in group) {
    final inventory = <Object>{};
    for (final operand in cell.takeOperands()) {
      if (cell.coverage == WorkCoverage.complete) {
        inventory.add((operand.locus, operand.ordinal, _wire(operand.fact)));
      }
      slots
          .putIfAbsent((operand.locus, operand.ordinal), () => [])
          .add(operand);
      withheld.add(operand.fact);
    }
    if (cell.coverage == WorkCoverage.complete) {
      final first = completeInventory;
      if (first == null) {
        completeInventory = inventory;
      } else if (first.length != inventory.length ||
          !first.containsAll(inventory)) {
        disagreement = true;
      }
    }
  }
  for (final operands in slots.values) {
    final endpoints = <Object>{};
    for (final operand in operands) {
      final resolution = operand.fact['resolution'] as Map<String, Object?>;
      if (resolution['kind'] != 'unresolved') {
        endpoints.add(_endpoint(resolution));
      }
    }
    if (endpoints.length > 1 ||
        operands.map((o) => _shape(o.fact)).toSet().length > 1) {
      disagreement = true;
      continue;
    }
    final unique = <Object>{};
    for (final operand in operands) {
      if (endpoints.isNotEmpty &&
          (operand.fact['resolution'] as Map<String, Object?>)['kind'] ==
              'unresolved') {
        continue;
      }
      if (unique.add(_wire(operand.fact))) withheld.remove(operand.fact);
    }
  }
  return (
    coverage: disagreement
        ? WorkCoverage.partial
        : _workCoverage(group.map((cell) => cell.coverage)),
    disagreement: disagreement,
    withheld: withheld,
  );
}

WorkCoverage _workCoverage(Iterable<WorkCoverage> states) {
  var attempted = false;
  var allComplete = true;
  var useful = false;
  for (final state in states) {
    final complete = state == WorkCoverage.complete;
    attempted = attempted || state != WorkCoverage.notAttempted;
    allComplete = allComplete && complete;
    useful = useful || complete || state == WorkCoverage.partial;
  }
  if (!attempted) return WorkCoverage.notAttempted;
  if (allComplete) return WorkCoverage.complete;
  return useful ? WorkCoverage.partial : WorkCoverage.failed;
}

Object _endpoint(Map<String, Object?> target) => target['kind'] == 'local'
    ? (target['kind'], target['canonical_file_uri'], target['path'])
    : (target['kind'], target['identity']);

Object _shape(Map<String, Object?> fact) {
  final range = fact['source_range'] as Map<String, Object?>;
  final start = range['start'] as Map<String, Object?>;
  final end = range['end'] as Map<String, Object?>;
  return (
    fact['source'],
    range['path'],
    start['line'],
    start['column'],
    end['line'],
    end['column'],
    fact['kind'],
    fact['specifier'],
    fact['type_only'],
  );
}

Object _wire(Map<String, Object?> fact) {
  final target = fact['resolution'] as Map<String, Object?>;
  return (
    fact['context_id'],
    _shape(fact),
    target['kind'],
    target['canonical_file_uri'],
    target['path'],
    target['via_path'],
    target['identity'],
  );
}
