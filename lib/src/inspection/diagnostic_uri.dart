/// A bounded URI display that omits credentials, query and fragment.
String safeDiagnosticUri(String operand, {bool allowDart = false}) {
  if (operand.length > 4096 || RegExp(r'[\x00-\x20\x7f]').hasMatch(operand)) {
    return '(unavailable URI)';
  }
  try {
    final uri = Uri.tryParse(operand);
    if (uri == null ||
        !{
          '',
          'file',
          'package',
          'http',
          'https',
          if (allowDart) 'dart',
        }.contains(uri.scheme)) {
      return '(unavailable URI)';
    }
    return Uri(
      scheme: uri.scheme.isEmpty ? null : uri.scheme,
      host: uri.hasAuthority ? uri.host : null,
      port: uri.hasPort ? uri.port : null,
      path: uri.path,
    ).toString();
  } on FormatException {
    // Uri getters can reject lazily parsed components such as oversized ports.
    return '(unavailable URI)';
  }
}
