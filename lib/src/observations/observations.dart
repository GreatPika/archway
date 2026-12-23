import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

import '../io/physical_paths.dart';
import '../core/plan/repository_path.dart';
import 'physical_paths.dart';
import '../core/assessment/input_observation.dart';

/// Detached native work cannot inherit filesystem overrides or caller zones.
bool get canIsolateObservations =>
    IOOverrides.current == null &&
    Zone.current == Zone.root &&
    Platform.numberOfProcessors > 1;

/// Match completed kind evidence without repeating native acquisition.
/// A refusal's error classification belongs to its supplier.
bool completedObservationMatchesKind(
  InputObservation observation,
  String expectedKind,
) =>
    observation.kind == expectedKind &&
    (expectedKind == 'file' ||
        expectedKind == 'directory' ||
        expectedKind == 'absent');

/// Decode an already observed endpoint, including separately classified refusals.
String canonicalObservationEndpoint(InputObservation observation) {
  final canonical = observation.canonical;
  if (canonical == null) {
    throw StateError('Completed native observation has no canonical endpoint');
  }
  final native = observation.native;
  if (isPlainAbsolutePosixPath(native) && canonical == 'file://$native') {
    return native;
  }
  final uri = Uri.parse(canonical);
  if (uri.scheme != 'file' ||
      !uri.hasAbsolutePath ||
      uri.hasQuery ||
      uri.hasFragment) {
    throw FormatException('Invalid canonical observation endpoint', canonical);
  }
  final endpoint = PhysicalPaths.fromFileUri(uri);
  if (!p.isAbsolute(endpoint) || fileUri(endpoint) != canonical) {
    throw FormatException('Invalid canonical observation endpoint', canonical);
  }
  return endpoint;
}

String inventoryEntryKind(FileSystemEntityType type) => switch (type) {
  FileSystemEntityType.file => 'file',
  FileSystemEntityType.directory => 'directory',
  FileSystemEntityType.link => 'symlink',
  _ => 'other',
};

// Directory.list distinguishes directories/links, but represents other OS
// entries (including FIFOs) through File. Do not infer regular-file type there.
bool listedEntryMatches(FileSystemEntity entry, FileSystemEntityType type) {
  if (entry is Directory) return type == FileSystemEntityType.directory;
  if (entry is Link) return type == FileSystemEntityType.link;
  return type != FileSystemEntityType.directory &&
      type != FileSystemEntityType.link &&
      type != FileSystemEntityType.notFound;
}

// These effect-free decisions and complete assembly belong to Observations.
// Each native caller retains its own synchronous or asynchronous progression.
String observationKind(FileSystemEntityType type) => switch (type) {
  FileSystemEntityType.notFound => 'absent',
  FileSystemEntityType.file => 'file',
  FileSystemEntityType.directory => 'directory',
  _ => 'unsupported',
};

/// Only explicitly supported native special kinds receive refusal evidence.
String? refusedNativeKind(FileSystemEntityType type) => switch (type) {
  FileSystemEntityType.pipe => 'pipe',
  FileSystemEntityType.unixDomainSock => 'unix_socket',
  _ => null,
};

String _structuralKind(FileSystemEntityType type) =>
    type == FileSystemEntityType.link
    ? 'symlink'
    : refusedNativeKind(type) ?? observationKind(type);

// Capture exactly one existing synchronous route walk, including its original
// link admission phase. Agreement checks remain at their original callers.
PhysicalPathTrace _traceRoute(
  String native,
  String? root, {
  void Function(String)? onLink,
  void Function(InputRefusal)? onRefusal,
}) => captureInputStep(
  'resolve physical route',
  native,
  root,
  () => PhysicalPaths.trace(native, onLink: onLink),
  onRefusal: onRefusal,
);

/// Replay a refused route without opening its current endpoint, even if replaced.
/// Stable route/kind samples admit comparison; inaccessible/unstable proof throws.
// The native refusal comparison retains its route and endpoint brackets in
// their original order. Stage capture adds no observations.
// ignore: halstead-volume
bool nativeRefusalUnchanged(
  NativeKindRefusal old, {
  void Function(InputRefusal)? onRefusal,
}) {
  final route = _traceRoute(old.native, null, onRefusal: onRefusal);
  final type = captureInputStep(
    'inspect kind',
    old.native,
    null,
    () => FileSystemEntity.typeSync(old.native),
    onRefusal: onRefusal,
  );
  if (route.type != type) {
    throw FileSystemException('Native kind changed during replay', old.native);
  }
  final canonical = type == FileSystemEntityType.notFound
      ? fileUri(route.path)
      : captureInputStep(
          'resolve canonical path',
          old.native,
          null,
          () => fileUri(File(old.native).resolveSymbolicLinksSync()),
          onRefusal: onRefusal,
        );
  final endpoint = _traceRoute(route.path, null, onRefusal: onRefusal);
  final fresh = _traceRoute(old.native, null, onRefusal: onRefusal);
  requireUnchangedRoute(old.native, route, endpoint, fresh);
  if (endpoint.type != type || fresh.type != type) {
    throw FileSystemException('Native kind changed during replay', old.native);
  }
  return refusedNativeKind(type) == old.kind &&
      canonical == old.canonical &&
      fileUri(route.path) == canonical &&
      jsonEncode(route.hops) == jsonEncode(old.symlinkHops);
}

