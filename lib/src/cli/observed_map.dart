import '../core/assessment/report.dart';
import '../core/assessment/project_evidence.dart';

typedef _Row = Map<String, Object?>;

Iterable<_Row> _rows(Object? value) => (value as List<Object?>).cast<_Row>();

List<Map<String, Object?>> exportDiagnostics(Report report) {
  final issues = [
    ...report.diagnostics,
    for (final key in ['violations', 'unknowns', 'tool_errors', 'warnings'])
      ..._rows(report.payload[key]),
  ];
  if (report.status == 'incomplete' &&
      _rows(report.payload['unknowns']).isEmpty &&
      _rows(report.payload['tool_errors']).isEmpty) {
    issues.add(
      inspectionDiagnostic(
        'INSPECTION_INCOMPLETE',
        'Inspection did not cover every project and source.',
      ),
    );
  }
  return issues;
}

String _location(_Row row) {
  final range = row['source_range'] as _Row?;
  return range == null
      ? row['path'] as String? ?? ''
      : "${range['path']}${diagnosticCoordinates(range)}";
}

String _describe(_Row row) => [
  row['project_id'],
  row['context_id'],
  _location(row),
  row['code'],
  row['rule_pointer'],
  row['message'],
  if (row['dependency'] case final _Row dependency)
    "${dependency['kind']} ${dependency['source']} → ${dependency['target'] ?? '?'}",
  if (row['witness'] case final List<Object?> witness)
    for (final step in _rows(witness)) 'Witness ${_describe(step)}',
].whereType<String>().where((s) => s.isNotEmpty).join(' · ');

Map<String, Object?> observedMap(Report report) {
  final links = <Map<String, String>>[];
  final gaps = <String>[];
  _collectSites(report, links, gaps);
  return {
    'status': report.status,
    'links': links,
    'declarations': [
      for (final item in report.declarations) item.values.join(' · '),
    ],
    'gaps': [...gaps, ..._rows(report.payload['unknowns']).map(_describe)],
    for (final key in ['violations', 'warnings', 'tool_errors'])
      key: _rows(report.payload[key]).map(_describe).toList(),
    'diagnostics': report.diagnostics.map(_describe).toList(),
  };
}

String _edgeDetail(InspectionFactRow edge) => [
  edge.projectId,
  edge['context_id'],
  edge['kind'],
  edge['type_only'] == true ? 'type_only' : 'runtime',
  _location(edge),
  edge['specifier'],
  edge.namedTarget?.identity,
  edge.namedTarget?.entryFile,
].whereType<String>().join(' · ');

void _collectSites(
  Report report,
  List<Map<String, String>> links,
  List<String> gaps,
) {
  for (final edge in report.edges) {
    final resolution = edge['resolution'] as _Row;
    final named = edge.namedTarget;
    final target =
        named?.dependencyKey ??
        resolution['path'] ??
        resolution['canonical_file_uri'];
    final detail = _edgeDetail(edge);
    if (target is String) {
      links.add({
        'from': edge['source'] as String,
        'to': target,
        'detail': detail,
        'kind': resolution['kind'] as String,
      });
    } else {
      gaps.add(detail);
    }
  }
}
