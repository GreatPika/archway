import 'dart:io';

import 'package:path/path.dart' as p;

import '../io/file_output.dart';
import '../core/plan/policy_definition.dart';

final class ExportTargetExists extends FileSystemException {
  ExportTargetExists(String path) : super('Output target already exists', path);
}

/// A rendered diagram with its admitted policy selection and selected transport.
class RenderedExport {
  final RepositorySelection selection;
  final String document;
  final String? outputPath;
  final bool overwrite;
  final String? dictionaryPath;
  const RenderedExport(
    this.selection,
    this.document,
    this.outputPath,
    this.overwrite, {
    this.dictionaryPath,
  });
}

// Keep parent admission, exclusive reservation, policy protection and writing in
// their required order, with failed-Future delivery for synchronous failures.
// ignore: halstead-volume
Future<void> writeExportFile(RenderedExport renderedExport) =>
    Future<void>.sync(() {
      final outputPath =
          renderedExport.outputPath ??
          (throw StateError('File export requires an output path.'));
      final selection = renderedExport.selection;
      final components = outputPath.split('/');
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
      if (!renderedExport.overwrite && type != FileSystemEntityType.notFound) {
        throw ExportTargetExists(output.path);
      }
      if (type == FileSystemEntityType.notFound) {
        output.createSync(exclusive: true);
      } else if (type == FileSystemEntityType.file) {
        _requireDistinctInputs(renderedExport, output);
      }
      writeFileOutput(output, renderedExport.document);
    });

void _requireDistinctInputs(RenderedExport renderedExport, File output) {
  final selection = renderedExport.selection;
  _requireDistinctInputFile(
    selection.root,
    selection.policyPath,
    'policy',
    output,
  );
  if (renderedExport.dictionaryPath case final dictionaryPath?) {
    _requireDistinctInputFile(
      selection.root,
      dictionaryPath,
      'Explorer dictionary',
      output,
    );
  }
}

void _requireDistinctInputFile(
  String root,
  String path,
  String label,
  File output,
) {
  final inputFile = File(p.join(root, path));
  final bool sameFile;
  try {
    // Native identity compares final entries without following final links.
    final resolvedInputPath = inputFile.resolveSymbolicLinksSync();
    if (FileSystemEntity.typeSync(resolvedInputPath, followLinks: false) !=
        FileSystemEntityType.file) {
      throw FileSystemException(
        'Selected $label is not an ordinary file',
        resolvedInputPath,
      );
    }
    sameFile = FileSystemEntity.identicalSync(resolvedInputPath, output.path);
  } on FileSystemException catch (error, stackTrace) {
    // Identity failures are never destination-creation conflicts.
    Error.throwWithStackTrace(
      FileSystemException(
        'Cannot establish selected $label and output identity: ${error.message}',
        output.path,
        error.osError,
      ),
      stackTrace,
    );
  }
  if (sameFile) {
    throw FileSystemException(
      'Output is the selected $label file',
      output.path,
    );
  }
}
