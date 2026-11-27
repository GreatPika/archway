// Fixture-only independent SDK copy; mutations never change the prepared source.
import 'dart:io';

import 'package:path/path.dart' as p;

void copyFlutterSdk(Directory source, Directory destination) {
  if (FileSystemEntity.typeSync(destination.path, followLinks: false) !=
      FileSystemEntityType.notFound) {
    throw FileSystemException(
      'Flutter fixture destination exists',
      destination.path,
    );
  }
  destination.createSync();
  for (final entity in source.listSync(followLinks: false)) {
    if (p.basename(entity.path) == '.git') continue;
    final target = p.join(destination.path, p.basename(entity.path));
    if (entity is Directory) {
      copyFlutterSdk(entity, Directory(target));
    } else if (entity is Link) {
      Link(target).createSync(entity.targetSync());
    } else {
      File(entity.path).copySync(target);
    }
  }
}

void makeFlutterLauncherExecutable(File launcher) {
  if (Platform.isWindows) return;
  final result = Process.runSync('chmod', ['755', launcher.path]);
  if (result.exitCode != 0) {
    throw ProcessException(
      'chmod',
      ['755', launcher.path],
      '${result.stderr}',
      result.exitCode,
    );
  }
}
