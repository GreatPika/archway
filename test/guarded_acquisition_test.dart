import 'package:archway/src/adapters/guarded_scip/acquisition.dart';
import 'package:archway/src/adapters/scip/scip.dart';
import 'package:archway/src/core/assessment/project_evidence.dart';
import 'package:archway/src/observations/guarded_inputs.dart';
import 'package:test/test.dart';

import 'support/typescript_fixture.dart';

final _tool = installedTypeScriptTool();

void main() {
  for (final fault in ['failed', 'notAttempted', 'extra', 'hidden gap']) {
    test('rejects $fault without publishing earlier cells', () {
      final root = temporaryProject();
      final files = {'a.ts', 'b.ts'};
      final cells = [for (final file in files) SourceCell(file, 'app')];
      final evidence = ProjectEvidence(
        fixtureRequest(root, files),
        [ContextAdmission('app', {}, cells)],
        [],
        [],
        discoveryComplete: true,
      );
      final acquisition = GuardedAcquisition(
        evidence,
        GuardedInputs(root),
        _tool,
      );
      final batch = _invalidBatch(cells, fault);
      expect(evidence.cells, orderedEquals(cells));
      expect(
        () => acquisition.publish(batch, (_, _) => []),
        throwsFormatException,
      );
      expect(
        cells.map((c) => c.coverage),
        everyElement(WorkCoverage.notAttempted),
      );
    });
  }
}

Map<SourceCell, CellEvidence> _invalidBatch(
  List<SourceCell> cells,
  String fault,
) {
  const valid = (
    coverage: WorkCoverage.complete,
    facts: <DirectDependencyFact>[],
    gaps: <DirectSpan, String?>{},
  );
  return {
    cells.first: valid,
    cells.last: (
      coverage: switch (fault) {
        'failed' => WorkCoverage.failed,
        'notAttempted' => WorkCoverage.notAttempted,
        _ => WorkCoverage.complete,
      },
      facts: valid.facts,
      gaps: <DirectSpan, String?>{
        if (fault == 'hidden gap')
          (startLine: 1, startColumn: 1, endLine: 1, endColumn: 2): 'unknown',
      },
    ),
    if (fault == 'extra') SourceCell('c.ts', 'app'): valid,
  };
}