// The independently acquired prefix owns content/kind replay. This negative
// route must also replay: a new hop can bypass an unchanged failed prefix.
bool nativeRouteRefusalUnchanged(
  NativeRouteRefusal old, {
  void Function(InputRefusal)? onRefusal,
}) {
  final prefix = old.prefix;
  final root =
      old.noFollowRoot ?? (prefix is NativeKindWitness ? prefix.root : null);
  try {
    if (root == null) {
      _traceRoute(old.native, root, onRefusal: onRefusal);
    } else {
      captureInputStep(
        'inspect kind',
        old.native,
        root,
        () => _sampleCorpusKind(old.native, root, onRefusal: onRefusal),
        onRefusal: onRefusal,
      );
    }
    return false;
  } on InvalidIntermediate catch (error) {
    return error.path == nativePathSeparators(old.prefix.native) &&
        (root == null
                ? refusedNativeKind(error.kind) ?? observationKind(error.kind)
                : _structuralKind(error.kind)) ==
            old.prefix.kind &&
        error.targetFailure == old.targetFailure &&
        jsonEncode(error.hops) == jsonEncode(old.symlinkHops);
  }
}

void requireSupportedObservation(
  String kind,
  String native, {
  bool analyzer = false,
}) {
  if (kind == 'unsupported') {
    throw FileSystemException(
      analyzer
          ? 'Unsupported analyzer input type'
          : 'Unsupported filesystem input',
      native,
    );
  }
}

void requireResolvableAbsence(
  String native,
  FileSystemEntityType noFollow,
  PhysicalPathTrace route,
) {
  if (noFollow != FileSystemEntityType.notFound || route is! TerminalAbsent) {
    throw FileSystemException('Cannot resolve observed alias', native);
  }
}

bool needsCanonicalBracket(String expanded, String canonical) =>
    fileUri(expanded) != canonical;

void requireUnchangedRoute(
  String native,
  PhysicalPathTrace original,
  PhysicalPathTrace endpoint,
  PhysicalPathTrace fresh,
) {
  if (endpoint.hops.isNotEmpty ||
      endpoint.path != original.path ||
      fresh.path != original.path ||
      jsonEncode(fresh.hops) != jsonEncode(original.hops)) {
    throw FileSystemException(
      'Physical route changed during canonicalization',
      native,
    );
  }
}

void requireCanonicalAgreement(
  String native,
  String canonical,
  String endpoint,
) {
  if (endpoint != canonical) {
    throw FileSystemException('Physical pathname identity changed', native);
  }
}

// Only decoded metadata enters this builder. It neither acquires entries nor
// controls either transport. The hash becomes available only for a full list.
class ObservationInventory {
  final String native;
  final _entries = <({String path, String name, FileSystemEntityType type})>[];
  final _names = <String>{};
  ObservationInventory(this.native);

  Iterable<({String name, String kind})> get entries sync* {
    for (final entry in _entries) {
      yield (name: entry.name, kind: inventoryEntryKind(entry.type));
    }
  }

  void add(FileSystemEntity entry, FileSystemEntityType type) {
    final name = p.basename(entry.path);
    if (!listedEntryMatches(entry, type) ||
        !_names.add(name) ||
        utf8.decode(utf8.encode('x$name')) != 'x$name') {
      throw FileSystemException(
        'Directory entry is unrepresentable or changed',
        native,
      );
    }
    _entries.add((path: entry.path, name: name, type: type));
  }

  int get length => _entries.length;

  /// Retain equality values only, independently of this observer-visible builder.
  List<({String path, FileSystemEntityType type})> get snapshot =>
      List.unmodifiable(
        _entries.map((entry) => (path: entry.path, type: entry.type)),
      );

  /// Exact native order is stricter than the sorted public inventory digest.
  bool sameEntries(List<({String path, FileSystemEntityType type})> other) {
    if (length != other.length) return false;
    for (var index = 0; index < length; index++) {
      if (_entries[index].path != other[index].path ||
          _entries[index].type != other[index].type) {
        return false;
      }
    }
    return true;
  }

