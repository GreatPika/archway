import 'package:yaml/yaml.dart' as yaml;

import 'dart_provenance.dart';
import 'dart_resources.dart';

/// Transports an attributed acquisition failure without replacing its origin.
class ProvenanceInputFailure implements Exception {
  final ProvenanceCause cause;
  const ProvenanceInputFailure(this.cause);
}

String readProvenanceText(
  String path,
  ProvenanceOwner owner,
  DartResources resources,
) =>
    _readProvenanceText(path, owner, resources, optional: false) ??
    (throw StateError('A required provenance read cannot return absence.'));

/// Optionality consumes only absence established by the native read itself.
String? readOptionalProvenanceText(
  String path,
  ProvenanceOwner owner,
  DartResources resources,
) => _readProvenanceText(path, owner, resources, optional: true);

String? _readProvenanceText(
  String path,
  ProvenanceOwner owner,
  DartResources resources, {
  required bool optional,
}) {
  try {
    return resources.getFile(path).readAsStringSync();
  } on Object catch (error, stackTrace) {
    if (optional && error is ConfirmedAbsentInput) return null;
    Error.throwWithStackTrace(
      ProvenanceInputFailure(
        ProvenanceCause(owner, ProvenanceFailure.readFailure, path),
      ),
      stackTrace,
    );
  }
}

Object? readProvenanceYaml(
  String path,
  ProvenanceOwner owner,
  DartResources resources,
) {
  final text = readProvenanceText(path, owner, resources);
  return parseProvenanceYaml(text, path, owner);
}

Object? parseProvenanceYaml(String text, String path, ProvenanceOwner owner) {
  try {
    return yaml.loadYaml(text);
  } on Object catch (_, stackTrace) {
    Error.throwWithStackTrace(
      ProvenanceInputFailure(
        ProvenanceCause(owner, ProvenanceFailure.parseFailure, path),
      ),
      stackTrace,
    );
  }
}

String canonicalProvenanceFolder(
  String path,
  ProvenanceOwner owner,
  DartResources resources,
) {
  try {
    return resources.canonicalPath(path, expectedKind: 'directory');
  } on Object catch (_, stackTrace) {
    Error.throwWithStackTrace(
      ProvenanceInputFailure(
        ProvenanceCause(owner, ProvenanceFailure.pathFailure, path),
      ),
      stackTrace,
    );
  }
}
