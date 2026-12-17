import 'dart:convert';
import 'dart:io';

import '../core/assessment/report.dart';
import '../core/plan/plan.dart';
import '../core/plan/policy_definition.dart';
import '../core/plan/repository_path.dart';
import 'explorer_template.g.dart';
import 'export_file.dart';
import 'package_version.g.dart';

export 'export_file.dart' show RenderedExport;

const archwayVersion = packageVersion;

String formatExplorerHtml(
  Plan plan,
  String policyPath, {
  required String? outputPath,
  Map<String, Object?>? dictionary,
}) {
  final graph = {
    'source': _explorerSource(policyPath, outputPath),
    'root_layers': plan.rootLayersJson,
    'subsystems': [
      for (final group in plan.subsystems) _explorerSubsystem(plan, group),
    ],
    'modules': [
      for (final node in plan.nodes)
        {
          'id': node.id,
          'parent_id': node.parentId,
          'responsibility': node.responsibility,
          'owns': node.owns,
          'public': node.public,
          'contracts': node.contracts,
        },
    ],
    'links': [
      for (final node in plan.nodes)
        for (final target in node.allows) {'from': node.id, 'to': target},
    ],
  };
  final page = utf8.decode(zlib.decode(base64Decode(explorerTemplate)));
  final pageWithDictionary = dictionary == null
      ? page
      : _embedExplorerJson(page, 'archway-explorer-dictionary', dictionary);
  return _embedExplorerJson(pageWithDictionary, 'archway-data', graph);
}

Map<String, String> _explorerSource(String policyPath, String? outputPath) {
  // --out is normalized relative to the project. Stdout assumes a root file.
  final depth = '/'.allMatches(outputPath ?? '').length;
  return {
    'policy_path': policyPath,
    'project_root': depth == 0 ? './' : '../' * depth,
  };
}

String _embedExplorerJson(
  String page,
  String slotId,
  Map<String, Object?> payload,
) {
  // Script elements use raw text even for application/json. Escape every
  // opening delimiter, including closing tags and HTML comment openers.
  final json = jsonEncode(payload).replaceAll('<', r'\u003c');
  final slot = '<script type="application/json" id="$slotId">';
  return page.replaceFirst(slot, '$slot$json');
}

// Keep only direct children. Exporting the full query for each subsystem
// would repeat every ancestor chain in deeply nested policies.
Map<String, Object?> _explorerSubsystem(Plan plan, PlanSubsystem group) => {
  'id': group.id,
  'parent_id': group.parentId,
  'responsibility': group.responsibility,
  'children': [
    for (final id in plan.childrenByParent[group.id] ?? const <String>[])
      {'id': id},
  ],
  'layers': group.layers?.map((layer) => layer.toJson()).toList(),
};

class CliStreams {
  final StringSink stdout;
  final StringSink stderr;
  const CliStreams(this.stdout, this.stderr);
}

// The diagnostic boundary exposes its schema fields directly to every command
// producer.
// ignore: number-of-parameters
Map<String, Object?> cliDiagnostic(
  String code,
  String severity,
  String message, {
  String? pointer,
  String? path,
  List<String> hints = const [],
}) => {
  'code': code,
  'severity': severity,
  'message': message,
  'rule_pointer': pointer,
  'source_range': null,
  'project_id': null,
  'path': path,
  'recovery_hints': hints,
};

Map<String, Object?> cliPolicyDiagnostic(PolicyDiagnostic diagnostic) =>
    cliDiagnostic(
      diagnostic.code,
      diagnostic.severity,
      diagnostic.message,
      pointer: diagnostic.rulePointer,
      path: diagnostic.path,
    );

int cliUsage(
  CliStreams streams,
  String? command,
  String message, {
  Map<String, Object?>? exportPayload,
}) => cliFailure(
  streams,
  command,
  'USAGE_ERROR',
  message,
  usage: true,
  exportPayload: exportPayload,
);

// Failure rendering assembles one common command/error envelope, including
// export's alternate stream.
// ignore: number-of-parameters
int cliFailure(
  CliStreams streams,
  String? command,
  String code,
  String message, {
  bool usage = false,
  Map<String, Object?>? exportPayload,
}) {
  return CliRenderer(streams).write(
    CliOutcome(
      CliIdentity(command, null),
      usage ? CliStatus.usageError : CliStatus.error,
      command == 'export'
          ? exportPayload ?? {'format': null, 'out': null}
          : null,
      [cliDiagnostic(code, 'error', message)],
    ),
  );
}

