import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// Mutates only the real child's framed output, preserving its OS lifetime.
class TypeScriptFrameProcess implements Process {
  final Process child;
  final void Function(Map<String, Object?>) transform;
  TypeScriptFrameProcess(this.child, this.transform);

  @override
  Future<int> get exitCode => child.exitCode;
  @override
  int get pid => child.pid;
  @override
  IOSink get stdin => child.stdin;
  @override
  Stream<List<int>> get stderr => child.stderr;
  @override
  bool kill([ProcessSignal signal = ProcessSignal.sigterm]) =>
      child.kill(signal);

  @override
  // Frame reassembly and transformation share the original stream lifetime.
  // ignore: halstead-volume
  Stream<List<int>> get stdout async* {
    var pending = <int>[];
    await for (final chunk in child.stdout) {
      pending.addAll(chunk);
      while (pending.length >= 4) {
        final length = ByteData.sublistView(
          Uint8List.fromList(pending.take(4).toList()),
        ).getUint32(0);
        if (length > 8 * 1024 * 1024) {
          throw const FormatException('Unexpected fixture frame size.');
        }
        if (pending.length < length + 4) break;
        final data = pending.sublist(4, length + 4);
        pending = pending.sublist(length + 4);
        final frame = jsonDecode(utf8.decode(data)) as Map<String, Object?>;
        transform(frame);
        final encoded = utf8.encode(jsonEncode(frame));
        final header = ByteData(4)..setUint32(0, encoded.length);
        yield [...header.buffer.asUint8List(), ...encoded];
      }
    }
    if (pending.isNotEmpty) yield pending;
  }
}
