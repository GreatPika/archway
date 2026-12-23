import 'package:archway/src/observations/diagnostic_uri.dart';
import 'package:test/test.dart';

void main() {
  test('literal C1 controls use the diagnostic URI fallback', () {
    expect(
      safeDiagnosticUri(
        'https://example.com/a\u0085b',
        schemes: {'https'},
        fallback: '(unavailable URI)',
      ),
      '(unavailable URI)',
    );
    expect(
      safeDiagnosticUri(
        'https://example.com/a%C2%85b',
        schemes: {'https'},
        fallback: '(unavailable URI)',
      ),
      'https://example.com/a%C2%85b',
    );
  });
  test('malformed percent escapes use the diagnostic URI fallback', () {
    expect(
      safeDiagnosticUri(
        'https://user:secret@example.com:8443/a%25ZZ/%E2%82%AC?token=secret#key',
        schemes: {'https'},
        fallback: '(unavailable URI)',
      ),
      'https://example.com:8443/a%25ZZ/%E2%82%AC',
    );
    for (final escape in ['%ZZ', '%', '%0', '%0G']) {
      expect(
        safeDiagnosticUri(
          'https://example.com/a$escape',
          schemes: {'https'},
          fallback: '(unavailable URI)',
        ),
        '(unavailable URI)',
        reason: escape,
      );
    }
  });
}
