import 'continuation.dart';

/// Settle bounded, ordered work before delivering its callbacks in source order.
/// The supplier controls lazy input access, admission limits and cancellation.
class OrderedOperandBatch<T> {
  final Iterator<T> _operands;
  final int _limit;
  final bool Function() _cancelled;
  final bool Function(Object) _isCancellation;
  final InspectionStep<void Function()> Function(T) _acquire;
  bool done = false;

  OrderedOperandBatch({
    required this._operands,
    required this._limit,
    required this._cancelled,
    required this._isCancellation,
    required this._acquire,
  });

  /// Stop on synchronous issuance failure, but first settle and deliver prior work.
  // Issuance and final delivery share a failure boundary: a prior callback
  // failure must take precedence over a synchronous issuance failure.
  // ignore: cyclomatic-complexity
  Future<bool> run() async {
    final results = <Future<void Function()?>>[];
    var complete = true;
    try {
      while (results.length < _limit && !_cancelled()) {
        if (!_operands.moveNext()) {
          done = true;
          break;
        }
        if (_cancelled()) break;
        results.add(_settle(_acquire(_operands.current)));
      }
    } on Object catch (error) {
      if (!_isCancellation(error)) rethrow;
      complete = false;
    } finally {
      for (final publish in await Future.wait(results)) {
        if (publish == null) {
          complete = false;
        } else {
          publish();
        }
      }
    }
    return complete && (done || !_cancelled());
  }

  Future<void Function()?> _settle(InspectionStep<void Function()> step) async {
    try {
      final pending = step.pending;
      return pending == null ? step.immediate : await pending;
    } on Object catch (error, stack) {
      if (_isCancellation(error)) return null;
      return () => Error.throwWithStackTrace(error, stack);
    }
  }
}
