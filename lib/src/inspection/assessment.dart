import '../plan/plan.dart';
import '../plan/policy_definition.dart';
import '../plan/repository_path.dart';
import 'project_evidence.dart';
import 'report.dart';

typedef _FileCandidate = ({String projectId, String contextId});

enum _Assignment { assigned, missing, ambiguous, failed }

class _FileAssessment {
  _FileAssessment(
    this.ownership,
    this.candidates,
    this.assignment,
    this.unresolved,
  );

  // One D row combines positive candidates with discovery gaps before applying
  // assignment precedence. Its sorted candidate list is transferred once.
  // ignore: halstead-volume, cyclomatic-complexity
  factory _FileAssessment.discover(
    Plan plan,
    String file,
    Map<String, ProjectEvidence> evidence,
  ) {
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
      return project != 0 ? project : comparePlanText(a.contextId, b.contextId);
    });
    final assignment = unresolved.isNotEmpty
        ? _Assignment.failed
        : candidates.isEmpty
        ? _Assignment.missing
        : candidates.length > 1
        ? _Assignment.ambiguous
        : _Assignment.assigned;
    return _FileAssessment(
      plan.owner(file),
      candidates,
      assignment,
      unresolved,
    );
  }

  final Ownership ownership;
  String get path => ownership.path;
  // D sorts and transfers the only backing list; later phases only iterate.
  final Iterable<_FileCandidate> candidates;
  _Assignment assignment;
  List<String> unresolved;
  WorkCoverage analysis = WorkCoverage.notAttempted;

  bool projectCoverage(
    Plan plan,
    Map<String, ProjectEvidence> evidence,
    Set<String> conflictedProjects,
    Map<SourceCell, WorkCoverage> groupCoverage,
  ) {
    _applyDiscoveryConflicts(plan, conflictedProjects);
    final acquiredCoverage = _workCoverage(
      evidence.values
          .expand((result) => result.memberships(path))
          .map((cell) => groupCoverage[cell] ?? cell.coverage),
    );
    analysis =
        acquiredCoverage == WorkCoverage.complete &&
            assignment != _Assignment.assigned
        ? WorkCoverage.partial
        : acquiredCoverage;
    return analysis == WorkCoverage.complete ||
        analysis == WorkCoverage.partial;
  }

  void _applyDiscoveryConflicts(Plan plan, Set<String> conflictedProjects) {
    final unresolvedProjects = unresolved.toSet();
    if (conflictedProjects.isNotEmpty && plan.projects.isNotEmpty) {
      final language = sourceLanguage(path);
      for (final project in plan.projects) {
        if (project.adapter == language &&
            conflictedProjects.contains(project.id)) {
          unresolvedProjects.add(project.id);
        }
      }
    }
    unresolved = unresolvedProjects.toList()..sort(comparePlanText);
    if (unresolvedProjects.isNotEmpty) assignment = _Assignment.failed;
  }

  Map<String, Object?>? assignmentDiagnostic() {
    final code = switch (assignment) {
      _Assignment.missing => 'ANALYSIS_CONTEXT_MISSING',
      _Assignment.ambiguous => 'ANALYSIS_CONTEXT_AMBIGUOUS',
      _Assignment.failed => 'ANALYSIS_CONTEXT_DISCOVERY_FAILED',
      _Assignment.assigned => null,
    };
    return code == null
        ? null
        : inspectionDiagnostic(
            code,
            'Source assignment is ${assignment.name}.',
            path: path,
          );
  }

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
// Frozen assignment, coverage/conflict projection and final evidence admission
// share these ordered rows. The named ownership join reuses that primary state
// until appendFilesTo publishes and clears it as one terminal handoff.
// The required and occurrence consumers share the same admitted project state.
// ignore: weighted-methods-per-class, response-for-class, number-of-methods, coupling-between-object-classes
class InspectionAssessment {
  final _files = <String, _FileAssessment>{};

  Iterable<Map<String, Object?>> get files =>
      _files.values.map((row) => row.toWire());

  // Publish at the terminal handoff, then release the private rows before G.
  void appendFilesTo(List<Map<String, Object?>> destination) {
    destination.addAll(files);
    _files.clear();
  }

  final projects = <Map<String, Object?>>[];
  final facts = <Map<String, Object?>>[];
  final violations = <Map<String, Object?>>[];
  final unknowns = <Map<String, Object?>>[];

