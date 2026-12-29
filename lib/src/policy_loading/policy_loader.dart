import 'policy_admission_error.dart';

import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';

import '../core/plan/dependency_cycles.dart';
import '../core/plan/plan.dart';
import '../core/plan/project_format.dart';
import 'policy_admission.dart';
import '../core/plan/policy_definition.dart';

// Keep cancellation, generation opt-in and example evaluation separately
// selectable without replacing existing named arguments during migration.
// ignore: number-of-parameters
Future<PlanLoad> loadPlan(
  RepositorySelection selection, {
  required ProjectFormats formats,
  Future<void>? cancelled,
  bool evaluateExamples = false,
  bool allowV5 = false,
}) async {
  final cancellation = _LoadCancellation(cancelled);
  try {
    return await _loadPlan(selection, cancellation, formats, (
      evaluateExamples: evaluateExamples,
      allowV5: allowV5,
    ));
  } finally {
    cancellation.close();
  }
}

// Finish pure validation and construction before any local contract probes.
// Keep native policy and reference waits in the same cancellation transaction,
// without adding yield boundaries inside semantic admission.
// ignore: source-lines-of-code, halstead-volume
Future<PlanLoad> _loadPlan(
  RepositorySelection selection,
  _LoadCancellation cancellation,
  ProjectFormats formats,
  ({bool evaluateExamples, bool allowV5}) options,
) async {
  String? hash;
  // Give an already-completed signal its delivery turn before starting I/O.
  await Future<void>.value();
  if (cancellation.cancelled) return _cancelledLoad(hash);
  final List<int> bytes;
  try {
    final native = '${selection.root}/${selection.policyPath}';
    final type = await cancellation.wait(
      () => FileSystemEntity.type(native, followLinks: true),
    );
    if (cancellation.cancelled) return _cancelledLoad(hash);
    if (type != FileSystemEntityType.file) {
      throw FileSystemException('Policy target is not a regular file.', native);
    }
    final acquired = await cancellation.wait(
      () => File(native).readAsBytes(),
      onAccepted: (value) => hash = 'sha256:${sha256.convert(value)}',
    );
    if (cancellation.cancelled || acquired == null) return _cancelledLoad(hash);
    bytes = acquired;
  } on FileSystemException catch (error) {
    if (cancellation.cancelled) return _cancelledLoad(hash);
    return PlanLoad('error', null, null, [
      PolicyDiagnostic('POLICY_READ_FAILED', 'error', error.toString()),
    ]);
  }
  var usesV5 = false;
  try {
    final (:plan, :localContracts) = admitPolicy(
      bytes,
      formats: formats,
      evaluateExamples: options.evaluateExamples,
      onV5: options.allowV5 ? () => usesV5 = true : null,
    );
    return await _completeLoad(plan, localContracts, cancellation, (
      root: selection.root,
      hash: hash,
      usesV5: usesV5,
    ));
  } on PolicyAdmissionError catch (error) {
    return PlanLoad('invalid_policy', hash, null, [
      error.diagnostic,
      ...error.related,
    ], usesV5: usesV5);
  }
}

Future<PlanLoad> _completeLoad(
  Plan plan,
  List<({String value, String pointer})> localContracts,
  _LoadCancellation cancellation,
  ({String root, String? hash, bool usesV5}) loaded,
) async {
  final (:root, :hash, :usesV5) = loaded;
  final warnings = <PolicyDiagnostic>[];
  for (final reference in localContracts) {
    if (cancellation.cancelled) return _cancelledLoad(hash, usesV5);
    final exists = await cancellation.wait(
      () => File('$root/${reference.value}').exists(),
    );
    if (cancellation.cancelled) return _cancelledLoad(hash, usesV5);
    if (!(exists as bool)) {
      warnings.add(
        PolicyDiagnostic(
          'CONTRACT_NOT_FOUND',
          'warning',
          'Contract reference does not exist.',
          reference.pointer,
          reference.value,
        ),
      );
    }
  }
  warnings.addAll(_cycleWarnings(plan.nodes));
  if (cancellation.cancelled) return _cancelledLoad(hash, usesV5);
  return PlanLoad('ok', hash, plan, warnings, usesV5: usesV5);
}

PlanLoad _cancelledLoad(String? hash, [bool usesV5 = false]) =>
    PlanLoad('error', hash, null, const [
      PolicyDiagnostic(
        'POLICY_LOAD_CANCELLED',
        'error',
        'Policy loading was cancelled.',
      ),
    ], usesV5: usesV5);

class PlanLoad {
  final String status;
  final String? policyHash;
  final Plan? plan;
  final List<PolicyDiagnostic> diagnostics;
  final bool usesV5;
  const PlanLoad(
    this.status,
    this.policyHash,
    this.plan,
    this.diagnostics, {
    this.usesV5 = false,
  });
}

// Cancellation signals may outlive their load; retain only this holder.
// Each terminal wait clears its callback so pending I/O cannot retain the Plan.
class _LoadCancellation {
  bool cancelled = false;
  void Function()? _wake;

  _LoadCancellation(Future<void>? signal) {
    unawaited(
      signal?.then<void>(
        (_) => _cancel(),
        onError: (Object _, StackTrace _) => _cancel(),
      ),
    );
  }

  void _cancel() {
    cancelled = true;
    _wake?.call();
  }

  Future<T?> wait<T>(
    Future<T> Function() start, {
    void Function(T)? onAccepted,
  }) {
    if (cancelled) return Future<T?>.value(null);
    final outcome = Completer<T?>();
    void finish(T? value) {
      if (outcome.isCompleted) return;
      _wake = null;
      outcome.complete(value);
    }

    _wake = () => finish(null);
    try {
      unawaited(
        start().then<void>(
          (value) {
            if (outcome.isCompleted) return;
            if (cancelled) {
              finish(null);
              return;
            }
            onAccepted?.call(value);
            finish(value);
          },
          onError: (Object error, StackTrace stack) {
            if (outcome.isCompleted) return;
            _wake = null;
            outcome.completeError(error, stack);
          },
        ),
      );
    } on Object catch (_) {
      _wake = null;
      rethrow;
    }
    return outcome.future;
  }

  void close() => _wake = null;
}

List<PolicyDiagnostic> _cycleWarnings(List<PlanNode> nodes) {
  final byId = {for (final node in nodes) node.id: node};
  PlanNode node(String id) => byId[id] ?? (throw StateError('Unknown module.'));
  String pointer(String id) => '/nodes/${node(id).policyIndex}/allows';
  final warnings = <PolicyDiagnostic>[];
  for (final cycle in findDependencyCycles(
    byId.keys,
    (id) => node(id).allows,
  )) {
    final evidence = [
      for (var i = 0; i < cycle.length - 1; i++)
        '${cycle[i]} (${pointer(cycle[i])}) → ${cycle[i + 1]}',
    ];
    warnings.add(
      PolicyDiagnostic(
        'POLICY_CYCLE',
        'warning',
        'Declared dependency cycle: ${cycle.join(' → ')}. Evidence: ${evidence.join('; ')}.',
        pointer(cycle.first),
      ),
    );
  }
  return warnings;
}
