import 'dart:ffi';
import 'dart:io';

/// The experiment never searches the process path or current directory for C code.
final labLinuxLibrary = _open();
final labLinuxStats = Platform.environment['ARCHWAY_LAB_FS_STATS'] == '1';

DynamicLibrary? _open() {
  if (!Platform.isLinux || IOOverrides.current != null) return null;
  final environment = Platform.environment;
  final path = environment['ARCHWAY_LINUX_FS_LIBRARY'];
  if (path == null ||
      !path.startsWith('/') ||
      (environment['DART_VM_OPTIONS'] ?? '').isNotEmpty) {
    return null;
  }
  try {
    final library = DynamicLibrary.open(path);
    final abi = library.lookupFunction<Int32 Function(), int Function()>(
      'archway_lab_fs_abi',
    );
    return abi() == 1 ? library : null;
  } on ArgumentError {
    return null;
  }
}
