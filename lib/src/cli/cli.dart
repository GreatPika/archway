// Explicit composition and direct owning seams require these imports; a barrel would obscure dependency direction.
// ignore_for_file: number-of-imports

import 'dart:io';

import '../bootstrap/bootstrap.dart';
import '../inspection/inspection.dart';
import '../inspection/inspection_adapter_binding.dart';
import '../adapters/dart/dart_adapter.dart';
import '../adapters/typescript/typescript_adapter.dart';
import '../setup/component.dart';
import '../setup/installation.dart';
import '../setup/typescript_component.dart';
import '../io/physical_paths.dart';
import '../core/plan/plan.dart';
import '../core/plan/policy_definition.dart';
import '../policy_loading/policy_loader.dart';
import 'cli_output.dart';
import 'explorer_dictionary.dart';
import 'invocation.dart';
import 'mermaid.dart';
import 'observed_map.dart';
import 'skill.dart';

export 'cli_output.dart' show CliStreams, archwayVersion;

/// Owns invocation grammar, root admission, and composition. It never exits the VM.
// This composition boundary coordinates 14 concrete route/result owners; a new
// forwarding service would only move the same dependencies behind another layer.
// ignore: coupling-between-object-classes
class CLI {
  static final _installedBindings = InspectionBindings([
    dartAdapterBinding,
    installedTypeScriptBinding,
  ]);
  final InspectionBindings? _providedBindings;
  InspectionBindings get bindings => _providedBindings ?? _installedBindings;
  final Future<void>? cancelled;
  final void Function(InputRecheck)? onCheckedInputs;
  CLI({InspectionBindings? bindings, this.cancelled, this.onCheckedInputs})
    : _providedBindings = bindings;

  // Admission must finish before routes acquire policy or write output.
  // keeping its failure precedence here makes the public run seam auditable.
  // Argument admission and command dispatch retain one public exit/stream precedence transaction.
  // ignore: halstead-volume, source-lines-of-code
  Future<int> run(List<String> args, CliStreams streams) async {
    if (_writeInformation(args, streams)) return 0;
    final invocation = Invocation();
    late final CliRenderer renderer;
    final String root;
    try {
      invocation.parse(args);
      renderer = CliRenderer(
        streams,
        compact: invocation.options['--detail'] != 'full',
      );
      root = await _admitRoot(invocation.options['--root']);
    } on FormatException catch (error) {
      return cliUsage(
        streams,
        invocation.command,
        error.message,
        exportPayload: invocation.exportPayload,
      );
    } on FileSystemException catch (error) {
      return renderer.write(
        CliOutcome(
          CliIdentity(invocation.command, null),
          CliStatus.error,
          invocation.command == 'export' ? invocation.exportPayload : null,
          [cliDiagnostic('ROOT_ACCESS_FAILED', 'error', error.toString())],
        ),
      );
    }
    if (invocation.command == 'setup') {
      return renderer.write(
        await _setup(root, invocation.options['--offline']),
      );
    }
    if (invocation.command == 'skill') {
      return renderer.write(syncSkill(invocation, root));
    }
    if (invocation.command == 'init') {
      return renderer.write(await _initialize(invocation, root));
    }
    final selection = RepositorySelection(
      root,
      invocation.options['--policy'] ?? 'architecture.yaml',
    );
    if (invocation.requiresInspection) {
      return _inspect(invocation, selection, renderer);
    }
    return _runPolicy(invocation, selection, renderer);
  }

  Future<int> _inspect(
    Invocation invocation,
    RepositorySelection selection,
    CliRenderer renderer,
  ) async {
    final actual = invocation.command == 'export';
    final report = await Inspection.deferred(
      () => bindings,
      cancelled: cancelled,
      onCheckedInputs: onCheckedInputs,
    ).check(selection, includeDeclarations: actual);
    final identity = CliIdentity(
      invocation.command,
      selection.root,
      selection.policyPath,
      report.policyHash,
    );
    if (!actual) {
      return renderer.write(CliOutcome.inspection(identity, report));
    }
    final result = CliOutcome(
      identity,
      CliStatus.parse(report.status),
      invocation.exportPayload,
      exportDiagnostics(report),
      projectVersions: report.projectVersions,
    );
    if (report.payload['policy_valid'] != true) return renderer.write(result);
    return _export(invocation, selection, renderer, (
      result,
      (dictionary) =>
          _renderObserved(report, invocation, selection.policyPath, dictionary),
    ));
  }

