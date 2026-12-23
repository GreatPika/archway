import 'dart:async';

/// Dispatches one project-local read per timer turn in its issuing zone.
class RankedReads<T> {
  static const _maxPriorityWait = 64;
  final _ready = <({int position, int enqueuedAt, void Function() run})>[];
  int _turn = 0;
  bool _active = false;

  Future<T> schedule(T Function() read, int position) {
    final zone = Zone.current;
    final result = Completer<T>();
    _ready.add((
      position: position,
      enqueuedAt: _turn,
      run: () {
        zone.run(() {
          try {
            result.complete(read());
          } on Object catch (error, stack) {
            result.completeError(error, stack);
          }
        });
      },
    ));
    if (!_active) {
      _active = true;
      Timer.run(_dispatch);
    }
    return result.future;
  }

  void _dispatch() {
    var next = 0;
    if (_turn - _ready.first.enqueuedAt < _maxPriorityWait) {
      for (var i = 1; i < _ready.length; i++) {
        if (_ready[i].position < _ready[next].position) next = i;
      }
    }
    _turn++;
    _ready.removeAt(next).run();
    if (_ready.isEmpty) {
      _active = false;
    } else {
      Timer.run(_dispatch);
    }
  }
}
