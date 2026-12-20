import 'dart:convert';
import 'dart:io';

import 'package:archway/src/cli/cli.dart';

// Interactive development only. Keep the previous command's verdict labelled
// as such. A fresh process is still needed for changes to the SDK environment.
Future<void> main() async {
  Future<bool> Function()? replay;
  await for (final force in _requests()) {
    final clock = Stopwatch()..start();
    final previous = replay;
    replay = null;
    if (!force && previous != null && await previous()) {
      replay = previous;
      stdout.writeln(
        'Recorded inputs unchanged. Last check exit code $exitCode.',
      );
    } else {
      final cli = CLI(onCheckedInputs: (check) => replay = check);
      exitCode = await cli.run([
        'check',
        '--format',
        'text',
      ], CliStreams(stdout, stderr));
    }
    stdout.writeln('Elapsed ${clock.elapsedMilliseconds} ms');
    await stdout.flush();
  }
}

Stream<bool> _requests() async* {
  yield true;
  stdout.writeln('Enter to recheck, f for full check, q to quit.');
  await for (final line
      in stdin.transform(utf8.decoder).transform(const LineSplitter())) {
    final command = line.trim();
    if (command == 'q') return;
    if (command.isEmpty || command == 'f') yield command == 'f';
  }
}
