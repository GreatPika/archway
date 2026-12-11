import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';

import 'plan.dart';
import 'project_format.dart';
import 'policy_admission.dart';
import 'policy_definition.dart';

Future<PlanLoad> loadPlan(
  RepositorySelection selection, {
  required ProjectFormat format,
  Future<void>? cancelled,
}) async {
  final cancellation = _LoadCancellation(cancelled);
  try {
    return await _loadPlan(selection, cancellation, format);
  } finally {
    cancellation.close();
  }
}

// Finish pure validation and construction before any local contract probes.
// Keep native policy and reference waits in the same cancellation transaction,
// without adding yield boundaries inside semantic admission.
// ignore: source-lines-of-code, cyclomatic-complexity, halstead-volume
Future<PlanLoad> _loadPlan(
  RepositorySelection selection,
  _LoadCancellation cancellation,
  ProjectFormat format,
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
  try {
    final (:plan, :localContracts) = admitPolicy(bytes, format: format);
    final warnings = <PolicyDiagnostic>[];
    for (final reference in localContracts) {
      if (cancellation.cancelled) return _cancelledLoad(hash);
      final exists = await cancellation.wait(
        () => File('${selection.root}/${reference.value}').exists(),
      );
      if (cancellation.cancelled) return _cancelledLoad(hash);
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
    return _completedLoad(plan, hash, warnings, cancellation);
  } on PolicyAdmissionError catch (error) {
    return PlanLoad('invalid_policy', hash, null, [
      error.diagnostic,
      ...error.related,
    ]);
  }
}

PlanLoad _cancelledLoad(String? hash) => PlanLoad('error', hash, null, const [
  PolicyDiagnostic(
    'POLICY_LOAD_CANCELLED',
    'error',
    'Policy loading was cancelled.',
  ),
]);

// Publish only the fully validated plan, after the final cancellation boundary.
PlanLoad _completedLoad(
  Plan plan,
  String? hash,
  List<PolicyDiagnostic> warnings,
  _LoadCancellation cancellation,
) {
  warnings.addAll(_cycleWarnings(plan.nodes));
  if (cancellation.cancelled) return _cancelledLoad(hash);
  return PlanLoad('ok', hash, plan, [
    ...warnings,
    if (plan.projects.isEmpty && plan.nodes.isEmpty)
      const PolicyDiagnostic(
        'EMPTY_PLAN',
        'warning',
        'The policy has no projects or nodes.',
      ),
  ]);
}

class PlanLoad {
  final String status;
  final String? policyHash;
  final Plan? plan;
  final List<PolicyDiagnostic> diagnostics;
  const PlanLoad(this.status, this.policyHash, this.plan, this.diagnostics);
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

// Tarjan indices, lowlinks and both stacks belong to one deterministic warning
// pass. Each frame consumes its edges once, without graph-depth call recursion.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity
List<PolicyDiagnostic> _cycleWarnings(List<PlanNode> nodes) {
  final byId = {for (final n in nodes) n.id: n};
  final index = <String, int>{};
  final low = <String, int>{};
  final stack = <String>[];
  final active = <String>{};
  final frames = <_CycleFrame>[];
  final warnings = <PolicyDiagnostic>[];
  var next = 0;
  void enter(PlanNode node) {
    index[node.id] = next;
    low[node.id] = next++;
    stack.add(node.id);
    active.add(node.id);
    frames.add(_CycleFrame(node));
  }

  for (final node in nodes) {
    if (index.containsKey(node.id)) continue;
    enter(node);
    while (frames.isNotEmpty) {
      final frame = frames.last;
      final id = frame.node.id;
      if (frame.nextTarget < frame.node.allows.length) {
        final target = frame.node.allows[frame.nextTarget++];
        if (!index.containsKey(target)) {
          enter(byId[target]!);
        } else if (active.contains(target) && index[target]! < low[id]!) {
          low[id] = index[target]!;
        }
        continue;
      }
      frames.removeLast();
      if (low[id] == index[id]) {
        final component = <String>[];
        String current;
        do {
          current = stack.removeLast();
          active.remove(current);
          component.add(current);
        } while (current != id);
        if (component.length > 1) {
          component.sort();
          warnings.add(
            PolicyDiagnostic(
              'POLICY_CYCLE',
              'warning',
              'Declared dependency cycle: ${component.join(', ')}.',
              '/nodes/${byId[component.first]!.policyIndex}/allows',
            ),
          );
        }
      }
      if (frames.isNotEmpty) {
        final parent = frames.last.node.id;
        if (low[id]! < low[parent]!) low[parent] = low[id]!;
      }
    }
  }
  return warnings;
}

class _CycleFrame {
  final PlanNode node;
  int nextTarget = 0;

  _CycleFrame(this.node);
}
