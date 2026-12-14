import 'package:unorm_dart/unorm_dart.dart' as unicode;

final _nonportablePathCharacters = RegExp(r'[\x00-\x1f\x7f:*?"<>|\[\]{}]');
final _reservedDeviceName = RegExp(
  r'^(CON|PRN|AUX|NUL|(?:COM|LPT)[1-9¹²³])(?:\.|$)',
  caseSensitive: false,
);

// Portable-path admission keeps drive, absolute, wildcard and parent-escape
// rules at one canonicalization boundary.
String normalizeRepositoryPath(
  String raw, {
  bool file = false,
  bool directory = false,
}) => _normalizeRepositoryPath(raw, file: file, directory: directory);

/// Canonical selector grammar; stars are ignored only for character admission.
String normalizeRepositoryGlob(String raw) =>
    _normalizeRepositoryPath(raw, file: true, glob: true);

// Literal and glob paths share portability and canonical spelling authority.
// Strict glob components reuse the literal portability transaction and its order.
// ignore: halstead-volume, cyclomatic-complexity, source-lines-of-code
String _normalizeRepositoryPath(
  String raw, {
  bool file = false,
  bool directory = false,
  bool glob = false,
}) {
  final value = unicode.nfc(raw.replaceAll('\\', '/'));
  if (value.isEmpty ||
      value.startsWith('/') ||
      _nonportablePathCharacters.hasMatch(
        glob ? value.replaceAll('*', '') : value,
      )) {
    throw const FormatException(
      'Expected a portable repository-relative path.',
    );
  }
  if (file &&
      (value.endsWith('/') || {'.', '..'}.contains(value.split('/').last))) {
    throw const FormatException('Expected an exact file path.');
  }
  final segments = <String>[];
  for (final part in value.split('/')) {
    if (glob &&
        (part.isEmpty ||
            part == '.' ||
            part == '..' ||
            (part.contains('**') && part != '**'))) {
      throw const FormatException(
        'Expected nonempty glob components with isolated double stars.',
      );
    }
    if (part == '' || part == '.') continue;
    if (part == '..') {
      if (segments.isEmpty) {
        throw const FormatException('Path escapes repository root.');
      }
      segments.removeLast();
      continue;
    }
    if (_hasNonportableComponentEnding(part) ||
        _reservedDeviceName.hasMatch(part)) {
      throw const FormatException('Path contains a nonportable component.');
    }
    segments.add(part);
  }
  if (segments.isEmpty) {
    if (file) throw const FormatException('Expected an exact file path.');
    return './';
  }
  return segments.join('/') + (directory || value.endsWith('/') ? '/' : '');
}

bool _hasNonportableComponentEnding(String component) =>
    component.endsWith('.') || component.endsWith(' ');

/// Validate the part of a component that is known before interpolation.
String normalizeRepositoryPathAffix(String affix, {required bool beforeToken}) {
  final normalized = unicode.nfc(affix);
  // A fixed dot in the prefix makes the device stem independent of the name.
  final reservedStem =
      beforeToken &&
      normalized.contains('.') &&
      _reservedDeviceName.hasMatch(normalized);
  if (_nonportablePathCharacters.hasMatch(normalized) ||
      normalized.contains('/') ||
      normalized.contains('\\') ||
      reservedStem ||
      (!beforeToken && _hasNonportableComponentEnding(normalized))) {
    throw const FormatException('Path contains a nonportable component.');
  }
  return normalized;
}

/// Canonical decomposition for bounded component comparisons only.
/// This view never replaces an admitted path or native package identity.
String repositoryComponentComparison(String component) =>
    unicode.nfd(component);

/// Normalizes Unicode only, retaining separators and otherwise invalid spelling.
String normalizeRepositoryNfcSpelling(String value) => unicode.nfc(value);

/// Test NFC spelling for components or partial text, without path admission.
bool hasRepositoryNfcSpelling(String value) =>
    normalizeRepositoryNfcSpelling(value) == value;

/// Shape only: callers retain ownership of normalization and physical admission.
enum RepositoryPathKind { root, directory, exact }

RepositoryPathKind repositoryPathKind(String path) => path == './'
    ? RepositoryPathKind.root
    : path.endsWith('/')
    ? RepositoryPathKind.directory
    : RepositoryPathKind.exact;

bool repositoryPathMatches(String pattern, String path) =>
    switch (repositoryPathKind(pattern)) {
      RepositoryPathKind.root => true,
      RepositoryPathKind.directory => path.startsWith(pattern),
      RepositoryPathKind.exact => pattern == path,
    };

/// Stable code-point ordering for normalized policy paths and text.
int comparePlanText(String a, String b) {
  final left = a.runes.iterator;
  final right = b.runes.iterator;
  while (left.moveNext()) {
    if (!right.moveNext()) return 1;
    final difference = left.current.compareTo(right.current);
    if (difference != 0) return difference;
  }
  return right.moveNext() ? -1 : 0;
}