  void _assignFiles(
    Plan plan,
    List<String> corpus,
    Map<String, ProjectEvidence> evidence,
  ) {
    for (final file in corpus) {
      final row = _FileAssessment.discover(plan, file, evidence);
      _files[file] = row;
      if (row.ownership.ownerId == null) {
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
  // Source and declaration evidence share this same raw-conflict admission gate.
  // ignore: halstead-volume
  int projectEvidence(
    Plan plan,
    Map<String, ProjectEvidence> evidence,
    Set<String> conflictedProjects,
  ) {
    // Repeated evidence is consumed after raw dissent and before the independent
    // recheck. These projections remain local to this terminal assessment.
    final rolePartial = _admitManifestRoles(plan, evidence, conflictedProjects);
    final repeated = _reconcileRepeatedEvidence(evidence, conflictedProjects);
    final coverage = _projectFileCoverage(
      plan,
      evidence,
      conflictedProjects,
      repeated.groupCoverage,
    );
    final ordered = plan.projects.toList()
      ..sort((a, b) => comparePlanText(a.id, b.id));
    for (final project in ordered) {
      final acquired = evidence[project.id];
      final conflict = conflictedProjects.contains(project.id);
      _recordProjectCoverage(
        project,
        acquired,
        conflict ||
            repeated.partialProjects.contains(project.id) ||
            rolePartial.contains(project.id),
        coverage.projects[project.id] ?? (files: 0, analyzedFiles: 0),
      );
      if (acquired != null && !conflict) {
        _admitDeclarations(plan, project.id, acquired.declarations);
        _admitRequiredDeclarations(plan, project.id, acquired.declarations);
        _admitProjectFacts(
          plan,
          project.id,
          acquired.facts.where((fact) => !repeated.withheld.contains(fact)),
        );
      }
    }
    return coverage.analyzedFiles;
  }

  ({
    Map<SourceCell, WorkCoverage> groupCoverage,
    Set<DirectDependencyFact> withheld,
    Set<String> partialProjects,
  })
  _reconcileRepeatedEvidence(
    Map<String, ProjectEvidence> evidence,
    Set<String> conflictedProjects,
  ) {
    final groupCoverage = <SourceCell, WorkCoverage>{};
    final withheld = Set<DirectDependencyFact>.identity();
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
    return (
      groupCoverage: groupCoverage,
      withheld: withheld,
      partialProjects: partialProjects,
    );
  }

  ({Map<String, ({int files, int analyzedFiles})> projects, int analyzedFiles})
  _projectFileCoverage(
    Plan plan,
    Map<String, ProjectEvidence> evidence,
    Set<String> conflictedProjects,
    Map<SourceCell, WorkCoverage> groupCoverage,
  ) {
    final coverage = <String, ({int files, int analyzedFiles})>{};
    var analyzedFiles = 0;
    for (final row in _files.values) {
      final analyzed = row.projectCoverage(
        plan,
        evidence,
        conflictedProjects,
        groupCoverage,
      );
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
      final diagnostic = row.assignmentDiagnostic();
      if (diagnostic != null) unknowns.add(diagnostic);
    }
    return (projects: coverage, analyzedFiles: analyzedFiles);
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

  // Admit only eligible suppliers after the raw gate. Associate every actual
  // MAIN before publishing dependent uncertainty, so no alias can win by order.
  // Keep supplier association and the complete D-008 table in one terminal gate.
  // ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index
  Set<String> _admitManifestRoles(
    Plan plan,
    Map<String, ProjectEvidence> evidence,
    Set<String> conflictedProjects,
  ) {
    final suppliers =
        <
          ({
            String project,
            PackageDependencyBinding binding,
            String? canonical,
            bool admitted,
          })
        >[];
    final roles = <String, Set<String>>{};
    for (final project in evidence.entries) {
      if (conflictedProjects.contains(project.key)) continue;
      for (final binding in plan.manifestBindings(project.key)) {
        final role = binding.owner;
        if (role == null) continue;
        final manifest = project.value.declarations[binding.root]?.mainManifest;
        final canonical = manifest?.canonical;
        final physical = manifest?.path;
        final prefix = binding.root == './' ? '' : binding.root;
        final lexical = plan.owner('${prefix}pubspec.yaml').ownerId;
        final owner = physical == null ? null : plan.owner(physical);
        final admitted =
            owner != null &&
            (lexical != null
                ? owner.ownerId == lexical
                : owner.ownerId == null || owner.ownerId == binding.owner);
        suppliers.add((
          project: project.key,
          binding: binding,
          canonical: canonical,
          admitted: admitted,
        ));
        if (canonical != null) {
          roles.putIfAbsent(canonical, () => {}).add(role);
        }
      }
    }
    final partial = <String>{};
    for (final supplier in suppliers) {
      if (!supplier.binding.requiresRole ||
          (supplier.admitted &&
              (roles[supplier.canonical]?.length ?? 0) <= 1)) {
        continue;
      }
      partial.add(supplier.project);
      // Native failure already carries its attributed issue.
      if (supplier.canonical == null) {
        continue;
      }
      final binding = supplier.binding;
      final prefix = binding.root == './' ? '' : binding.root;
      unknowns.add(
        inspectionDiagnostic(
          'PACKAGE_DEPENDENCY_ANALYSIS_FAILED',
          'Manifest role at ${binding.root} has unavailable or ambiguous physical owner evidence.',
          project: supplier.project,
          path: '${prefix}pubspec.yaml',
          pointer: binding.pointer,
        ),
      );
    }
    return partial;
  }

  void _admitDeclarations(
    Plan plan,
    String project,
    PackageDeclarationIndex index,
  ) {
    for (final root in index.entries) {
      for (final collection in root.value.collections.entries) {
        for (final name in collection.value.names.entries) {
          final decision = plan.declarationPermission(
            project,
            root.key,
            collection.key,
            name.key,
          );
          if (decision.decision == 'allowed') continue;
          final destination = decision.decision == 'denied'
              ? violations
              : unknowns;
          for (final occurrence in name.value) {
            destination.add(
              inspectionDiagnostic(
                decision.decision == 'denied'
                    ? decision.reason == 'declaration_wrong_root'
                          ? 'PACKAGE_DEPENDENCY_WRONG_ROOT'
                          : 'PACKAGE_DEPENDENCY_NOT_ALLOWED'
                    : 'PACKAGE_DEPENDENCY_ANALYSIS_FAILED',
                'Dependency ${name.key} in ${collection.key} at ${root.key} is ${decision.decision}.',
                project: project,
                path: occurrence.path,
                pointer: decision.rulePointer,
              ),
            );
          }
        }
      }
    }
  }

  void _admitRequiredDeclarations(
    Plan plan,
    String project,
    PackageDeclarationIndex index,
  ) {
    for (final selection in plan.requiredDependencies(project)) {
      final collection =
          index[selection.root]?.collections[selection.collection];
      for (final name in selection.names.keys) {
        final decision = plan.requiredDeclarationPermission(
          project,
          selection.root,
          selection.collection,
          name,
          present: collection?.names.containsKey(name) ?? false,
          namesComplete: collection?.mainNamesComplete ?? false,
        );
        if (decision.decision != 'denied') continue;
        final prefix = selection.root == './' ? '' : selection.root;
        violations.add(
          inspectionDiagnostic(
            'PACKAGE_DEPENDENCY_REQUIRED_MISSING',
            'Dependency $name in ${selection.collection} at ${selection.root} is required but missing.',
            project: project,
            path: '${prefix}pubspec.yaml',
            pointer: decision.rulePointer,
          ),
        );
      }
    }
  }

  void _admitProjectFacts(
    Plan plan,
    String projectId,
    Iterable<DirectDependencyFact> surviving,
  ) {
    for (final fact in surviving) {
      final range = directRangeWire(fact.source, fact.span);
      facts.add({
        'project_id': projectId,
        'context_id': fact.contextId,
        'source': fact.source,
        'source_range': range,
        'kind': fact.kind.wireName,
        'specifier': fact.specifier,
        'type_only': fact.typeOnly,
        'resolution': _targetWire(fact.target),
      });
      final violation = fact.target is DirectNamedTarget
          ? _namedBoundary(plan, projectId, fact, range)
          : _boundary(plan, projectId, fact, range);
      if (violation != null) violations.add(violation);
    }
  }

  Map<String, Object?>? _namedBoundary(
    Plan plan,
    String projectId,
    DirectDependencyFact fact,
    Map<String, Object?> range,
  ) {
    if (!plan.hasNonlocalConstraints) return null;
    final target = fact.target as DirectNamedTarget;
    // Acquired sources reuse their corpus row. Preserve ownership semantics for
    // extra facts supplied directly through the compiler-neutral evidence seam.
    final ownership = _files[fact.source]?.ownership ?? plan.owner(fact.source);
    final module = ownership.ownerId;
    if (module == null) return null;
    final decision = plan.nonlocalUse(module, target.dependencyKey);
    final foreignOwner = decision.reason == 'external_owned_by_other';
    return decision.decision == 'denied'
        ? inspectionDiagnostic(
            foreignOwner
                ? 'EXTERNAL_DEPENDENCY_OWNED_BY_OTHER'
                : 'EXTERNAL_DEPENDENCY_NOT_ALLOWED',
            foreignOwner
                ? 'External dependency ${target.dependencyKey} is assigned to another module by ${decision.rulePointer}.'
                : 'External dependency ${target.dependencyKey} is not allowed by ${decision.rulePointer}.',
            path: fact.source,
            project: projectId,
            range: range,
            pointer: decision.rulePointer,
          )
        : null;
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
// Keeping these branches together preserves the ordered local-target, graph
// and public-file precedence while dispatching named facts to their own branch.
// ignore: cyclomatic-complexity, halstead-volume
Map<String, Object?>? _boundary(
  Plan plan,
  String projectId,
  DirectDependencyFact fact,
  Map<String, Object?> range,
) {
  final target = fact.target;
  if (target is! DirectLocalTarget) return null;
  final source = fact.source;
  final path = target.path;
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
          project: projectId,
          range: range,
          pointer: pointer,
        );
}

// Terminal repeated-cell reconciliation stays at the existing fact/policy owner.
// Facts are original append references, not another raw-evidence authority.
({WorkCoverage coverage, bool disagreement, Set<DirectDependencyFact> withheld})
_reconcile(List<SourceCell> group) {
  final withheld = Set<DirectDependencyFact>.identity();
  final collected = _collectRepeatedOperands(group, withheld);
  var disagreement = collected.disagreement;
  for (final operands in collected.slots.values) {
    // Evaluate every slot even after an earlier contradiction.
    if (_reconcileSlot(operands, withheld)) disagreement = true;
  }
  return (
    coverage: disagreement
        ? WorkCoverage.partial
        : _workCoverage(group.map((cell) => cell.coverage)),
    disagreement: disagreement,
    withheld: withheld,
  );
}

({Map<(int, int), List<DartOperand>> slots, bool disagreement})
_collectRepeatedOperands(
  List<SourceCell> group,
  Set<DirectDependencyFact> withheld,
) {
  final slots = <(int, int), List<DartOperand>>{};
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
  return (slots: slots, disagreement: disagreement);
}

bool _reconcileSlot(
  List<DartOperand> operands,
  Set<DirectDependencyFact> withheld,
) {
  final endpoints = <Object>{};
  for (final operand in operands) {
    final endpoint = _endpoint(operand.fact.target);
    if (endpoint != null) endpoints.add(endpoint);
  }
  if (endpoints.length > 1 ||
      operands.map((o) => _shape(o.fact)).toSet().length > 1) {
    return true;
  }
  final unique = <Object>{};
  for (final operand in operands) {
    if (endpoints.isNotEmpty && operand.fact.target is DirectUnresolvedTarget) {
      continue;
    }
    if (unique.add(_wire(operand.fact))) withheld.remove(operand.fact);
  }
  return false;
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

Object? _endpoint(DirectTarget target) => switch (target) {
  DirectLocalTarget() => ('local', target.canonicalFileUri, target.path),
  DirectNamedTarget() => (target.kind, target.identity, target.dependencyKey),
  DirectUnresolvedTarget() => null,
};

// Span path always equals source. The span record compares all four coordinates.
Object _shape(DirectDependencyFact fact) =>
    (fact.source, fact.span, fact.kind, fact.specifier, fact.typeOnly);

Object _wire(DirectDependencyFact fact) => (
  fact.contextId,
  _shape(fact),
  switch (fact.target) {
    final DirectLocalTarget target => (
      'local',
      target.canonicalFileUri,
      target.path,
      target.viaPath,
    ),
    final DirectNamedTarget target => (target.kind, target.identity),
    DirectUnresolvedTarget() => 'unresolved',
  },
);

Map<String, Object?> _targetWire(DirectTarget target) => switch (target) {
  DirectLocalTarget() => {
    'kind': 'local',
    'path': target.path,
    'canonical_file_uri': target.canonicalFileUri,
    'via_path': target.viaPath,
  },
  DirectNamedTarget() => {
    'kind': target.kind.name,
    'identity': target.identity,
  },
  DirectUnresolvedTarget() => {'kind': 'unresolved'},
};
