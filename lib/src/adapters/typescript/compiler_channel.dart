import 'dart:async';

import '../../runtime/runtime_process.dart';
import 'compiler_build.dart';
import 'compiler_identity.dart';
import 'compiler_wire.dart';

export 'compiler_build.dart' show CompilerBuild;
export 'compiler_wire.dart' show CompilerExchange, CompilerTraffic;

/// One invocation composes one inert channel with the shared process lifetime.
class CompilerChannel {
  final CompilerBuild build;
  final RuntimeProcesses processes;
  const CompilerChannel(this.build, this.processes);

  // Authentication and protocol termination form one Runtime launch transaction.
  // Launch authentication, session liveness and the host callback are independent inputs.
  // ignore: halstead-volume, number-of-parameters, source-lines-of-code
  Future<Map<String, Object?>> request(
    CompilerExchange exchange,
    Map<String, Object?> request, {
    required List<String> inspectedRoots,
    bool Function()? isActive,
    Future<Map<String, Object?>> Function(Map<String, Object?>)? host,
  }) async {
    final elapsed = Stopwatch()..start();
    final executable = await build
        .verify(inspectedRoots)
        .timeout(const Duration(seconds: 60));
    final remaining = const Duration(seconds: 60) - elapsed.elapsed;
    if (isActive != null && !isActive()) {
      throw StateError('Compiler session is detached.');
    }
    if (remaining <= Duration.zero) {
      throw const FormatException('Compiler launch deadline exceeded.');
    }
    final traffic = CompilerTraffic();
    return processes.exchange(
      executable,
      // Dart's Windows launcher gives an empty block only one terminator.
      // A fixed locale supplies a valid block without ambient settings.
      const {'LANG': 'C'},
      const [],
      (channel) async {
        final wire = CompilerWire(
          channel,
          exchange.identity(build.target),
          traffic,
        );
        await wire.write('hello', const {});
        final ready = await wire.read();
        final payload = ready['payload'] as Map<String, Object?>;
        if (ready['kind'] != 'ready' ||
            payload['target'] != build.target ||
            payload['compiler_version'] != compilerVersion ||
            payload.length != 2) {
          throw const FormatException('Compiler handshake mismatch.');
        }
        await wire.write('request', request);
        final result = await _receive(wire, host);
        await wire.finish();
        return result;
      },
      timeout: remaining,
      stdinLimit: CompilerTraffic.stdinLimit,
      stdoutLimit: CompilerTraffic.stdoutLimit,
      stderrLimit: CompilerTraffic.stderrLimit,
    );
  }
}

// One state machine binds host requests, the sole result and terminal accounting.
// Splitting its guards would scatter the irreversible acceptance boundary.
// ignore: halstead-volume, cyclomatic-complexity
Future<Map<String, Object?>> _receive(
  CompilerWire wire,
  Future<Map<String, Object?>> Function(Map<String, Object?>)? host,
) async {
  Map<String, Object?>? result;
  while (true) {
    final frame = await wire.read();
    final payload = frame['payload'] as Map<String, Object?>;
    switch (frame['kind']) {
      case 'host_request':
        if (result != null || host == null) {
          throw const FormatException('Unexpected compiler host request.');
        }
        wire.traffic.probe();
        await _reply(wire, payload, host);
      case 'result':
        if (result != null) {
          throw const FormatException('Duplicate compiler result.');
        }
        final positions = payload['positions'];
        if (positions != null && positions is! List<Object?>) {
          throw const FormatException('Invalid dependency positions.');
        }
        wire.traffic.position((positions as List<Object?>?)?.length ?? 0);
        wire.traffic.retain(
          encodeCompilerValue(payload, CompilerTraffic.frameLimit).length,
        );
        result = payload;
      case 'terminal':
        if (result == null ||
            payload.length != 3 ||
            payload.values.any((value) => value is! int) ||
            payload['host_requests'] != wire.traffic.probes ||
            payload['results'] != 1 ||
            payload['positions'] != wire.traffic.positions) {
          throw const FormatException('Invalid compiler terminal coverage.');
        }
        return result;
      default:
        throw const FormatException('Unknown compiler message kind.');
    }
  }
}

// The two closed host-request forms share one reply transaction.
// ignore: cyclomatic-complexity
Future<void> _reply(
  CompilerWire wire,
  Map<String, Object?> request,
  Future<Map<String, Object?>> Function(Map<String, Object?>) host,
) async {
  final reconstruction =
      request['operation'] == 'reconstruction' &&
      request['expansion'] is Map<String, Object?> &&
      request.length == 2;
  if (!reconstruction &&
      (!compilerHostOperations.contains(request['operation']) ||
          request['path'] is! String ||
          request.length != 2)) {
    throw const FormatException('Unknown compiler host operation.');
  }
  await wire.hostReply(() async {
    final reply = await host(Map.unmodifiable(request));
    final content = reply['content'];
    if (content is String) {
      // UTF-8 JSON encoding bounds escaping separately from raw file bytes.
      var bytes = 0;
      for (final rune in content.runes) {
        bytes += rune < 0x80
            ? 1
            : rune < 0x800
            ? 2
            : rune < 0x10000
            ? 3
            : 4;
        wire.traffic.file(bytes);
      }
    }
    await wire.writeHostReply(reply);
  });
}
