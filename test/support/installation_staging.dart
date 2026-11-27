// Copy a standalone SDK-built executable into a process fixture.
import 'dart:io';

import 'package:path/path.dart' as p;

File stageInstallation(File executable, Directory destination) {
  final binary = File(
    p.join(
      destination.path,
      'bin',
      Platform.isWindows ? 'archway.exe' : 'archway',
    ),
  );
  if (FileSystemEntity.typeSync(binary.parent.path, followLinks: false) !=
      FileSystemEntityType.notFound) {
    throw FileSystemException(
      'Fixture bin directory already exists',
      binary.parent.path,
    );
  }
  binary.parent.createSync(recursive: true);
  executable.copySync(binary.path);
  if (!Platform.isWindows) {
    final result = Process.runSync('chmod', ['+x', binary.path]);
    if (result.exitCode != 0) {
      throw ProcessException(
        'chmod',
        ['+x', binary.path],
        '${result.stderr}',
        result.exitCode,
      );
    }
  }
  return binary;
}
