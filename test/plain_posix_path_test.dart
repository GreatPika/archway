import 'dart:io';
import 'dart:math';

import 'package:archway/src/io/physical_paths.dart';
import 'package:test/test.dart';

bool original(String path) =>
    !Platform.isWindows &&
    (path == '/' ||
        (path.startsWith('/') &&
            !RegExp(r'[^A-Za-z0-9._~/-]').hasMatch(path) &&
            !path.endsWith('/') &&
            !path.contains('//') &&
            !RegExp(r'(^|/)\.{1,2}(/|$)').hasMatch(path)));

void main() {
  test('one-pass POSIX spelling matches previous implementation', () {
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
          expect(
            isPlainAbsolutePosixPath(path),
            original(path),
            reason: '${path.codeUnits}',
          );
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
      expect(
        isPlainAbsolutePosixPath(value),
        original(value),
        reason: '${value.codeUnits}',
      );
    }
    for (final path in [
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
    ]) {
      expect(isPlainAbsolutePosixPath(path), original(path), reason: path);
    }
  });
}
