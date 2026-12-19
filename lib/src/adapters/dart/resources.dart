// The tracing provider joins analyzer filesystem interfaces, physical identity and Dart source vocabulary.
// ignore_for_file: number-of-external-imports, number-of-imports

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:analyzer/file_system/file_system.dart' as afs;
import 'package:analyzer/file_system/physical_file_system.dart';

import '../../io/physical_paths.dart';
import '../../io/lab_whole_path.dart';
import 'project_format.dart';
import 'lab_fused_inventory.dart';
import '../../core/assessment/input_observation.dart';
import '../../observations/observations.dart';
import '../../observations/physical_paths.dart';

/// A completed provider admission; endpoint projection performs no native work.
class DartResourceAdmission {
  final String _path;
  final InputObservation _observation;
  DartResourceAdmission._(this._path, this._observation);

  late final String _endpoint = _canonicalEndpoint(_observation);

  /// Pure lexical property of the verified route, not a filesystem observation.
  late final bool hasPlainCanonicalEndpoint = isPlainAbsolutePosixPath(
    _endpoint,
  );

  String canonicalPath({required String expectedKind}) {
    final item = _observation;
    if (item.kind != expectedKind) {
      throw NativeInputKindMismatch(
        _path,
        expectedKind,
        observedKind: item.kind,
      );
    }
    return _endpoint;
  }
}

String _canonicalEndpoint(InputObservation observation) {
  final canonical = observation.canonical;
  if (canonical == null) {
    throw StateError('Completed native observation has no canonical endpoint');
  }
  return PhysicalPaths.fromFileUri(Uri.parse(canonical));
}

/// Only producer-authored detached details may cross the native error boundary.
class DartDiagnosticFailure extends FormatException {
  const DartDiagnosticFailure(super.message);
}

/// One detached failure from the actual provider directory-list transaction.
class DartListingFailure {
  final String directory;
  final String operation;
  final String detail;
  const DartListingFailure(this.directory, this.operation, this.detail);

  String get description => '$directory: $detail';
}

/// Internal Dart binding transport for an already classified operational cause.
/// Attribution and stage belong to the actual project publication boundary.
class DartOperationalFailure extends DartDiagnosticFailure {
  final String code;
  final List<String> recoveryHints;
  final String? path;
  final Map<String, Object?>? sourceRange;
  const DartOperationalFailure(
    this.code,
    super.message,
    this.recoveryHints, {
    this.path,
    this.sourceRange,
  });
}

/// Detached independent causes from one atomic native admission transaction.
class DartOperationalFailures extends DartDiagnosticFailure {
  final List<DartOperationalFailure> failures;
  DartOperationalFailures(Iterable<DartOperationalFailure> failures)
    : failures = List.unmodifiable(failures),
      super('Dart analysis options contain multiple blocking diagnostics.');
}

/// Recognize physical and strict-decoding failures without classifying opaque
/// provider/programming exceptions as evidence about an installation.
bool isDartInputReadFailure(Object error) =>
    error is FileSystemException ||
    error is afs.FileSystemException ||
    error is InputTextDataFailure;

/// Only a native structured failure supplies an OS code; provider prose does not.
int? nativeFileSystemErrorCode(Object error) =>
    error is FileSystemException ? error.osError?.errorCode : null;

/// Preserve typed resource facts without formatting provider bodies or prose.
// Keep one safe projection for physical and decoding failures; splitting it
// would scatter the rule forbidding arbitrary provider text and raw sources.
// ignore: cyclomatic-complexity
String safeDartFailure(Object error, String operation) {
  if (error is DartListingFailure) return error.description;
  if (error is DartDiagnosticFailure) {
    return 'FormatException: ${error.message}';
  }
  if (error is InputTextDataFailure) {
    final path = error.path;
    return '$operation failed (InputTextDataFailure: invalid UTF-8)'
        '${path == null ? '' : ' at ${observedFileUri(path)}'}.';
  }
  if (error is _DartResourceFailure) {
    final path = error.path;
    return 'FileSystemException: ${error.message}'
        '${path == null ? '' : ', path = ${observedFileUri(path)}'}';
  }
  if (error is FileSystemException) {
    final path = error.path;
    final code = nativeFileSystemErrorCode(error);
    return '$operation failed (FileSystemException'
        '${code == null ? '' : ', OS code $code'})'
        '${path == null ? '' : ' at ${observedFileUri(path)}'}.';
  }
  if (error is afs.FileSystemException) {
    return '$operation failed (FileSystemException) at ${observedFileUri(error.path)}.';
  }
  return '$operation failed (${error.runtimeType}).';
}

