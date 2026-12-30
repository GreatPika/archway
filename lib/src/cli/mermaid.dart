import '../core/plan/plan.dart';

String formatMermaid(Plan plan, String hash) {
  final nodes = plan.declaredProjection();
  final ids = {for (var i = 0; i < nodes.length; i++) nodes[i].id: 'n$i'};
  final text = StringBuffer(
    '%% Declared module dependencies\n'
    '%% Policy hash: $hash\nflowchart LR\n',
  );
  for (final node in nodes) {
    text.writeln(
      '  ${ids[node.id]}["${_mermaidLabel(node.id)}: ${_mermaidLabel(node.responsibility)}"]',
    );
  }
  for (final node in nodes) {
    for (final target in node.allows) {
      text.writeln('  ${ids[node.id]} --> ${ids[target]}');
    }
  }
  return text.toString();
}

// Mermaid numeric entities keep every delimiter, control and Unicode rune out
// of the grammar. Encoding # and & also prevents user-supplied entities.
final _plainLabelCharacter = RegExp(r'^[A-Za-z0-9 ._-]$');

String _mermaidLabel(String value) => value.runes.map((rune) {
  final character = String.fromCharCode(rune);
  return _plainLabelCharacter.hasMatch(character) ? character : '#$rune;';
}).join();

String observedMermaid(Map<String, Object?> graph) {
  final text = StringBuffer(
    'flowchart LR\n  status["Observed dependencies · ${graph['status']}"]\n',
  );
  final nodes = <(String, String), String>{};
  String node(String kind, String label) =>
      nodes.putIfAbsent((kind, label), () {
        final id = 'n${nodes.length}';
        text.writeln('  $id["${_mermaidLabel(label)}"]');
        return id;
      });
  for (final edge in graph['links'] as List<Map<String, String>>) {
    final from = node('local', edge['from'] as String);
    final to = node(edge['kind'] as String, edge['to'] as String);
    text.writeln(
      '  $from -->|"${_mermaidLabel(edge['detail'] as String)}"| $to',
    );
  }
  _appendFindings(text, graph);
  return text.toString();
}

void _appendFindings(StringBuffer text, Map<String, Object?> graph) {
  var index = 0;
  for (final section in graph.entries) {
    if (section.value case final List<String> rows) {
      for (final row in rows) {
        text.writeln(
          '  detail${index++}["${section.key} · ${_mermaidLabel(row)}"]',
        );
      }
    }
  }
}
