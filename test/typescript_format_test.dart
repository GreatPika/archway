import 'package:archway/src/adapters/dart/project_format.dart';
import 'package:archway/src/adapters/typescript/project_format.dart';
import 'package:test/test.dart';

// Paired native and Dart controls register one finite format conformance matrix.
// ignore: source-lines-of-code, halstead-volume, maintainability-index
void main() {
  for (final name in ['0', '-head', 'a.b', '@0.scope/-pkg.name', '@A.A/A.A']) {
    test('TypeScript admits native package $name', () {
      expect(typescriptProjectFormat.nativeNames.admits(name), isTrue);
      expect(
        typescriptProjectFormat.admitsPackageSelector('npm:$name'),
        isTrue,
      );
      expect(typescriptProjectFormat.admitsUseSelector('npm:$name'), isTrue);
    });
  }
  for (final name in [
    '',
    '_head',
    '.head',
    '@scope',
    '@scope/',
    '@/head',
    '@scope/head/entry',
    'head/entry',
    'a:b',
    'ä',
    'a b',
  ]) {
    test('TypeScript rejects malformed package $name', () {
      expect(typescriptProjectFormat.nativeNames.admits(name), isFalse);
      expect(
        typescriptProjectFormat.admitsPackageSelector('npm:$name'),
        isFalse,
      );
    });
  }
  test('TypeScript compares package heads and preserves literal aliases', () {
    for (final value in ['npm:@0.scope/-pkg.name/entry']) {
      expect(
        typescriptProjectFormat.admitsUseSpecifier(
          'npm:@0.scope/-pkg.name',
          value,
        ),
        isTrue,
      );
      expect(
        typescriptProjectFormat.admitsUseSpecifier('npm:@0.scope/other', value),
        isFalse,
      );
    }
    for (final value in [
      './local.ts',
      '../local.ts',
      '#private',
      '/local.ts',
      'mapped/alias',
      '@other/alias/entry',
    ]) {
      expect(
        typescriptProjectFormat.admitsUseSpecifier('npm:pkg', value),
        isTrue,
      );
    }
  });
  test(
    'Dart retains its projected alphabet and explicit URI head comparison',
    () {
      for (final name in ['0head', '-head', 'a.b', '@scope/head']) {
        expect(
          dartProjectFormat.admitsPackageSelector('package:$name'),
          isFalse,
        );
      }
      expect(dartProjectFormat.admitsPackageSelector('package:_head0'), isTrue);
      expect(
        dartProjectFormat.admitsUseSpecifier(
          'package:head',
          'package:other/file.dart',
        ),
        isFalse,
      );
      expect(
        dartProjectFormat.admitsUseSpecifier('dart:async', 'dart:async'),
        isTrue,
      );
    },
  );
  test(
    'TypeScript vocabulary selects declarations and exact source suffixes',
    () {
      expect(typescriptProjectFormat.structureOption, 'strict_modules');
      expect(typescriptProjectFormat.declarationSections, {
        'dependencies': true,
        'dev_dependencies': true,
        'peer_dependencies': true,
        'optional_dependencies': true,
        'overrides': false,
      });
      expect(typescriptProjectFormat.mainManifestBasename, 'package.json');
      for (final path in [
        'a.ts',
        'a.tsx',
        'a.mts',
        'a.cts',
        'a.d.ts',
        'a.d.mts',
        'a.d.cts',
      ]) {
        expect(typescriptProjectFormat.isSourcePath(path), isTrue);
      }
      for (final path in ['a.js', 'a.TS', 'a.ts.map']) {
        expect(typescriptProjectFormat.isSourcePath(path), isFalse);
      }
    },
  );
}
