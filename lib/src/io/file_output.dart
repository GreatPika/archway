import 'dart:convert';
import 'dart:io';

/// Writes an existing regular file. Callers own creation and conflict policy.
/// The type check and open are separate operations; concurrent path replacement
/// is outside the supported working-copy model.
void writeFileOutput(File file, String content) {
  if (FileSystemEntity.typeSync(file.path, followLinks: false) !=
      FileSystemEntityType.file) {
    throw FileSystemException('Output is not an ordinary file', file.path);
  }
  final output = file.openSync(mode: FileMode.writeOnly);
  try {
    output.writeFromSync(utf8.encode(content));
    output.flushSync();
  } finally {
    output.closeSync();
  }
}
