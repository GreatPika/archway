import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

import '../../observations/guarded_inputs.dart';
import '../../runtime/runtime_process.dart';

enum TypeScriptPhase { admission, indexing, profile }

class GuardedProcess {
  final RuntimeProcesses processes;
  final String node;
  final String component;
  final Map<String, String> digests;
  GuardedProcess(this.processes, this.node, this.component, this.digests);

  Future<Object?> run(
    TypeScriptPhase phase,
    GuardedInputs inputs, {
    String? output,
    Object? data,
  }) async {
    final root = inputs.root;
    final executable = _externalNode(root);
    final stage = phase == TypeScriptPhase.indexing ? 'index' : phase.name;
    if ((output != null) != (phase == TypeScriptPhase.indexing)) {
      throw const FormatException();
    }
    if (output != null) _validateOutput(root, output);
    _verify(stage);
    final response = await processes.run(
      executable,
      const {},
      _arguments(root, output),
      _request(inputs, stage, output, data),
      timeout: const Duration(seconds: 60),
      stdoutLimit: inputs.limit + resultLimit + 21,
      stderrLimit: 1 << 20,
    );
    return inputs.admit(response, resultLimit: resultLimit);
  }

  static const resultLimit = 16 << 20;

  List<int> _request(
    GuardedInputs inputs,
    String stage,
    String? output,
    Object? data,
  ) {
    final root = inputs.root;
    final request = _RequestBytes();
    JsonUtf8Encoder().startChunkedConversion(request)
      ..add({
        'root': root,
        'phase': stage,
        'limit': inputs.limit,
        'fileLimit': GuardedInputs.fileLimit,
        'indexLimit': 128 << 20,
        'resultLimit': resultLimit,
        'output': output,
        'config': data is String ? data : p.join(root, 'tsconfig.json'),
        'data': data,
      })
      ..close();
    return request.result;
  }

  List<String> _arguments(String root, String? output) => [
    '--permission',
    '--no-global-search-paths',
    '--no-addons',
    '--disable-sigusr1',
    '--max-old-space-size=1024',
    '--allow-fs-read=$component',
    '--allow-fs-read=$root',
    if (output != null) '--allow-fs-write=$output',
    p.join(component, 'guard.cjs'),
  ];

  String _externalNode(String root) {
    if (!p.isAbsolute(node) ||
        p.isWithin(root, node) ||
        [root, component].any((path) => path.contains('*'))) {
      throw const FormatException();
    }
    final executable = File(node).resolveSymbolicLinksSync();
    if (p.isWithin(root, executable) ||
        Directory(root).resolveSymbolicLinksSync() != root ||
        Directory(component).resolveSymbolicLinksSync() != component ||
        root == component ||
        p.isWithin(root, component) ||
        p.isWithin(component, root)) {
      throw const FormatException();
    }
    return executable;
  }

  void _validateOutput(String root, String output) {
    final parent = p.dirname(output);
    if (!p.isAbsolute(output) ||
        output.contains('*') ||
        p.isWithin(root, output) ||
        p.isWithin(component, output) ||
        parent != Directory(parent).resolveSymbolicLinksSync() ||
        p.normalize(output) != output) {
      throw const FormatException();
    }
  }

  void _verify(String stage) {
    if (!digests.containsKey('guard.cjs') ||
        !digests.containsKey('$stage.cjs')) {
      throw const FormatException();
    }
    final files = Directory(component).listSync(followLinks: false);
    if (files.length != digests.length) throw const FormatException();
    for (final file in files) {
      if (file is! File ||
          file.lengthSync() > 32 << 20 ||
          digests[p.basename(file.path)] !=
              sha256.convert(file.readAsBytesSync()).toString()) {
        throw const FormatException();
      }
    }
  }
}

final class _RequestBytes implements Sink<List<int>> {
  final bytes = BytesBuilder(copy: false);
  late final List<int> result;
  @override
  void add(List<int> chunk) {
    if (bytes.length + chunk.length > 32 << 20) {
      throw const FormatException('Request overflow');
    }
    bytes.add(chunk);
  }

  @override
  void close() {
    result = bytes.takeBytes();
  }
}
