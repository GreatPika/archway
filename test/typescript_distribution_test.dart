import 'dart:io';

import 'package:test/test.dart';

void main() {
  test(
    'paired archive admission and failed replacement preserve usable bytes',
    () async {
      for (final suite in [
        'tool/distribution/test_archive.py',
        'tool/ci/test_operation_observer.py',
      ]) {
        final result = await Process.run(
          Platform.isWindows ? 'python' : 'python3',
          [suite, '-v'],
        );
        expect(
          result.exitCode,
          0,
          reason: '${result.stdout}\n${result.stderr}',
        );
      }
    },
  );
}
