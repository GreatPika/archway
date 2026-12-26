import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import '../../runtime/runtime_process.dart';
import 'compiler_identity.dart';

const compilerHostOperations = {
  'read_file',
  'file_exists',
  'directory_exists',
  'read_directory',
  'realpath',
  'kind',
  'read_link',
  'case_sensitive',
};

class CompilerExchange {
  final String invocation, project, phase;
  final String? context, source;
  const CompilerExchange({
    required this.invocation,
    required this.project,
    required this.phase,
    this.context,
    this.source,
  });

  Map<String, Object?> identity(String target) => {
    'protocol': compilerProtocol,
    'compiler': compilerRevision,
    'target': target,
    'invocation': invocation,
    'project': project,
    'phase': phase,
    'context': context,
    'source': source,
  };
}

/// Per-child accounting shared by framing and the supplier's live producers.
/// Charges are monotonic and precede allocation, callbacks and publication.
class CompilerTraffic {
  static const frameLimit = 8 * 1024 * 1024;
  static const fileLimit = 4 * 1024 * 1024;
  static const stdinLimit = 256 * 1024 * 1024;
  static const stdoutLimit = 128 * 1024 * 1024;
  static const stderrLimit = 64 * 1024;
  static const probeLimit = 200000;
  static const positionLimit = 100000;
  int _input = 0, _output = 0, _retained = 0, _probes = 0, _positions = 0;
  int get probes => _probes;
  int get positions => _positions;
  int get outgoingFrameLimit {
    final remaining = stdinLimit - _input - 4;
    return remaining < frameLimit ? remaining : frameLimit;
  }

  void input(int bytes) => _input = _charge(_input, bytes, stdinLimit);
  void output(int bytes) => _output = _charge(_output, bytes, stdoutLimit);
  void retain(int bytes) => _retained = _charge(_retained, bytes, stdinLimit);
  void probe() => _probes = _charge(_probes, 1, probeLimit);
  void position(int count) =>
      _positions = _charge(_positions, count, positionLimit);
  void frame(int bytes) {
    if (bytes == 0) throw const FormatException('Empty compiler frame.');
    _charge(0, bytes, frameLimit);
  }

  void file(int bytes) => _charge(0, bytes, fileLimit);
}

int _charge(int used, int count, int limit) {
  if (count < 0 || count > limit - used) {
    throw const FormatException('Compiler exchange budget exceeded.');
  }
  return used + count;
}

class _FrameSink implements Sink<List<int>> {
  final int limit;
  final BytesBuilder bytes = BytesBuilder(copy: false);
  _FrameSink(this.limit);
  @override
  void add(List<int> data) {
    _charge(bytes.length, data.length, limit);
    bytes.add(data);
  }

  @override
  // The encoder closes a resource-free sink; its bounded bytes remain readable.
  // ignore: no-empty-block
  void close() {}
}

List<int> encodeCompilerValue(Object? value, int limit) {
  final sink = _FrameSink(limit);
  final encoder = JsonUtf8Encoder(
    null,
    null,
    4096,
  ).startChunkedConversion(sink);
  encoder.add(value);
  encoder.close();
  return sink.bytes.takeBytes();
}

class CompilerWire {
  final RuntimeChannel channel;
  final Map<String, Object?> identity;
  final CompilerTraffic traffic;
  List<int> _chunk = const [];
  int _offset = 0, _sent = 0, _received = 0;
  Future<List<int>?>? _pendingRead;
  CompilerWire(this.channel, this.identity, this.traffic);

  Future<List<int>> _read(int count) async {
    final bytes = Uint8List(count);
    var offset = 0;
    while (offset < count) {
      if (_offset == _chunk.length) {
        final pending = _pendingRead;
        _pendingRead = null;
        final next = await (pending ?? channel.read());
        if (next == null) {
          throw const FormatException('Truncated compiler frame.');
        }
        _chunk = next;
        _offset = 0;
      }
      final available = _chunk.length - _offset;
      final size = available < count - offset ? available : count - offset;
      bytes.setRange(offset, offset + size, _chunk, _offset);
      _offset += size;
      offset += size;
    }
    return bytes;
  }

  /// Watches the peer through callback, encoding and the final reply flush.
  /// No second host operation may be queued while the reply is outstanding.
  Future<void> hostReply(Future<void> Function() sendReply) async {
    if (_offset != _chunk.length) {
      throw const FormatException('Concurrent compiler host requests.');
    }
    var outstanding = true;
    final read = channel.read();
    final early = read.then<void>((_) {
      if (outstanding) {
        throw const FormatException(
          'Compiler sent data before the host reply.',
        );
      }
    });
    _pendingRead = read;
    try {
      // Future.sync also observes a callback that throws before returning a
      // Future. Both branches stay observed when Runtime retires the channel.
      await Future.any([Future<void>.sync(sendReply), early]);
    } finally {
      outstanding = false;
    }
  }

  // Keep the closed envelope and every identity check at the allocation boundary.
  // ignore: halstead-volume, cyclomatic-complexity
  Future<Map<String, Object?>> read() async {
    final header = await _read(4);
    final size = ByteData.sublistView(Uint8List.fromList(header)).getUint32(0);
    traffic.frame(size);
    traffic.output(size + 4);
    final value = jsonDecode(utf8.decode(await _read(size)));
    if (value is! Map<String, Object?>) {
      throw const FormatException('Expected compiler frame object.');
    }
    if (value.length != identity.length + 3 ||
        value['sequence'] is! int ||
        value['protocol'] is! int ||
        value['sequence'] != _received++) {
      throw const FormatException('Invalid compiler frame sequence or fields.');
    }
    for (final entry in identity.entries) {
      if (!value.containsKey(entry.key) || value[entry.key] != entry.value) {
        throw const FormatException('Compiler frame identity mismatch.');
      }
    }
    if (value['payload'] is! Map<String, Object?> || value['kind'] is! String) {
      throw const FormatException('Invalid compiler frame payload.');
    }
    return value;
  }

  Future<void> write(String kind, Map<String, Object?> payload) async {
    final data = encodeCompilerValue({
      ...identity,
      'kind': kind,
      'sequence': _sent++,
      'payload': payload,
    }, traffic.outgoingFrameLimit);
    traffic.frame(data.length);
    traffic.input(data.length + 4);
    final header = ByteData(4)..setUint32(0, data.length);
    await channel.write(header.buffer.asUint8List());
    await channel.write(data);
  }

  Future<void> finish() async {
    await channel.closeInput();
    final pending = _pendingRead;
    _pendingRead = null;
    if (_offset != _chunk.length || await (pending ?? channel.read()) != null) {
      throw const FormatException('Trailing compiler output.');
    }
    _chunk = const [];
  }
}
