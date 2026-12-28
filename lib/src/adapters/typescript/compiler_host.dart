import 'dart:convert';

import 'package:path/path.dart' as p;

import '../../core/assessment/input_observation.dart';
import '../../observations/observed_access.dart';
import 'compiler_wire.dart';
import 'project_format.dart';

/// One project-local read-only host, with bounded admission comparison copies.
class CompilerHost {
  final String root;
  final String project;
  final observations = <InputObservation>[];
  final refusals = <InputRefusal>[];
  final _admission = <String, String>{};
  Set<String>? _remaining;
  var _retainedBytes = 0;
  var _closed = false;
  var _compared = false;
  Future<void>? _pending;
  CompilerHost(this.root, this.project);
  int get retainedBytes => _retainedBytes;

  Future<Map<String, Object?>> call(Map<String, Object?> request) {
    final result = _call(request);
    final settled = result.then<void>((_) => null, onError: (Object _) => null);
    _pending = settled;
    return result;
  }

  /// Runtime may terminate while an issued physical callback is still settling.
  /// Join its journal publication before releasing or merging original inputs.
  Future<void> drain() => _pending ?? Future<void>.value();

  // Admission, issued I/O, journal-before-projection and comparison share one
  // transaction, including the late release guard.
  // ignore: halstead-volume
  Future<Map<String, Object?>> _call(Map<String, Object?> request) async {
    if (_closed) throw StateError('Compiler host is released.');
    final admitted = _hostOperation(request);
    if (admitted == null) {
      refusals.add(
        const InputRefusal(
          'access compiler input',
          '<virtual>',
          'unapproved virtual operation or path',
          'Use an admitted prepared input.',
        ),
      );
      return const {'status': 'refused'};
    }
    final (operation, path) = admitted;
    final native = p.joinAll([root, ...path.split('/').skip(2)]);
    final fresh = await observeAccess(
      native,
      root,
      operation,
      project,
      (
        fileBytes: CompilerTraffic.fileLimit,
        responseBytes: CompilerTraffic.frameLimit,
      ),
      role: _hostRole(operation, native),
    );
    // Journal before projecting a false result or rejecting changed evidence.
    observations.add(fresh.observation);
    final refusal = fresh.observation.refusal;
    if (refusal != null) refusals.add(refusal);
    if (_closed) throw StateError('Compiler host is released.');
    final response = _virtualResponse(root, fresh.response);
    _compare('$operation|$path', fresh.observation, response);
    return response;
  }

  void _compare(
    String key,
    InputObservation observation,
    Map<String, Object?> response,
  ) {
    final identity = jsonEncode([observation.identity, response]);
    final previous = _admission[key];
    if (previous != null && previous != identity) {
      release();
      throw StateError('Compiler input changed between observations.');
    }
    _remaining?.remove(key);
    if (_remaining == null && !_compared && previous == null) {
      final size = utf8.encode(identity).length;
      if (size > CompilerTraffic.stdinLimit - _retainedBytes) {
        release();
        throw StateError('Compiler admission response limit exceeded.');
      }
      _admission[key] = identity;
      _retainedBytes += size;
    }
  }

  void beginComparison() {
    if (_closed || _remaining != null || _compared) {
      throw StateError('Invalid compiler comparison lifetime.');
    }
    _remaining = _admission.keys.toSet();
  }

  void finishComparison() {
    final remaining = _remaining;
    if (_closed || remaining == null || remaining.isNotEmpty) {
      release();
      throw StateError(
        'Compiler reconstruction omitted admitted observations.',
      );
    }
    _clear();
    _compared = true;
  }

  void _clear() {
    _admission.clear();
    _remaining = null;
    _retainedBytes = 0;
  }

  /// Release only comparison copies. Original journal rows remain for replay.
  void release() {
    _closed = true;
    _clear();
  }
}

String _hostRole(String operation, String native) => operation == 'read_file'
    ? (hasTypeScriptSourceSuffix(native) ? 'source' : 'config')
    : 'resolution';

bool _virtualPath(String path) =>
    (path == '/project' || path.startsWith('/project/')) &&
    !path.contains(RegExp(r'[\\:\x00-\x1f]')) &&
    !path
        .split('/')
        .skip(1)
        .any((part) => part.isEmpty || part == '.' || part == '..');

(String, String)? _hostOperation(Map<String, Object?> request) {
  final operation = request['operation'];
  final path = request['path'];
  if (request.length != 2 ||
      operation is! String ||
      path is! String ||
      !compilerHostOperations.contains(operation) ||
      !_virtualPath(path)) {
    return null;
  }
  return (operation, path);
}

Map<String, Object?> _virtualResponse(String root, Map<String, Object?> value) {
  final response = Map<String, Object?>.of(value);
  if (response['path'] case final String canonical) {
    response['path'] =
        '/project${p.equals(root, canonical) ? '' : '/${p.relative(canonical, from: root).split(p.separator).join('/')}'}';
  }
  return response;
}
