import 'package:yaml/yaml.dart' as yaml;

import 'dart_provenance.dart';
import 'dart_resources.dart';

/// Transports an attributed acquisition failure without replacing its origin.
class ProvenanceInputFailure implements Exception {
  final ProvenanceCause cause;
  const ProvenanceInputFailure(this.cause);
}

/// Strict YAML rejected data. Unexpected decoder failures keep their uncertainty.
class ProvenanceDataFailure extends ProvenanceInputFailure {
  final Object error;
  const ProvenanceDataFailure(super.cause, this.error);
}

String readProvenanceText(
  String path,
  ProvenanceOwner owner,
  DartResources resources, {
  bool packageMain = false,
}) =>
    _readProvenanceText(
      path,
      owner,
      resources,
      optional: false,
      packageMain: packageMain,
    ) ??
    (throw StateError('A required provenance read cannot return absence.'));

/// Optionality consumes only absence established by the native read itself.
String? readOptionalProvenanceText(
  String path,
  ProvenanceOwner owner,
  DartResources resources,
) => _readProvenanceText(path, owner, resources, optional: true);

// Origin, resources, absence permission and concrete MAIN purpose remain
// independent inputs to this one attributed native read/error boundary.
// ignore: number-of-parameters
String? _readProvenanceText(
  String path,
  ProvenanceOwner owner,
  DartResources resources, {
  required bool optional,
  bool packageMain = false,
}) {
  try {
    return resources.readTextInput(path, packageMain: packageMain).text;
  } on Object catch (error, stackTrace) {
    if (optional && error is ConfirmedAbsentInput) return null;
    Error.throwWithStackTrace(
      ProvenanceInputFailure(
        ProvenanceCause(
          owner,
          switch (error) {
            ConfirmedAbsentInput() => ProvenanceFailure.absentInput,
            NativeInputKindMismatch() => nativeKindFailure(error.observedKind),
            InputTextDataFailure() => ProvenanceFailure.invalidEncoding,
            _ =>
              isDartInputReadFailure(error)
                  ? ProvenanceFailure.readFailure
                  : ProvenanceFailure.unexpectedFailure,
          },
          path,
          'readTextInput',
          safeDartFailure(error, 'readTextInput'),
        ),
      ),
      stackTrace,
    );
  }
}

Object? readProvenanceYaml(
  String path,
  ProvenanceOwner owner,
  DartResources resources, {
  bool packageMain = false,
}) {
  final text = readProvenanceText(
    path,
    owner,
    resources,
    packageMain: packageMain,
  );
  return parseProvenanceYaml(text, path, owner);
}

Object? parseProvenanceYaml(String text, String path, ProvenanceOwner owner) {
  try {
    return yaml.loadYaml(text);
  } on yaml.YamlException catch (error, stackTrace) {
    Error.throwWithStackTrace(
      ProvenanceDataFailure(
        ProvenanceCause(
          owner,
          ProvenanceFailure.parseFailure,
          path,
          'loadYaml',
        ),
        error,
      ),
      stackTrace,
    );
  } on Object catch (_, stackTrace) {
    Error.throwWithStackTrace(
      ProvenanceInputFailure(
        ProvenanceCause(
          owner,
          ProvenanceFailure.unexpectedFailure,
          path,
          'loadYaml',
        ),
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
  } on Object catch (error, stackTrace) {
    Error.throwWithStackTrace(
      ProvenanceInputFailure(
        ProvenanceCause(
          owner,
          error is NativeInputKindMismatch
              ? nativeKindFailure(error.observedKind)
              : ProvenanceFailure.pathFailure,
          path,
          provenanceCanonicalFolderOperation,
          safeDartFailure(error, provenanceCanonicalFolderOperation),
        ),
      ),
      stackTrace,
    );
  }
}
