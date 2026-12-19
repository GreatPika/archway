import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';

import 'physical_paths.dart';

final labWholePath = _WholePathLab.create();
final _stats = Platform.environment['ARCHWAY_LAB_WHOLE_PATH_STATS'] == '1';
final _plus = Platform.environment['ARCHWAY_LAB_WHOLE_PATH_PLUS'] == '1';
final _elapsed = Stopwatch()..start();

/// The native experiment adds only '+' to the older plain spelling. It uses
/// the same path segmentation, including rejection of every dot component.
bool labWholePathSpelling(String path, {required bool plus}) =>
    isPlainAbsolutePosixPath(path,allowPlus:plus);
typedef _Probe = int Function(Pointer<Uint8>);

class _WholePathLab {
  _WholePathLab(this.probe, this.address) : buffer = address.asTypedList(1024);
  final _Probe probe;
  final Pointer<Uint8> address;
  final Uint8List buffer;
  int positive = 0, fallback = 0, invalid = 0;
  int invalidLength=0, invalidPlus=0, invalidNonAscii=0,
      invalidOther=0, addedPlus=0, plusFallbackTicks=0;
  String get counts => 'positive=$positive fallback=$fallback invalid=$invalid '
      'length=$invalidLength plus=$invalidPlus nonAscii=$invalidNonAscii '
      'other=$invalidOther addedPlus=$addedPlus '
      'plusFallbackSeconds=${plusFallbackTicks/_elapsed.frequency}';

  static _WholePathLab? create() {
    final env = Platform.environment;
    if (!Platform.isLinux || env['ARCHWAY_LAB_WHOLE_PATH'] != '1' ||
        env['ARCHWAY_LAB_WHOLE_PATH_LIB'] == null ||
        (env['DART_VM_OPTIONS'] ?? '').isNotEmpty || IOOverrides.current != null) {
      return null;
    }
    try {
      final probe = DynamicLibrary.open(env['ARCHWAY_LAB_WHOLE_PATH_LIB']!)
          .lookupFunction<Int32 Function(Pointer<Uint8>), _Probe>('lab_walk_open');
      final malloc = DynamicLibrary.process().lookupFunction<
        Pointer<Uint8> Function(IntPtr), Pointer<Uint8> Function(int)>('malloc');
      final free = DynamicLibrary.process().lookupFunction<
        Void Function(Pointer<Void>), void Function(Pointer<Void>)>('free');
      final address = malloc(1024);
      if (address == nullptr) return null;
      address[0] = 47; address[1] = 0;
      if (probe(address) != 2) {
        free(address.cast());
        return null;
      }
      return _WholePathLab(probe,address);
    } on ArgumentError {
      return null;
    }
  }

  PhysicalPathTrace inspect(
    String path, {required bool forFileRead, PhysicalPathPrefixes? prefixes}
  ) {
    if (IOOverrides.current != null || path.length >= 1024 ||
        !labWholePathSpelling(path,plus:_plus)) {
      if (_stats) {
        invalid++;
        if (path.length>=1024) {
          invalidLength++;
        } else if (labWholePathSpelling(path,plus:true)) {
          invalidPlus++;
          final start = _elapsed.elapsedTicks;
          try {
            return PhysicalPaths.trace(path,forFileRead:forFileRead,prefixes:prefixes);
          } finally {
            plusFallbackTicks += _elapsed.elapsedTicks - start;
          }
        } else if (path.codeUnits.any((v) => v>127)) {
          invalidNonAscii++;
        } else {
          invalidOther++;
        }
      }
      return PhysicalPaths.trace(path,forFileRead:forFileRead,prefixes:prefixes);
    }
    if (_stats && _plus && path.contains('+')) addedPlus++;
    for (var i=0; i<path.length;i++) {buffer[i]=path.codeUnitAt(i);}
    buffer[path.length]=0;
    final result=probe(address);
    if (result==1 || result==2) {
      if (_stats) positive++;
      if (result==1 && forFileRead) {
        return PhysicalFileTrace(path,const [],path);
      }
      return PhysicalPathTrace(
        path,result==1?FileSystemEntityType.file:FileSystemEntityType.directory,const [],
      );
    }
    if (_stats) fallback++;
    final full=PhysicalPaths.trace(path,forFileRead:forFileRead,prefixes:prefixes);
    return labCorroborateWholePath(result, path, full);
  }
}

/// Compare only after the original route produced a result. Original thrown
/// errors are never caught here. A later confirmed absence does not contradict
/// an earlier ENOENT, but alone cannot explain a previous EACCES or EIO.
PhysicalPathTrace labCorroborateWholePath(
  int result, String path, PhysicalPathTrace full,
) {
  const missing = -2; // Linux ENOENT
  const aliasRefusal = -40; // Linux ELOOP
  final agrees = switch (result) {
    missing => full is TerminalAbsent,
    aliasRefusal => full.hops.isNotEmpty,
    3 => full.type == FileSystemEntityType.pipe ||
        full.type == FileSystemEntityType.unixDomainSock,
    _ => false,
  };
  if (!agrees) {
    throw FileSystemException(
      'Physical route changed during admission',
      path,
      result < 0 ? OSError('Earlier whole-path lookup failed', -result) : null,
    );
  }
  return full;
}
