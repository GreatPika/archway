import '../../observations/diagnostic_uri.dart' as observations;

/// Dart selects the schemes and fallback for its diagnostic URI display.
String safeDiagnosticUri(String operand, {bool allowDart = false}) =>
    observations.safeDiagnosticUri(
      operand,
      schemes: {'', 'file', 'package', 'http', 'https', if (allowDart) 'dart'},
      fallback: '(unavailable URI)',
    );
