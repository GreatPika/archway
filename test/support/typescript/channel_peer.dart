import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

// Deliberately independent wire writer; production framing is not imported.
// One independent real-pipe driver centralizes hostile wire variants without
// importing or reproducing production framing validation.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index
Future<void> main(List<String> args) async {
  final bytes = <int>[];
  final pending = stdin.listen(bytes.addAll);
  Future<Map<String, Object?>> read() async {
    while (bytes.length < 4) {
      await Future<void>.delayed(const Duration(milliseconds: 1));
    }
    final length = ByteData.sublistView(
      Uint8List.fromList(bytes.take(4).toList()),
    ).getUint32(0);
    while (bytes.length < 4 + length) {
      await Future<void>.delayed(const Duration(milliseconds: 1));
    }
    final value = jsonDecode(
      utf8.decode(bytes.sublist(4, 4 + length)),
    ) as Map<String, dynamic>;
    bytes.removeRange(0, 4 + length);
    return value;
  }

  final hello = await read();
  var sequence = 0;
  // Each mutation targets one explicit closed-envelope requirement.
  // ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity
  Future<void> send(String kind, Map<String, Object?> payload) async {
    final frame = {
      ...hello,
      'kind': kind,
      'sequence': sequence++,
      'payload': payload,
    };
    if (kind == 'result') {
      switch (args.first) {
        case 'protocol':
          frame['protocol'] = 2;
        case 'compiler':
          frame['compiler'] = 'foreign';
        case 'invocation':
          frame['invocation'] = 'earlier';
        case 'project':
          frame['project'] = 'foreign';
        case 'phase':
          frame['phase'] = 'admission';
        case 'context':
          frame['context'] = 'earlier';
        case 'source':
          frame['source'] = 'other.ts';
        case 'sequence':
          frame['sequence'] = 77;
        case 'fractional-sequence':
          frame['sequence'] = 1.0;
        case 'fractional-protocol':
          frame['protocol'] = 1.0;
        case 'target':
          frame['target'] = 'foreign';
        case 'unknown':
          frame['kind'] = 'invented';
        case 'extra-field':
          frame['unexpected'] = true;
      }
    }
    if (kind == 'result' && args.first.startsWith('frame-')) {
      final delta = args.first == 'frame-below'
          ? -1
          : args.first == 'frame-equal'
          ? 0
          : 1;
      payload['padding'] = '';
      final emptySize = utf8.encode(jsonEncode(frame)).length;
      payload['padding'] = 'x' * (8388608 - emptySize + delta);
    }
    final body = utf8.encode(jsonEncode(frame));
    final header = ByteData(4)..setUint32(0, body.length);
    // Every length header crosses real pipe fragments.
    stdout.add(header.buffer.asUint8List().sublist(0, 2));
    await stdout.flush();
    stdout.add(header.buffer.asUint8List().sublist(2));
    stdout.add(body);
    await stdout.flush();
  }

  await send('ready', {'target': hello['target'], 'compiler_version': '7.1.2'});
  await read();
  if (args.first == 'blocked-host') {
    pending.pause();
    await send('host_request', {'operation': 'read_file', 'path': '/main.ts'});
    await Future<void>.delayed(const Duration(milliseconds: 100));
    await send('host_request', {'operation': 'read_file', 'path': '/main.ts'});
    await Future<void>.delayed(const Duration(milliseconds: 200));
    pending.resume();
    await read();
    await read();
    await send('result', {'compiler_version': '7.1.2'});
    await send('terminal', {'host_requests': 2, 'results': 1, 'positions': 0});
    await pending.cancel();
    await stdout.close();
    return;
  }
  if (args.first.startsWith('stderr-')) {
    stderr.add(
      List.filled(
        args.first == 'stderr-below'
            ? 65535
            : args.first == 'stderr-equal'
            ? 65536
            : 65537,
        120,
      ),
    );
    await stderr.flush();
  }
  if (args.first == 'input-budget' || args.first == 'output-budget') {
    for (var i = 0; i < 65; i++) {
      await send('host_request', {
        'operation': 'read_file',
        'path': args.first == 'input-budget' ? '/main.ts' : 'x' * 8388000,
      });
      await read();
      await read();
    }
    exit(7);
  }
  if (args.first == 'oversized') {
    stdout.add((ByteData(4)..setUint32(0, 8388609)).buffer.asUint8List());
    await stdout.flush();
    await Future<void>.delayed(const Duration(seconds: 10));
  } else if (args.first == 'truncated') {
    stdout.add([0, 0, 0, 9, 123]);
  } else {
    if (args.first == 'pipelined-host') {
      await send('host_request', {
        'operation': 'read_file',
        'path': '/main.ts',
      });
      await send('host_request', {
        'operation': 'read_file',
        'path': '/main.ts',
      });
      await read();
      await read();
    }
    if (args.first == 'host' || args.first == 'unknown-host') {
      await send('host_request', {
        'operation': args.first == 'host' ? 'read_file' : 'execute',
        'path': '/main.ts',
      });
      final reply = await read();
      if (reply['kind'] != 'host_reply' ||
          (reply['payload'] as Map)['content'] != 'hello') {
        exit(5);
      }
      final ready = await read();
      if (ready['kind'] != 'host_ready' ||
          (ready['payload'] as Map).isNotEmpty) {
        exit(5);
      }
    }
    if (args.first.startsWith('file-')) {
      await send('host_request', {
        'operation': 'read_file',
        'path': '/main.ts',
      });
      await read();
      await read();
    }
    final positions = args.first.startsWith('positions-')
        ? (args.first == 'positions-below'
              ? 99999
              : args.first == 'positions-equal'
              ? 100000
              : 100001)
        : 0;
    await send('result', {
      'compiler_version': '7.1.2',
      if (positions != 0) 'positions': List.filled(positions, 0),
    });
    if (args.first == 'duplicate') await send('result', {});
    if (args.first != 'missing-terminal') {
      await send('terminal', {
        'host_requests': args.first.startsWith('file-')
            ? 1
            : args.first == 'pipelined-host'
            ? 2
            : args.first == 'host'
            ? 1
            : 0,
        'results': args.first == 'bad-terminal'
            ? 2
            : args.first == 'fractional-terminal'
            ? 1.0
            : 1,
        'positions': positions,
      });
    }
    if (args.first == 'trailing') await send('result', {});
  }
  await pending.cancel();
  await stdout.close();
}
