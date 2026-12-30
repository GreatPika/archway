import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

import '../../observations/guarded_inputs.dart';
import '../../runtime/runtime_process.dart';
import '../../setup/component.dart';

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
    return _response(
      processes,
      inputs,
      processes.run(
        executable,
        _nodeEnvironment(root),
        _arguments(root, output),
        _request(inputs, stage, output, data),
        timeout: const Duration(seconds: 60),
        stdoutLimit: inputs.limit + resultLimit + GuardedInputs.envelopeLimit,
        retainFailedOutput: true,
        stderrLimit: 1 << 20,
      ),
    );
  }

  static const indexLimit = 32 << 20;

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
        'indexLimit': indexLimit,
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

  Map<String, String> _nodeEnvironment(String root) {
    if (!Platform.isWindows) return const {};
    return {'SystemRoot': _windowsSystemRoot(root, component)};
  }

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
    verifyComponent(Directory(component), digests);
  }
}

String _windowsSystemRoot(String root, String component) {
  // Windows needs SystemRoot for native initialization before Node runs JS.
  // Pass only the canonical system directory, never a project redirect.
  final path = Platform.environment['SystemRoot'];
  if (path == null ||
      !p.isAbsolute(path) ||
      path.startsWith(r'\\') ||
      p.normalize(path) != path ||
      p.equals(root, path) ||
      p.isWithin(root, path) ||
      p.equals(component, path) ||
      p.isWithin(component, path) ||
      !p.equals(Directory(path).resolveSymbolicLinksSync(), path)) {
    throw const FormatException('Invalid Windows system root');
  }
  return path;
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

Future<Uint8List> stockIndex(
  GuardedProcess tool,
  GuardedInputs inputs,
  String config,
) async {
  final dir = Directory.systemTemp.createTempSync('archway-scip-');
  try {
    final file = File(p.join(dir.resolveSymbolicLinksSync(), 'index.scip'));
    final response = await tool.run(
      TypeScriptPhase.indexing,
      inputs,
      output: file.path,
      data: p.join(inputs.root, config),
    );
    if (tool.processes.cancelled ||
        !inputs.accepted ||
        response != null ||
        FileSystemEntity.typeSync(file.path, followLinks: false) !=
            FileSystemEntityType.file ||
        file.lengthSync() > GuardedProcess.indexLimit) {
      throw const FormatException('Stock index');
    }
    return file.readAsBytesSync();
  } finally {
    dir.deleteSync(recursive: true);
  }
}

Future<String> preflightNode(GuardedProcess tool, String root) async {
  final response = await tool.processes.run(
    tool._externalNode(root),
    tool._nodeEnvironment(root),
    const ['--version'],
    const [],
    timeout: const Duration(seconds: 5),
    stdoutLimit: 128,
    stderrLimit: 4096,
  );
  final version = ascii.decode(response).trim();
  if (version != requiredNode) {
    throw FormatException('observed Node $version');
  }
  return version;
}

void _failedResponse(GuardedInputs inputs, RuntimeFailure failure) {
  if (failure.received.isEmpty) return;
  try {
    inputs.admit(failure.received, resultLimit: GuardedProcess.resultLimit);
  } on FormatException {
    // Incomplete framing cannot supersede the original process failure.
  }
}

Future<Object?> _response(
  RuntimeProcesses processes,
  GuardedInputs inputs,
  Future<List<int>> pending,
) async {
  final List<int> response;
  try {
    response = await pending;
  } on RuntimeFailure catch (failure) {
    _failedResponse(inputs, failure);
    rethrow;
  }
  final result = inputs.admit(
    response,
    resultLimit: GuardedProcess.resultLimit,
  );
  if (processes.cancelled) throw const FormatException();
  return result;
}

GuardedProcess installedProcess(RuntimeProcesses runtime, String root) {
  if (!candidateHosts.contains(Platform.operatingSystem)) {
    throw FormatException('unsupported host ${Platform.operatingSystem}');
  }
  final directory = typeScriptComponent.destination(userStore(), root);
  if (!typeScriptComponent.installed(directory)) {
    throw const FormatException('missing component');
  }
  final node = _systemNode(root);
  return GuardedProcess(
    runtime,
    node,
    directory.path,
    typeScriptComponent.digests,
  );
}

String _systemNode(String root) {
  final path = Platform.environment['PATH'] ?? '';
  for (final entry in path.split(Platform.isWindows ? ';' : ':')) {
    if (!p.isAbsolute(entry)) continue;
    final file = p.join(
      p.normalize(entry),
      Platform.isWindows ? 'node.exe' : 'node',
    );
    if (p.isWithin(root, file) || !File(file).existsSync()) continue;
    return file;
  }
  throw const FormatException('missing Node executable');
}
