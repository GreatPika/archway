import 'dart:collection';

/// Issued work clears [settlement] after retaining its outcome in the entry.
abstract interface class FileWindowEntry {
  Future<void>? get settlement;
}

/// Admission-ordered publication, bounded by the supplier's chosen capacity.
class OrderedFileWindow<T extends FileWindowEntry> {
  final _pending = ListQueue<T>();
  final int _capacity;
  final void Function(T) _publish;

  OrderedFileWindow({required this._capacity, required this._publish});

  bool get isFull => _pending.length == _capacity;

  /// Admit synchronously; drain at capacity before parsing another file.
  void add(T entry) => _pending.addLast(entry);

  /// Refill releases the ready prefix; barriers and exits release all entries.
  Future<void> drain({bool allowRefill = false}) async {
    if (_pending.isEmpty) return;
    do {
      final settlement = _pending.first.settlement;
      if (settlement != null) await settlement;
      _publish(_pending.removeFirst());
    } while (_pending.isNotEmpty &&
        (!allowRefill || _pending.first.settlement == null));
    await Future<void>.delayed(Duration.zero);
  }
}
