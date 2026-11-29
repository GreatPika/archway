import 'dart:async';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../tool/ci/process_capture.dart';

// Raw capture, deadline cleanup, and capture-write failure exercise the real preparation seam.
// ignore: source-lines-of-code, halstead-volume, maintainability-index
void main() {
  late Directory temp;
  late File outFile, errFile;
  late RandomAccessFile out, err;
  setUp(() {
    temp = Directory.systemTemp.createTempSync('process-capture-');
    outFile = File(p.join(temp.path, 'stdout'));
    errFile = File(p.join(temp.path, 'stderr'));
    out = outFile.openSync(mode: FileMode.write);
    err = errFile.openSync(mode: FileMode.write);
  });
  tearDown(() {
    out.closeSync();
    err.closeSync();
    temp.deleteSync(recursive: true);
  });

  test('raw streams and actual nonzero exit survive capture', () async {
    final script = File(p.join(temp.path, 'child.dart'))
      ..writeAsStringSync(
        "import 'dart:io'; void main() { stdout.add([0, 255, 10]); stderr.write('fault'); exitCode = 7; }",
      );
    expect(
      await captureAcceptanceProcess(
        [Platform.resolvedExecutable, script.path],
        temp.path,
        Platform.environment,
        out,
        err,
        const Duration(seconds: 30),
      ),
      7,
    );
    expect(outFile.readAsBytesSync(), [0, 255, 10]);
    expect(errFile.readAsStringSync(), 'fault');
  });

  test('capture write failure terminates a still-running child', () async {
    final marker = File(p.join(temp.path, 'pid'));
    final script = File(p.join(temp.path, 'child.dart'))
      ..writeAsStringSync(r'''
import 'dart:io';
Future<void> main(List<String> args) async {
 File(args.single).writeAsStringSync('$pid');
 stdout.write('trigger'); await stdout.flush();
 await Future<void>.delayed(const Duration(seconds: 30));
}
''');
    out.closeSync();
    out = outFile.openSync();
    final elapsed = Stopwatch()..start();
    await expectLater(
      captureAcceptanceProcess(
        [Platform.resolvedExecutable, script.path, marker.path],
        temp.path,
        Platform.environment,
        out,
        err,
        const Duration(seconds: 20),
      ),
      throwsA(isA<FileSystemException>()),
    );
    expect(elapsed.elapsed, lessThan(const Duration(seconds: 10)));
    expect(marker.existsSync(), isTrue);
    if (!Platform.isWindows) {
      await _expectChildReaped(marker);
    }
  });

  test(
    'deadline preserves partial streams and reaps the direct child',
    () async {
      final marker = File(p.join(temp.path, 'pid'));
      final script = File(p.join(temp.path, 'child.dart'))
        ..writeAsStringSync(r'''
import 'dart:io';
Future<void> main(List<String> args) async {
 stdout.write('partial'); stderr.write('fault');
 await stdout.flush(); await stderr.flush();
 File(args.single).writeAsStringSync('$pid');
 await Future<void>.delayed(const Duration(seconds: 30));
}
''');
      final elapsed = Stopwatch()..start();
      await expectLater(
        captureAcceptanceProcess(
          [Platform.resolvedExecutable, script.path, marker.path],
          temp.path,
          Platform.environment,
          out,
          err,
          const Duration(seconds: 3),
        ),
        throwsA(isA<TimeoutException>()),
      );
      expect(elapsed.elapsed, lessThan(const Duration(seconds: 10)));
      expect(marker.existsSync(), isTrue);
      expect(outFile.readAsStringSync(), 'partial');
      expect(errFile.readAsStringSync(), 'fault');
      if (!Platform.isWindows) {
        await _expectChildReaped(marker);
      }
    },
  );
}

Future<void> _expectChildReaped(File marker) async {
  final result = await Process.run('ps', [
    '-p',
    marker.readAsStringSync(),
    '-o',
    'stat=',
  ]);
  expect(result.exitCode, 1, reason: 'The direct child must no longer exist');
  expect(result.stdout, isEmpty);
}
