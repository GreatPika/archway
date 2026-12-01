import 'dart:io';

import 'package:path/path.dart' as p;

import '../io/file_output.dart';
import '../plan/policy_definition.dart';

final class ExportTargetExists extends FileSystemException {
  ExportTargetExists(String path) : super('Output target already exists', path);
}

// Keep parent admission, exclusive reservation, policy protection and writing in
// their required order, with failed-Future delivery for synchronous failures.
// ignore: halstead-volume
Future<void> writeExport(
  RepositorySelection selection,
  String filename,
  String content,
  bool overwrite,
) => Future<void>.sync(() {
  final components = filename.split('/');
  var parent = selection.root;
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
  } else if (type == FileSystemEntityType.file) {
    _requireDistinctPolicy(selection, output);
  }
  writeFileOutput(output, content);
});

void _requireDistinctPolicy(RepositorySelection selection, File output) {
  final selected = File(p.join(selection.root, selection.policyPath));
  final bool sameFile;
  try {
    // Native identity compares final entries without following final links.
    final policy = selected.resolveSymbolicLinksSync();
    if (FileSystemEntity.typeSync(policy, followLinks: false) !=
        FileSystemEntityType.file) {
      throw FileSystemException(
        'Selected policy is not an ordinary file',
        policy,
      );
    }
    sameFile = FileSystemEntity.identicalSync(policy, output.path);
  } on FileSystemException catch (error, stackTrace) {
    // Identity failures are never destination-creation conflicts.
    Error.throwWithStackTrace(
      FileSystemException(
        'Cannot establish selected policy and output identity: ${error.message}',
        output.path,
        error.osError,
      ),
      stackTrace,
    );
  }
  if (sameFile) {
    throw FileSystemException(
      'Output is the selected policy file',
      output.path,
    );
  }
}