// Preserve filesystem catch semantics for fixed provider-owned refusal text.
class _DartResourceFailure extends FileSystemException {
  const _DartResourceFailure(super.message, super.path);
}

/// Shared strict text decoding keeps malformed bytes distinct from I/O failure.
/// This exception is reduced synchronously before any acquisition yield.
class InputTextDataFailure extends FormatException {
  final FormatException cause;
  final String? path;
  InputTextDataFailure(this.cause, {this.path})
    : super(cause.message, cause.source, cause.offset);
}

String decodeInputText(List<int> bytes) {
  try {
    return utf8.decode(bytes);
  } on FormatException catch (error, stack) {
    Error.throwWithStackTrace(InputTextDataFailure(error), stack);
  }
}

/// A terminal absence confirmed and recorded by the native read transaction.
/// Unresolved routes and failed regular-file reads never produce this marker.
class ConfirmedAbsentInput extends _DartResourceFailure {
  ConfirmedAbsentInput(String path) : super('Dart input file is missing', path);
}

/// An expected-kind refusal from a completed native observation, not an I/O fault.
class NativeInputKindMismatch extends _DartResourceFailure {
  /// The native kind required by the refusing operation.
  final String expectedKind;

  /// The actual kind already acquired by this refusing native operation.
  final String? observedKind;

  NativeInputKindMismatch(String path, this.expectedKind, {this.observedKind})
    : super('Native input is not a $expectedKind', path);
}

// POSIX follows aliases in filesystem order. The first hop from the completed
// native observation is directly comparable with prefixes before it expands.
// A later parent component may use the expanded route's parent, while the
// actual read retains the literal terminal filename.
String _selectedMainPath(
  InputObservation observation,
  String canonicalPath,
  String? readPath,
) {
  final native = observation.native;
  if (Platform.isWindows || observation.symlinkHops.isEmpty) return native;
  final parts = p.split(native);
  final parent = parts.lastIndexOf('..');
  if (parent < 0) return native;
  final firstAlias = PhysicalPaths.fromFileUri(
    Uri.parse(observation.symlinkHops.first['observed_uri']!),
  );
  var prefix = parts.first;
  for (final component in parts.skip(1).take(parent - 1)) {
    if (component == '.') continue;
    prefix = component == '..' ? p.dirname(prefix) : p.join(prefix, component);
    if (prefix == firstAlias) return readPath ?? canonicalPath;
  }
  return native;
}

// The read path is transient. The ledger keeps the original observation.
typedef _InputAcquisition = ({
  InputObservation observation,
  Uint8List? bytes,
  String? readPath,
  ObservationInventory? inventory,
});

typedef DartDirectoryObserver = void Function(
  ObservationInventory inventory,
  List<afs.Resource> children,
);

typedef DartTextReadObserver = void Function(
  String path,
  String? text,
  Object? failure,
);

class _ReadAttempts {
  final paths = <String>[];
  final DartTextReadObserver? onTextRead;
  _ReadAttempts(this.onTextRead);
}

class _FileDigestCache {
  final _ordinary = _RetainedFileDigests(64, 4 * 1024 * 1024);
  final _manifests = _RetainedFileDigests(32, 128 * 1024);

  String hash(String native, List<int> current) {
    if (current is! Uint8List) return observationFileHash(current);
    if (current.length <= 16 * 1024 && native.endsWith('/pubspec.yaml')) {
      return _manifests.hash(native, current);
    }
    // Pub configs and lockfiles can be just below the ordinary threshold.
    // A retained hash still requires equality of all freshly read bytes.
    final smallerPubInput =
        native.endsWith('/.dart_tool/package_config.json') ||
        native.endsWith('/pubspec.lock');
    if (current.length < (smallerPubInput ? 16 : 32) * 1024 ||
        current.length > 2 * 1024 * 1024) {
      return observationFileHash(current);
    }
    return _ordinary.hash(native, current);
  }
}

class _RetainedFileDigests {
  final int entryLimit;
  final int byteLimit;
  _RetainedFileDigests(this.entryLimit, this.byteLimit);

  // Retain only private byte copies. Each hit must match the entire new read.
  final _fileDigests = <String, ({Uint8List bytes, String hash})>{};
  int _fileBytes = 0;

