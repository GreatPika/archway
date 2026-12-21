import '../plan/plan.dart';
import '../plan/policy_definition.dart';
import 'input_observation.dart';
import 'membership.dart';
import 'project_evidence.dart';
import 'report.dart';
import 'source_coverage.dart';

/// Exact assertion result references its original row and sole acquired proof.
class RequiredFileFact {
  final RequiredFileObligation rule;
  final PlacementAddressResult address;
  final bool? active;
  final PackageDeclarationRoot? nameSource;
  final StructuralProofFailure? conditionFailure;
  const RequiredFileFact(
    this.rule,
    this.address,
    this.active, {
    this.nameSource,
    this.conditionFailure,
  });
}

// Native MAIN facts already contain adapter-owned name validity and identity.
// Neither registration spelling nor a failed document supplies a guessed name.
// ignore: number-of-parameters
List<RequiredFileFact> prepareRequiredFiles(
  Plan plan,
  Map<String, ProjectEvidence> evidence,
  Set<String> conflictedProjects,
  PackageMembershipEvidence? relation,
  List<String> conflictedPaths,
) {
  final rendered =
      <
        (PackageDependencyBinding, StructuralPathTemplate),
        PlacementAddressResult
      >{};
  return qualifyRequiredFiles([
    for (final rule in plan.structure.requiredFiles)
      RequiredFileFact(
        rule,
        _requiredAddress(
          rule,
          evidence,
          conflictedProjects,
          conflictedPaths,
          rendered,
        ),
        true,
        nameSource: rule.template?.needsName == true
            ? evidence[rule.project.id]?.declarations[rule.binding.root]
            : null,
      ),
  ], relation);
}

/// One package lookup serves all conditions without per-rule scans of C/roots.
List<RequiredFileFact> qualifyRequiredFiles(
  List<RequiredFileFact> required,
  PackageMembershipEvidence? relation,
) {
  final packages = {
    for (final package in relation?.packages ?? <PackageMembershipFact>[])
      (package.profile, package.binding): package,
  };
  final qualified = <RequiredFileFact>[];
  for (final fact in required) {
    final condition = fact.rule.condition;
    final package = packages[(condition?.profile, fact.rule.binding)];
    final active = condition == null
        ? true
        : package?.hasCurrentOwner(condition.owner);
    qualified.add(
      RequiredFileFact(
        fact.rule,
        fact.address,
        active,
        nameSource: fact.nameSource,
        conditionFailure: active == null
            ? _requiredConditionFailure(fact, package)
            : null,
      ),
    );
  }
  return qualified;
}

StructuralProofFailure _requiredConditionFailure(
  RequiredFileFact fact,
  PackageMembershipFact? package,
) {
  final failure = package?.failure;
  return StructuralProofFailure(
    failure.explain(
      'Owner condition ${fact.rule.condition?.owner} in ${fact.rule.binding.root} is unproved.',
    ),
    failure?.recoveryHint ?? 'Restore complete selected membership for this owner condition, then rerun check.',
  );
}

// The owning project's source-domain predicate is a facet of this same
// physically proved exact target, alongside presence, owner and public checks.
// A separate coordinator would split that proof without a separate authority.
// ignore: coupling-between-object-classes
final class RequiredFileAssessment {
  final Ownership? Function(String) _currentOwnership;
  final bool Function(String) _containsSource;
  final List<Map<String, Object?>> _violations;
  final List<Map<String, Object?>> _unknowns;

  RequiredFileAssessment(
    this._currentOwnership,
    this._containsSource,
    this._violations,
    this._unknowns,
  );

  // Policy, exact facts, source completion and both ledger qualifications are
  // separate authorities. The transient owner map shares work across row pointers.
  // ignore: number-of-parameters
  void assess(
    Plan plan,
    List<RequiredFileFact> required,
    Map<String, InputObservation> proofs,
    List<String> conflictedPaths,
    CanonicalCorpus corpus,
    Set<String> conflictedProjects, {
    Map<String, InputRefusal> refusals = const {},
  }) {
    final owners = <String, Ownership>{};
    final corpusComplete = _requiredCorpusCoverage(
      plan,
      corpus,
      conflictedPaths,
    );
    for (final fact in required) {
      if (fact.active == false) continue;
      final path = fact.address.value;
      final addressFailure = _requiredAddressFailure(
        fact,
        conflictedPaths,
        conflictedProjects,
      );
      if (addressFailure != null) {
        _requiredFinding(
          fact,
          addressFailure.code,
          path,
          failure: addressFailure.failure,
        );
        continue;
      }
      final presenceFailure = _requiredPresenceFailure(
        plan,
        fact,
        proofs[path],
        refusals[path],
      );
      if (presenceFailure != null) {
        _requiredFinding(
          fact,
          presenceFailure.code,
          path,
          failure: presenceFailure.failure,
        );
        continue;
      }
      _assessRequiredFacets(plan, fact, owners, corpusComplete);
    }
  }