  // A single admitted load supplies policy identity and diagnostics to either a
  // completed query or export. Keeping publication here prevents an export write
  // from bypassing load failure and cancellation.
  // Active vocabulary usage errors share the accepted-load publication boundary.
  // ignore: halstead-volume, source-lines-of-code
  Future<int> _runPolicy(
    Invocation invocation,
    RepositorySelection selection,
    CliRenderer renderer,
  ) async {
    final loaded = await loadPlanWithFormats(
      selection,
      formats: () => bindings.formats,
      cancelled: cancelled,
      evaluateExamples: invocation.command == 'validate',
    );
    final identity = CliIdentity(
      invocation.command,
      selection.root,
      selection.policyPath,
      loaded.policyHash,
    );
    final diagnostics = loaded.diagnostics.map(cliPolicyDiagnostic).toList();
    final plan = loaded.plan;
    final exporting = invocation.command == 'export';
    if (plan != null && !exporting) {
      try {
        invocation.admitDependency(plan.formatsByNamespace);
      } on FormatException catch (error) {
        return cliUsage(renderer.streams, invocation.command, error.message);
      }
      return renderer.write(_query(invocation, plan, identity, diagnostics));
    }
    final result = CliOutcome(
      identity,
      plan == null ? CliStatus.parse(loaded.status) : CliStatus.ok,
      exporting ? invocation.exportPayload : null,
      diagnostics,
    );
    if (plan == null) return renderer.write(result);
    return _export(invocation, selection, renderer, (
      result,
      (dictionary) => invocation.options['--format'] == 'html'
          ? formatExplorerHtml(
              plan,
              selection.policyPath,
              outputPath: invocation.options['--out'],
              dictionary: dictionary,
            )
          : formatMermaid(plan, identity.policyHash as String),
    ));
  }

  Future<int> _export(
    Invocation invocation,
    RepositorySelection selection,
    CliRenderer renderer,
    (CliOutcome, String Function(Map<String, Object?>?)) publication,
  ) async {
    final (result, render) = publication;
    final dictionaryPath = invocation.options['--explorer-dictionary'];
    Map<String, Object?>? dictionary;
    if (dictionaryPath != null) {
      try {
        dictionary = readExplorerDictionary(selection.root, dictionaryPath);
      } on FileSystemException catch (error) {
        return renderer.write(
          result.withExportError(
            'EXPORT_DICTIONARY_READ_FAILED',
            error.toString(),
            dictionaryPath,
          ),
        );
      } on FormatException catch (error) {
        return renderer.write(
          result.withExportError(
            'EXPORT_DICTIONARY_INVALID',
            error.message,
            dictionaryPath,
          ),
        );
      }
    }
    return renderer.export(
      result,
      RenderedExport(
        selection,
        render(dictionary),
        invocation.options['--out'],
        invocation.options.containsKey('--overwrite'),
        dictionaryPath: dictionaryPath,
      ),
    );
  }
}

String _renderObserved(
  Report report,
  Invocation invocation,
  String policyPath,
  Map<String, Object?>? dictionary,
) {
  final graph = observedMap(report);
  if (invocation.options['--format'] != 'html') return observedMermaid(graph);
  graph['source'] = explorerSource(policyPath, invocation.options['--out']);
  return explorerPage(graph, dictionary);
}

bool _writeInformation(List<String> args, CliStreams streams) {
  if (args.length == 1 && args.single == '--version') {
    streams.stdout.writeln('archway $archwayVersion');
    return true;
  }
  if ((args.length == 1 && args.single == '--help') ||
      (args.length == 2 &&
          Invocation.commands.contains(args.first) &&
          args.last == '--help')) {
    streams.stdout.writeln(
      invocationHelp(args.length == 2 ? args.first : null),
    );
    return true;
  }
  return false;
}

Future<String> _admitRoot(String? selected) async {
  try {
    final root = await PhysicalPaths.canonical(
      selected ?? Directory.current.path,
    );
    if (await Directory(root).exists()) return root;
  } on FileSystemException catch (error) {
    // Win32 FILE_NOT_FOUND / PATH_NOT_FOUND / DIRECTORY; POSIX ENOENT /
    // ENOTDIR. Win32 20 is BAD_UNIT, an operational error, not ENOTDIR.
    final invalidRootCodes = Platform.isWindows ? {2, 3, 267} : {2, 20};
    if (!invalidRootCodes.contains(error.osError?.errorCode)) rethrow;
  }
  throw const FormatException('--root must select an existing directory.');
}

