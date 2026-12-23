import 'package:archway/src/observations/diagnostic_uri.dart';
import 'package:test/test.dart';

// Keep the projection's invalid-input families and independent valid URI literals
// together; registration wrappers would only scatter this small public-boundary matrix.
// ignore: halstead-volume, source-lines-of-code
void main() {
  for (final port in ['0x50', '+22', '-1']) {
    test('non-decimal port $port uses the diagnostic URI fallback', () {
      for (final separator in ['//', r'\\', r'/\']) {
        final operand = 'https:${separator}example.com:$port/a';
        expect(
          safeDiagnosticUri(
            operand,
            schemes: {'https'},
            fallback: '(unavailable URI)',
          ),
          '(unavailable URI)',
          reason: operand,
        );
      }
    });
  }
  test(
    'valid authorities and path colons retain diagnostic URI projection',
    () {
      for (final (operand, expected) in [
        ('https://example.com:00080/a', 'https://example.com:80/a'),
        ('https://example.com:0/a', 'https://example.com:0/a'),
        ('https://example.com:/a', 'https://example.com/a'),
        ('https://user:secret@example.com/a', 'https://example.com/a'),
        ('https://[2001:db8::1]/a', 'https://[2001:db8::1]/a'),
        (
          'https://user:secret@[::1]:8443/a?token=secret#key',
          'https://[::1]:8443/a',
        ),
        ('//user:secret@[::1]:8443/a', '//[::1]:8443/a'),
        ('package:example/a:0x50.dart', 'package:example/a:0x50.dart'),
        (r'https://example.com\path:0x50', 'https://example.com/path:0x50'),
      ]) {
        expect(
          safeDiagnosticUri(
            operand,
            schemes: {'', 'https', 'package'},
            fallback: '(unavailable URI)',
          ),
          expected,
          reason: operand,
        );
      }
    },
  );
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