  // Physical regularity precedes optional facets. C reuses its sole ownership
  // rows; each other distinct exact target makes one pure Plan owner query.
  // The source-domain predicate joins the owner/public/C facets on this same
  // physical proof; extracting it solely for metrics would split the check.
  // ignore: cyclomatic-complexity, halstead-volume
  void _assessRequiredFacets(
    Plan plan,
    RequiredFileFact fact,
    Map<String, Ownership> owners,
    StructuralProofFailure? Function(String path) corpusComplete,
  ) {
    final path = fact.address.value;
    if (path == null) return;
    final selectedOwner = fact.rule.owner;
    if (selectedOwner != null) {
      final ownership =
          _currentOwnership(path) ??
          owners.putIfAbsent(path, () => plan.owner(path));
      final owned =
          ownership.ownership == 'owned' &&
          ownership.ownerId == selectedOwner.id;
      if (!owned) {
        _requiredFinding(fact, 'STRUCTURE_REQUIRED_OWNER', path);
      }
      if (fact.rule.public &&
          !(owned && selectedOwner.exposesOwnedFile(path))) {
        _requiredFinding(fact, 'STRUCTURE_REQUIRED_PUBLIC', path);
      }
    }
    if (fact.rule.inCorpus) {
      final inSourceDomain = fact.rule.project.format.isSourcePath(path);
      if (inSourceDomain && _containsSource(path)) return;
      final failure = inSourceDomain ? corpusComplete(path) : null;
      _requiredFinding(
        fact,
        failure == null ? 'STRUCTURE_REQUIRED_CORPUS' : 'STRUCTURE_UNAVAILABLE',
        path,
        failure: failure,
      );
    }
  }

  void _requiredFinding(
    RequiredFileFact fact,
    String code,
    String? path, {
    StructuralProofFailure? failure,
  }) {
    (code == 'STRUCTURE_UNAVAILABLE' ? _unknowns : _violations).add(
      inspectionDiagnostic(
        code,
        failure.explain(
          'Exact required file assertion at ${fact.rule.pointer}.',
        ),
        recoveryHints: failure.recoveryHints,
        path: path ?? fact.rule.binding.root,
        project: fact.rule.project.id,
        pointer: fact.rule.pointer,
      ),
    );
  }
}

// Original row and the two factual qualification authorities remain separate.
// ignore: number-of-parameters
PlacementAddressResult _requiredAddress(
  RequiredFileObligation rule,
  Map<String, ProjectEvidence> evidence,
  Set<String> conflictedProjects,
  List<String> conflictedPaths,
  Map<
    (PackageDependencyBinding, StructuralPathTemplate),
    PlacementAddressResult
  >
  rendered,
) {
  if (rule.preparedAddress.status != PlacementAddressStatus.pendingName) {
    return rule.preparedAddress;
  }
  final native = evidence[rule.project.id]?.declarations[rule.binding.root];
  final name = native?.mainFact?.qualifiedName;
  if (name == null ||
      _requiredNameFailure(rule, native, conflictedProjects, conflictedPaths) !=
          null) {
    return const PlacementAddressResult.pendingName();
  }
  return rendered.putIfAbsent((
    rule.binding,
    rule.template ??
        (throw StateError('Pending exact address has no template.')),
  ), () => rule.renderAddress(name));
}

// Identity, native name and each independent ledger dependency form one
// conjunctive qualification; splitting it would duplicate its terminal guard.
// ignore: cyclomatic-complexity
StructuralProofFailure? _requiredNameFailure(
  RequiredFileObligation rule,
  PackageDeclarationRoot? native,
  Set<String> conflictedProjects,
  List<String> conflicts,
) {
  if (native?.mainFact?.qualifiedName == null) {
    return packageNameFailure(native, rule.binding.root);
  }
  if (native?.canonicalDirectory == null || native?.mainManifest == null) {
    return StructuralProofFailure(
      'Native directory/MAIN identity for ${rule.binding.root} is unproved; package.name cannot render this address.',
      'Restore native package-directory and MAIN identity proof, then rerun check.',
    );
  }
  if (conflictedProjects.contains(rule.project.id)) {
    return StructuralProofFailure(
      'Conflicting project observations for ${rule.project.id} leave package.name unqualified.',
      'Stabilize project inputs and rerun check.',
    );
  }
  final path = native?.mainPath;
  if (structuralDependencyConflicted(rule.binding.root, conflicts) ||
      path != null && structuralDependencyConflicted(path, conflicts)) {
    return StructuralProofFailure(
      'Conflicting package/MAIN observations at ${path ?? rule.binding.root} leave package.name unqualified.',
      'Stabilize the selected package and MAIN route, then rerun check.',
    );
  }
  return null;
}