CliOutcome _query(
  Invocation invocation,
  Plan plan,
  CliIdentity identity,
  List<Map<String, Object?>> diagnostics,
) => switch (invocation.command) {
  'validate' => CliOutcome(identity, CliStatus.ok, {
    'policy_valid': true,
    'projects': plan.projectCount,
    'nodes': plan.nodeCount,
  }, diagnostics),
  'owner' => _ownerQuery(
    plan.owner(invocation.operands.single),
    identity,
    diagnostics,
  ),
  'allows' when invocation.options.containsKey('--dependency') => _namedQuery(
    invocation,
    plan,
    identity,
    diagnostics,
  ),
  'allows' => _allowsQuery(invocation, plan, identity, diagnostics),
  'node' => _nodeQuery(invocation, plan, identity, diagnostics),
  'subsystem' => _subsystemQuery(invocation, plan, identity, diagnostics),
  _ => throw StateError('Unadmitted query command: ${invocation.command}.'),
};

CliOutcome _ownerQuery(
  Ownership owner,
  CliIdentity identity,
  List<Map<String, Object?>> diagnostics,
) => CliOutcome(
  identity,
  owner.ownerId == null ? CliStatus.negative : CliStatus.ok,
  owner.toJson(),
  diagnostics,
);

// ID and exact-file modes share a decision, but their public context fields
// differ. Keep that decision and its matching projection in one route.
// ignore: halstead-volume
CliOutcome _allowsQuery(
  Invocation invocation,
  Plan plan,
  CliIdentity identity,
  List<Map<String, Object?>> diagnostics,
) {
  final from = invocation.operands[0];
  final to = invocation.operands[1];
  final paths = invocation.options.containsKey('--paths');
  final unknown = paths
      ? null
      : [from, to].where((id) => !plan.containsNode(id)).firstOrNull;
  if (unknown != null) return _unknownNode(identity, unknown, diagnostics);
  final pair = paths ? plan.pathPermission(from, to) : null;
  final decision = pair?.decision ?? plan.allows(from, to);
  return CliOutcome(
    identity,
    decision.decision == 'allowed' ? CliStatus.ok : CliStatus.negative,
    {
      if (pair != null) ...{
        'mode': 'paths',
        'policy_only': true,
        'decision_scope': 'file',
        'priority_unknown': pair.priorityUnknown,
        'from': pair.from.toJson(),
        'to': pair.to.toJson(),
      } else ...{
        'mode': 'ids',
        'policy_only': true,
        'decision_scope': 'module',
        'from_id': from,
        'to_id': to,
      },
      'policy_decision': decision.decision,
      'reason': decision.reason,
      'rule_pointer': decision.rulePointer,
    },
    diagnostics,
  );
}

CliOutcome _namedQuery(
  Invocation invocation,
  Plan plan,
  CliIdentity identity,
  List<Map<String, Object?>> diagnostics,
) {
  final dependency = invocation.operands[1];
  final specifier = invocation.options['--specifier'];
  final target = invocation.options['--target-file'];
  final permission = plan.namedPermission(
    invocation.operands[0],
    dependency,
    specifier: specifier,
    targetFile: target,
  );
  final decision = permission.decision;
  return CliOutcome(
    identity,
    decision.decision == 'allowed' ? CliStatus.ok : CliStatus.negative,
    {
      'mode': 'dependency',
      'policy_only': true,
      'decision_scope': 'file',
      'from': permission.from.toJson(),
      'to': {
        'dependency': dependency,
        'specifier': ?specifier,
        'target_file': ?target,
      },
      'policy_decision': decision.decision,
      'reason': decision.reason,
      'rule_pointer': decision.rulePointer,
      'priority_unknown': permission.priorityUnknown,
    },
    diagnostics,
  );
}

// Catalogue, ID and path selection are the three admitted node modes. Keep
// their payload and negative/unknown distinctions together at this boundary.
// ignore: halstead-volume
CliOutcome _nodeQuery(
  Invocation invocation,
  Plan plan,
  CliIdentity identity,
  List<Map<String, Object?>> diagnostics,
) {
  final options = invocation.options;
  final targetPath = options['--path'];
  if (targetPath == null && invocation.operands.isEmpty) {
    return CliOutcome(
      identity,
      CliStatus.ok,
      plan.catalogue(
        offset: int.parse(options['--offset'] ?? '0'),
        limit: switch (options['--limit']) {
          final String raw => int.parse(raw),
          null => null,
        },
      ),
      diagnostics,
    );
  }
  if (targetPath != null) {
    final owner = plan.owner(targetPath);
    return CliOutcome(
      identity,
      owner.ownerId == null ? CliStatus.negative : CliStatus.ok,
      {
        'mode': 'path',
        'ownership': owner.toJson(),
        'node': switch (owner.ownerId) {
          final String id => plan.node(id),
          null => null,
        },
      },
      diagnostics,
    );
  }
  final id = invocation.operands.single;
  final node = plan.node(id);
  return node == null
      ? _unknownNode(identity, id, diagnostics)
      : CliOutcome(identity, CliStatus.ok, {
          'mode': 'id',
          'node': node,
        }, diagnostics);
}