  String hash(String native, Uint8List current) {
    final previous = _fileDigests.remove(native);
    if (previous != null) {
      if (_equalFileBytes(previous.bytes, current)) {
        _fileDigests[native] = previous;
        return previous.hash;
      }
      _fileBytes -= previous.bytes.length;
    }
    final hash = observationFileHash(current);
    while (_fileDigests.length >= entryLimit ||
        _fileBytes + current.length > byteLimit) {
      final oldest = _fileDigests.entries.first;
      _fileBytes -= oldest.value.bytes.length;
      _fileDigests.remove(oldest.key);
    }
    _fileDigests[native] = (bytes: Uint8List.fromList(current), hash: hash);
    _fileBytes += current.length;
    return hash;
  }

  static bool _equalFileBytes(Uint8List first, Uint8List second) {
    if (first.length != second.length) return false;
    final left = ByteData.sublistView(first);
    final right = ByteData.sublistView(second);
    final limit = first.length & ~7;
    var index = 0;
    for (; index < limit; index += 8) {
      if (left.getUint64(index) != right.getUint64(index)) return false;
    }
    for (; index < first.length; index++) {
      if (first[index] != second[index]) return false;
    }
    return true;
  }
}

// No filesystem answers live here: every lookup follows ordinary acquisition.
// Bound directories and children separately so both empty and wide listings
// count. A matching observation can skip key construction only. The project
// journal still owns conflict detection and independent replay.
class _RecordingDerivations {
  final packedDirectoryMemo = labPackedMemoEnabled ? LabPackedDirectoryMemo() : null;
  final _inventories =
      <
        String,
        ({
          List<({String path, FileSystemEntityType type})> entries,
          String hash,
        })
      >{};
  final _retained = <String, InputObservation>{};
  int _children = 0;

  final fileDigests = _FileDigestCache();

  String hash(ObservationInventory inventory) {
    final previous = _inventories[inventory.native];
    if (previous != null && inventory.sameEntries(previous.entries)) {
      return previous.hash;
    }
    final hash = inventory.completeHash();
    if (inventory.length > 8192) return hash;
    if (previous != null) {
      _inventories.remove(inventory.native);
      _children -= previous.entries.length;
    }
    while (_inventories.length >= 128 || _children + inventory.length > 8192) {
      final oldest = _inventories.values.first;
      _inventories.remove(_inventories.keys.first);
      _children -= oldest.entries.length;
    }
    _inventories[inventory.native] = (entries: inventory.snapshot, hash: hash);
    _children += inventory.length;
    return hash;
  }

  bool _ordinary(InputObservation item) =>
      item.runtimeType == InputObservation &&
      item.corpusRoot == null &&
      item.symlinkHops.isEmpty &&
      item.canonical != null &&
      item.hash != null &&
      (item.kind == 'file' || item.kind == 'directory');

  bool contains(InputObservation item) {
    if (!_ordinary(item)) return false;
    final previous = _retained[item.native];
    return previous != null &&
        previous.project == item.project &&
        previous.role == item.role &&
        previous.kind == item.kind &&
        previous.observed == item.observed &&
        previous.canonical == item.canonical &&
        previous.hash == item.hash;
  }

  void retain(InputObservation item) {
    if (!_ordinary(item)) return;
    if (_retained.length >= 128 && !_retained.containsKey(item.native)) {
      _retained.remove(_retained.keys.first);
    }
    _retained[item.native] = item;
  }
}

enum _InputMode { regular, absent, refusedKind }

/// All analyzer filesystem reads use this provider. Unknown operations fail
/// closed; no persistent byte store or plugin state directory is supplied.
// Analyzer interface operations and invocation-local read/identity recording share
// this provider so every returned resource retains the same tracing boundary.
// Its typed route admission and prefix evidence belong to that same transaction.
// Supported reads and refusal proof remain at this one tracing provider; a
// second I/O driver would split the authoritative observation transaction.
// ignore: number-of-methods, coupling-between-object-classes, response-for-class, weighted-methods-per-class
class DartResources implements afs.ResourceProvider {
  final _base = PhysicalResourceProvider.INSTANCE;
  final String project;
  final String? repositoryRoot;
  final observations = <InputObservation>[];
  _ReadAttempts? _readAttempts;
  DartDirectoryObserver? _directoryObserver;
  final projectFailures = <DartListingFailure>[];
  bool get allowsOverlappingAcquisition => IOOverrides.current == null;

  /// The adapter selects a cell-local sink during pending acquisition. Outside
  /// that scope all existing admission and part consumers use project history.
  List<DartListingFailure> Function()? listingFailureSink;
  List<DartListingFailure> get failures =>
      listingFailureSink?.call() ?? projectFailures;
  final _seen = <String>{};
  _RecordingDerivations? _derivations;
  Map<String, InputObservation>? _inputCapture;
  bool _recordingAliases = false;
  // One observed-purpose projection retains only original references, keyed by
  // original native route. It never bypasses reads/journal originals or merges
  // canonical aliases. Native B/E may append until retirement; F borrows values
  // through this read-only live view, with no admission-time copy or document.
  final _selectedMains = <String, SelectedPackageMain>{};
  Iterable<SelectedPackageMain> get selectedMains => _selectedMains.values;
  DartResources(this.project, {this.repositoryRoot});