  String completeHash() {
    final ordered =
        _entries
            .map((entry) => [entry.name, inventoryEntryKind(entry.type)])
            .toList()
          ..sort((a, b) => comparePlanText(a[0], b[0]));
    return sha256.convert(utf8.encode(jsonEncode(ordered))).toString();
  }
}

String observationFileHash(List<int> bytes) => sha256.convert(bytes).toString();

// Only complete admitted evidence is assembled; supplied bytes are precisely
// the bytes returned by the analyzer, never a request for a replacement read.
// Physical identity, attribution and kind-specific evidence are independent
// facts checked together here for both native acquisition transports. Only
// extraction can supply a digest calculation over the current admitted bytes.
// ignore: number-of-parameters
InputObservation completeObservation({
  required String native,
  required String kind,
  required String? canonical,
  required String role,
  required String? project,
  required List<Map<String, String>> hops,
  List<int>? bytes,
  String? inventoryHash,
  String Function(String native, List<int> bytes)? fileHash,
  String? corpusRoot,
}) {
  if (canonical == null) throw StateError('Incomplete physical observation');
  final String? hash;
  if (kind == 'file' && bytes != null) {
    hash = fileHash?.call(native, bytes) ?? observationFileHash(bytes);
  } else if (kind == 'directory' && inventoryHash != null) {
    hash = inventoryHash;
  } else if (kind == 'absent') {
    hash = null;
  } else {
    throw StateError('Incomplete physical observation');
  }
  return InputObservation(
    native,
    kind,
    observedFileUri(native),
    canonical,
    hash,
    role,
    project,
    hops,
    corpusRoot,
  );
}

// Dart's Windows directory lister does not add the extended-length prefix.
// Keep it confined to enumeration; all observations retain the original path.
// Restore entry spellings and failure paths within the original streamed listing.
// The synchronous Windows-only lexical adaptation performs no filesystem work.
Stream<FileSystemEntity> observedDirectoryEntries(String native) async* {
  final listing = Platform.isWindows ? _windowsListingPath(native) : native;
  try {
    await for (final entry in Directory(listing).list(followLinks: false)) {
      if (listing == native) {
        yield entry;
      } else {
        final path = p.join(native, p.basename(entry.path));
        yield switch (entry) {
          Directory() => Directory(path),
          Link() => Link(path),
          _ => File(path),
        };
      }
    }
  } on FileSystemException catch (error, stackTrace) {
    if (listing == native) rethrow;
    Error.throwWithStackTrace(
      FileSystemException(error.message, native, error.osError),
      stackTrace,
    );
  }
}