CliOutcome _subsystemQuery(
  Invocation invocation,
  Plan plan,
  CliIdentity identity,
  List<Map<String, Object?>> diagnostics,
) {
  if (invocation.operands.isEmpty) {
    return CliOutcome(
      identity,
      CliStatus.ok,
      plan.subsystemCatalogue(),
      diagnostics,
    );
  }
  final id = invocation.operands.single;
  final subsystem = plan.subsystem(id);
  return subsystem == null
      ? CliOutcome(identity, CliStatus.error, null, [
          ...diagnostics,
          cliDiagnostic(
            'UNKNOWN_SUBSYSTEM_ID',
            'error',
            'Unknown subsystem ID: $id.',
          ),
        ])
      : CliOutcome(identity, CliStatus.ok, {
          'mode': 'id',
          'subsystem': subsystem,
        }, diagnostics);
}

CliOutcome _unknownNode(
  CliIdentity identity,
  String id,
  List<Map<String, Object?>> diagnostics,
) => CliOutcome(identity, CliStatus.error, null, [
  ...diagnostics,
  cliDiagnostic('UNKNOWN_NODE_ID', 'error', 'Unknown node ID: $id.'),
]);

Future<CliOutcome> _setup(String root, String? offline) async {
  final identity = CliIdentity('setup', root);
  try {
    await installComponent(
      typeScriptComponent,
      userStore(),
      root,
      offline: offline == null ? null : File(offline),
    );
    return CliOutcome(identity, CliStatus.ok, {
      'language': 'typescript',
      'digest': 'sha256:${typeScriptComponent.digest}',
    }, []);
  } on Exception catch (error) {
    return CliOutcome(identity, CliStatus.error, null, [
      cliDiagnostic('SETUP_FAILED', 'error', error.toString()),
    ]);
  }
}

Future<CliOutcome> _initialize(Invocation invocation, String root) async {
  final identity = CliIdentity('init', root);
  final InitResult result;
  try {
    result = await Bootstrap().initialize(
      root,
      invocation.options['--template'] as String,
      invocation.options.containsKey('--dry-run'),
      skillBody: invocation.options.containsKey('--no-skill')
          ? null
          : skillBody,
    );
  } on FileSystemException catch (error) {
    return _initFailure(identity, 'INIT_PREPARATION_FAILED', error);
    // Unsupported filesystem operations must remain CLI failure envelopes.
    // ignore: avoid_catching_errors
  } on UnsupportedError catch (error) {
    return _initFailure(identity, 'INIT_UNAVAILABLE', error);
    // Invalid SDK filesystem arguments must remain CLI failure envelopes.
    // ignore: avoid_catching_errors
  } on ArgumentError catch (error) {
    return _initFailure(identity, 'INIT_UNAVAILABLE', error);
  }
  return _initOutcome(identity, result);
}

CliOutcome _initFailure(CliIdentity identity, String code, Object error) =>
    CliOutcome(identity, CliStatus.error, null, [
      cliDiagnostic(code, 'error', error.toString()),
    ]);

CliOutcome _initOutcome(CliIdentity identity, InitResult result) => CliOutcome(
  identity,
  {'planned', 'created'}.contains(result.outcome)
      ? CliStatus.ok
      : CliStatus.error,
  {
    'template': result.template,
    'dry_run': result.dryRun,
    'outcome': result.outcome,
    'planned_paths': result.plannedPaths,
    'planned_files': result.plannedFiles
        .map((f) => {'path': f.path, 'content': f.content})
        .toList(),
    'created_paths': result.createdPaths,
    'residual_paths': result.residualPaths,
    'conflicting_paths': result.conflictingPaths,
  },
  result.diagnostics
      .map(
        (d) => cliDiagnostic(
          d.code,
          'error',
          d.message,
          path: d.path,
          hints: [
            'Inspect the named paths and explicitly choose whether to keep, recover, or remove them before retrying.',
          ],
        ),
      )
      .toList(),
);