/// The admitted invocation and policy identity attached to one result.
class CliIdentity {
  final String? command;
  final String? root;
  final String? policyPath;
  final String? policyHash;
  const CliIdentity(
    this.command,
    this.root, [
    this.policyPath,
    this.policyHash,
  ]);
}

/// Public completion states bind their wire name to the required exit code.
enum CliStatus {
  ok('ok', 0),
  negative('negative', 1),
  invalidPolicy('invalid_policy', 2),
  incomplete('incomplete', 2),
  error('error', 2),
  usageError('usage_error', 64);

  final String wireName;
  final int exitCode;
  const CliStatus(this.wireName, this.exitCode);

  factory CliStatus.parse(String status) =>
      values.singleWhere((value) => value.wireName == status);
}

/// A completed public result. Exit status and transport data cannot diverge.
class CliOutcome {
  final CliIdentity identity;
  final CliStatus status;
  final Object? payload;
  final List<Map<String, Object?>> diagnostics;
  final String? adapterVersion;
  final String? analysisRuntimeVersion;

  CliOutcome(
    this.identity,
    this.status,
    this.payload,
    List<Map<String, Object?>> diagnostics,
  ) : diagnostics = List.unmodifiable(diagnostics),
      adapterVersion = null,
      analysisRuntimeVersion = null;

  CliOutcome.inspection(this.identity, Report report)
    : status = CliStatus.parse(report.status),
      payload = report.payload,
      diagnostics = List.unmodifiable(report.diagnostics),
      adapterVersion = report.adapterVersion,
      analysisRuntimeVersion = report.analysisRuntimeVersion;

  int get exitCode => status.exitCode;

  CliOutcome withExportError(String code, String message, String path) =>
      CliOutcome(identity, CliStatus.error, payload, [
        ...diagnostics,
        cliDiagnostic(code, 'error', message, path: path),
      ]);

  Map<String, Object?> toJson() => {
    'command': identity.command,
    'schema_version': 3,
    'tool_versions': {
      'archway': archwayVersion,
      'dart_adapter': adapterVersion,
      'dart_sdk': analysisRuntimeVersion,
    },
    'resolved_root': identity.root,
    'policy_path': identity.policyPath,
    'policy_hash': identity.policyHash,
    'status': status.wireName,
    'exit_code': exitCode,
    'diagnostics': [...diagnostics]..sort(_compareDiagnostics),
    'payload': payload,
  };
}

int _compareDiagnostics(Map<String, Object?> a, Map<String, Object?> b) {
  for (final key in ['path', 'code', 'rule_pointer', 'project_id', 'message']) {
    final av = a[key] as String?;
    final bv = b[key] as String?;
    final comparison = av == null
        ? (bv == null ? 0 : -1)
        : bv == null
        ? 1
        : comparePlanText(av, bv);
    if (comparison != 0) return comparison;
  }
  return 0;
}

/// Publishes completed results and owns export's file/stdout/stderr protocol.
class CliRenderer {
  final CliStreams streams;
  final bool text;
  const CliRenderer(this.streams, {this.text = false});

  int write(CliOutcome result) {
    if (text) {
      _CliText(streams.stdout).write(result);
      return result.exitCode;
    }
    final exporting = result.identity.command == 'export';
    if (!exporting || result.diagnostics.isNotEmpty) {
      final output = exporting ? streams.stderr : streams.stdout;
      output.writeln(jsonEncode(result.toJson()));
    }
    return result.exitCode;
  }

  Future<int> export(CliOutcome result, RenderedExport renderedExport) async {
    final completed = renderedExport.outputPath == null
        ? result
        : await _writeExport(result, renderedExport);
    if (completed.exitCode == 0 && renderedExport.outputPath == null) {
      streams.stdout.write(renderedExport.document);
    }
    return write(completed);
  }

  Future<CliOutcome> _writeExport(
    CliOutcome result,
    RenderedExport renderedExport,
  ) async {
    final out = renderedExport.outputPath;
    if (out == null) return result;
    try {
      await writeExportFile(renderedExport);
      return result;
    } on FileSystemException catch (error) {
      return result.withExportError(
        error is ExportTargetExists || error is PathExistsException
            ? 'EXPORT_TARGET_EXISTS'
            : 'EXPORT_WRITE_FAILED',
        error.toString(),
        out,
      );
      // Unsupported filesystem operations must remain CLI failure envelopes.
      // ignore: avoid_catching_errors
    } on UnsupportedError catch (error) {
      return result.withExportError(
        'EXPORT_WRITE_FAILED',
        error.toString(),
        out,
      );
    }
  }
}

