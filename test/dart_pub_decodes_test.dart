import 'dart:io';

import 'package:archway/src/adapters/dart/packages.dart';
import 'package:archway/src/adapters/dart/provenance.dart';
import 'package:test/test.dart';

typedef _Decode = Object? Function(String text, String path);

void main() {
  _folderPathTest();
  _budgetTests('JSON', () => DartPubDecodes().json);
  _budgetTests('YAML', () {
    final decodes = DartPubDecodes();
    return (text, path) =>
        decodes.yaml(text, path, ProvenanceOwner.targetManifest);
  });
}

void _folderPathTest() {
  test('pure folder routes distinguish spelling and config ancestry', () {
    final decodes = DartPubDecodes();
    final original = decodes.projectFolderPath(
      '/work/one/config.json',
      '../dep A/',
      'lib/',
    );
    expect(original?.libPath, '/work/dep A/lib');
    expect(
      decodes.projectFolderPath('/work/one/config.json', '../dep A/', 'lib/'),
      same(original),
    );
    expect(
      decodes
          .projectFolderPath('/other/one/config.json', '../dep A/', 'lib/')
          ?.libPath,
      '/other/dep A/lib',
    );
    expect(
      decodes
          .projectFolderPath('/work/one/config.json', '../dep%20A/', 'lib/src/')
          ?.libPath,
      '/work/dep A/lib/src',
    );
    expect(
      decodes
          .projectFolderPath('/work/one/config.json', '../dep A/', '')
          ?.libPath,
      '/work/dep A',
    );
    expect(
      decodes.projectFolderPath(
        '/work/one/config.json',
        'https://example.com/',
        'lib/',
      ),
      isNull,
    );
  }, skip: Platform.isWindows);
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

  _replacementTest(format, createDecoder);
  _textBudgetTest(format, createDecoder);
}

void _replacementTest(String format, _Decode Function() createDecoder) {
  test('Pub $format observes replacement of larger retained text', () {
    final decode = createDecoder();
    const path = '/large';
    final a = '{"name":"old"}'.padRight(25000);
    final b = '{"name":"new"}'.padRight(25000);
    final invalid = '{'.padRight(25000);
    final first = decode(a, path);
    expect(decode(a, path), same(first));
    expect(() => decode(invalid, path), throwsA(isA<Object>()));
    final changed = decode(b, path);
    expect(changed, {'name': 'new'});
    expect(changed, isNot(same(first)));
    expect(decode(b, path), same(changed));
    expect(decode(a, path), {'name': 'old'});
  });
}

void _textBudgetTest(String format, _Decode Function() createDecoder) {
  test('Pub $format bypasses retention above the text budget', () {
    final decode = createDecoder();
    final limit = '{"name":"value"}'.padRight(32768);
    expect(decode(limit, '/data'), same(decode(limit, '/data')));
    final larger = '$limit ';
    expect(decode(larger, '/data'), isNot(same(decode(larger, '/data'))));
  });
}
