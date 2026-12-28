import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

import '../../core/assessment/input_observation.dart';
import '../../observations/observed_access.dart';
import 'project_format.dart';

class TypeScriptManifestDocument {
  final Map<Object?, Object?>? value;
  final String status;
  final String? canonical;
  final InputRefusal? refusal;
  const TypeScriptManifestDocument(
    this.value,
    this.status,
    this.canonical, [
    this.refusal,
  ]);
}

/// Invocation-local document reads retain their original routes and bounded bytes.
class TypeScriptManifestInputs {
  final String root, project;
  final bool Function() cancelled;
  final observations = <InputObservation>[];
  // Ancestor routes overlap across demanded roots. A cached original transaction
  // supplies identical bytes; the shared journal independently replays every route.
  final _documents = <String, TypeScriptManifestDocument>{};
  var _inputBytes = 0;
  TypeScriptManifestInputs(this.root, this.project, this.cancelled);

  Future<String?> directory(String path) => _canonical(path, 'directory');

  Future<String?> file(String path) => _canonical(path, 'file');

  Future<String?> _canonical(String path, String kind) async =>
      (await inspectPath(path, kind)).canonical;

  Future<({String? canonical, String status, InputRefusal? refusal})>
  inspectPath(String path, String kind) async {
    if (cancelled()) {
      return (canonical: null, status: 'cancelled', refusal: null);
    }
    final access = await observeAccess(
      p.joinAll([root, ...path.split('/')]),
      root,
      'realpath',
      project,
      (fileBytes: 8 * 1024 * 1024, responseBytes: 16 * 1024 * 1024),
      role: 'resolution',
    );
    observations.add(access.observation);
    final status = access.response['status'] as String;
    return (
      canonical: status == 'ok' && access.observation.kind == kind
          ? access.observation.canonical
          : null,
      status: status == 'ok' && access.observation.kind != kind
          ? 'invalid'
          : status,
      refusal: access.observation.refusal,
    );
  }

  // Bound acquisition, decoding and journal publication share one transaction.
  // Splitting it would expose content without its original-route evidence.
  // ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code
  Future<TypeScriptManifestDocument> read(String path) async {
    if (cancelled()) {
      return const TypeScriptManifestDocument(null, 'cancelled', null);
    }
    final previous = _documents[path];
    if (previous != null) return previous;
    if (_documents.length >= 16384 || _inputBytes > 128 * 1024 * 1024) {
      return const TypeScriptManifestDocument(null, 'input limit', null);
    }
    final native = p.joinAll([root, ...path.split('/')]);
    final access = await observeAccess(
      native,
      root,
      'read_file',
      project,
      (fileBytes: 8 * 1024 * 1024, responseBytes: 16 * 1024 * 1024),
      role: hasTypeScriptSourceSuffix(native) ? 'source' : 'config',
    );
    observations.add(access.observation);
    final canonical = access.observation.canonical;
    final status = access.response['status'] as String;
    var document = TypeScriptManifestDocument(
      null,
      status,
      canonical,
      access.observation.refusal,
    );
    if (status == 'ok') {
      try {
        final text = access.response['content'] as String;
        _inputBytes += utf8.encode(text).length;
        if (_inputBytes > 128 * 1024 * 1024) {
          final limited = TypeScriptManifestDocument(
            null,
            'input limit',
            canonical,
          );
          _documents[path] = limited;
          return limited;
        }
        final value = path.endsWith('.json')
            ? jsonDecode(text)
            : loadYaml(text);
        document = TypeScriptManifestDocument(
          value is Map<Object?, Object?> ? value : null,
          value is Map<Object?, Object?> ? 'valid' : 'invalid',
          canonical,
        );
      } on Object {
        document = TypeScriptManifestDocument(null, 'invalid', canonical);
      }
    }
    _documents[path] = document;
    return document;
  }
}
