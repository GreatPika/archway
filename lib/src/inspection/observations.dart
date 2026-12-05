import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

import '../io/physical_paths.dart';
import '../plan/repository_path.dart';
import 'physical_paths.dart';
import 'input_observation.dart';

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

// These effect-free decisions and complete assembly belong to Inspection.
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

/// Replay a refused route without opening its current endpoint, even if replaced.
/// Stable route/kind samples admit comparison; inaccessible/unstable proof throws.
bool nativeRefusalUnchanged(NativeKindRefusal old) {
  final route = PhysicalPaths.trace(old.native);
  final type = FileSystemEntity.typeSync(old.native);
  if (route.type != type) {
    throw FileSystemException('Native kind changed during replay', old.native);
  }
  final canonical = type == FileSystemEntityType.notFound
      ? fileUri(route.path)
      : fileUri(File(old.native).resolveSymbolicLinksSync());
  final endpoint = PhysicalPaths.trace(route.path);
  final fresh = PhysicalPaths.trace(old.native);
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
bool nativeRouteRefusalUnchanged(NativeRouteRefusal old) {
  final prefix = old.prefix;
  final root =
      old.noFollowRoot ?? (prefix is NativeKindWitness ? prefix.root : null);
  try {
    if (root == null) {
      PhysicalPaths.trace(old.native);
    } else {
      _sampleCorpusKind(old.native, root);
    }
    return false;
  } on InvalidIntermediate catch (error) {
    return error.path == _nativeSeparators(old.prefix.native) &&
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
  final _entries = <List<String>>[];
  final _names = <String>{};
  ObservationInventory(this.native);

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
    _entries.add([name, inventoryEntryKind(type)]);
  }

  String completeHash() {
    final ordered = _entries.toList()
      ..sort((a, b) => comparePlanText(a[0], b[0]));
    return sha256.convert(utf8.encode(jsonEncode(ordered))).toString();
  }
}

// Only complete admitted evidence is assembled; supplied bytes are precisely
// the bytes returned by the analyzer, never a request for a replacement read.
// Physical identity, attribution and kind-specific evidence are independent
// facts checked together here for both native acquisition transports.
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
  String? corpusRoot,
}) {
  final String? hash;
  if (kind == 'file' && canonical != null && bytes != null) {
    hash = sha256.convert(bytes).toString();
  } else if (kind == 'directory' &&
      canonical != null &&
      inventoryHash != null) {
    hash = inventoryHash;
  } else if (kind == 'absent' && canonical != null) {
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
  final path = _nativeSeparators(native);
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

// A lexical route key equates Windows separator spellings only. Case, dots,
// Unicode spelling and POSIX backslashes continue to identify original routes.
String _nativeSeparators(String native) =>
    Platform.isWindows ? native.replaceAll('/', r'\') : native;

// Kind handoffs compare existing samples; they must not issue confirming I/O.
void requireCorpusKind(
  String native,
  FileSystemEntityType expected,
  FileSystemEntityType actual,
) {
  if (actual != expected) {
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
]) async => (await _acquireInput(native, role, project)).observation;

Future<ObservedInputAcquisition> observeCorpusInput(
  String native,
  String role,
  String root,
  FileSystemEntityType admittedType,
) {
  root = _nativeSeparators(root);
  return role == 'structure-kind'
      ? _acquireCorpusKind(native, root, admittedType)
      : _acquireInput(
          native,
          role,
          null,
          corpusRoot: root,
          admittedType: admittedType,
          retainEntries: true,
        );
}

// The current inventory does not replace the child's original route proof.
// Sample each component without following it, before any link-target lookup.
// Only permitted outer root aliases use ordinary native tracing.
// ignore: halstead-volume
({FileSystemEntityType type, String? canonical, List<Map<String, String>> hops})
_sampleCorpusKind(String native, String root) {
  final route = PhysicalPaths.trace(root);
  final original = _nativeSeparators(native);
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
    type = FileSystemEntity.typeSync(current, followLinks: false);
  }
  return (
    type: type,
    canonical: type == FileSystemEntityType.link ? null : fileUri(canonical),
    hops: route.hops,
  );
}

// Before/after route brackets and typed absence publication share one atomic
// acquisition lifetime; no bytes are acquired for a present kind witness.
// ignore: source-lines-of-code, halstead-volume
Future<ObservedInputAcquisition> _acquireCorpusKind(
  String native,
  String root,
  FileSystemEntityType admittedType,
) async {
  final before = _sampleCorpusKind(native, root);
  requireCorpusKind(native, admittedType, before.type);
  if (admittedType == FileSystemEntityType.notFound) {
    final acquired = await _acquireInput(
      native,
      'resolution',
      null,
      corpusRoot: root,
      admittedType: admittedType,
    );
    final after = _sampleCorpusKind(native, root);
    requireCorpusKind(native, admittedType, after.type);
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
    final canonical = fileUri(await File(native).resolveSymbolicLinks());
    requireCanonicalAgreement(
      native,
      before.canonical ??
          (throw StateError(
            'Real structural endpoint has no canonical identity.',
          )),
      canonical,
    );
  }
  final after = _sampleCorpusKind(native, root);
  requireCorpusKind(native, before.type, after.type);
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
  String root,
) {
  root = _nativeSeparators(root);
  InvalidIntermediate sample() {
    try {
      _sampleCorpusKind(native, root);
    } on InvalidIntermediate catch (error) {
      if (error.path == _nativeSeparators(prefix.native) &&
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
}) async {
  native = absoluteObservationPath(native);
  Set<String?>? rootHopUris;
  void admitHop(String link) {
    if (corpusRoot == null) return;
    if (!p.isWithin(corpusRoot, link)) {
      final allowed = rootHopUris ??= {
        for (final hop in PhysicalPaths.trace(corpusRoot).hops)
          hop['observed_uri'],
      };
      if (allowed.contains(fileUri(link))) return;
    }
    throw FileSystemException(
      'Physical route changed during canonicalization',
      native,
    );
  }

  void requireCorpusRoute(PhysicalPathTrace route, FileSystemEntityType type) {
    final fresh = PhysicalPaths.trace(native, onLink: admitHop);
    requireCorpusKind(native, type, fresh.type);
    if (fresh.path != route.path ||
        jsonEncode(fresh.hops) != jsonEncode(route.hops)) {
      throw FileSystemException(
        'Physical route changed during canonicalization',
        native,
      );
    }
  }

  final route = PhysicalPaths.trace(native, onLink: admitHop);
  final type = await FileSystemEntity.type(native);
  if (admittedType != null) requireCorpusKind(native, admittedType, type);
  final kind = observationKind(type);
  String? canonical;
  List<int>? bytes;
  String? inventoryHash;
  var entries = const <ObservedInventoryEntry>[];
  if (kind == 'absent') {
    final noFollow = await FileSystemEntity.type(native, followLinks: false);
    requireResolvableAbsence(native, noFollow, route);
    if (admittedType != null) requireCorpusKind(native, admittedType, noFollow);
    canonical = fileUri(route.path);
  } else {
    (Zone.current[#archwayBeforeObservationCanonical] as void Function(String)?)
        ?.call(native);
    if (admittedType != null) requireCorpusRoute(route, admittedType);
    canonical = fileUri(await File(native).resolveSymbolicLinks());
    if (needsCanonicalBracket(route.path, canonical)) {
      // Sample both routes on each side of the independent endpoint resolver.
      final beforeEndpoint = PhysicalPaths.trace(route.path, onLink: admitHop);
      final beforeOriginal = PhysicalPaths.trace(native, onLink: admitHop);
      requireUnchangedRoute(native, route, beforeEndpoint, beforeOriginal);
      final endpoint = fileUri(await File(route.path).resolveSymbolicLinks());
      requireCanonicalAgreement(native, canonical, endpoint);
      final afterEndpoint = PhysicalPaths.trace(route.path, onLink: admitHop);
      final afterOriginal = PhysicalPaths.trace(native, onLink: admitHop);
      requireUnchangedRoute(native, route, afterEndpoint, afterOriginal);
    }
    requireSupportedObservation(kind, native);
    if (admittedType != null) {
      // This late sample closes corpus kind admission before a positive effect.
      // Handoffs themselves still use only their existing first/selected samples.
      requireCorpusKind(
        native,
        admittedType,
        await FileSystemEntity.type(native, followLinks: false),
      );
      requireCorpusRoute(route, admittedType);
    }
    if (kind == 'file') {
      bytes = await File(native).readAsBytes();
    } else {
      final inventory = await _acquireInventory(
        native,
        canonical,
        route.hops,
        retainEntries ? corpusRoot : null,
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

Future<({String hash, List<ObservedInventoryEntry> entries})> _acquireInventory(
  String native,
  String canonical,
  List<Map<String, String>> hops,
  String? corpusRoot,
) async {
  try {
    return await _directoryInventory(native, retainEntries: corpusRoot != null);
  } on FileSystemException catch (failure, stack) {
    if (corpusRoot == null) rethrow;
    final after = _sampleCorpusKind(native, corpusRoot);
    if (after.type != FileSystemEntityType.directory ||
        after.canonical != canonical ||
        jsonEncode(after.hops) != jsonEncode(hops)) {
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
          hops,
        ),
        failure,
      ),
      stack,
    );
  }
}

// Validate and hash one complete immediate listing before returning either the
// names used for traversal or their identity. Later acquisitions list afresh.
Future<({String hash, List<ObservedInventoryEntry> entries})>
_directoryInventory(String native, {required bool retainEntries}) async {
  final inventory = ObservationInventory(native);
  final entries = retainEntries ? <ObservedInventoryEntry>[] : null;
  await for (final entry in observedDirectoryEntries(native)) {
    (Zone.current[#archwayBeforeInventoryEntryStat] as void Function(String)?)
        ?.call(entry.path);
    final kind = await FileSystemEntity.type(entry.path, followLinks: false);
    inventory.add(entry, kind);
    entries?.add((path: entry.path, type: kind));
  }
  return (
    hash: inventory.completeHash(),
    entries: entries == null
        ? const <ObservedInventoryEntry>[]
        : List<ObservedInventoryEntry>.unmodifiable(entries),
  );
}

// One authoritative ledger owns conflict quarantine, every-row replay and public
// projection for content and private kind refusals; no second evidence index.
// ignore: response-for-class
class ObservedInputs {
  final String root;
  // add is the sole writer: retain every original row in insertion order for
  // independent rechecks and first-wins output. The invocation-local indexes
  // contain exactly the keys supplied by these rows. Compatible buckets retain
  // every supplier; conflicted buckets release supplier references only after
  // marking them all. Their two distinct signatures make every later supplier
  // conflict, without propagating conflict through independent keys.
  final _observations = <InputObservation>[];
  final _observed = <String, _ObservedRouteBucket>{};
  final _canonical = <String, _ObservationBucket>{};
  final _hops = <String?, _ObservationBucket>{};
  final changed = <String>{};
  final conflictedProjects = <String>{};
  bool rechecked = false;
  ObservedInputs(String root) : root = _nativeSeparators(root);

  /// Query the acquired route even when its public change location is the
  /// prefix that originally refused continuation, rather than the endpoint.
  bool originalChanged(String observed) {
    if (changed.contains(observed)) return true;
    final original = _observed[observed]?.first;
    return original is NativeRouteRefusal &&
        changed.contains(original.prefix.observed);
  }

  /// Project affected original routes directly from this sole ledger, including
  /// structural observations without a compiler project. Output aliases are not
  /// a replacement for the route on which a dependent claim was acquired.
  Iterable<String> get affectedOriginalPaths sync* {
    for (final item in _observations) {
      if (!originalChanged(item.observed)) continue;
      final relative = repositoryRelativePath(root, item.native);
      if (relative != null) yield relative;
    }
  }

  void add(InputObservation item) {
    _observed
        .putIfAbsent(item.observed, () => _ObservedRouteBucket(item))
        .add(item, _markConflicted);
    final canonical = item.canonical;
    if (canonical != null) {
      final contentIdentity = jsonEncode([item.kind, canonical]);
      _canonical
          .putIfAbsent(
            canonical,
            () => _ObservationBucket(contentIdentity, item),
          )
          .add(contentIdentity, item, _markConflicted, hash: item.hash);
    }
    // Process hops sequentially so a repeated key within this item can conflict.
    for (final hop in item.symlinkHops) {
      final target = hop['target'];
      _hops
          .putIfAbsent(
            hop['observed_uri'],
            () => _ObservationBucket(target, item),
          )
          .add(target, item, _markConflicted);
    }
    _observations.add(item);
  }

  void _markChanged(InputObservation item) {
    final baseline = _observed[item.observed]?.first;
    changed.add(
      baseline is NativeRouteRefusal ? baseline.prefix.observed : item.observed,
    );
  }

  void _markConflicted(InputObservation item) {
    _markChanged(item);
    final project = item.project;
    if (project != null) conflictedProjects.add(project);
  }

  // Recheck every original row and every hop even after a failure, retaining
  // changed identities before reporting the first observation failure.
  // Both factual modes retain the same every-old-hop and every-original replay.
  // ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code
  Future<void> recheck() async {
    Object? failure;
    for (final old in _observations) {
      // Hop-only helper evidence must not depend on redundant standalone input
      // rows, or on successful traversal through an earlier hop in the route.
      for (final hop in old.symlinkHops) {
        try {
          final path = PhysicalPaths.fromFileUri(
            Uri.parse(hop['observed_uri']!),
          );
          if (FileSystemEntity.typeSync(path, followLinks: false) !=
                  FileSystemEntityType.link ||
              PhysicalPaths.readLinkTarget(path) != hop['target']) {
            _markChanged(old);
          }
        } on Object catch (error) {
          failure ??= error;
        }
      }
      try {
        if (old is NativeRouteRefusal) {
          if (!nativeRouteRefusalUnchanged(old)) _markChanged(old);
        } else if (old is NativeKindWitness) {
          final fresh = _sampleCorpusKind(old.native, old.root);
          final kind = _structuralKind(fresh.type);
          if (kind != old.kind ||
              fresh.canonical != old.canonical ||
              jsonEncode(fresh.hops) != jsonEncode(old.symlinkHops)) {
            _markChanged(old);
          } else if (old.kind == 'absent') {
            final checked = await _acquireCorpusKind(
              old.native,
              old.root,
              FileSystemEntityType.notFound,
            );
            if (checked.observation.identity != old.identity) _markChanged(old);
          }
        } else if (old is NativeKindRefusal) {
          if (!nativeRefusalUnchanged(old)) _markChanged(old);
        } else {
          if (!await _contentUnchanged(old)) _markChanged(old);
        }
      } on Object catch (error) {
        if (old is NativeKindWitness && error is InvalidIntermediate) {
          _markChanged(old);
        }
        failure ??= error;
      }
    }
    if (failure != null) Error.throwWithStackTrace(failure, StackTrace.current);
    rechecked = true;
  }

  // The first original row supplies raw-dot baseline attribution. Normalized
  // changed aliases retain their observed-location convention. No fresh I/O.
  Map<String, Object?> location(String observed) {
    final original = _observed[observed]?.first;
    final baseline = original is NativeRouteRefusal
        ? original.prefix
        : original;
    observed = baseline?.observed ?? observed;
    final uri = baseline != null && hasNativeDotSegments(baseline.native)
        ? baseline.canonical ?? observed
        : observed;
    final relative = inputPhysicalPath(
      repositoryRelativePath(root, PhysicalPaths.fromFileUri(Uri.parse(uri))),
    );
    return relative == null
        ? {'kind': 'external', 'canonical_file_uri': uri}
        : {'kind': 'repository', 'path': relative};
  }

  // Project the same observations into deterministic input and alias tables
  // while retaining their separate identities and first-observation precedence.
  // Kind-only rows and absence share this sole public projection without
  // adding wire kinds or a parallel input table.
  // ignore: halstead-volume, cyclomatic-complexity
  Map<String, Object?> toJson() {
    final baselines = <String, Map<String, Object?>>{};
    final aliases = <String, Map<String, Object?>>{};
    for (final item in _observations) {
      // An unresolved full route has neither a public endpoint nor an alias.
      if (item is NativeRouteRefusal) continue;
      final loc = location(item.canonical ?? item.observed);
      final kind = item.kind == 'directory' ? 'inventory' : item.role;
      // Refusal has no content input row; its truthful native alias remains public.
      if (item is! NativeKindRefusal &&
          (item is! NativeKindWitness || item.kind == 'absent')) {
        baselines.putIfAbsent(
          '$kind|${jsonEncode(loc)}',
          () => {
            'kind': kind,
            'location': loc,
            'presence': item.kind == 'absent' ? 'absent' : 'present',
            'hash': item.hash == null ? null : 'sha256:${item.hash}',
          },
        );
      }
      if (item.canonical != null && item.observed != item.canonical) {
        aliases.putIfAbsent(
          item.observed,
          () => {
            'observed_file_uri': item.observed,
            'canonical_file_uri': item.canonical,
          },
        );
      }
    }
    final keys = baselines.keys.toList()..sort(comparePlanText);
    final aliasKeys = aliases.keys.toList()..sort(comparePlanText);
    final changedKeys = changed.toList()..sort(comparePlanText);
    return {
      'algorithm': 'sha256',
      'atomic_snapshot': false,
      'inputs': keys.map((k) => baselines[k]).toList(),
      'rechecked': rechecked,
      'changed_inputs': changedKeys.map(location).toList(),
      'aliases': aliasKeys.map((k) => aliases[k]).toList(),
    };
  }
}

Future<bool> _contentUnchanged(InputObservation old) async {
  final root = old.corpusRoot;
  if (root == null) {
    return (await observeInput(old.native, old.role)).identity == old.identity;
  }
  try {
    final sample = _sampleCorpusKind(old.native, root);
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
    );
    return fresh.observation.identity == old.identity;
  } on InvalidIntermediate {
    // The original route no longer admits reaching its previously proved leaf.
    return false;
  }
}

/// One original route can prove a no-follow leaf link and a followed endpoint.
/// These partial/full facets retain original baselines and one supplier list;
/// ordinary full route/content agreement and sticky quarantine are unchanged.
class _ObservedRouteBucket {
  final InputObservation first;
  InputObservation? _structuralLink;
  InputObservation? _followed;
  List<InputObservation>? _suppliers = [];
  _ObservedRouteBucket(this.first);

  // Facet agreement and sticky marking must publish atomically into this sole
  // route bucket; the two baselines reference originals, never shadow facts.
  // ignore: halstead-volume, cyclomatic-complexity
  void add(
    InputObservation item,
    void Function(InputObservation) markConflicted,
  ) {
    final suppliers = _suppliers;
    if (suppliers == null) {
      markConflicted(item);
      return;
    }
    final link = _structuralLinkUri(item);
    final partial = link != null;
    final baseline = partial ? _structuralLink : _followed;
    final peer = partial ? _followed : _structuralLink;
    final followed = partial ? peer : item;
    final requiredHop =
        link ?? (peer == null ? null : _structuralLinkUri(peer));
    final compatible =
        (baseline == null ||
            (baseline.routeIdentity == item.routeIdentity &&
                (baseline.hash == null ||
                    item.hash == null ||
                    baseline.hash == item.hash))) &&
        (peer == null ||
            followed != null &&
                followed.symlinkHops.any(
                  (hop) => hop['observed_uri'] == requiredHop,
                ));
    if (!compatible) {
      for (final supplier in suppliers) {
        markConflicted(supplier);
      }
      _suppliers = null;
      markConflicted(item);
      return;
    }
    if (partial) {
      _structuralLink ??= item;
    } else if (baseline == null || baseline.hash == null) {
      _followed = item;
    }
    suppliers.add(item);
  }
}

String? _structuralLinkUri(InputObservation item) {
  if (item is NativeKindWitness && item.kind == 'symlink') return item.observed;
  if (item is NativeRouteRefusal &&
      item.noFollowRoot != null &&
      item.prefix is NativeKindWitness &&
      item.prefix.kind == 'symlink') {
    return item.prefix.observed;
  }
  return null;
}

class _ObservationBucket {
  final String? _signature;
  String? _hash;
  // Index the original baseline row, never a second stored location.
  final InputObservation first;
  List<InputObservation>? _suppliers = [];

  _ObservationBucket(this._signature, this.first);

  void add(
    String? signature,
    InputObservation item,
    void Function(InputObservation) markConflicted, {
    String? hash,
  }) {
    final suppliers = _suppliers;
    if (suppliers == null) {
      markConflicted(item);
    } else if (signature == _signature &&
        (_hash == null || hash == null || hash == _hash)) {
      _hash ??= hash;
      suppliers.add(item);
    } else {
      for (final supplier in suppliers) {
        markConflicted(supplier);
      }
      _suppliers = null;
      markConflicted(item);
    }
  }
}

/// One transient exact-target group reuses only original no-follow proofs.
/// Prefix facts serve only actual refusals; they never invent a child endpoint.
// Original targets, eligible prior proofs and cancellation share one acquisition group.
// ignore: cyclomatic-complexity, halstead-volume
Future<Map<String, InputObservation>> observeRequiredTargets(
  ObservedInputs inputs,
  Iterable<String> paths, {
  required bool Function() isCancelled,
}) async {
  final root = inputs.root;
  final targets = {
    for (final path in paths) p.joinAll([root, ...path.split('/')]),
  };
  if (targets.isEmpty) return const {};
  final routes = <String>{};
  for (final native in targets) {
    var prefix = native;
    while (prefix != root && p.isWithin(root, prefix)) {
      routes.add(prefix);
      prefix = p.dirname(prefix);
    }
  }
  final proofs = <String, InputObservation>{};
  for (final row in inputs._observations) {
    final route = _nativeSeparators(row.native);
    if (routes.contains(route) && _requiredRouteProof(row, root)) {
      proofs.putIfAbsent(route, () => row);
    }
  }
  for (final native in targets) {
    if (proofs.containsKey(native) || isCancelled()) continue;
    try {
      proofs[native] = await _observeRequiredTarget(
        inputs,
        native,
        proofs,
        isCancelled,
      );
    } on FileSystemException {
      // Unavailable routes remain unknown; independently completed facts stay.
    }
  }
  final result = <String, InputObservation>{};
  for (final path in paths) {
    final proof = proofs[p.joinAll([root, ...path.split('/')])];
    if (proof != null) result[path] = proof;
  }
  return result;
}

Future<InputObservation> _observeRequiredTarget(
  ObservedInputs inputs,
  String native,
  Map<String, InputObservation> proofs,
  bool Function() isCancelled,
) async {
  final root = inputs.root;
  if (isCancelled()) {
    throw FileSystemException('Required probe cancelled', native);
  }
  try {
    final sample = _sampleCorpusKind(native, root);
    final acquired = await observeCorpusInput(
      native,
      'structure-kind',
      root,
      sample.type,
    );
    inputs.add(acquired.observation);
    return acquired.observation;
  } on InvalidIntermediate catch (error) {
    final failed = error.path;
    if (failed == null) rethrow;
    final prefix =
        proofs[failed] ??
        await _observeRequiredTarget(inputs, failed, proofs, isCancelled);
    proofs[failed] = prefix;
    if (isCancelled()) {
      rethrow;
    }
    final refusal = observeCorpusRefusal(native, prefix, root);
    inputs.add(refusal);
    return refusal;
  }
}

// Rich source/inventory facts have the same original no-follow corpus admission.
// Ordinary alias-enabled analyzer and policy observations cannot substitute.
bool _requiredRouteProof(InputObservation row, String root) => switch (row) {
  NativeRouteRefusal() =>
    row.noFollowRoot == root && _requiredRouteProof(row.prefix, root),
  NativeKindWitness() => row.root == root,
  _ => row.corpusRoot == root,
};
