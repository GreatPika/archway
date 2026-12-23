/// A bounded URI display that omits credentials, query and fragment.
String safeDiagnosticUri(
  String operand, {
  required Set<String> schemes,
  required String fallback,
}) {
  if (operand.length > 4096 ||
      RegExp(r'[\x00-\x20\x7f-\x9f]|%(?![0-9A-Fa-f]{2})').hasMatch(operand)) {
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
