import 'dart:convert';
import 'dart:io';

import '../inspection/report.dart';
import '../plan/policy_definition.dart';
import '../plan/repository_path.dart';
import 'export_file.dart';
import 'package_version.g.dart';

const archwayVersion = packageVersion;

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

  Map<String, Object?> toJson() => {
    'command': identity.command,
    'schema_version': 2,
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
  const CliRenderer(this.streams);

  int write(CliOutcome result) {
    final exporting = result.identity.command == 'export';
    if (!exporting || result.diagnostics.isNotEmpty) {
      final output = exporting ? streams.stderr : streams.stdout;
      output.writeln(jsonEncode(result.toJson()));
    }
    return result.exitCode;
  }

  Future<int> export(CliOutcome result, CliExport content) async {
    final completed = content.out == null
        ? result
        : await _writeExport(result, content);
    if (completed.exitCode == 0 && content.out == null) {
      streams.stdout.write(content.mermaid);
    }
    return write(completed);
  }

  Future<CliOutcome> _writeExport(CliOutcome result, CliExport content) async {
    final out = content.out;
    if (out == null) return result;
    try {
      await writeExport(
        content.selection,
        out,
        content.mermaid,
        content.overwrite,
      );
      return result;
    } on FileSystemException catch (error) {
      return _exportFailure(
        result,
        out,
        error,
        error is ExportTargetExists || error is PathExistsException
            ? 'EXPORT_TARGET_EXISTS'
            : 'EXPORT_WRITE_FAILED',
      );
      // Unsupported filesystem operations must remain CLI failure envelopes.
      // ignore: avoid_catching_errors
    } on UnsupportedError catch (error) {
      return _exportFailure(result, out, error, 'EXPORT_WRITE_FAILED');
    }
  }
}

CliOutcome _exportFailure(
  CliOutcome result,
  String out,
  Object error,
  String code,
) => CliOutcome(result.identity, CliStatus.error, result.payload, [
  ...result.diagnostics,
  cliDiagnostic(code, 'error', error.toString(), path: out),
]);

/// A rendered diagram with its admitted policy selection and selected transport.
class CliExport {
  final RepositorySelection selection;
  final String mermaid;
  final String? out;
  final bool overwrite;
  const CliExport(this.selection, this.mermaid, this.out, this.overwrite);
}