/// Formats explicit operational text from completed outcomes, without transport.
class _CliText {
  final StringSink out;
  const _CliText(this.out);

  void write(CliOutcome result) {
    out.writeln('${result.identity.command}: ${result.status.wireName}');
    final policy = result.identity.policyPath;
    if (policy != null) out.writeln('Policy: $policy');
    final payload = result.payload;
    if (payload is Map<String, Object?>) _writeSummary(payload);
    final inspection =
        result.identity.command == 'check' &&
        payload is Map<String, Object?> &&
        payload['policy_valid'] == true;
    _writeDiagnostics(
      'diagnostics',
      result.diagnostics,
      policy,
      check: inspection,
    );
    if (result.identity.command == 'check' && payload is Map<String, Object?>) {
      _writeInspection(payload, policy);
    }
  }

  void _writeInspection(Map<String, Object?> payload, String? policy) {
    if (payload['policy_valid'] != true) {
      _writeChannels(
        ['violations', 'unknowns', 'warnings', 'tool_errors'],
        payload,
        policy,
      );
      return;
    }
    final view = InspectionTextView(payload);
    out.writeln('Failed assignments: ${view.failedAssignmentCount}');
    _writeDiagnostics(
      'tool_errors',
      payload['tool_errors'] as List<Object?>,
      policy,
      check: true,
    );
    _writeDiagnostics('unknowns', view.independent, policy, check: true);
    if (view.assignments.isNotEmpty) out.writeln('unknowns:');
    for (final group in view.assignments) {
      _writeDiagnostic(
        group.diagnostic,
        policy,
        check: true,
        paths: group.paths.length > 1 ? group.paths : null,
      );
    }
    _writeChannels(['violations', 'warnings'], payload, policy);
  }

  void _writeChannels(
    List<String> channels,
    Map<String, Object?> payload,
    String? policy,
  ) {
    for (final channel in channels) {
      _writeDiagnostics(
        channel,
        payload[channel] as List<Object?>,
        policy,
        check: true,
      );
    }
  }

  void _writeSummary(Map<String, Object?> payload) {
    out.writeln('Projects: ${payload['projects']}; nodes: ${payload['nodes']}');
    if (payload['observed'] case final Map<String, Object?> observed) {
      out.writeln('Analysis complete: ${payload['analysis_complete']}');
      out.writeln(
        'Files: ${observed['files']}; analyzed: ${observed['analyzed_files']}; edges: ${observed['edges']}',
      );
      final coverage = payload['coverage'] as Map<String, Object?>;
      out.writeln(
        'Coverage: ${(coverage['projects'] as List<Object?>).length} projects; ${(coverage['files'] as List<Object?>).length} files',
      );
    }
  }

  void _writeDiagnostics(
    String channel,
    List<Object?> rows,
    String? policy, {
    bool check = false,
  }) {
    if (rows.isEmpty) return;
    out.writeln('$channel:');
    for (final row in rows.cast<Map<String, Object?>>()) {
      _writeDiagnostic(row, policy, check: check);
    }
  }

  void _writeDiagnostic(
    Map<String, Object?> row,
    String? policy, {
    required bool check,
    List<String>? paths,
  }) {
    out.writeln('  ${row['severity']} ${row['code']}: ${row['message']}');
    if (paths != null) {
      out.writeln('    Files: ${paths.length}');
      for (final path in paths) {
        out.writeln('    Path: $path');
      }
    } else if (row['path'] case final String path) {
      out.writeln('    Path: $path');
    }
    if (row['rule_pointer'] case final String pointer) {
      out.writeln('    Policy: ${policy ?? ''}#$pointer');
    }
    if (row['source_range'] case final Map<String, Object?> range) {
      out.writeln(
        '    Source: ${range['path']}${diagnosticCoordinates(range)}',
      );
    }
    if (check) _writeProjectAndHints(row);
  }

  void _writeProjectAndHints(Map<String, Object?> row) {
    if (row['project_id'] case final String project) {
      out.writeln('    Project: $project');
    }
    for (final hint in row['recovery_hints'] as List<Object?>) {
      out.writeln('    Hint: $hint');
    }
  }
}
