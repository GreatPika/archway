import 'dart:io';

import 'package:path/path.dart' as p;

// Preserve SDK links without following them into a second copy of their target.
void copyTree(Directory source, Directory destination) {
  destination.createSync();
  for (final entity in source.listSync(followLinks: false)) {
    final target = p.join(destination.path, p.basename(entity.path));
    if (entity is Directory) {
      copyTree(entity, Directory(target));
    } else if (entity is Link) {
      Link(target).createSync(entity.targetSync());
    } else {
      File(entity.path).copySync(target);
    }
  }
}
