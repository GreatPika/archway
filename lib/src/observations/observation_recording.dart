import '../core/assessment/input_observation.dart';
import 'extraction_derivations.dart';

/// One supplier journal with phase-local capture and exclusive derivations.
class ObservationRecording {
  final observations = <InputObservation>[];
  final _seen = <String>{};
  Map<String, InputObservation>? _capture;
  ExtractionDerivations? _derivations;

  ExtractionDerivations? get derivations => _derivations;
  bool get capturing => _capture != null;

  Future<void> withExtraction(Future<void> Function() action) async {
    if (_derivations != null) throw StateError('Extraction is already active.');
    _derivations = ExtractionDerivations();
    try {
      await action();
    } finally {
      _derivations = null;
    }
  }

  void beginCapture() {
    if (_capture != null) {
      throw StateError('An input capture is already active.');
    }
    _capture = {};
  }

  List<InputObservation> endCapture() {
    final captured = _capture;
    if (captured == null) throw StateError('No input capture is active.');
    _capture = null;
    return List.unmodifiable(captured.values);
  }

  /// Capture use before journal deduplication, including already admitted facts.
  void retain(InputObservation item, {bool allowShortcut = true}) {
    final derivations = _capture == null && allowShortcut ? _derivations : null;
    if (derivations?.contains(item) ?? false) return;
    final key = '${item.observed}|${item.identity}';
    _capture?[key] = item;
    if (_seen.add(key)) {
      observations.add(item);
      // A rejected journal key cannot authorize a future ordinary shortcut.
      derivations?.retain(item);
    }
  }

  /// Replay retains original routes and hops without acquiring them again.
  void replay(Iterable<InputObservation> inputs, String project) {
    for (final item in inputs) {
      retain(item.forProject(project));
    }
  }
}
