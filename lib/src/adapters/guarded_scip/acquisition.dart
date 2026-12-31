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

  Future<GuardedProfile> index({
    required Object data,
    required Iterable<MapEntry<String, SourceRoute>> routes,
    required RetainReference retainReference,
  }) async {
    final bytes = await stockIndex(tool, inputs, data);
    if (tool.processes.cancelled) throw const FormatException();
    final (sources, hashes) = _sources(routes);
    final index = ScipIndex.decode(
      bytes,
      root: Uri.file(inputs.root).toString(),
      sources: sources,
      cells: evidence.cells,
      retainReference: retainReference,
      maxBytes: GuardedProcess.indexLimit,
    );
    return GuardedProfile(index, evidence.cells, hashes);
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

  (Map<String, ScipSource>, Map<String, String>) _sources(
    Iterable<MapEntry<String, SourceRoute>> routes,
  ) {
    final sources = <String, ScipSource>{};
    final hashes = <String, String>{};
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
      final snapshot = inputs.readSource(
        source.route,
        source.physical,
        remaining,
      );
      remaining -= snapshot.bytes.length;
      sources[file] = (file: file, uri: uri, bytes: snapshot.bytes);
      hashes[file] = snapshot.hash;
    }
    return (sources, hashes);
  }
}

/// The profile must account for each admitted file in every requested context.
/// Verify all identities before the adapter resolves cross-file references.
final class GuardedProfile {
  final ScipIndex index;
  final Iterable<SourceCell> cells;
  final Map<String, String> _hashes;
  GuardedProfile(this.index, this.cells, this._hashes);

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
    final result = <SourceCell, Object?>{};
    for (final row in rows) {
      if (row case [
        final String file,
        final String id,
        final String hash,
        final payload,
      ]) {
        final cell = expected.remove((file, id));
        if (cell == null || hash != _hashes[file]) {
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
