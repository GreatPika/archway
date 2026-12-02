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
  try {
    PhysicalPaths.trace(old.native);
    return false;
  } on InvalidIntermediate catch (error) {
    return error.path == old.prefix.native &&
        (refusedNativeKind(error.kind) ?? observationKind(error.kind)) ==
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
  final path = native.replaceAll('/', r'\');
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

// Keep ordinary observations (including final recheck) independent of corpus
// admission. A checked inventory exists only for this individual acquisition.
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
) => _acquireInput(
  native,
  role,
  null,
  corpusRoot: root,
  admittedType: admittedType,
);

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
}) async {
  native = absoluteObservationPath(native);
  void admitHop(String link) {
    if (corpusRoot != null && p.isWithin(corpusRoot, link)) {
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
      final fresh = PhysicalPaths.trace(native, onLink: admitHop);
      if (fresh.path != route.path ||
          jsonEncode(fresh.hops) != jsonEncode(route.hops)) {
        throw FileSystemException(
          'Physical route changed during canonicalization',
          native,
        );
      }
    }
    if (kind == 'file') {
      bytes = await File(native).readAsBytes();
    } else {
      final inventory = await _directoryInventory(
        native,
        retainEntries: corpusRoot != null,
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
    ),
    entries: entries,
  );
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
  final _observed = <String, _ObservationBucket>{};
  final _canonical = <String, _ObservationBucket>{};
  final _hops = <String?, _ObservationBucket>{};
  final changed = <String>{};
  final conflictedProjects = <String>{};
  bool rechecked = false;
  ObservedInputs(this.root);

  void add(InputObservation item) {
    final identity = item.identity;
    _observed
        .putIfAbsent(item.observed, () => _ObservationBucket(identity, item))
        .add(identity, item, _markConflicted);
    final canonical = item.canonical;
    if (canonical != null) {
      final contentIdentity = item.contentIdentity;
      _canonical
          .putIfAbsent(
            canonical,
            () => _ObservationBucket(contentIdentity, item),
          )
          .add(contentIdentity, item, _markConflicted);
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
  // ignore: cyclomatic-complexity, halstead-volume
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
        } else if (old is NativeKindRefusal) {
          if (!nativeRefusalUnchanged(old)) _markChanged(old);
        } else {
          final fresh = await observeInput(old.native, old.role);
          if (fresh.identity != old.identity) _markChanged(old);
        }
      } on Object catch (error) {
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
  // ignore: halstead-volume
  Map<String, Object?> toJson() {
    final baselines = <String, Map<String, Object?>>{};
    final aliases = <String, Map<String, Object?>>{};
    for (final item in _observations) {
      // An unresolved full route has neither a public endpoint nor an alias.
      if (item is NativeRouteRefusal) continue;
      final loc = location(item.canonical ?? item.observed);
      final kind = item.kind == 'directory' ? 'inventory' : item.role;
      // Refusal has no content input row; its truthful native alias remains public.
      if (item is! NativeKindRefusal) {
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

class _ObservationBucket {
  final String? _signature;
  // Index the original baseline row, never a second stored location.
  final InputObservation first;
  List<InputObservation>? _suppliers = [];

  _ObservationBucket(this._signature, this.first);

  void add(
    String? signature,
    InputObservation item,
    void Function(InputObservation) markConflicted,
  ) {
    final suppliers = _suppliers;
    if (suppliers == null) {
      markConflicted(item);
    } else if (signature == _signature) {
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