  /// Derived equality data exists only during project extraction. Admission,
  /// retirement and independent replay use the ordinary recording path.
  Future<void> withExtractionDerivations(
    Future<void> Function() collect,
  ) async {
    if (_derivations != null) throw StateError('Extraction is already active.');
    _derivations = _RecordingDerivations();
    try {
      await collect();
    } finally {
      _derivations = null;
    }
  }

  /// Capture phase-used facts before journal deduplication. The transient index
  /// owns no bytes and is discarded when the phase closes, including on failure.
  void beginInputCapture() {
    if (_inputCapture != null) {
      throw StateError('An input capture is already active.');
    }
    _inputCapture = {};
  }

  List<InputObservation> endInputCapture() {
    final captured = _inputCapture;
    if (captured == null) throw StateError('No input capture is active.');
    _inputCapture = null;
    return List.unmodifiable(captured.values);
  }

  /// Reuse admitted facts for this supplier without acquiring routes or aliases.
  void replayInputs(Iterable<InputObservation> inputs) {
    for (final item in inputs) {
      _retain(item.forProject(project));
    }
  }

  /// Own actual read attempts only for this synchronous operation. Ordinary
  /// reads outside it retain no attempt state; identity recording is separate.
  ({T value, List<String> paths}) captureReadAttempts<T>(
    T Function() action, {
    DartTextReadObserver? onTextRead,
  }) {
    if (_readAttempts != null) {
      throw StateError('An analyzer read-attempt capture is already active.');
    }
    final attempts = _ReadAttempts(onTextRead);
    _readAttempts = attempts;
    try {
      final value = action();
      return (value: value, paths: List.unmodifiable(attempts.paths));
    } finally {
      _readAttempts = null;
    }
  }

  void record(String path, [List<int>? bytes]) => _record(path, bytes: bytes);

  /// Preserve ordinary recording/refusal semantics and return its own receipt.
  DartResourceAdmission recordInput(String path) =>
      DartResourceAdmission._(path, _record(path).observation);

  /// Keep Folder.exists ordering and fallback while retaining its admission.
  DartResourceAdmission? observeFolder(
    String path, {
    PhysicalPathPrefixes? prefixes,
  }) {
    final item = _exists(
      path,
      () => _base.getFolder(path).exists,
      prefixes: prefixes,
    );
    return item == null ? null : DartResourceAdmission._(path, item);
  }

  /// Qualification is eligibility only; it neither records nor answers absence.
  bool qualifiesMissingManifest(String path) =>
      allowsOverlappingAcquisition &&
      isPlainAbsolutePosixPath(path) &&
      FileSystemEntity.typeSync(path, followLinks: false) ==
          FileSystemEntityType.notFound &&
      FileSystemEntity.typeSync('${p.dirname(path)}/.') ==
          FileSystemEntityType.directory;

  /// Pub may climb only after this operation records complete terminal absence.
  /// Analyzer's optional marker probes retain their separate `_exists` policy.
  bool manifestExists(String path, {PhysicalPathPrefixes? prefixes}) {
    final item = _record(path, prefixes: prefixes).observation;
    final exists = _base.getFile(path).exists;
    if (exists && item.kind == 'file') return true;
    if (!exists && item.kind == 'absent') return false;
    throw _DartResourceFailure(
      'Manifest existence disagrees with admitted regular file or terminal absence',
      path,
    );
  }

  void observeDirectoryListings(
    DartDirectoryObserver observer,
    void Function() walk,
  ) {
    if (_directoryObserver != null) {
      throw StateError('A directory listing observation is already active.');
    }
    _directoryObserver = observer;
    try {
      walk();
    } finally {
      _directoryObserver = null;
    }
  }

