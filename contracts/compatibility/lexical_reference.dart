import 'package:unorm_dart/unorm_dart.dart' as unicode;

/// Finite lexical specification model, not Archway or OS certification.
// The finite lexical oracle keeps normalization and rejection precedence in one pass.
// ignore: halstead-volume, cyclomatic-complexity
String normalize(Object? raw) {
  if (raw is! String || raw.isEmpty) throw const FormatException('empty');
  final value = unicode.nfc(raw.replaceAll(r'\', '/'));
  if (value.startsWith('/') || RegExp(r'^[A-Za-z]:').hasMatch(value)) {
    throw const FormatException('absolute');
  }
  if (value.runes.any((c) => c < 32 || c == 127) ||
      value.contains(RegExp(r'[:*?"<>|\[\]{}]'))) {
    throw const FormatException('reserved');
  }
  final parts = <String>[];
  for (final part in value.split('/')) {
    if (part.isEmpty || part == '.') continue;
    if (part == '..') {
      if (parts.isEmpty) throw const FormatException('escape');
      parts.removeLast();
      continue;
    }
    if (part.endsWith(' ') || part.endsWith('.')) {
      throw const FormatException('trailing');
    }
    final basename = part.split('.').first.toUpperCase();
    if (const {
          'COM¹',
          'COM²',
          'COM³',
          'LPT¹',
          'LPT²',
          'LPT³',
        }.contains(basename) ||
        RegExp(r'^(CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])$').hasMatch(basename)) {
      throw const FormatException('device');
    }
    parts.add(part);
  }
  if (parts.isEmpty) return './';
  return '${parts.join('/')}${value.endsWith('/') ? '/' : ''}';
}

bool matches(String pattern, String path) =>
    pattern == './' ||
    (pattern.endsWith('/') ? path.startsWith(pattern) : path == pattern);
