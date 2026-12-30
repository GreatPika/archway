import 'package:crypto/crypto.dart';

import '../../core/assessment/project_evidence.dart';
import '../../observations/guarded_inputs.dart';
import '../guarded_node/guarded_process.dart';
import '../scip/scip.dart';

typedef SourceRoute = ({String route, String physical});

final class GuardedAcquisition {
  final ProjectEvidence evidence;
  final GuardedInputs inputs;
  final GuardedProcess tool;
  GuardedAcquisition(this.evidence, this.inputs, this.tool);

  Future<ScipIndex> index({
    required Object data,
    required Iterable<MapEntry<String, SourceRoute>> routes,
  }) async {
    final bytes = await stockIndex(tool, inputs, data);
    if (tool.processes.cancelled) throw const FormatException();
    return ScipIndex.decode(
      bytes,
      root: Uri.file(inputs.root).toString(),
      sources: _sources(routes),
      cells: evidence.cells,
      maxBytes: GuardedProcess.indexLimit,
    );
  }

  void publish(
    Map<SourceCell, CellEvidence> batch,
    GapDiagnostics diagnostics,
  ) {
    if (batch.length != evidence.cells.length) {
      throw const FormatException('Unexpected cell count');
    }
    final ready = [
      for (final cell in evidence.cells)
        _stage(
          diagnostics,
          CellRecorder(evidence, cell).stage(),
          batch[cell] ?? (throw const FormatException()),
        ),
    ];
    if (inputs.recheck().isNotEmpty || !inputs.accepted) {
      throw const FormatException();
    }
    for (final recorder in ready) {
      if (tool.processes.cancelled) return;
      recorder.publish();
    }
  }

  Map<String, ScipSource> _sources(
    Iterable<MapEntry<String, SourceRoute>> routes,
  ) {
    final sources = <String, ScipSource>{};
    var remaining = GuardedProcess.indexLimit;
    for (final entry in routes) {
      final file = entry.key;
      final source = entry.value;
      final uri = Uri.file(source.physical).toString();
      if (sources[file] case final prior?) {
        if (prior.uri != uri) {
          throw const FormatException('Source disagreement');
        }
        continue;
      }
      final bytes = inputs.sourceBytes(
        source.route,
        source.physical,
        remaining,
      );
      remaining -= bytes.length;
      sources[file] = (file: file, uri: uri, bytes: bytes);
    }
    return sources;
  }
}

/// The profile must account for each admitted file in every requested context.
/// Verify all identities before the adapter resolves cross-file references.
final class GuardedProfile {
  final ScipIndex index;
  final Iterable<SourceCell> cells;
  GuardedProfile(this.index, this.cells);

  Future<Map<SourceCell, Object?>> read(
    GuardedProcess tool,
    GuardedInputs inputs,
    Object data,
  ) async {
    final rows = await tool.run(NodePhase.profile, inputs, data: data);
    if (!inputs.accepted || rows is! List<Object?>) {
      throw const FormatException('Profile response');
    }
    return _verify(rows);
  }

  Map<SourceCell, Object?> _verify(List<Object?> rows) {
    final expected = {
      for (final cell in cells) (cell.file, cell.contextId): cell,
    };
    if (rows.length != expected.length) {
      throw const FormatException('Profile coverage');
    }
    final hashes = {
      for (final source in index.sourcesByFile.values)
        source.file: sha256.convert(source.bytes).toString(),
    };
    final result = <SourceCell, Object?>{};
    for (final row in rows) {
      if (row case [
        final String file,
        final String id,
        final String hash,
        final payload,
      ]) {
        final cell = expected.remove((file, id));
        if (cell == null || hash != hashes[file]) {
          throw const FormatException('Profile identity');
        }
        result[cell] = payload;
      } else {
        throw const FormatException('Profile cell');
      }
    }
    return result;
  }
}

typedef GapDiagnostics = Iterable<EvidenceDiagnostic> Function(
  String file,
  CellEvidence evidence,
);

CellRecorder _stage(
  GapDiagnostics diagnostics,
  CellRecorder recorder,
  CellEvidence evidence,
) {
  if (evidence.coverage != WorkCoverage.partial &&
      (evidence.coverage != WorkCoverage.complete ||
          evidence.gaps.isNotEmpty)) {
    throw const FormatException('Invalid cell coverage');
  }
  recorder.begin();
  for (final fact in evidence.facts) {
    recorder.record(fact, fact.span.startColumn);
  }
  if (evidence.coverage == WorkCoverage.partial) {
    recorder.incomplete();
    for (final diagnostic in diagnostics(recorder.cell.file, evidence)) {
      recorder.unknown(diagnostic);
    }
  }
  return recorder;
}
