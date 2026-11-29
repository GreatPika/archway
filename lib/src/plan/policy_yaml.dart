import 'package:yaml/yaml.dart';
// Pinned parser events preserve syntax that loadYaml intentionally discards.
// Parser events enforce syntax omitted by loadYaml in pinned yaml 3.1.4.
// ignore: implementation_imports
import 'package:yaml/src/parser.dart';
// The pinned YAML event types expose anchors and directives for rejection.
// ignore: implementation_imports
import 'package:yaml/src/event.dart';

// Parser-event admission enumerates the supported YAML subset before loading
// any values.
// ignore: halstead-volume, cyclomatic-complexity
Object? parsePolicyYaml(String source) {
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
  final policy = loadYaml(source);
  _validateYamlValues(policy);
  return policy;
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