// Extend only ordinary absolute Windows paths whose components retain Win32
// spelling. This lexical decision is independent of streaming and error recovery.
String _windowsListingPath(String native) {
  final path = nativePathSeparators(native);
  final root = p.windows.rootPrefix(path);
  final ordinaryDrive = RegExp(r'^[A-Za-z]:\\$').hasMatch(root);
  final ordinaryUnc = RegExp(r'^\\\\[^\\?\.][^\\]*\\[^\\]+\\?$').hasMatch(root);
  final parts = path.replaceFirst(root, '').split(r'\');
  if ((ordinaryDrive || ordinaryUnc) &&
      parts.every(
        (part) => part.isNotEmpty && !part.endsWith('.') && !part.endsWith(' '),
      )) {
    return ordinaryDrive
        ? '\\\\?\\$path'
        : '\\\\?\\UNC\\${path.replaceFirst(r'\\', '')}';
  }
  return native;
}

// Kind handoffs compare existing samples; they must not issue confirming I/O.
// Expected/actual samples and original-route/root attribution remain independent; optional capture adds no confirming I/O.
// ignore: number-of-parameters
void requireCorpusKind(
  String native,
  FileSystemEntityType expected,
  FileSystemEntityType actual, {
  String? root,
  void Function(InputRefusal)? onRefusal,
}) {
  if (actual != expected) {
    String describeKind(FileSystemEntityType type) =>
        type == FileSystemEntityType.notFound
        ? 'absent'
        : inventoryEntryKind(type);

    onRefusal?.call(
      InputRefusal(
        'inspect kind',
        _inputResource(native, root),
        'the selected input kind changed from ${describeKind(expected)} to ${describeKind(actual)}',
        'Restore a stable selected input kind and run check again.',
      ),
    );
    throw FileSystemException('Selected input kind changed', native);
  }
}

typedef ObservedInventoryEntry = ({String path, FileSystemEntityType type});
typedef ObservedInputAcquisition = ({
  InputObservation observation,
  List<ObservedInventoryEntry> entries,
});

/// Listing failed after the directory's own original route was observed.
class CorpusInventoryFailure extends FileSystemException {
  final NativeKindWitness directory;

  CorpusInventoryFailure(this.directory, FileSystemException failure)
    : super(failure.message, failure.path, failure.osError);
}

// Ordinary alias-enabled observations retain their native acquisition rights.
Future<InputObservation> observeInput(
  String native,
  String role, [
  String? project,
  void Function(InputRefusal)? onRefusal,
]) async => (await _acquireInput(
  native,
  role,
  project,
  onRefusal: onRefusal,
)).observation;

// Root, original route, role and admitted kind define acquisition rights; optional capture preserves existing callers.
// ignore: number-of-parameters
Future<ObservedInputAcquisition> observeCorpusInput(
  String native,
  String role,
  String root,
  FileSystemEntityType admittedType, {
  void Function(InputRefusal)? onRefusal,
}) {
  root = nativePathSeparators(root);
  return role == 'structure-kind'
      ? captureInputOperation(
          'inspect kind',
          native,
          root,
          () => _acquireCorpusKind(
            native,
            root,
            admittedType,
            onRefusal: onRefusal,
          ),
          onRefusal: onRefusal,
        )
      : _acquireInput(
          native,
          role,
          null,
          corpusRoot: root,
          admittedType: admittedType,
          retainEntries: true,
          boundedNative: true,
          onRefusal: onRefusal,
        );
}

Future<ObservedInputAcquisition> observeRequiredInput(
  String native,
  String root, {
  void Function(InputRefusal)? onRefusal,
}) {
  final sample = captureInputStep(
    'inspect kind',
    native,
    root,
    () => _sampleCorpusKind(native, root, onRefusal: onRefusal),
    onRefusal: onRefusal,
  );
  return captureInputOperation(
    'inspect kind',
    native,
    root,
    () => observeCorpusInput(
      native,
      'structure-kind',
      root,
      sample.type,
      onRefusal: onRefusal,
    ),
    onRefusal: onRefusal,
  );
}

// The current inventory does not replace the child's original route proof.
// Sample each component without following it, before any link-target lookup.
// Only permitted outer root aliases use ordinary native tracing.
// ignore: halstead-volume
({FileSystemEntityType type, String? canonical, List<Map<String, String>> hops})
_sampleCorpusKind(
  String native,
  String root, {
  void Function(InputRefusal)? onRefusal,
}) {
  final route = _traceRoute(root, root, onRefusal: onRefusal);
  final original = nativePathSeparators(native);
  if (route.type != FileSystemEntityType.directory ||
      (original != root && !p.isWithin(root, original))) {
    throw FileSystemException(
      'Structural endpoint is outside its admitted root',
      native,
    );
  }
  var current = root;
  var canonical = route.path;
  var type = FileSystemEntityType.directory;
  final components = original == root
      ? <String>[]
      : p.split(p.relative(original, from: root));
  for (final component in components) {
    if (type != FileSystemEntityType.directory) {
      throw InvalidIntermediate(current, type, route.hops, null);
    }
    if (component == '..' || component == '.') {
      throw FileSystemException('Unsafe structural route', native);
    }
    current = p.join(current, component);
    canonical = p.join(canonical, component);
    type = captureInputStep(
      'inspect kind',
      current,
      root,
      () => FileSystemEntity.typeSync(current, followLinks: false),
      onRefusal: onRefusal,
    );
  }
  return (
    type: type,
    canonical: type == FileSystemEntityType.link ? null : fileUri(canonical),
    hops: route.hops,
  );
}

// Before/after route brackets and typed absence publication share one atomic
// acquisition lifetime; no bytes are acquired for a present kind witness.
// Keep refusal context and publication with those brackets so splitting the
// lifetime cannot separate their ordering guarantees merely to lower metrics.
// ignore: source-lines-of-code, halstead-volume, maintainability-index
Future<ObservedInputAcquisition> _acquireCorpusKind(
  String native,
  String root,
  FileSystemEntityType admittedType, {
  void Function(InputRefusal)? onRefusal,
}) async {
  void requireKind(
    FileSystemEntityType expected,
    FileSystemEntityType actual,
  ) => requireCorpusKind(
    native,
    expected,
    actual,
    root: root,
    onRefusal: onRefusal,
  );

  final before = _sampleCorpusKind(native, root, onRefusal: onRefusal);
  requireKind(admittedType, before.type);
  if (admittedType == FileSystemEntityType.notFound) {
    final acquired = await _acquireInput(
      native,
      'resolution',
      null,
      corpusRoot: root,
      admittedType: admittedType,
      onRefusal: onRefusal,
    );
    final after = _sampleCorpusKind(native, root, onRefusal: onRefusal);
    requireKind(admittedType, after.type);
    if (before.canonical != after.canonical ||
        jsonEncode(before.hops) != jsonEncode(after.hops)) {
      throw FileSystemException('Structural absence route changed', native);
    }
    final observation = acquired.observation;
    return (
      observation: NativeKindWitness(
        native,
        observation.kind,
        observation.observed,
        observation.canonical,
        root,
        observation.symlinkHops,
        role: 'resolution',
      ),
      entries: acquired.entries,
    );
  }
  if (admittedType != FileSystemEntityType.link) {
    final canonical = await captureInputOperation<String>(
      'resolve canonical path',
      native,
      root,
      () async => fileUri(await File(native).resolveSymbolicLinks()),
      onRefusal: onRefusal,
    );
    requireCanonicalAgreement(
      native,
      before.canonical ??
          (throw StateError(
            'Real structural endpoint has no canonical identity.',
          )),
      canonical,
    );
  }
  final after = _sampleCorpusKind(native, root, onRefusal: onRefusal);
  requireKind(before.type, after.type);
  if (before.canonical != after.canonical ||
      jsonEncode(before.hops) != jsonEncode(after.hops)) {
    throw FileSystemException(
      'Structural route changed during acquisition',
      native,
    );
  }
  return (
    observation: NativeKindWitness(
      native,
      _structuralKind(admittedType),
      observedFileUri(native),
      before.canonical,
      root,
      before.hops,
    ),
    entries: const <ObservedInventoryEntry>[],
  );
}

/// Acquire an actual impossible continuation without inventing terminal absence.
/// The independently acquired prefix remains the only prefix kind/content row.
InputObservation observeCorpusRefusal(
  String native,
  InputObservation prefix,
  String root, {
  void Function(InputRefusal)? onRefusal,
}) {
  root = nativePathSeparators(root);
  InvalidIntermediate sample() {
    try {
      _sampleCorpusKind(native, root, onRefusal: onRefusal);
    } on InvalidIntermediate catch (error) {
      if (error.path == nativePathSeparators(prefix.native) &&
          _structuralKind(error.kind) == prefix.kind) {
        return error;
      }
      rethrow;
    }
    throw FileSystemException('Structural refused route became usable', native);
  }

  final before = sample();
  final after = sample();
  if (jsonEncode(before.hops) != jsonEncode(after.hops)) {
    throw FileSystemException('Structural refused route changed', native);
  }
  return NativeRouteRefusal(
    native,
    observedFileUri(native),
    prefix,
    false,
    null,
    before.hops,
    noFollowRoot: root,
  );
}

// One observation couples route/canonical identity with kind-specific content
// evidence; publishing any partial observation would weaken later revalidation.
// Corpus adds a before-effect closure, without changing eligible resolver rules.
// Path, role and project describe the input; corpus root and admitted kind are
// independent optional pre-read gates, not another stored input model.
// Publish once after the selected branch has acquired all kind-specific facts.
// Route brackets and corpus admission finish before content reads. Their native
// progression and final publication share one physical observation lifetime.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, number-of-parameters, maintainability-index
Future<ObservedInputAcquisition> _acquireInput(
  String native,
  String role,
  String? project, {
  String? corpusRoot,
  FileSystemEntityType? admittedType,
  bool retainEntries = false,
  bool boundedNative = false,
  void Function(InputRefusal)? onRefusal,
}) async {
  native = absoluteObservationPath(native);
  Set<String?>? rootHopUris;
  void reportRouteChange(String resource) {
    onRefusal?.call(
      InputRefusal(
        'resolve physical route',
        _inputResource(resource, corpusRoot),
        'Physical route changed during canonicalization',
        'Restore a stable physical route and run check again.',
      ),
    );
  }

  void admitHop(String link) {
    if (corpusRoot == null) return;
    if (!p.isWithin(corpusRoot, link)) {
      final allowed = rootHopUris ??= {
        for (final hop in _traceRoute(
          corpusRoot,
          corpusRoot,
          onRefusal: onRefusal,
        ).hops)
          hop['observed_uri'],
      };
      if (allowed.contains(fileUri(link))) return;
    }
    reportRouteChange(link);
    throw FileSystemException(
      'Physical route changed during canonicalization',
      native,
    );
  }

  void requireCorpusRoute(PhysicalPathTrace route, FileSystemEntityType type) {
    final fresh = _traceRoute(
      native,
      corpusRoot,
      onLink: admitHop,
      onRefusal: onRefusal,
    );
    requireCorpusKind(
      native,
      type,
      fresh.type,
      root: corpusRoot,
      onRefusal: onRefusal,
    );
    if (fresh.path != route.path ||
        jsonEncode(fresh.hops) != jsonEncode(route.hops)) {
      reportRouteChange(native);
      throw FileSystemException(
        'Physical route changed during canonicalization',
        native,
      );
    }
  }

  final route = _traceRoute(
    native,
    corpusRoot,
    onLink: admitHop,
    onRefusal: onRefusal,
  );
  final nativeOperations =
      boundedNative &&
      IOOverrides.current == null &&
      Zone.current[#archwayBeforeObservationCanonical] == null &&
      isPlainAbsolutePosixPath(native) &&
      route.hops.isEmpty;
  final type = await captureInputOperation<FileSystemEntityType>(
    'inspect kind',
    native,
    corpusRoot,
    () => nativeOperations
        ? FileSystemEntity.typeSync(native, followLinks: false)
        : FileSystemEntity.type(native),
    onRefusal: onRefusal,
  );
  if (admittedType != null) {
    requireCorpusKind(
      native,
      admittedType,
      type,
      root: corpusRoot,
      onRefusal: onRefusal,
    );
  }
  final kind = observationKind(type);
  String? canonical;
  List<int>? bytes;
  String? inventoryHash;
  var entries = const <ObservedInventoryEntry>[];
  if (kind == 'absent') {
    final noFollow = await _inspectNoFollow(
      native,
      corpusRoot,
      onRefusal,
      synchronous: nativeOperations,
    );
    requireResolvableAbsence(native, noFollow, route);
    if (admittedType != null) {
      requireCorpusKind(
        native,
        admittedType,
        noFollow,
        root: corpusRoot,
        onRefusal: onRefusal,
      );
    }
    canonical = fileUri(route.path);
  } else {
    canonical = await captureInputOperation<String>(
      'resolve canonical path',
      native,
      corpusRoot,
      () async {
        (Zone.current[#archwayBeforeObservationCanonical]
                as void Function(String)?)
            ?.call(native);
        if (admittedType != null) requireCorpusRoute(route, admittedType);
        return nativeOperations && type == FileSystemEntityType.file
            ? fileUri(File(native).resolveSymbolicLinksSync())
            : fileUri(await File(native).resolveSymbolicLinks());
      },
      onRefusal: onRefusal,
    );
    if (needsCanonicalBracket(route.path, canonical)) {
      // Sample both routes on each side of the independent endpoint resolver.
      final beforeEndpoint = _traceRoute(
        route.path,
        corpusRoot,
        onLink: admitHop,
        onRefusal: onRefusal,
      );
      final beforeOriginal = _traceRoute(
        native,
        corpusRoot,
        onLink: admitHop,
        onRefusal: onRefusal,
      );
      requireUnchangedRoute(native, route, beforeEndpoint, beforeOriginal);
      final endpoint = await captureInputOperation(
        'resolve canonical path',
        route.path,
        corpusRoot,
        () async => fileUri(await File(route.path).resolveSymbolicLinks()),
        onRefusal: onRefusal,
      );
      requireCanonicalAgreement(native, canonical, endpoint);
      final afterEndpoint = _traceRoute(
        route.path,
        corpusRoot,
        onLink: admitHop,
        onRefusal: onRefusal,
      );
      final afterOriginal = _traceRoute(
        native,
        corpusRoot,
        onLink: admitHop,
        onRefusal: onRefusal,
      );
      requireUnchangedRoute(native, route, afterEndpoint, afterOriginal);
    }
    requireSupportedObservation(kind, native);
    if (admittedType != null) {
      // This late sample closes corpus kind admission before a positive effect.
      // Handoffs themselves still use only their existing first/selected samples.
      requireCorpusKind(
        native,
        admittedType,
        await _inspectNoFollow(
          native,
          corpusRoot,
          onRefusal,
          synchronous: nativeOperations,
        ),
        root: corpusRoot,
        onRefusal: onRefusal,
      );
      requireCorpusRoute(route, admittedType);
    }
    if (kind == 'file') {
      var synchronousRead = false;
      if (nativeOperations) {
        // Qualification finishes before the byte-only operation guard. A failed
        // size sample selects async transport without replacing the read cause.
        requireCorpusKind(
          native,
          FileSystemEntityType.file,
          captureInputStep(
            'inspect kind',
            native,
            corpusRoot,
            () => FileSystemEntity.typeSync(native, followLinks: false),
            onRefusal: onRefusal,
          ),
          root: corpusRoot,
          onRefusal: onRefusal,
        );
        synchronousRead = _hasBoundedFileSize(native);
        requireCorpusKind(
          native,
          FileSystemEntityType.file,
          captureInputStep(
            'inspect kind',
            native,
            corpusRoot,
            () => FileSystemEntity.typeSync(native, followLinks: false),
            onRefusal: onRefusal,
          ),
          root: corpusRoot,
          onRefusal: onRefusal,
        );
        requireCorpusRoute(route, FileSystemEntityType.file);
      }
      bytes = await captureInputOperation<List<int>>(
        'read file',
        native,
        corpusRoot,
        () => synchronousRead
            ? File(native).readAsBytesSync()
            : File(native).readAsBytes(),
        onRefusal: onRefusal,
      );
    } else {
      final inventory = await _acquireInventory(
        native,
        canonical,
        (hops: route.hops, nativeOperations: nativeOperations),
        retainEntries ? corpusRoot : null,
        onRefusal,
      );
      inventoryHash = inventory.hash;
      entries = inventory.entries;
    }
  }
  return (
    observation: completeObservation(
      native: native,
      kind: kind,
      canonical: canonical,
      role: role,
      project: project,
      hops: route.hops,
      bytes: bytes,
      inventoryHash: inventoryHash,
      corpusRoot: corpusRoot,
    ),
    entries: entries,
  );
}

// Listing retention and optional capture preserve the original independent route and native failure.
// ignore: number-of-parameters
Future<({String hash, List<ObservedInventoryEntry> entries})> _acquireInventory(
  String native,
  String canonical,
  ({List<Map<String, String>> hops, bool nativeOperations}) route,
  String? corpusRoot,
  void Function(InputRefusal)? onRefusal,
) async {
  try {
    return await captureInputOperation(
      'list directory',
      native,
      corpusRoot,
      () => _directoryInventory(
        native,
        nativeOperations: route.nativeOperations,
        root: corpusRoot,
        onRefusal: onRefusal,
      ),
      onRefusal: onRefusal,
    );
  } on FileSystemException catch (failure, stack) {
    if (corpusRoot == null) rethrow;
    final after = _sampleCorpusKind(native, corpusRoot, onRefusal: onRefusal);
    if (after.type != FileSystemEntityType.directory ||
        after.canonical != canonical ||
        jsonEncode(after.hops) != jsonEncode(route.hops)) {
      rethrow;
    }
    Error.throwWithStackTrace(
      CorpusInventoryFailure(
        NativeKindWitness(
          native,
          'directory',
          observedFileUri(native),
          canonical,
          corpusRoot,
          route.hops,
        ),
        failure,
      ),
      stack,
    );
  }
}

// Bound synchronous work for corpus reads and replay. Keep the independent
// no-follow and route checks even when the size qualifies for a fast read.
// A failed optimization-only stat cannot replace the read's native error.
bool _hasBoundedFileSize(String native) {
  try {
    final stat = File(native).statSync();
    return stat.type == FileSystemEntityType.file &&
        stat.size >= 1 &&
        stat.size <= 65536;
  } on FileSystemException {
    return false;
  }
}

Future<FileSystemEntityType> _inspectNoFollow(
  String path,
  String? root,
  void Function(InputRefusal)? onRefusal, {
  required bool synchronous,
}) => captureInputOperation<FileSystemEntityType>(
  'inspect kind',
  path,
  root,
  () => synchronous
      ? FileSystemEntity.typeSync(path, followLinks: false)
      : FileSystemEntity.type(path, followLinks: false),
  onRefusal: onRefusal,
);

// Validate and hash one complete immediate listing before returning either the
// names used for traversal or their identity. Later acquisitions list afresh.
Future<({String hash, List<ObservedInventoryEntry> entries})>
_directoryInventory(
  String native, {
  required bool nativeOperations,
  String? root,
  void Function(InputRefusal)? onRefusal,
}) async {
  final inventory = ObservationInventory(native);
  final entries = root != null ? <ObservedInventoryEntry>[] : null;
  var entriesSinceYield = 0;
  await for (final entry in observedDirectoryEntries(native)) {
    (Zone.current[#archwayBeforeInventoryEntryStat] as void Function(String)?)
        ?.call(entry.path);
    final kind = await _inspectNoFollow(
      entry.path,
      root,
      onRefusal,
      synchronous: nativeOperations && isPlainAbsolutePosixPath(entry.path),
    );
    inventory.add(entry, kind);
    entries?.add((path: entry.path, type: kind));
    if (++entriesSinceYield == 32) {
      await Future<void>.delayed(Duration.zero);
      entriesSinceYield = 0;
    }
  }
  return (
    hash: inventory.completeHash(),
    entries: entries == null
        ? const <ObservedInventoryEntry>[]
        : List<ObservedInventoryEntry>.unmodifiable(entries),
  );
}

bool corpusKindUnchanged(
  NativeKindWitness old, {
  void Function(InputRefusal)? onRefusal,
}) {
  final fresh = captureInputStep(
    'inspect kind',
    old.native,
    old.root,
    () => _sampleCorpusKind(old.native, old.root, onRefusal: onRefusal),
    onRefusal: onRefusal,
  );
  final kind = _structuralKind(fresh.type);
  return kind == old.kind &&
      fresh.canonical == old.canonical &&
      jsonEncode(fresh.hops) == jsonEncode(old.symlinkHops);
}

// No-follow admission, negative-route comparison and fresh content share the
// original replay verdict; optional capture must preserve its InvalidIntermediate cut.
// ignore: halstead-volume
Future<bool> contentObservationUnchanged(
  InputObservation old, {
  void Function(InputRefusal)? onRefusal,
}) async {
  // Mandatory replay yields for delivery but never stops on cancellation.
  if (old.kind == 'file') await Future<void>.delayed(Duration.zero);
  final root = old.corpusRoot;
  if (root == null) {
    final fresh = (await _acquireInput(
      old.native,
      old.role,
      null,
      boundedNative: true,
      onRefusal: onRefusal,
    )).observation;
    return old is AcceptedPolicyDigest
        ? fresh.kind == old.kind && fresh.hash == old.hash
        : fresh.identity == old.identity;
  }
  try {
    final sample = captureInputStep(
      'inspect kind',
      old.native,
      root,
      () => _sampleCorpusKind(old.native, root, onRefusal: onRefusal),
      onRefusal: onRefusal,
    );
    if (observationKind(sample.type) != old.kind ||
        jsonEncode(sample.hops) != jsonEncode(old.symlinkHops)) {
      return false;
    }
    final fresh = await _acquireInput(
      old.native,
      old.role,
      old.project,
      corpusRoot: root,
      admittedType: sample.type,
      boundedNative: true,
      onRefusal: onRefusal,
    );
    return fresh.observation.identity == old.identity;
  } on InvalidIntermediate {
    // The original route no longer admits reaching its previously proved leaf.
    return false;
  }
}

/// Report only the issuing stage, retaining the original throw and stack.
// Issuing stage, attempted route/root, native action and optional sink remain explicit to preserve the original throw.
// ignore: number-of-parameters
Future<T> captureInputOperation<T>(
  String operation,
  String native,
  String? root,
  FutureOr<T> Function() acquire, {
  void Function(InputRefusal)? onRefusal,
}) async {
  try {
    return await acquire();
  } on Object catch (error) {
    onRefusal?.call(inputRefusal(operation, native, root, error));
    rethrow;
  }
}

// Keep each safe reason paired with its repair and the existing operation-based
// fallback in one refusal projection rather than splitting its classification.
// ignore: cyclomatic-complexity
InputRefusal inputRefusal(
  String operation,
  String native,
  String? root,
  Object error,
) {
  final resource = switch (error) {
    FileSystemException(path: final path?) => path,
    _ => native,
  };
  final (reason, recoveryHint) = switch (error) {
    CyclicAliasChain() => (
      'the symbolic link route contains a cycle',
      'Remove the symbolic link cycle and run check again.',
    ),
    AliasHopLimitExceeded(:final limit) => (
      'the symbolic link route exceeds the $limit-link limit',
      'Shorten the symbolic link route to at most $limit links and run check again.',
    ),
    FileSystemException(osError: OSError(errorCode: 13 || 1)) => (
      'permission denied',
      null,
    ),
    InvalidIntermediate() => ('a route component is not a directory', null),
    FormatException() => ('the physical spelling is not representable', null),
    _ => ('filesystem operation refused', null),
  };
  return InputRefusal(
    operation,
    _inputResource(resource, root),
    reason,
    recoveryHint ??
        switch (operation) {
          'read file' => 'Restore read access to the file and run check again.',
          'validate physical spelling' => 'Use a portable NFC physical spelling for the selected path and run check again.',
          _ =>
            'Restore access and a stable physical route, then run check again.',
        },
  );
}

String _inputResource(String native, String? root) {
  // Lexical dot removal can name another file after an unbound alias route.
  if (hasNativeDotSegments(native)) return observedFileUri(native);
  final relative = root == null ? null : repositoryRelativePath(root, native);
  final portable = publicPhysicalPath(relative);
  if (portable != null) return portable;
  final uri = observedFileUri(native);
  if (relative == null) return uri;
  final spelling = relative.replaceAllMapped(RegExp(r'[\x00-\x1f\x7f]'), (
    match,
  ) {
    final code = match[0]?.codeUnitAt(0) ?? 0;
    return '\\u${code.toRadixString(16).padLeft(4, '0')}';
  });
  return '$uri (observed spelling: $spelling)';
}

// Synchronous stages retain independent attribution, action and sink without adding an async suspension.
// ignore: number-of-parameters
T captureInputStep<T>(
  String operation,
  String native,
  String? root,
  T Function() acquire, {
  void Function(InputRefusal)? onRefusal,
}) {
  try {
    return acquire();
  } on Object catch (error) {
    onRefusal?.call(inputRefusal(operation, native, root, error));
    rethrow;
  }
}
