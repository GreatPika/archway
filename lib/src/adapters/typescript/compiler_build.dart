import 'dart:io';

import 'package:crypto/crypto.dart' as crypto;
import 'package:path/path.dart' as p;

/// Trusted composition supplies the digest; inspected data never supplies pins.
/// Development directories are prepared by the authenticated native build.
class CompilerBuild {
  final String directory, sha256, target;
  final String? _launcher;
  const CompilerBuild.development(this.directory, this.sha256, this.target)
    : _launcher = null;
  CompilerBuild.installed(String launcher, this.sha256, this.target)
    : directory = p.join(p.dirname(launcher), 'private'),
      _launcher = launcher;

  /// Release builds supply constants, never runtime environment overrides.
  factory CompilerBuild.distribution() => CompilerBuild.installed(
    Platform.resolvedExecutable,
    const String.fromEnvironment('ARCHWAY_COMPILER_SHA256'),
    const String.fromEnvironment('ARCHWAY_COMPILER_TARGET'),
  );

  Future<String> verify(List<String> inspectedRoots) async {
    try {
      return await _verify(inspectedRoots);
    } on FileSystemException catch (_, stack) {
      Error.throwWithStackTrace(
        const FormatException(
          'Trusted TypeScript helper unavailable; restore the paired distribution or prepare its trusted development build.',
        ),
        stack,
      );
    }
  }

  // Verify the complete selected executable at every launch, without scanning
  // project or package trees. Stable physical entries are the trust seam.
  Future<String> _verify(List<String> inspectedRoots) async {
    final file = await _helper(inspectedRoots);
    if ((await crypto.sha256.bind(file.openRead()).first).toString() !=
        sha256) {
      throw const FormatException('Compiler helper digest mismatch.');
    }
    final handle = await file.open();
    try {
      if (await _target(handle) != target || !_hostTarget(target)) {
        throw const FormatException('Compiler helper target mismatch.');
      }
    } finally {
      await handle.close();
    }
    return file.path;
  }

  // Canonical containment, regular-file admission and input exclusion are one
  // physical trust decision; keep their path values together.
  // ignore: halstead-volume
  Future<File> _helper(List<String> inspectedRoots) async {
    final launcher = _launcher;
    final root = launcher == null
        ? p.normalize(p.absolute(directory))
        : p.join(
            p.dirname(await File(launcher).resolveSymbolicLinks()),
            'private',
          );
    if (await Directory(root).resolveSymbolicLinks() != root) {
      throw const FormatException('Linked compiler directory.');
    }
    final helper = p.join(
      root,
      'archway-typescript${Platform.isWindows ? '.exe' : ''}',
    );
    if (await FileSystemEntity.type(helper, followLinks: false) !=
        FileSystemEntityType.file) {
      throw const FormatException('Compiler helper must be a regular file.');
    }
    for (final input in inspectedRoots) {
      final original = p.normalize(p.absolute(input));
      final resolved = await Directory(original).resolveSymbolicLinks();
      if (p.equals(resolved, helper) || p.isWithin(resolved, helper)) {
        throw const FormatException(
          'Compiler helper overlaps inspected inputs.',
        );
      }
    }
    return File(helper);
  }
}

bool _hostTarget(String target) => switch (target) {
  'darwin-arm64' => Platform.isMacOS,
  'linux-amd64' => Platform.isLinux,
  'windows-amd64' => Platform.isWindows,
  _ => false,
};

// One small parser recognizes the three supported executable headers, keeping
// the PE offset bound beside its read. Layout constants dominate the metric.
// ignore: halstead-volume
Future<String?> _target(RandomAccessFile file) async {
  final bytes = await file.read(64);
  if (bytes.length < 64) return null;
  // ELF64 little-endian, EM_X86_64.
  if (_signature(bytes, const {
    0: 0x7f,
    1: 0x45,
    2: 0x4c,
    3: 0x46,
    4: 2,
    5: 1,
    18: 62,
    19: 0,
  })) {
    return 'linux-amd64';
  }
  // Mach-O 64 little-endian, CPU_TYPE_ARM64.
  if (_signature(bytes, const {
    0: 0xcf,
    1: 0xfa,
    2: 0xed,
    3: 0xfe,
    4: 12,
    5: 0,
    6: 0,
    7: 1,
  })) {
    return 'darwin-arm64';
  }
  if (bytes[0] != 0x4d || bytes[1] != 0x5a) return null;
  final offset = bytes[60] | bytes[61] << 8 | bytes[62] << 16 | bytes[63] << 24;
  if (offset < 64 || offset > await file.length() - 6) return null;
  await file.setPosition(offset);
  final pe = await file.read(6);
  return _signature(pe, const {0: 0x50, 1: 0x45, 2: 0, 3: 0, 4: 0x64, 5: 0x86})
      ? 'windows-amd64'
      : null;
}

bool _signature(List<int> bytes, Map<int, int> signature) =>
    signature.entries.every((entry) => bytes[entry.key] == entry.value);
