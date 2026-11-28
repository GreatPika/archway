import 'dart:io';

import 'package:path/path.dart' as p;

/// Select Git explicitly: Process.start need not use the child's PATH for lookup.
// Resolve one executable from the selected host PATH, retaining Windows casing and POSIX
// executable-bit rules together.
// ignore: cyclomatic-complexity
String preparationGit({Map<String, String>? environment}) {
  final path = (environment ?? Platform.environment).entries
      .where(
        (entry) => Platform.isWindows
            ? entry.key.toUpperCase() == 'PATH'
            : entry.key == 'PATH',
      )
      .map((entry) => entry.value)
      .firstOrNull;
  for (final entry in (path ?? '').split(Platform.isWindows ? ';' : ':')) {
    if (entry.isEmpty) continue;
    final file = File(p.join(entry, Platform.isWindows ? 'git.exe' : 'git'));
    if (file.existsSync() &&
        (Platform.isWindows || file.statSync().mode & 0x49 != 0)) {
      return file.resolveSymbolicLinksSync();
    }
  }
  throw StateError('Real Git executable required');
}
