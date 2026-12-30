import 'package:test/test.dart' hide matches;

import '../../contracts/compatibility/lexical_reference.dart';

// These finite examples jointly specify matching, normalization and rejection.
// Their registration and literal data remain visible as one lexical oracle.
// ignore: source-lines-of-code, halstead-volume, maintainability-index
void main() {
  group('LexicalReference', () {
    for (final (raw, expected) in [
      ('src/A.ts', 'src/A.ts'),
      ('src/[a].ts', 'src/[a].ts'),
      ('src/[[...slug]]/', 'src/[[...slug]]/'),
      ('src/a.ts', 'src/a.ts'),
    ]) {
      test('lexical-positive-$raw', () => expect(normalize(raw), expected));
    }
    test('test_matching', () {
      expect(matches('src/', 'src/a.ts'), isTrue);
      expect(matches('src/', 'src2/a.ts'), isFalse);
      expect(matches('src', 'src/a.ts'), isFalse);
      expect(matches('./', 'src/a.ts'), isTrue);
      expect(matches('src/Foo.ts', 'src/foo.ts'), isFalse);
    });
    test('test_idempotent', () {
      for (final value in [
        '.',
        'a/..',
        r'src\a.ts',
        './a//b/../c/',
        'src/e\u0301.ts',
      ]) {
        expect(normalize(normalize(value)), normalize(value), reason: value);
      }
    });
    test('test_invalid', () {
      for (final value in [
        '',
        '../repo/a.ts',
        'a/../../b',
        '/src/a',
        r'C:\a',
        'C:a',
        r'\\server\share\x',
        r'\\?\C:\x',
        'src/CON.ts',
        'src/lpt1',
        'src/a.ts:secret',
        'a/evil.',
        'a/b ',
        'a/\x00b',
        'a/\x7fb',
        'a/*.ts',
        'https://a/b',
        'src/{a}.ts',
      ]) {
        expect(() => normalize(value), throwsFormatException, reason: value);
      }
    });
    test('reserves only device basenames with superscript digits 1 to 3', () {
      for (final value in ['src/cOm¹.dart', r'src\LpT²\main.dart', 'COM³']) {
        expect(() => normalize(value), throwsFormatException, reason: value);
      }
      for (final value in [
        'src/COM0.dart',
        'src/LPT10/main.dart',
        'src/CoM⁴.dart',
        'src/Data¹.dart',
        'src/ＣＯＭ².dart',
      ]) {
        expect(normalize(value), value, reason: value);
      }
    });
    test('test_normalization', () {
      const examples = {
        r'src\a.ts': 'src/a.ts',
        './src//x/../a.ts': 'src/a.ts',
        'a/..': './',
        '.': './',
        './': './',
        'src/': 'src/',
        'src': 'src',
        'src/%2e%2e/a.ts': 'src/%2e%2e/a.ts',
        'src/e\u0301.ts': 'src/é.ts',
        'a/../b': 'b',
        'a\\b\\': 'a/b/',
      };
      for (final entry in examples.entries) {
        expect(normalize(entry.key), entry.value, reason: entry.key);
      }
    });
  });
}
