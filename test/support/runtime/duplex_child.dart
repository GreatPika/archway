import 'dart:async';
import 'dart:io';

// A real child uses marker files only for independent lifecycle observations.
Future<void> main(List<String> arguments) async {
  final marker = File(arguments[1]);
  marker.writeAsStringSync('$pid\n');
  switch (arguments[0]) {
    case 'exchange':
      await _exchange(marker);
    case 'wait':
      stdout.add([21]);
      await stdout.flush();
      await for (final bytes in stdin) {
        marker.writeAsStringSync(
          'input:${bytes.length}\n',
          mode: FileMode.append,
        );
      }
      await Completer<void>().future;
    case 'empty':
      await stdin.drain<void>();
  }
}

Future<void> _exchange(File marker) async {
  stderr.add(List.filled(32768, 7));
  await stderr.flush();
  stdout.add(List.filled(262144, 11));
  await stdout.flush();
  await Future<void>.delayed(const Duration(milliseconds: 10));
  stdout.add([12]);
  await stdout.flush();
  var received = 0;
  await for (final bytes in stdin) {
    received += bytes.length;
    if (received == 262144) {
      stdout.add([13]);
      await stdout.flush();
    }
  }
  marker.writeAsStringSync('closed:$received\n', mode: FileMode.append);
  await Future<void>.delayed(const Duration(milliseconds: 30));
  stdout.add([14]);
  await stdout.flush();
}