({String code, StructuralProofFailure? failure})? _requiredAddressFailure(
  RequiredFileFact fact,
  List<String> conflicts,
  Set<String> conflictedProjects,
) {
  if (fact.active == null) {
    return (code: 'STRUCTURE_UNAVAILABLE', failure: fact.conditionFailure);
  }
  if (fact.nameSource != null) {
    final failure = _requiredNameFailure(
      fact.rule,
      fact.nameSource,
      conflictedProjects,
      conflicts,
    );
    if (failure != null) {
      return (code: 'STRUCTURE_UNAVAILABLE', failure: failure);
    }
  }
  if (fact.address.status == PlacementAddressStatus.pendingName) {
    return (
      code: 'STRUCTURE_UNAVAILABLE',
      failure: packageNameFailure(fact.nameSource, fact.rule.binding.root),
    );
  }
  if (fact.address.status == PlacementAddressStatus.invalid) {
    return (code: 'STRUCTURE_REQUIRED_INVALID', failure: null);
  }
  final path = fact.address.value;
  if (path == null || structuralDependencyConflicted(path, conflicts)) {
    return (
      code: 'STRUCTURE_UNAVAILABLE',
      failure: StructuralProofFailure(
        'Conflicting observations of required target $path prevent route proof.',
        'Stabilize this required target and its route, then rerun check.',
      ),
    );
  }
  return null;
}

({String code, StructuralProofFailure? failure})? _requiredPresenceFailure(
  Plan plan,
  RequiredFileFact fact,
  InputObservation? proof,
  InputRefusal? refusal,
) {
  if (proof == null) {
    return (
      code: 'STRUCTURE_UNAVAILABLE',
      failure: _requiredProbeFailure(fact, proof, refusal),
    );
  }
  final absent =
      proof.kind == 'absent' ||
      proof is NativeRouteRefusal &&
          {'file', 'absent', 'pipe', 'unix_socket'}.contains(proof.prefix.kind);
  if (plan
          .requiredPresence(
            fact.rule.pointer,
            present: !absent,
            namesComplete: true,
          )
          .decision ==
      'denied') {
    return (code: 'STRUCTURE_REQUIRED_MISSING', failure: null);
  }
  if (proof is NativeRouteRefusal) {
    return (
      code: 'STRUCTURE_UNAVAILABLE',
      failure: _requiredProbeFailure(fact, proof, refusal),
    );
  }
  return proof.kind == fact.rule.kind
      ? null
      : (code: 'STRUCTURE_REQUIRED_KIND', failure: null);
}

StructuralProofFailure _requiredProbeFailure(
  RequiredFileFact fact,
  InputObservation? proof,
  InputRefusal? refusal,
) => refusal != null
    ? StructuralProofFailure(refusal.message, refusal.recoveryHint)
    : StructuralProofFailure(
        'Required target regularity at ${fact.address.value} is unproved (${proof?.kind ?? 'probe unavailable'}).',
        'Restore a completed no-follow target probe for ${fact.address.value}, then rerun check.',
      );

StructuralProofFailure? Function(String path) _requiredCorpusCoverage(
  Plan plan,
  CanonicalCorpus corpus,
  List<String> conflictedPaths,
) {
  late final selected = SourcePathIndex(plan.scope);
  late final exclusions = SourcePathIndex(
    sourceExclusions(corpus, plan.exclude, conflictedPaths),
  );
  late final completed = SourcePathIndex(corpus.completedScopes);
  late final gaps = SourcePathIndex(corpus.sourceGaps);
  return (path) {
    if (selected.covers(path) &&
        !exclusions.covers(path) &&
        sourceDomainComplete(path, completed, gaps)) {
      return null;
    }
    final gap = gaps.overlapping(path, physical: true).firstOrNull;
    final gapPath = structuralDiagnosticPath(gap);
    final refusal = corpus.sourceRefusals[gap];
    return StructuralProofFailure(
      exclusions.covers(path)
          ? 'Policy exclusion leaves source membership for $path unobserved.'
          : 'Source inventory for $path is unfinished.${gapPath == null ? '' : ' Gap at $gapPath.'}${refusal == null ? '' : ' ${refusal.message}'}',
      refusal?.recoveryHint ??
          'Restore complete selected source inventory for $path, then rerun check.',
    );
  };
}
