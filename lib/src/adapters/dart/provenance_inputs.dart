import 'package:yaml/yaml.dart' as yaml;

import '../../io/physical_paths.dart';

import 'provenance.dart';
import 'resources.dart';
import 'diagnostic_yaml.dart';

/// Transports an attributed acquisition failure without replacing its origin.
class ProvenanceInputFailure implements Exception {
  final ProvenanceCause cause;
  const ProvenanceInputFailure(this.cause);
}

/// Strict YAML rejected data. Unexpected decoder failures keep their uncertainty.
class ProvenanceDataFailure extends ProvenanceInputFailure {
  final Object error;
  const ProvenanceDataFailure(super.cause, this.error);

  /// Coordinates reduced from the original parser exception, without source text.
  Map<String, Object?>? sourceRange(String path) {
    final failure = error;
    final span = failure is yaml.YamlException ? failure.span : null;
    if (span == null) return null;
    return {
      'path': path,
      'start': {'line': span.start.line + 1, 'column': span.start.column + 1},
      'end': {'line': span.end.line + 1, 'column': span.end.column + 1},
    };
  }
}

/// Reduce an already parsed native YAML value without decoding or parsing again.
Map<String, Object?>? provenanceYamlValueRange(
  Object? document,
  Object? key,
  String path,
) {
  if (document is! yaml.YamlMap) return null;
  final span = document.nodes[key]?.span;
  if (span == null) return null;
  return {
    'path': path,
    'start': {'line': span.start.line + 1, 'column': span.start.column + 1},
    'end': {'line': span.end.line + 1, 'column': span.end.column + 1},
  };
}

// MAIN publication and lexical scratch remain independent of read attribution.
// ignore: number-of-parameters
String readProvenanceText(
  String path,
  ProvenanceOwner owner,
  DartResources resources, {
  bool packageMain = false,
  PhysicalPathPrefixes? prefixes,
}) =>
    _readProvenanceText(
      path,
      owner,
      resources,
      optional: false,
      packageMain: packageMain,
      prefixes: prefixes,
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
  PhysicalPathPrefixes? prefixes,
}) {
  try {
    return resources
        .readTextInput(path, packageMain: packageMain, prefixes: prefixes)
        .text;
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
          safeYamlSyntaxReason(error.message),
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

/// Attribute strict Pub existence refusal to this requesting manifest owner.
bool provenanceManifestExists(
  String path,
  ProvenanceOwner owner,
  DartResources resources, {
  PhysicalPathPrefixes? prefixes,
}) {
  try {
    return resources.manifestExists(path, prefixes: prefixes);
  } on Object catch (error, stackTrace) {
    Error.throwWithStackTrace(
      ProvenanceInputFailure(
        ProvenanceCause(
          owner,
          ProvenanceFailure.readFailure,
          path,
          'File.exists',
          safeDartFailure(error, 'File.exists'),
        ),
      ),
      stackTrace,
    );
  }
}

String canonicalProvenanceFolder(
  String path,
  ProvenanceOwner owner,
  DartResources resources, {
  PhysicalPathPrefixes? prefixes,
}) {
  return _canonicalFolder(
    path,
    owner,
    () => resources.canonicalPath(
      path,
      expectedKind: 'directory',
      prefixes: prefixes,
    ),
  );
}

/// Project a matching positive existence admission with canonical attribution.
String admittedProvenanceFolder(
  String path,
  ProvenanceOwner owner,
  DartResourceAdmission admission,
) => _canonicalFolder(
  path,
  owner,
  () => admission.canonicalPath(expectedKind: 'directory'),
);

String _canonicalFolder(
  String path,
  ProvenanceOwner owner,
  String Function() acquire,
) {
  try {
    return acquire();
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

/// A provenance continuation executes inline unless physical admission is queued.
/// This carries no completed lookup state and never schedules serial work.
class DartProvenanceStep<T> {
  final T? _value;
  final Future<T>? pending;
  DartProvenanceStep.value(T value) : _value = value, pending = null;
  DartProvenanceStep.pending(Future<T> future)
    : pending = future,
      _value = null;

  T get immediate {
    if (pending != null) throw StateError('Physical admission is pending.');
    return _value as T;
  }

  DartProvenanceStep<R> then<R>(DartProvenanceStep<R> Function(T) next) {
    final future = pending;
    if (future == null) return next(immediate);
    return DartProvenanceStep.pending(
      future.then<R>((value) {
        final result = next(value);
        final waiting = result.pending;
        if (waiting != null) return waiting;
        return result.immediate;
      }),
    );
  }

  DartProvenanceStep<R> map<R>(R Function(T) next) {
    final future = pending;
    return future == null
        ? DartProvenanceStep.value(next(immediate))
        : DartProvenanceStep.pending(future.then<R>(next));
  }

  /// Advance iteratively while admissions are immediate; only queued work resumes.
  static DartProvenanceStep<R> fold<E, R>(
    Iterable<E> inputs,
    R initial,
    DartProvenanceStep<R> Function(R, E) next, {
    bool Function(R)? done,
  }) {
    final iterator = inputs.iterator;
    var value = initial;
    DartProvenanceStep<R> advance() {
      while (!(done?.call(value) ?? false) && iterator.moveNext()) {
        final result = next(value, iterator.current);
        final future = result.pending;
        if (future != null) {
          return DartProvenanceStep.pending(
            future.then<R>((settled) {
              value = settled;
              final rest = advance();
              final pending = rest.pending;
              if (pending != null) return pending;
              return rest.immediate;
            }),
          );
        }
        value = result.immediate;
      }
      return DartProvenanceStep.value(value);
    }

    return advance();
  }

  static DartProvenanceStep<R> guarded<R>(
    DartProvenanceStep<R> Function() acquire,
    R Function(Object, StackTrace) failure, [
    void Function()? release,
  ]) {
    final DartProvenanceStep<R> result;
    try {
      result = acquire();
    } on Object catch (error, stack) {
      try {
        return DartProvenanceStep.value(failure(error, stack));
      } finally {
        release?.call();
      }
    }
    final future = result.pending;
    if (future != null) {
      return DartProvenanceStep.pending(
        future.then<R>(
          (value) {
            release?.call();
            return value;
          },
          onError: (Object error, StackTrace stack) {
            try {
              return failure(error, stack);
            } finally {
              release?.call();
            }
          },
        ),
      );
    }
    release?.call();
    return result;
  }
}

/// Delivered stop is control flow, never an attributed native input failure.
class DartProvenanceCancelled implements Exception {
  const DartProvenanceCancelled();
}