  /// Return content and its admitted endpoint from one shared read/record transaction.
  /// Regularity is checked before opening; supplied bytes feed the observation.
  // Kind refusal, analyzer-owned bytes and their original-route identity share
  // this transaction so selected MAIN publication needs no second observation.
  // ignore: halstead-volume
  ({Uint8List bytes, InputObservation observation, String canonicalPath})
  readInput(
    String path, {
    bool packageMain = false,
    PhysicalPathPrefixes? prefixes,
  }) {
    _readAttempts?.paths.add(path);
    final type = FileSystemEntity.typeSync(path);
    final isAbsent = type == FileSystemEntityType.notFound;
    final acquired = _record(
      path,
      mode: isAbsent ? _InputMode.absent : _InputMode.refusedKind,
      prefixes: prefixes,
    );
    final observation = acquired.observation;
    if (isAbsent) {
      _publishMainInput(observation, packageMain);
      throw ConfirmedAbsentInput(path);
    }
    if (type != FileSystemEntityType.file) {
      if (observation.kind !=
          (refusedNativeKind(type) ?? observationKind(type))) {
        throw FileSystemException(
          'Native input kind changed during admission',
          path,
        );
      }
      _publishMainInput(observation, packageMain);
      throw NativeInputKindMismatch(
        path,
        'file',
        observedKind: observation.kind,
      );
    }
    if (observation.kind != 'file') {
      throw _DartResourceFailure('Analyzer input is not a regular file', path);
    }
    final endpoint = _canonicalEndpoint(observation);
    _publishMainInput(observation, packageMain, endpoint, acquired.readPath);
    return (
      bytes: acquired.bytes ?? (throw StateError('Read input has no bytes.')),
      observation: observation,
      canonicalPath: endpoint,
    );
  }

  // The native transaction alone associates a selected MAIN route with an
  // actual regular/kind/absence original; common assessment reconstructs none.
  void _publishMainInput(
    InputObservation observation,
    bool packageMain, [
    String? endpoint,
    String? readPath,
  ]) {
    final root = repositoryRoot;
    if (!packageMain || root == null) return;
    final native = observation.native;
    if (_selectedMains.containsKey(native)) return;
    // The caller supplies a completed read or classified kind observation.
    final canonicalPath = endpoint ?? _canonicalEndpoint(observation);
    if (canonicalPath != root && !p.isWithin(root, canonicalPath)) return;
    final relative = repositoryRelativePath(
      root,
      _selectedMainPath(observation, canonicalPath, readPath),
    );
    if (relative == null) return;
    final directory = p.posix.dirname(relative);
    _selectedMains[native] = SelectedPackageMain(
      relative,
      directory == '.' ? './' : '$directory/',
      observation,
      publicPath: publicPhysicalPath(relative),
    );
  }

  /// Text clients share UTF-8 decoding at the same native read owner.
  ({String text, InputObservation observation, String canonicalPath})
  readTextInput(
    String path, {
    bool packageMain = false,
    PhysicalPathPrefixes? prefixes,
  }) {
    try {
      final input = _readTextInput(
        path,
        packageMain: packageMain,
        prefixes: prefixes,
      );
      _readAttempts?.onTextRead?.call(path, input.text, null);
      return input;
    } on Object catch (error) {
      _readAttempts?.onTextRead?.call(path, null, error);
      rethrow;
    }
  }

  ({String text, InputObservation observation, String canonicalPath})
  _readTextInput(
    String path, {
    bool packageMain = false,
    PhysicalPathPrefixes? prefixes,
  }) {
    final input = readInput(path, packageMain: packageMain, prefixes: prefixes);
    try {
      return (
        text: decodeInputText(input.bytes),
        observation: input.observation,
        canonicalPath: input.canonicalPath,
      );
    } on InputTextDataFailure catch (error, stack) {
      Error.throwWithStackTrace(
        InputTextDataFailure(error.cause, path: input.canonicalPath),
        stack,
      );
    }
  }

  /// Acquire and record one native route before admitting the caller's kind.
  String canonicalPath(
    String path, {
    required String expectedKind,
    PhysicalPathPrefixes? prefixes,
  }) {
    final item = _record(
      path,
      mode: _InputMode.refusedKind,
      prefixes: prefixes,
    ).observation;
    return DartResourceAdmission._(
      path,
      item,
    ).canonicalPath(expectedKind: expectedKind);
  }

  // Commit only complete observations, then record each independent alias while
  // one reentrancy guard prevents recursive alias expansion.
  _InputAcquisition _record(
    String path, {
    List<int>? bytes,
    _InputMode mode = _InputMode.regular,
    PhysicalPathPrefixes? prefixes,
  }) {
    final _InputAcquisition acquired;
    try {
      acquired = _observe(path, bytes: bytes, mode: mode, prefixes: prefixes);
    } on InvalidIntermediate catch (error, stack) {
      _recordInvalidRoute(path, error);
      Error.throwWithStackTrace(error, stack);
    }
    final item = acquired.observation;
    try {
      _commit(item);
    } on InvalidIntermediate catch (error, stack) {
      // A later parent/alias failure is not proof about this requested route.
      Error.throwWithStackTrace(
        FileSystemException(
          'Cannot admit native route: ${error.message}',
          path,
        ),
        stack,
      );
    }
    return acquired;
  }

