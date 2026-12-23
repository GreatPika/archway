import 'continuation.dart';

/// One operation namespace, sharing only reads not yet entered by the supplier.
/// The supplier retains key meanings and cancellation failure classification.
class PendingReads<K, T> {
  PendingReads({required this.onCancelled, this.schedule});

  final Never Function() onCancelled;
  final Future<T> Function(T Function(), int)? schedule;
  final _contexts = Map<Object, Map<(K, Object), Future<T>>>.identity();

  InspectionStep<T> acquire(
    ({Object context, K path, Object owner}) request,
    T Function() acquire,
    bool Function() cancelled, {
    int position = 0,
  }) {
    final (:context, :path, :owner) = request;
    final entries = _contexts.putIfAbsent(context, () => {});
    final key = (path, owner);
    final existing = entries[key];
    if (existing != null) return InspectionStep.pending(existing);
    // Membership precedes suspension and is removed before native entry/callback.
    T sealed() {
      if (entries.remove(key) == null) {
        throw StateError('Physical request was already sealed.');
      }
      if (entries.isEmpty) _contexts.remove(context);
      if (cancelled()) onCancelled();
      return acquire();
    }

    final pending = schedule?.call(sealed, position) ?? Future<T>(sealed);
    entries[key] = pending;
    return InspectionStep.pending(pending);
  }
}
