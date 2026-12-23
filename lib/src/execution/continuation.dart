/// Work continues inline until a pending result requires suspension.
/// This carries no completed lookup state and never schedules work.
class InspectionStep<T> {
  final T? _value;
  final Future<T>? pending;
  InspectionStep.value(T value) : _value = value, pending = null;
  InspectionStep.pending(Future<T> future) : pending = future, _value = null;

  T get immediate {
    if (pending != null) throw StateError('Work is pending.');
    return _value as T;
  }

  InspectionStep<R> then<R>(InspectionStep<R> Function(T) next) {
    final future = pending;
    if (future == null) return next(immediate);
    return InspectionStep.pending(
      future.then<R>((value) {
        final result = next(value);
        final waiting = result.pending;
        if (waiting != null) return waiting;
        return result.immediate;
      }),
    );
  }

  InspectionStep<R> map<R>(R Function(T) next) {
    final future = pending;
    return future == null
        ? InspectionStep.value(next(immediate))
        : InspectionStep.pending(future.then<R>(next));
  }

  /// Advance iteratively while results are immediate; resume after pending work.
  static InspectionStep<R> fold<E, R>(
    Iterable<E> inputs,
    R initial,
    InspectionStep<R> Function(R, E) next, {
    bool Function(R)? done,
  }) {
    final iterator = inputs.iterator;
    var value = initial;
    InspectionStep<R> advance() {
      while (!(done?.call(value) ?? false) && iterator.moveNext()) {
        final result = next(value, iterator.current);
        final future = result.pending;
        if (future != null) {
          return InspectionStep.pending(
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
      return InspectionStep.value(value);
    }

    return advance();
  }

  static InspectionStep<R> guarded<R>(
    InspectionStep<R> Function() acquire,
    R Function(Object, StackTrace) failure, [
    void Function()? release,
  ]) {
    final InspectionStep<R> result;
    try {
      result = acquire();
    } on Object catch (error, stack) {
      try {
        return InspectionStep.value(failure(error, stack));
      } finally {
        release?.call();
      }
    }
    final future = result.pending;
    if (future != null) {
      return InspectionStep.pending(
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