  // Admit the actual failed prefix once. Its own ordinary route is independent
  // of completed hops from the refused continuation, which belong to the private
  // negative fact. Unstable/inaccessible prefix proof never escapes as typed
  // InvalidIntermediate certainty.
  void _recordInvalidRoute(String path, InvalidIntermediate error) {
    try {
      final failed = error.path;
      if (failed == null) {
        throw StateError('Invalid route has no failed prefix.');
      }
      final prefix = _observe(failed, mode: _InputMode.refusedKind).observation;
      if (prefix.kind !=
          (refusedNativeKind(error.kind) ?? observationKind(error.kind))) {
        throw FileSystemException(
          'Failed prefix changed during admission',
          failed,
        );
      }
      _commit(prefix);
      final native = absoluteObservationPath(path);
      final refusal = NativeRouteRefusal(
        native,
        observedFileUri(native),
        prefix,
        error.targetFailure,
        project,
        error.hops,
      );
      if (!nativeRouteRefusalUnchanged(refusal)) {
        throw FileSystemException(
          'Invalid route changed during admission',
          path,
        );
      }
      _append(refusal, const []);
    } on Object catch (failure, stack) {
      Error.throwWithStackTrace(
        FileSystemException(
          'Cannot admit invalid native route: $failure',
          path,
        ),
        stack,
      );
    }
  }

  void _commit(InputObservation item) {
    if (item is NativeKindRefusal) {
      // One actual endpoint-parent inventory represents the refused leaf publicly.
      // The private route itself retains every original component and old hop.
      final endpoint =
          item.canonical ?? (throw StateError('Refusal has no endpoint.'));
      _record(p.dirname(PhysicalPaths.fromFileUri(Uri.parse(endpoint))));
      if (!nativeRefusalUnchanged(item)) {
        throw FileSystemException(
          'Native kind changed during admission',
          item.native,
        );
      }
    }
    _append(item, item is NativeKindRefusal ? const [] : item.symlinkHops);
  }

  void _append(InputObservation item, List<Map<String, String>> hops) {
    _retain(item);
    if (!_recordingAliases && hops.isNotEmpty) {
      _recordingAliases = true;
      try {
        for (final alias in hops) {
          // This exact route already has content, canonical identity and hops.
          // Other hop routes remain independently observed on every acquisition.
          if (alias['observed_uri'] == item.observed) continue;
          record(PhysicalPaths.fromFileUri(Uri.parse(alias['observed_uri']!)));
        }
      } finally {
        _recordingAliases = false;
      }
    }
  }

  void _retain(InputObservation item) {
    final derivations = _inputCapture == null && !_recordingAliases
        ? _derivations
        : null;
    if (derivations?.contains(item) ?? false) return;
    final key = '${item.observed}|${item.identity}';
    _inputCapture?[key] = item;
    if (_seen.add(key)) {
      observations.add(item);
      // Only a definitely retained original can authorize the shortcut. A
      // rejected key may differ in native spelling, project or role.
      derivations?.retain(item);
    }
  }

  // Analyzer workspace discovery probes deep optional markers. A native false
  // exists result can retain the actual failed prefix without acquiring or
  // inventing an absent requested leaf. Direct observations and reads stay strict.
  InputObservation? _exists(
    String path,
    bool Function() nativeExists, {
    PhysicalPathPrefixes? prefixes,
  }) {
    final InputObservation item;
    try {
      item = _record(path, prefixes: prefixes).observation;
    } on InvalidIntermediate catch (error) {
      if (error.targetFailure || nativeExists()) rethrow;
      return null;
    }
    return nativeExists() ? item : null;
  }

