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
  const RequiredFileFact(
    this.rule,
    this.address,
    this.active, {
    this.nameSource,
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
  return [
    for (final fact in required)
      RequiredFileFact(fact.rule, fact.address, switch (fact.rule.condition) {
        null => true,
        final condition =>
          packages[(condition.profile, fact.rule.binding)]?.hasCurrentOwner(
            condition.owner,
          ),
      }, nameSource: fact.nameSource),
  ];
}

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
      if (addressFailure != null ||
          path == null ||
          structuralDependencyConflicted(path, conflictedPaths)) {
        _requiredFinding(fact, addressFailure ?? 'STRUCTURE_UNAVAILABLE', path);
        continue;
      }
      final code = _requiredPresenceFailure(plan, fact, proofs[path]);
      if (code != null) {
        _requiredFinding(
          fact,
          code,
          path,
          refusal: code == 'STRUCTURE_UNAVAILABLE' ? refusals[path] : null,
        );
        continue;
      }
      _assessRequiredFacets(plan, fact, owners, corpusComplete);
    }
  }

  // Physical regularity precedes optional facets. C reuses its sole ownership
  // rows; each other distinct exact target makes one pure Plan owner query.
  // Keep the independently selected owner/public/C facets on that same proof.
  // ignore: cyclomatic-complexity
  void _assessRequiredFacets(
    Plan plan,
    RequiredFileFact fact,
    Map<String, Ownership> owners,
    bool Function(String path) corpusComplete,
  ) {
    final path = fact.address.value;
    if (path == null) return;
    final selectedOwner = fact.rule.owner;
    if (selectedOwner != null) {
      final ownership =
          _currentOwnership(path) ??
          owners.putIfAbsent(path, () => plan.owner(path));
      if (ownership.ownership != 'owned' ||
          ownership.ownerId != selectedOwner.id) {
        _requiredFinding(fact, 'STRUCTURE_REQUIRED_OWNER', path);
      }
      if (fact.rule.public && !selectedOwner.public.contains(path)) {
        _requiredFinding(fact, 'STRUCTURE_REQUIRED_PUBLIC', path);
      }
    }
    if (fact.rule.inCorpus && !_containsSource(path)) {
      final complete = corpusComplete(path);
      _requiredFinding(
        fact,
        complete ? 'STRUCTURE_REQUIRED_CORPUS' : 'STRUCTURE_UNAVAILABLE',
        path,
      );
    }
  }

  void _requiredFinding(
    RequiredFileFact fact,
    String code,
    String? path, {
    InputRefusal? refusal,
  }) {
    (code == 'STRUCTURE_UNAVAILABLE' ? _unknowns : _violations).add(
      inspectionDiagnostic(
        code,
        [
          'Exact required file assertion at ${fact.rule.pointer}.',
          if (refusal != null) refusal.message,
        ].join(' '),
        recoveryHints: [if (refusal != null) refusal.recoveryHint],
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
      !_requiredNameQualified(
        rule,
        native,
        conflictedProjects,
        conflictedPaths,
      )) {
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
bool _requiredNameQualified(
  RequiredFileObligation rule,
  PackageDeclarationRoot? native,
  Set<String> conflictedProjects,
  List<String> conflicts,
) =>
    native?.mainFact?.qualifiedName != null &&
    native?.canonicalDirectory != null &&
    native?.mainManifest != null &&
    !conflictedProjects.contains(rule.project.id) &&
    !structuralDependencyConflicted(rule.binding.root, conflicts) &&
    switch (native?.mainPath) {
      null => true,
      final path => !structuralDependencyConflicted(path, conflicts),
    };

String? _requiredAddressFailure(
  RequiredFileFact fact,
  List<String> conflicts,
  Set<String> conflictedProjects,
) {
  if (fact.active == null ||
      fact.nameSource != null &&
          !_requiredNameQualified(
            fact.rule,
            fact.nameSource,
            conflictedProjects,
            conflicts,
          )) {
    return 'STRUCTURE_UNAVAILABLE';
  }
  return fact.address.status == PlacementAddressStatus.invalid
      ? 'STRUCTURE_REQUIRED_INVALID'
      : null;
}

String? _requiredPresenceFailure(
  Plan plan,
  RequiredFileFact fact,
  InputObservation? proof,
) {
  if (proof == null) return 'STRUCTURE_UNAVAILABLE';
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
    return 'STRUCTURE_REQUIRED_MISSING';
  }
  if (proof is NativeRouteRefusal) return 'STRUCTURE_UNAVAILABLE';
  return proof.kind == fact.rule.kind ? null : 'STRUCTURE_REQUIRED_KIND';
}

bool Function(String path) _requiredCorpusCoverage(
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
  return (path) =>
      selected.covers(path) &&
      !exclusions.covers(path) &&
      sourceDomainComplete(path, completed, gaps);
}
