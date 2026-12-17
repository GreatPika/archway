import 'package:archway/src/inspection/dart_packages.dart';
import 'package:archway/src/inspection/dart_provenance.dart';
import 'package:test/test.dart';

typedef _Decode = Object? Function(String text, String path);

void main() {
  _budgetTests('JSON', () => DartPubDecodes().json);
  _budgetTests('YAML', () {
    final decodes = DartPubDecodes();
    return (text, path) =>
        decodes.yaml(text, path, ProvenanceOwner.targetManifest);
  });
}

void _budgetTests(String format, _Decode Function() createDecoder) {
  test('Pub $format reuses only unchanged text within the path budget', () {
    final decode = createDecoder();
    const original = '{"name":"old"}';
    for (var i = 0; i < 16; i++) {
      final path = '/package$i';
      expect(decode(original, path), same(decode(original, path)));
    }
    final overflow = decode(original, '/extra');
    expect(decode(original, '/extra'), isNot(same(overflow)));
    const replacement = '{"name":"new"}';
    final updated = decode(replacement, '/package0');
    expect(updated, {'name': 'new'});
    expect(decode(replacement, '/package0'), same(updated));
  });

  _textBudgetTest(format, createDecoder);
}

void _textBudgetTest(String format, _Decode Function() createDecoder) {
  test('Pub $format bypasses retention above the text budget', () {
    final decode = createDecoder();
    final limit = '{"name":"value"}'.padRight(16384);
    expect(decode(limit, '/data'), same(decode(limit, '/data')));
    final larger = '$limit ';
    expect(decode(larger, '/data'), isNot(same(decode(larger, '/data'))));
  });
}