  // Acquire one complete native observation before the recording phase publishes
  // or deduplicates anything. Supplied analyzer bytes are never read again, and
  // absence-only refusal reuses its terminal sample without reacquiring the leaf.
  // Keep admission and kind-specific evidence in this complete acquisition.
  // ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code, maintainability-index
  _InputAcquisition _observe(
    String path, {
    List<int>? bytes,
    _InputMode mode = _InputMode.regular,
    PhysicalPathPrefixes? prefixes,
  }) {
    path = absoluteObservationPath(path);
    final terminalType = mode == _InputMode.absent
        ? FileSystemEntity.typeSync(path, followLinks: false)
        : null;
    if (mode == _InputMode.absent &&
        terminalType != FileSystemEntityType.notFound) {
      throw FileSystemException('Cannot verify absent analyzer input', path);
    }
    final fast = mode == _InputMode.regular && _derivations != null &&
        _inputCapture == null ? labWholePath : null;
    final route = fast?.inspect(path,forFileRead:bytes==null,prefixes:prefixes)
        ?? PhysicalPaths.trace(
      path,
      terminalNoFollowType: terminalType,
      forFileRead: bytes == null && mode != _InputMode.absent,
      onLink: mode == _InputMode.absent
          ? (link) {
              if (fileUri(link) == fileUri(path)) {
                throw FileSystemException(
                  'Cannot verify absent analyzer input',
                  path,
                );
              }
            }
          : null,
      prefixes: prefixes,
    );
    final hops = route.hops;
    final type = terminalType ?? FileSystemEntity.typeSync(path);
    final kind = observationKind(type);
    String? canonical;
    String? inventoryHash;
    ObservationInventory? directoryInventory;
    Uint8List? readBytes;
    String? readPath;
    if (mode == _InputMode.absent) {
      // A refused read may keep evidence, but must not reacquire the leaf
      // either directly or by replaying it as an ancestor alias.
      requireResolvableAbsence(path, type, route);
    } else if (kind == 'absent') {
      requireResolvableAbsence(
        path,
        FileSystemEntity.typeSync(path, followLinks: false),
        route,
      );
    } else {
      canonical = fileUri(File(path).resolveSymbolicLinksSync());
      if (needsCanonicalBracket(route.path, canonical)) {
        final beforeEndpoint = PhysicalPaths.trace(route.path);
        final beforeOriginal = PhysicalPaths.trace(path, prefixes: prefixes);
        requireUnchangedRoute(path, route, beforeEndpoint, beforeOriginal);
        final endpoint = fileUri(File(route.path).resolveSymbolicLinksSync());
        requireCanonicalAgreement(path, canonical, endpoint);
        final afterEndpoint = PhysicalPaths.trace(route.path);
        final afterOriginal = PhysicalPaths.trace(path, prefixes: prefixes);
        requireUnchangedRoute(path, route, afterEndpoint, afterOriginal);
      }
      final refused = refusedNativeKind(type);
      if (mode == _InputMode.refusedKind && refused != null) {
        if (route.type != type) {
          throw FileSystemException(
            'Native kind changed during admission',
            path,
          );
        }
        return (
          observation: NativeKindRefusal(
            path,
            refused,
            observedFileUri(path),
            canonical,
            'config',
            project,
            hops,
          ),
          bytes: null,
          readPath: null,
          inventory: null,
        );
      }
      requireSupportedObservation(kind, path, analyzer: true);
      if (kind == 'file') {
        if (bytes == null) {
          if (route is! PhysicalFileTrace) {
            throw FileSystemException(
              'Native input kind changed before read',
              path,
            );
          }
          try {
            // The same walk expanded the parent; the literal leaf still owns
            // analyzer's device guard and final-alias semantics. Never retry a
            // failed content read through the observation path.
            readPath = route.readPath;
            readBytes = _base.getFile(readPath).readAsBytesSync();
          } on afs.FileSystemException catch (error, stack) {
            Error.throwWithStackTrace(
              error is afs.PathNotFoundException
                  ? afs.PathNotFoundException(path, error.message)
                  : afs.FileSystemException(path, error.message),
              stack,
            );
          }
          bytes = readBytes;
        }
      } else {
        final inventory = ObservationInventory(path);
        final packed = _derivations != null && _inputCapture == null
            ? labFused?.fillAndCompare(path, inventory,
                _directoryObserver == null && !_recordingAliases
                  ? _derivations?.packedDirectoryMemo : null)
            : null;
        if (packed?.filled != true) {
          for (final entry in Directory(path).listSync(followLinks: false)) {
            inventory.add(
              entry,
              FileSystemEntity.typeSync(entry.path, followLinks: false),
            );
          }
        }
        inventoryHash =
            packed?.hash ?? _derivations?.hash(inventory) ?? inventory.completeHash();
        if (_directoryObserver != null) directoryInventory = inventory;
      }
    }
    canonical ??= fileUri(route.path);
    final fileDerivations =
        IOOverrides.current == null &&
            _inputCapture == null &&
            !_recordingAliases &&
            hops.isEmpty &&
            readBytes != null
        ? _derivations
        : null;
    return (
      observation: completeObservation(
        native: path,
        kind: kind,
        canonical: canonical,
        role: hasDartSourceSuffix(path) ? 'source' : 'config',
        project: project,
        hops: hops,
        bytes: bytes,
        inventoryHash: inventoryHash,
        fileHash: fileDerivations?.fileDigests.hash,
      ),
      bytes: readBytes,
      readPath: readPath,
      inventory: directoryInventory,
    );
  }

