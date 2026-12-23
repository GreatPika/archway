/// A bounded URI display that omits credentials, query and fragment.
String safeDiagnosticUri(
  String operand, {
  required Set<String> schemes,
  required String fallback,
}) {
  if (operand.length > 4096 ||
      RegExp(r'[\x00-\x20\x7f-\x9f]|%(?![0-9A-Fa-f]{2})').hasMatch(operand) ||
      _hasMalformedPort(operand)) {
    return fallback;
  }
  try {
    final uri = Uri.tryParse(operand);
    if (uri == null || !schemes.contains(uri.scheme)) {
      return fallback;
    }
    return Uri(
      scheme: uri.scheme.isEmpty ? null : uri.scheme,
      host: uri.hasAuthority ? uri.host : null,
      port: uri.hasPort ? uri.port : null,
      path: uri.path,
    ).toString();
  } on FormatException {
    // Uri getters can reject lazily parsed components such as oversized ports.
    return fallback;
  }
}

bool _hasMalformedPort(String operand) {
  // Uri parsing accepts signed and hexadecimal ports; inspect their raw spelling.
  // Uri also treats backslashes as separators, including at the path boundary.
  final authority = RegExp(r'^(?:[A-Za-z][A-Za-z0-9+.-]*:)?[/\\]{2}([^/\\?#]*)')
      .firstMatch(operand)
      ?.group(1);
  if (authority == null) return false;
  final hostPort = authority.split('@').last;
  final port = RegExp(r':([^:]*)$').firstMatch(hostPort)?.group(1);
  if (port == null || hostPort.endsWith(']')) return false;
  return RegExp(r'[^0-9]').hasMatch(port);
}
