import 'dart:convert';
import 'dart:io';

import '../../tool/validation/json_values.dart' show sameJson;
import '../support/json_values.dart';

Map<String, Object?> readContractJson(Directory directory, String file) =>
    jsonObject(jsonDecode(File('${directory.path}/$file').readAsStringSync()));

List<Map<String, Object?>> readFixtureIndex(Directory directory) {
  final index = File('${directory.path}/fixture-index.json');
  final rows = jsonObjects(jsonDecode(index.readAsStringSync()));
  for (final row in rows) {
    final file = row['file'] as String;
    row['schema'] = switch (file) {
      _ when file.startsWith('fixtures/policy-') => 'policy',
      _ when file.startsWith('fixtures/export-') => 'export-diagnostics',
      _ => 'public-result',
    };
    row['valid'] = !row.containsKey('rejection');
  }
  return rows;
}

// Build the failing input by undoing its independently specified repair.
Map<String, Object?> readFixture(
  Directory directory,
  Map<String, Object?> row,
) {
  if (row['base'] case final String base) {
    final value = readContractJson(directory, base);
    final rejection = jsonObject(row['rejection']);
    for (final change in jsonObjects(rejection['changes']).reversed) {
      _undoRepair(value, change);
    }
    return value;
  }
  return readContractJson(directory, row['file'] as String);
}

void _undoRepair(Map<String, Object?> value, Map<String, Object?> change) {
  final path = change['at'] as List<Object?>;
  final parent = fixtureParent(value, path);
  final key = path.last;
  final after = change.containsKey('after');
  if (parent is List<Object?> && key is int) {
    if (!after) {
      parent.insert(key, change['before']);
    } else if (sameJson(parent[key], change['after'])) {
      parent[key] = change['before'];
    } else {
      throw FormatException('Fixture base differs at $path');
    }
    return;
  }
  final map = jsonObject(parent);
  if (map.containsKey(key) != after || !sameJson(map[key], change['after'])) {
    throw FormatException('Fixture base differs at $path');
  }
  if (change.containsKey('before')) {
    map[key as String] = change['before'];
  } else {
    map.remove(key);
  }
}

Object? fixtureParent(Map<String, Object?> value, List<Object?> path) {
  Object? parent = value;
  for (final key in path.take(path.length - 1)) {
    parent = key is int
        ? (parent as List<Object?>)[key]
        : jsonObject(parent)[key];
  }
  return parent;
}
