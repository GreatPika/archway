import 'dart:io';
import 'dart:typed_data';

import '../core/assessment/input_observation.dart';
import 'observations.dart';

/// Equality derivations over fresh inputs; never a source of filesystem answers.
class ExtractionDerivations {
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

  final ordinaryFiles = ObservationFileDigests(
    entryLimit: 64,
    byteLimit: 4 * 1024 * 1024,
  );
  final manifestFiles = ObservationFileDigests(
    entryLimit: 32,
    byteLimit: 128 * 1024,
  );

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

class ObservationFileDigests {
  final int entryLimit;
  final int byteLimit;
  ObservationFileDigests({required this.entryLimit, required this.byteLimit});

  // Retain only private byte copies. Each hit must match the entire new read.
  final _fileDigests = <String, ({Uint8List bytes, String hash})>{};
  int _fileBytes = 0;

  String hash(String native, Uint8List current) {
    if (current.length > byteLimit || entryLimit < 1) {
      return observationFileHash(current);
    }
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
