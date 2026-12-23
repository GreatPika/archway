import '../core/assessment/input_observation.dart';
import 'observation_recording.dart';

/// One used invocation binding's preparation, including partial failed inputs.
class ObservationPreparation {
  bool _prepared = false;
  List<InputObservation> _inputs = const [];
  ({Object error, StackTrace stack})? _failure;

  Future<void> prepare(
    ObservationRecording recording,
    String project,
    Future<void> Function() action,
  ) async {
    if (_prepared) {
      _replay(recording, project);
      return;
    }
    _prepared = true;
    recording.beginCapture();
    try {
      await action();
    } on Object catch (error, stack) {
      _failure = (error: error, stack: stack);
    } finally {
      _inputs = recording.endCapture();
    }
    _replay(recording, project);
  }

  void _replay(ObservationRecording recording, String project) {
    recording.replay(_inputs, project);
    final failure = _failure;
    if (failure != null) {
      Error.throwWithStackTrace(failure.error, failure.stack);
    }
  }

  /// Called after issued preparation settles; release performs no replay or I/O.
  void release() {
    _prepared = false;
    _inputs = const [];
    _failure = null;
  }
}
