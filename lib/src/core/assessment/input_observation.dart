import 'dart:convert';

class InputObservation {
  // Original absolute route is factual replay input, independent of URI output.
  final String native;
  final String kind;
  final String observed;
  // Admitted present endpoint or safely expanded terminal-absence endpoint.
  final String? canonical;
  final String? hash;
  final String role;
  final String? project;
  final List<Map<String, String>> symlinkHops;
  // Rich corpus evidence retains its original no-follow admission for replay.
  final String? corpusRoot;
  InputObservation(
    this.native,
    this.kind,
    this.observed,
    this.canonical,
    this.hash,
    this.role, [
    this.project,
    List<Map<String, String>> symlinkHops = const [],
    this.corpusRoot,
  ]) : symlinkHops = List.unmodifiable(
         symlinkHops.map((hop) => Map<String, String>.unmodifiable(hop)),
       );
  InputObservation forProject(String project) => InputObservation(
    native,
    kind,
    observed,
    canonical,
    hash,
    role,
    project,
    symlinkHops,
    corpusRoot,
  );
  String get contentIdentity => jsonEncode([kind, canonical, hash]);
  String get identity => jsonEncode([kind, canonical, hash, symlinkHops]);
  String get routeIdentity => jsonEncode([kind, canonical, symlinkHops]);
}

/// Structural endpoint proof, with no content claim or interior alias rights.
class NativeKindWitness extends InputObservation {
  final String root;
  NativeKindWitness(
    String native,
    String kind,
    String observed,
    String? canonical,
    this.root,
    List<Map<String, String>> hops, {
    String role = 'structure-kind',
    String? project,
  }) : super(native, kind, observed, canonical, null, role, project, hops);

  @override
  InputObservation forProject(String project) => NativeKindWitness(
    native,
    kind,
    observed,
    canonical,
    root,
    symlinkHops,
    role: role,
    project: project,
  );
}

/// Private refusal evidence; no bytes or public file/absence row are claimed.
/// The same authoritative ledger owns its original route, endpoint and old hops.
class NativeKindRefusal extends InputObservation {
  NativeKindRefusal(
    String native,
    String kind,
    String observed,
    String canonical,
    String role,
    String? project,
    List<Map<String, String>> hops,
  ) : super(native, kind, observed, canonical, null, role, project, hops);

  @override
  InputObservation forProject(String project) => NativeKindRefusal(
    native,
    kind,
    observed,
    canonical ?? (throw StateError('Refusal has no endpoint.')),
    role,
    project,
    symlinkHops,
  );
}

/// A refused continuation has no full endpoint. Its actual prefix is acquired
/// separately; this compact fact owns only the original route and failure mode.
class NativeRouteRefusal extends InputObservation {
  final InputObservation prefix;
  final bool targetFailure;
  final String? noFollowRoot;
  NativeRouteRefusal(
    String native,
    String observed,
    this.prefix,
    this.targetFailure,
    String? project,
    List<Map<String, String>> hops, {
    this.noFollowRoot,
  }) : super(
         native,
         'invalid_route',
         observed,
         null,
         null,
         prefix.role,
         project,
         hops,
       );

  @override
  String get identity => jsonEncode([
    kind,
    prefix.native,
    prefix.identity,
    targetFailure,
    symlinkHops,
  ]);

  @override
  String get routeIdentity => jsonEncode([
    kind,
    prefix.native,
    prefix.routeIdentity,
    targetFailure,
    symlinkHops,
  ]);

  @override
  InputObservation forProject(String project) => NativeRouteRefusal(
    native,
    observed,
    prefix,
    targetFailure,
    project,
    symlinkHops,
    noFollowRoot: noFollowRoot,
  );
}

/// Concrete selected MAIN route, referring to its existing native original.
/// The original kind distinguishes regular presence, non-file and absence proof;
/// document validity and compiler admission cannot replace that observation.
class SelectedPackageMain {
  // Preserve the native relative spelling for selection; a nonportable name
  // cannot acquire an owner or be rewritten into a public logical path.
  final String path;
  final String? publicPath;
  final String root;
  final InputObservation original;
  const SelectedPackageMain(
    this.path,
    this.root,
    this.original, {
    required this.publicPath,
  });
}

/// Detached acquisition evidence. No native handle, exception or content survives.
final class InputRefusal {
  final String operation;
  final String resource;
  final String reason;
  final String recoveryHint;
  const InputRefusal(
    this.operation,
    this.resource,
    this.reason,
    this.recoveryHint,
  );

  String get message => 'Cannot $operation $resource: $reason.';
}

/// Accepted Plan bytes without a physical baseline. Replay compares only these
/// established facts; this row grants no endpoint, alias or location evidence.
final class AcceptedPolicyDigest extends InputObservation {
  AcceptedPolicyDigest(String native, String observed, String hash)
    : super(native, 'file', observed, null, hash, 'policy');
}