  @override
  p.Context get pathContext => _base.pathContext;
  @override
  afs.File getFile(String path) => _DartFile(this, _base.getFile(path));
  @override
  afs.Folder getFolder(String path) => _DartFolder(this, _base.getFolder(path));
  @override
  afs.Resource getResource(String path) {
    record(path);
    return _wrap(_base.getResource(path));
  }

  afs.Resource _wrap(afs.Resource r) =>
      r is afs.File ? _DartFile(this, r) : _DartFolder(this, r as afs.Folder);
  @override
  afs.Folder? getStateLocation(String pluginId) => null;
  @override
  Never noSuchMethod(Invocation invocation) => throw UnsupportedError(
    'Untraced analyzer provider operation ${invocation.memberName}',
  );
}

// The analyzer Resource interface requires these delegations to preserve traced physical identity on every operation.
// ignore: number-of-methods
abstract class _DartResource implements afs.Resource {
  @override
  final DartResources provider;
  final afs.Resource _base;
  _DartResource(this.provider, this._base);
  @override
  String get path => _base.path;
  @override
  String get shortName => _base.shortName;
  @override
  // Resource equality is fixed by physical path and wrapper kind, not provider state.
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  bool operator ==(Object other) =>
      other is _DartResource &&
      other.path == path &&
      other.runtimeType == runtimeType;
  @override
  // The mutable observation provider does not participate in resource identity.
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  int get hashCode => Object.hash(path, runtimeType);
  @override
  bool get exists {
    return provider._exists(path, () => _base.exists) != null;
  }

  @override
  afs.Folder get parent => provider.getFolder(_base.parent.path);
  @override
  bool isOrContains(String path) => _base.isOrContains(path);
  @override
  Uri toUri() => _base.toUri();
  @override
  afs.Resource resolveSymbolicLinksSync() {
    provider.record(path);
    return provider._wrap(_base.resolveSymbolicLinksSync());
  }

  @override
  Never noSuchMethod(Invocation invocation) => throw UnsupportedError(
    'Untraced analyzer resource operation ${invocation.memberName}: $path',
  );
}

class _DartFile extends _DartResource implements afs.File {
  _DartFile(super.provider, afs.File super._base);
  afs.File get file => _base as afs.File;
  @override
  bool get exists {
    final exists = super.exists;
    // A present directory at a requested file path is not absent configuration.
    if (!exists &&
        FileSystemEntity.typeSync(path) != FileSystemEntityType.notFound) {
      throw _DartResourceFailure('Analyzer input is not a regular file', path);
    }
    return exists;
  }

  @override
  int get lengthSync {
    provider.record(path);
    return file.lengthSync;
  }

  @override
  int get modificationStamp {
    provider.record(path);
    return file.modificationStamp;
  }

  @override
  Uint8List readAsBytesSync() => provider.readInput(path).bytes;

  @override
  String readAsStringSync() => provider.readTextInput(path).text;
}

// The analyzer Folder interface requires these delegations to keep child access inside the tracing provider.
// ignore: number-of-methods
class _DartFolder extends _DartResource implements afs.Folder {
  _DartFolder(super.provider, afs.Folder super._base);
  afs.Folder get folder => _base as afs.Folder;
  @override
  bool get isRoot => folder.isRoot;
  @override
  bool contains(String path) => folder.contains(path);
  @override
  String canonicalizePath(String path) => folder.canonicalizePath(path);
  @override
  afs.Resource getChild(String relative) =>
      provider.getResource(canonicalizePath(relative));
  @override
  afs.File getFile(String relative) =>
      provider.getFile(canonicalizePath(relative));
  @override
  afs.Folder getFolder(String relative) =>
      provider.getFolder(canonicalizePath(relative));
  @override
  afs.File getChildAssumingFile(String relative) => getFile(relative);
  @override
  afs.Folder getChildAssumingFolder(String relative) => getFolder(relative);
  @override
  List<afs.Resource> getChildren() {
    final observer = provider._directoryObserver;
    final ObservationInventory? inventory;
    final List<afs.Resource> children;
    try {
      inventory = provider._record(path).inventory;
      children = folder.getChildren().map(provider._wrap).toList();
    } on Object catch (error) {
      provider.failures.add(
        DartListingFailure(
          observedFileUri(path),
          'Dart directory listing',
          safeDartFailure(error, 'Dart directory listing'),
        ),
      );
      rethrow;
    }
    if (inventory != null) observer?.call(inventory, children);
    return children;
  }
}
