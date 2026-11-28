import 'dart:convert';
import 'dart:io';

import 'json_values.dart';

Future<Directory> createExternalBudgetPackage(int fileCount) async {
  final external = await Directory.systemTemp.createTemp('archway-budget-');
  final lib = await Directory('${external.path}/lib').create();
  await File('${external.path}/pubspec.yaml').writeAsString(
    'name: budget_package\nenvironment:\n  sdk: ">=3.13.0 <4.0.0"\n',
  );
  for (var i = 0; i < fileCount; i++) {
    File('${lib.path}/c${i.toString().padLeft(6, '0')}.dart').createSync();
  }
  return external;
}

Future<void> selectBudgetPackage(Directory root, Directory external) async {
  final config = File('${root.path}/.dart_tool/package_config.json');
  final content = jsonObject(jsonDecode(await config.readAsString()));
  jsonObjects(content['packages']).add({
    'name': 'budget_package',
    'rootUri': external.uri.toString(),
    'packageUri': 'lib/',
    'languageVersion': '3.13',
  });
  await config.writeAsString(jsonEncode(content));
}
