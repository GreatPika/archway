import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

import 'plan.dart';
import 'policy_definition.dart';
import 'policy_schema.dart';
import 'policy_yaml.dart';
import 'repository_path.dart';

Future<PlanLoad> loadPlan(
  RepositorySelection selection, {
  Future<void>? cancelled,
}) async {
  final cancellation = _LoadCancellation(cancelled);
  try {
    return await _loadPlan(selection, cancellation);
  } finally {
    cancellation.close();
  }
}

// Plan admission preserves diagnostic order and publishes only after schema,
// path and ownership checks plus cancellation boundaries.
// ignore: source-lines-of-code, halstead-volume, maximum-nesting-level, cyclomatic-complexity, maintainability-index
Future<PlanLoad> _loadPlan(
  RepositorySelection selection,
  _LoadCancellation cancellation,
) async {
  String? hash;
  PlanLoad cancelledLoad() => PlanLoad('error', hash, null, const [
    PolicyDiagnostic(
      'POLICY_LOAD_CANCELLED',
      'error',
      'Policy loading was cancelled.',
    ),
  ]);
  // Give an already-completed signal its delivery turn before starting I/O.
  await Future<void>.value();
  if (cancellation.cancelled) return cancelledLoad();
  final List<int> bytes;
  try {
    final native = '${selection.root}/${selection.policyPath}';
    final type = await cancellation.wait(
      () => FileSystemEntity.type(native, followLinks: true),
    );
    if (cancellation.cancelled) return cancelledLoad();
    if (type != FileSystemEntityType.file) {
      throw FileSystemException('Policy target is not a regular file.', native);
    }
    final acquired = await cancellation.wait(
      () => File(native).readAsBytes(),
      onAccepted: (value) => hash = 'sha256:${sha256.convert(value)}',
    );
    if (cancellation.cancelled || acquired == null) return cancelledLoad();
    bytes = acquired;
  } on FileSystemException catch (error) {
    if (cancellation.cancelled) return cancelledLoad();
    return PlanLoad('error', null, null, [
      PolicyDiagnostic('POLICY_READ_FAILED', 'error', error.toString()),
    ]);
  }
  Object? parsedPolicy;
  try {
    parsedPolicy = parsePolicyYaml(utf8.decode(bytes));
  } on Object catch (error) {
    return PlanLoad('invalid_policy', hash, null, [
      PolicyDiagnostic('POLICY_PARSE_ERROR', 'error', error.toString()),
    ]);
  }
  PlanLoad invalid(String code, String message, String pointer) => PlanLoad(
    'invalid_policy',
    hash,
    null,
    [PolicyDiagnostic(code, 'error', message, pointer)],
  );
  final schemaError = validatePolicySchema(parsedPolicy);
  if (schemaError != null) {
    return PlanLoad('invalid_policy', hash, null, [schemaError]);
  }
  final policy = parsedPolicy as Map<Object?, Object?>;
  final projectDefinitions = policy['projects'] as List<Object?>;
  final nodeDefinitions = policy['nodes'] as List<Object?>;
  for (final kind in ['projects', 'nodes']) {
    final ids = <String>{};
    final values = (policy[kind] as List<Object?>)
        .cast<Map<Object?, Object?>>();
    for (var i = 0; i < values.length; i++) {
      if (!ids.add(values[i]['id'] as String)) {
        return invalid(
          kind == 'nodes' ? 'DUPLICATE_NODE_ID' : 'DUPLICATE_PROJECT_ID',
          'Duplicate ID ${values[i]['id']}.',
          '/$kind/$i/id',
        );
      }
    }
  }
  try {
    final projects = <PlanProject>[];
    for (var i = 0; i < projectDefinitions.length; i++) {
      final p = projectDefinitions[i] as Map<Object?, Object?>;
      projects.add(
        PlanProject(
          p['id'] as String,
          p['adapter'] as String,
          _policyPaths(
            p['package_roots'] as List<Object?>,
            '/projects/$i/package_roots',
            directory: true,
          ),
          i,
        ),
      );
    }
    projects.sort((a, b) => a.id.compareTo(b.id));
    final warnings = <PolicyDiagnostic>[];
    final nodes = <PlanNode>[];
    for (var i = 0; i < nodeDefinitions.length; i++) {
      final n = nodeDefinitions[i] as Map<Object?, Object?>;
      final publicEntries = n['public'] as List<Object?>;
      for (var j = 0; j < publicEntries.length; j++) {
        final raw = (publicEntries[j] as String).replaceAll('\\', '/');
        if (raw.endsWith('/') || {'.', '..'}.contains(raw.split('/').last)) {
          return invalid(
            'PUBLIC_PATH_NOT_FILE',
            'Public entries must be exact files.',
            '/nodes/$i/public/$j',
          );
        }
      }
      final owns = _policyPaths(n['owns'] as List<Object?>, '/nodes/$i/owns');
      owns.removeWhere(
        (p) =>
            owns.any((other) => other != p && repositoryPathMatches(other, p)),
      );
      final contracts = <String>{};
      final references = (n['contracts'] ?? <Object?>[]) as List<Object?>;
      for (var j = 0; j < references.length; j++) {
        final raw = references[j] as String;
        final uri = Uri.tryParse(raw);
        final remote =
            uri != null &&
            {'http', 'https'}.contains(uri.scheme) &&
            uri.host.isNotEmpty;
        final ref = remote ? raw : _policyPath(raw, '/nodes/$i/contracts/$j');
        if (contracts.add(ref) && !remote) {
          if (cancellation.cancelled) return cancelledLoad();
          final exists = await cancellation.wait(
            () => File('${selection.root}/$ref').exists(),
          );
          if (cancellation.cancelled) return cancelledLoad();
          if (!(exists as bool)) {
            warnings.add(
              PolicyDiagnostic(
                'CONTRACT_NOT_FOUND',
                'warning',
                'Contract reference does not exist.',
                '/nodes/$i/contracts/$j',
                ref,
              ),
            );
          }
        }
      }
      nodes.add(
        PlanNode(
          n['id'] as String,
          n['responsibility'] as String,
          owns,
          _policyPaths(
            n['public'] as List<Object?>,
            '/nodes/$i/public',
            file: true,
          ),
          _strings(
            (n['allows'] as List<Object?>).where((a) => a != n['id']).toList(),
          ),
          _strings(contracts.toList()),
          i,
        ),
      );
    }
    final ids = nodes.map((n) => n.id).toSet();
    for (final node in nodes) {
      final declared =
          (nodeDefinitions[node.policyIndex] as Map<Object?, Object?>)['allows']
              as List<Object?>;
      for (var j = 0; j < declared.length; j++) {
        if (!ids.contains(declared[j])) {
          return invalid(
            'UNKNOWN_NODE_ID',
            'Unknown permission target ${declared[j]}.',
            '/nodes/${node.policyIndex}/allows/$j',
          );
        }
      }
    }
    nodes.sort((a, b) => a.id.compareTo(b.id));
    final plan = Plan.validated(
      projects,
      _policyPaths(policy['scope'] as List<Object?>, '/scope'),
      _policyPaths(policy['exclude'] as List<Object?>, '/exclude'),
      nodes,
    );
    for (final node in nodes) {
      final entries =
          (nodeDefinitions[node.policyIndex] as Map<Object?, Object?>)['owns']
              as List<Object?>;
      for (var j = 0; j < entries.length; j++) {
        final candidate = normalizeRepositoryPath(entries[j] as String);
        if (nodes
            .where((n) => n.policyIndex < node.policyIndex)
            .any(
              (other) => other.owns.any(
                (p) =>
                    repositoryPathMatches(p, candidate) ||
                    repositoryPathMatches(candidate, p),
              ),
            )) {
          return invalid(
            'OWNERSHIP_OVERLAP',
            'Ownership overlaps another node.',
            '/nodes/${node.policyIndex}/owns/$j',
          );
        }
      }
    }
    for (final node in nodes) {
      final entries =
          (nodeDefinitions[node.policyIndex] as Map<Object?, Object?>)['public']
              as List<Object?>;
      for (var j = 0; j < entries.length; j++) {
        final owner = plan.owner(entries[j] as String);
        final code = owner.ownership == 'excluded'
            ? 'PUBLIC_PATH_EXCLUDED'
            : owner.ownership == 'outside_scope'
            ? 'PUBLIC_PATH_OUTSIDE_SCOPE'
            : owner.ownerId != node.id
            ? 'PUBLIC_PATH_NOT_OWNED'
            : null;
        if (code != null) {
          return invalid(
            code,
            'Public file must be owned by this node within scope and outside exclusions.',
            '/nodes/${node.policyIndex}/public/$j',
          );
        }
      }
    }
    warnings.addAll(_cycleWarnings(nodes));
    if (cancellation.cancelled) return cancelledLoad();
    return PlanLoad('ok', hash, plan, [
      ...warnings,
      if (projectDefinitions.isEmpty && nodes.isEmpty)
        const PolicyDiagnostic(
          'EMPTY_PLAN',
          'warning',
          'The policy has no projects or nodes.',
        ),
    ]);
  } on _PolicyPathError catch (error) {
    return invalid('POLICY_PATH_INVALID', error.message, error.pointer);
  }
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

List<String> _policyPaths(
  List<Object?> values,
  String pointer, {
  bool file = false,
  bool directory = false,
}) => {
  for (var i = 0; i < values.length; i++)
    _policyPath(
      values[i] as String,
      '$pointer/$i',
      file: file,
      directory: directory,
    ),
}.toList()..sort(comparePlanText);
String _policyPath(
  String raw,
  String pointer, {
  bool file = false,
  bool directory = false,
}) {
  try {
    return normalizeRepositoryPath(raw, file: file, directory: directory);
  } on FormatException catch (error, stack) {
    Error.throwWithStackTrace(_PolicyPathError(error.message, pointer), stack);
  }
}

class _PolicyPathError implements Exception {
  final String message;
  final String pointer;
  _PolicyPathError(this.message, this.pointer);
}

List<String> _strings(List<Object?> values) =>
    (values.cast<String>().toSet().toList()..sort(comparePlanText));

// Tarjan indices, lowlinks and stack state belong to one deterministic cycle-
// warning pass.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity
List<PolicyDiagnostic> _cycleWarnings(List<PlanNode> nodes) {
  final byId = {for (final n in nodes) n.id: n};
  final index = <String, int>{};
  final low = <String, int>{};
  final stack = <String>[];
  final active = <String>{};
  final warnings = <PolicyDiagnostic>[];
  var next = 0;
  // A depth-first visit updates shared lowlinks before emitting its completed
  // strongly connected component.
  // ignore: halstead-volume
  void visit(String id) {
    index[id] = next;
    low[id] = next++;
    stack.add(id);
    active.add(id);
    for (final target in byId[id]!.allows) {
      if (!index.containsKey(target)) {
        visit(target);
        if (low[target]! < low[id]!) low[id] = low[target]!;
      } else if (active.contains(target) && index[target]! < low[id]!) {
        low[id] = index[target]!;
      }
    }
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
  }

  for (final node in nodes) {
    if (!index.containsKey(node.id)) visit(node.id);
  }
  return warnings;
}
