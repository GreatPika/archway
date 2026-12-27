// File authentication, independent JSON, process cancellation and the two native
// protocol witnesses need these platform/package and distinct fixture imports.
// ignore_for_file: number-of-imports, number-of-external-imports

import 'dart:io';
import 'dart:convert';
import 'dart:async';

import 'package:archway/src/adapters/typescript/compiler_channel.dart';
import 'package:archway/src/runtime/runtime_process.dart';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import 'support/process_support.dart';
import 'support/typescript/fence_fixture.dart';
import 'support/typescript/reply_order_fixture.dart';

const exchange = CompilerExchange(
  invocation: 'invocation-1',
  project: 'project-1',
  phase: 'acquisition',
  context: '/tsconfig.json',
  source: '/main.ts',
);

// These owning-seam scenarios share only real process and temporary-file setup.
// Keeping their independent assertions together avoids parallel shadow fixtures.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index
void main() {
  late Directory temporary;
  late File helper;
  late String digest;
  late String target;
  late List<String> launches;
  late Directory peerBuild;
  late File nativePeer;

  setUpAll(() async {
    peerBuild = Directory.systemTemp.createTempSync('archway-channel-peer-');
    nativePeer = File(
      p.join(peerBuild.path, 'channel-peer${Platform.isWindows ? '.exe' : ''}'),
    );
    // A native helper has one process. In particular, killing the SDK launcher
    // on Windows must not leave the actual protocol peer in a second VM child.
    final compiled = await runProcess([
      Platform.resolvedExecutable,
      '--suppress-analytics',
      'compile',
      'exe',
      File('test/support/typescript/channel_peer.dart').absolute.path,
      '-o',
      nativePeer.path,
    ], timeout: const Duration(seconds: 30));
    expect(
      compiled.exitCode,
      0,
      reason: utf8.decode(compiled.stderr, allowMalformed: true),
    );
  });
  tearDownAll(() => peerBuild.deleteSync(recursive: true));

  setUp(() async {
    temporary = Directory.systemTemp.createTempSync('archway-channel-');
    temporary = Directory(temporary.resolveSymbolicLinksSync());
    helper = File(
      p.join(
        temporary.path,
        'archway-typescript${Platform.isWindows ? '.exe' : ''}',
      ),
    );
    await nativePeer.copy(helper.path);
    digest = (await sha256.bind(helper.openRead()).first).toString();
    target = Platform.isMacOS
        ? 'darwin-arm64'
        : Platform.isWindows
        ? 'windows-amd64'
        : 'linux-amd64';
    launches = [];
  });
  tearDown(() => temporary.deleteSync(recursive: true));

  CompilerChannel channel(
    String mode, {
    CompilerBuild? build,
    Future<void>? cancellation,
  }) => CompilerChannel(
    build ?? CompilerBuild.development(temporary.path, digest, target),
    RuntimeProcesses((
      executable,
      arguments, {
      required workingDirectory,
      required environment,
    }) {
      launches.add(executable);
      return Process.start(
        nativePeer.path,
        [mode],
        workingDirectory: workingDirectory,
        environment: environment,
        includeParentEnvironment: false,
      );
    }, cancellation),
  );

  test('binding construction is inert and a fragmented identity exchange completes', () async {
    final binding = channel('valid');
    expect(launches, isEmpty);
    expect(
      await binding.request(exchange, {
        'operation': 'identity',
      }, inspectedRoots: const []),
      {'compiler_version': '7.1.2'},
    );
    expect(launches, [helper.path]);
  });

  test('every launch authenticates bytes again', () async {
    final binding = channel('valid');
    await binding.request(exchange, {
      'operation': 'identity',
    }, inspectedRoots: const []);
    final bytes = helper.readAsBytesSync();
    bytes[1000] ^= 1;
    helper.writeAsBytesSync(bytes, flush: true);
    await expectLater(
      binding.request(exchange, {
        'operation': 'identity',
      }, inspectedRoots: const []),
      throwsA(isA<FormatException>()),
    );
    expect(launches, hasLength(1));
  });

  test('paired helper is selected from the real launcher', () async {
    final private = Directory(p.join(temporary.path, 'private'))..createSync();
    final paired = await helper.copy(
      p.join(private.path, p.basename(helper.path)),
    );
    final launcher = File(p.join(temporary.path, 'archway'))
      ..writeAsStringSync('launcher');
    final binding = channel(
      'valid',
      build: CompilerBuild.installed(launcher.path, digest, target),
    );
    expect(
      await binding.request(exchange, {
        'operation': 'identity',
      }, inspectedRoots: const []),
      {'compiler_version': '7.1.2'},
    );
    expect(launches, [paired.path]);
  });

  test(
    'real pinned compiler identity crosses the authenticated channel',
    () async {
      final directory = Platform.environment['ARCHWAY_TYPESCRIPT_BUILD'];
      if (directory == null) return;
      final receipt = jsonDecode(
        File(p.join(directory, 'build.json')).readAsStringSync(),
      ) as Map<String, dynamic>;
      final binding = CompilerChannel(
        CompilerBuild.development(
          Directory(directory).resolveSymbolicLinksSync(),
          receipt['sha256'] as String,
          target,
        ),
        RuntimeProcesses(null, null),
      );
      final identity = await binding.request(
        exchange,
        {'operation': 'identity'},
        inspectedRoots: [temporary.path],
      );
      expect(identity['compiler_version'], '7.1.2');
      expect(identity['revision'], '715a8bf8d11b6ffac48be74167ea8caefa09e7a7');
      expect(identity['protocol'], 1);
      expect(identity['target'], target);
    },
    skip: Platform.environment['ARCHWAY_TYPESCRIPT_BUILD'] == null
        ? 'Requires a prepared authenticated native compiler build'
        : false,
  );

  test('helper inside inspected inputs is refused before spawn', () async {
    await expectLater(
      channel('valid').request(
        exchange,
        {'operation': 'identity'},
        inspectedRoots: [temporary.path],
      ),
      throwsA(isA<FormatException>()),
    );
    expect(launches, isEmpty);
  });

  test('foreign configured target is refused before spawn', () async {
    final build = CompilerBuild.development(
      temporary.path,
      digest,
      Platform.isWindows ? 'darwin-arm64' : 'windows-amd64',
    );
    await expectLater(
      channel(
        'valid',
        build: build,
      ).request(exchange, {'operation': 'identity'}, inspectedRoots: const []),
      throwsA(isA<FormatException>()),
    );
    expect(launches, isEmpty);
  });

  test('linked helper is refused before spawn', () async {
    if (Platform.isWindows) return;
    final original = await helper.rename('${helper.path}.original');
    await Link(helper.path).create(original.path);
    await expectLater(
      channel(
        'valid',
      ).request(exchange, {'operation': 'identity'}, inspectedRoots: const []),
      throwsA(isA<FormatException>()),
    );
    expect(launches, isEmpty);
  });

  for (final mutation in [
    'valid',
    'missing',
    'null',
    'extra',
    'kind',
    'identity',
    'sequence',
  ]) {
    test(
      'real Go validates host readiness before further filesystem work: $mutation',
      () async {
        final observed = await runNativeFenceExchange(temporary, mutation);
        expect(observed.launches, 1);
        if (mutation == 'valid') {
          expect(observed.error, isNull, reason: '${observed.error}');
          expect(observed.result?['contexts'], hasLength(1));
        } else {
          expect(
            observed.callbacks,
            1,
            reason: 'Native continued before validating $mutation readiness.',
          );
          expect(observed.error, isA<RuntimeFailure>());
          expect(observed.result, isNull);
        }
      },
      skip: Platform.environment['ARCHWAY_TYPESCRIPT_BUILD'] == null
          ? 'Requires authenticated native build'
          : false,
    );
  }

  for (final failAfterFlush in [false, true]) {
    test(
      'real Go reply ordering preserves post-flush outcome failure=$failAfterFlush',
      () async {
        final marker = StateError('reply-callback-marker');
        final stack = StackTrace.fromString('original-reply-callback-stack');
        final observed = await runNativeReplyOrder(
          temporary,
          failAfterFlush: failAfterFlush,
          callbackError: marker,
          callbackStack: stack,
        );
        expect(observed.launches, 1);
        expect(
          observed.trace.indexOf('reply_flushed:0'),
          greaterThanOrEqualTo(0),
        );
        expect(
          observed.trace.indexOf('raw_after_reply'),
          greaterThan(observed.trace.indexOf('reply_flushed:0')),
        );
        if (failAfterFlush) {
          expect(observed.replyError, same(marker));
          expect(observed.replyStack?.toString(), stack.toString());
          expect(
            observed.error,
            isA<RuntimeFailure>().having(
              (error) => error.toString(),
              'original post-flush failure',
              contains('reply-callback-marker'),
            ),
            reason: observed.trace.toString(),
          );
          expect(observed.result, isNull);
        } else {
          expect(
            observed.error,
            isNull,
            reason: '${observed.error} ${observed.trace}',
          );
          expect(observed.result?['contexts'], hasLength(1));
          expect(
            observed.trace.indexOf('outer_reply_settled:0'),
            greaterThan(observed.trace.indexOf('raw_after_reply')),
          );
        }
      },
      skip: Platform.environment['ARCHWAY_TYPESCRIPT_BUILD'] == null
          ? 'Requires authenticated native build'
          : false,
    );
  }

  test('one host callback receives a flushed reply', () async {
    var calls = 0;
    final result = await channel('host').request(
      exchange,
      {'operation': 'identity'},
      inspectedRoots: const [],
      host: (request) async {
        calls++;
        expect(request, {'operation': 'read_file', 'path': '/main.ts'});
        return {'content': 'hello'};
      },
    );
    expect(result, {'compiler_version': '7.1.2'});
    expect(calls, 1);
  });

  test('rejects a second host request while its callback is pending', () async {
    await expectLater(
      channel('pipelined-host').request(
        exchange,
        {'operation': 'identity'},
        inspectedRoots: const [],
        host: (_) async {
          await Future<void>.delayed(const Duration(milliseconds: 50));
          return {'content': 'hello'};
        },
      ),
      throwsA(isA<RuntimeFailure>()),
    );
  });

  test(
    'rejects a second host request before a blocked reply flush completes',
    () async {
      await expectLater(
        channel('blocked-host').request(
          exchange,
          {'operation': 'identity'},
          inspectedRoots: const [],
          host: (_) async => {'content': 'x' * 4194304},
        ),
        throwsA(isA<RuntimeFailure>()),
      );
    },
  );

  test(
    'synchronous host failure settles without an unhandled observer error',
    () async {
      await expectLater(
        channel('host').request(
          exchange,
          {'operation': 'identity'},
          inspectedRoots: const [],
          host: (_) => throw StateError('host failure'),
        ),
        throwsA(
          isA<RuntimeFailure>().having(
            (failure) => failure.safeMessage,
            'original failure type',
            contains('StateError'),
          ),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 100));
    },
  );

  test('cancellation during a host callback retires late replies', () async {
    final cancellation = Completer<void>();
    final release = Completer<void>();
    final returned = Completer<void>();
    final binding = channel('host', cancellation: cancellation.future);
    await expectLater(
      binding.request(
        exchange,
        {'operation': 'identity'},
        inspectedRoots: const [],
        host: (_) async {
          cancellation.complete();
          await release.future;
          returned.complete();
          return {'content': 'hello'};
        },
      ),
      throwsA(isA<RuntimeFailure>()),
    );
    release.complete();
    await returned.future;
    await expectLater(
      binding.request(exchange, {
        'operation': 'identity',
      }, inspectedRoots: const []),
      throwsA(isA<RuntimeFailure>()),
    );
    expect(launches, hasLength(1));
  });

  for (final resource in ['frame', 'file', 'positions']) {
    for (final extent in ['below', 'equal', 'above']) {
      test('$resource $extent limit crosses real pipes', () async {
        final result = channel('$resource-$extent').request(
          exchange,
          {'operation': 'identity'},
          inspectedRoots: const [],
          host: (_) async => {
            'content':
                'x' *
                (extent == 'below'
                    ? 4194303
                    : extent == 'equal'
                    ? 4194304
                    : 4194305),
          },
        );
        if (extent == 'above') {
          await expectLater(result, throwsA(isA<RuntimeFailure>()));
        } else {
          expect((await result)['compiler_version'], '7.1.2');
        }
      });
    }
  }

  for (final extent in ['below', 'equal', 'above']) {
    test('stderr $extent 64 KiB crosses real pipes', () async {
      final result = channel(
        'stderr-$extent',
      ).request(exchange, {'operation': 'identity'}, inspectedRoots: const []);
      if (extent == 'above') {
        await expectLater(
          result,
          throwsA(
            isA<RuntimeFailure>().having(
              (failure) => failure.limitCode,
              'stderr limit',
              'RUNTIME_OUTPUT_LIMIT_EXCEEDED',
            ),
          ),
        );
      } else {
        expect(await result, {'compiler_version': '7.1.2'});
      }
    });
  }

  for (final direction in ['input', 'output']) {
    test(
      'aggregate $direction overflow stops callbacks across full real pipes',
      () async {
        var callbacks = 0;
        await expectLater(
          channel('$direction-budget').request(
            exchange,
            {'operation': 'identity'},
            inspectedRoots: const [],
            host: (_) async {
              callbacks++;
              return {'content': direction == 'input' ? 'x' * 4194304 : ''};
            },
          ),
          throwsA(isA<RuntimeFailure>()),
        );
        expect(callbacks, direction == 'input' ? 64 : 16);
      },
      timeout: const Timeout(Duration(seconds: 90)),
    );
  }

  for (final boundary in <(String, int, void Function(CompilerTraffic, int))>[
    ('frame', 8388608, (traffic, count) => traffic.frame(count)),
    ('file', 4194304, (traffic, count) => traffic.file(count)),
    ('stdin', 268435456, (traffic, count) => traffic.input(count)),
    ('stdout', 134217728, (traffic, count) => traffic.output(count)),
    ('retained replies', 268435456, (traffic, count) => traffic.retain(count)),
    ('positions', 100000, (traffic, count) => traffic.position(count)),
  ]) {
    test(
      '${boundary.$1} permits below and equal, refuses the first excess',
      () {
        boundary.$3(CompilerTraffic(), boundary.$2 - 1);
        boundary.$3(CompilerTraffic(), boundary.$2);
        expect(
          () => boundary.$3(CompilerTraffic(), boundary.$2 + 1),
          throwsFormatException,
        );
      },
    );
  }

  test('aggregate budgets include all prior legal frames', () {
    final traffic = CompilerTraffic();
    for (var i = 0; i < 32; i++) {
      traffic.input(8388608);
      traffic.retain(8388608);
      if (i < 16) traffic.output(8388608);
    }
    expect(() => traffic.input(1), throwsFormatException);
    expect(() => traffic.retain(1), throwsFormatException);
    expect(() => traffic.output(1), throwsFormatException);
  });

  test('host probes stop before issuing probe 200001', () {
    final traffic = CompilerTraffic();
    for (var i = 0; i < 199999; i++) {
      traffic.probe();
    }
    expect(traffic.probes, 199999);
    traffic.probe();
    expect(traffic.probes, 200000);
    expect(traffic.probe, throwsFormatException);
    expect(traffic.probes, 200000);
  });

  for (final mode in [
    'protocol',
    'compiler',
    'invocation',
    'project',
    'phase',
    'context',
    'source',
    'sequence',
    'fractional-sequence',
    'fractional-protocol',
    'fractional-terminal',
    'target',
    'unknown',
    'extra-field',
    'duplicate',
    'missing-terminal',
    'bad-terminal',
    'trailing',
    'truncated',
    'oversized',
    'unknown-host',
  ]) {
    test('rejects $mode across real fragmented pipes', () async {
      var callbacks = 0;
      await expectLater(
        channel(mode).request(
          exchange,
          {'operation': 'identity'},
          inspectedRoots: const [],
          host: (_) async {
            callbacks++;
            return {'content': 'hello'};
          },
        ),
        throwsA(isA<RuntimeFailure>()),
      );
      expect(launches, hasLength(1));
      expect(callbacks, 0);
    });
  }
}
