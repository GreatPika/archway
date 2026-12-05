import 'dart:convert';
import 'dart:io';

import 'package:yaml/yaml.dart';

Future<void> replaceYamlScalar(
  File file,
  List<String> path,
  String before,
  String after,
) async {
  final location = '${file.path}: ${path.join('.')}';
  final text = await file.readAsString();
  final scalar = _findScalar(text, path);
  if (scalar == null || scalar.value != before) {
    throw StateError('Expected YAML scalar ${jsonEncode(before)} at $location');
  }
  if (before == after) {
    throw StateError('Replacement YAML scalar must differ at $location');
  }
  await file.writeAsString(
    text.replaceRange(
      scalar.span.start.offset,
      scalar.span.end.offset,
      jsonEncode(after),
    ),
  );
  final written = _findScalar(await file.readAsString(), path);
  if (written?.value != after) {
    throw StateError(
      'Expected written YAML scalar ${jsonEncode(after)} at $location',
    );
  }
}

YamlScalar? _findScalar(String text, List<String> path) {
  YamlNode? node;
  try {
    node = loadYamlNode(text);
  } on YamlException {
    return null;
  }
  for (final key in path) {
    if (node is! YamlMap) return null;
    node = node.nodes[key];
  }
  return node is YamlScalar ? node : null;
}
