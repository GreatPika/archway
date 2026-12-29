import 'package:yaml/yaml.dart';
// Pinned parser events preserve syntax that loadYaml intentionally discards.
// Parser events enforce syntax omitted by loadYaml in pinned yaml 3.1.4.
// ignore: implementation_imports
import 'package:yaml/src/parser.dart';
// The pinned YAML event types expose anchors and directives for rejection.
// ignore: implementation_imports
import 'package:yaml/src/event.dart';

Object? parsePolicyYaml(String source) {
  // Anchors, aliases, explicit tags and directives each require a literal
  // indicator. Quoted text and comments may trigger a harmless extra pass.
  final needsEvents =
      source.contains('&') ||
      source.contains('*') ||
      source.contains('!') ||
      source.contains('%');
  if (needsEvents) _validateYamlEvents(source);
  final Object? policy;
  try {
    policy = loadYaml(source);
  } on Object {
    // Keep parser errors ahead of loader errors even on malformed documents.
    if (!needsEvents) _validateYamlEvents(source);
    rethrow;
  }
  _validateYamlValues(policy);
  return policy;
}

// Check discarded syntax before loading any values when indicators occur.
// ignore: cyclomatic-complexity
void _validateYamlEvents(String source) {
  final parser = Parser(source);
  while (!parser.isDone) {
    final event = parser.parse();
    final forbidden = switch (event) {
      DocumentStartEvent(:final versionDirective, :final tagDirectives) =>
        tagDirectives.isNotEmpty ||
            (versionDirective != null &&
                (versionDirective.major != 1 || versionDirective.minor != 2)),
      AliasEvent() => true,
      // Pinned yaml spans start at node properties; implicit quoted/block
      // scalars also have tag '!', but their spans start at the scalar marker.
      ScalarEvent(:final anchor, :final tag, :final span) =>
        anchor != null ||
            (tag != null && (tag != '!' || span.text.startsWith('!'))),
      SequenceStartEvent(:final anchor, :final tag) =>
        anchor != null || tag != null,
      MappingStartEvent(:final anchor, :final tag) =>
        anchor != null || tag != null,
      _ => false,
    };
    if (forbidden) {
      throw const FormatException(
        'Expected YAML 1.2 without aliases, anchors, explicit tags or TAG directives.',
      );
    }
  }
}

void _validateYamlValues(Object? value) {
  if (value is Map<Object?, Object?>) {
    for (final entry in value.entries) {
      if (entry.key is! String || entry.key == '<<') {
        throw const FormatException(
          'YAML keys must be strings; merge keys are unsupported.',
        );
      }
      _validateYamlValues(entry.value);
    }
  } else if (value is List<Object?>) {
    for (final item in value) {
      _validateYamlValues(item);
    }
  } else if (value is num && !value.isFinite) {
    throw const FormatException('Non-finite YAML scalars are unsupported.');
  }
}
