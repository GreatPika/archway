import 'dart:io';
import 'dart:math';

import 'package:archway/src/io/physical_paths.dart';
import 'package:test/test.dart';

bool _original(String path) =>
    !Platform.isWindows &&
    (path == '/' ||
        (path.startsWith('/') &&
            !RegExp(r'[^A-Za-z0-9._~/-]').hasMatch(path) &&
            !path.endsWith('/') &&
            !path.contains('//') &&
            !RegExp(r'(^|/)\.{1,2}(/|$)').hasMatch(path)));

void main() {
  test('one-pass POSIX spelling matches previous implementation', () {
    for (final path in _samplePaths()) {
      expect(
        isPlainAbsolutePosixPath(path),
        _original(path),
        reason: '${path.codeUnits}',
      );
    }
  });

  test('literal plus is opt-in and preserves segment checks', () {
    const package = '/cache/pkg-1.0.0+1/lib';
    expect(isPlainAbsolutePosixPath(package), isFalse);
    expect(
      isPlainAbsolutePosixPath(package, allowPlus: true),
      !Platform.isWindows,
    );
    for (final path in [
      '/a+/./b',
      '/a+/../b',
      '/a+//b',
      '/a+/',
      '/a+/%20',
      'a+/b',
    ]) {
      expect(
        isPlainAbsolutePosixPath(path, allowPlus: true),
        isFalse,
        reason: path,
      );
    }
  });
}

const _edgeCases = [
  '/',
  '/.',
  '/..',
  '/...',
  '/a/.b',
  '/a/../b',
  '//a',
  '/a/',
  '/a//b',
  '/a/%20',
  '/dir/file-name_~.txt',
];

Iterable<String> _samplePaths() sync* {
  yield* _edgeCases;
  final random = Random(29796);
  final atoms = [
    ...List<int>.generate(128, (i) => i),
    0xFEFF,
    0x41F,
    0xD800,
    0xDC00,
    0x100,
    0xFFFF,
  ];
  for (final a in atoms) {
    for (final b in atoms) {
      final body = String.fromCharCodes([a, b]);
      for (final path in [body, '/$body', '/p/$body/i']) {
        yield path;
      }
    }
  }
  for (var sample = 0; sample < 15000; sample++) {
    final path = '/';
    final body = String.fromCharCodes(
      List.generate(
        random.nextInt(30),
        (_) => atoms[random.nextInt(atoms.length)],
      ),
    );
    final value = sample.isEven ? '$path$body' : '$path$body/m';
    yield value;
  }
}
