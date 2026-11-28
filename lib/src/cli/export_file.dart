import 'dart:io';

import 'package:path/path.dart' as p;

import '../io/file_output.dart';

final class ExportTargetExists extends FileSystemException {
  ExportTargetExists(String path) : super('Output target already exists', path);
}

Future<void> writeExport(
  String root,
  String filename,
  String content,
  bool overwrite,
) async {
  final components = filename.split('/');
  var parent = root;
  for (final component in components.take(components.length - 1)) {
    parent = p.join(parent, component);
    if (FileSystemEntity.typeSync(parent, followLinks: false) !=
        FileSystemEntityType.directory) {
      throw FileSystemException(
        'Output parent is not an ordinary directory',
        parent,
      );
    }
  }
  final output = File(p.join(parent, components.last));
  final type = FileSystemEntity.typeSync(output.path, followLinks: false);
  if (!overwrite && type != FileSystemEntityType.notFound) {
    throw ExportTargetExists(output.path);
  }
  if (type == FileSystemEntityType.notFound) {
    output.createSync(exclusive: true);
  }
  writeFileOutput(output, content);
}
