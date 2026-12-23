import 'package:archway/src/core/assessment/input_observation.dart';
import 'package:archway/src/observations/observation_recording.dart';
import 'package:archway/src/observations/preparation.dart';
import 'package:test/test.dart';

// Keep the paired first-capture transaction, its original failure stack and real
// journal assertions together; splitting setup would only add scenario plumbing.
// ignore: halstead-volume
void main() {
  for (final failed in [false, true]) {
    test(
      'first ${failed ? 'failed' : 'successful'} preparation keeps originals without replaying them',
      () async {
        final preparation = ObservationPreparation();
        final first = _RecordingSpy();
        final original = _originalInput();
        // Preparation must capture actual use even if the journal already owns it.
        first.retain(original);
        first.received.clear();
        final error = StateError('preparation failed');
        final stack = StackTrace.fromString('original preparation stack');
        var preparations = 0;
        await _settle(
          preparation.prepare(first, 'first', () async {
            preparations++;
            first.retain(original);
            await Future<void>.value();
            if (failed) Error.throwWithStackTrace(error, stack);
          }),
          failed,
          error,
          stack,
        );
        expect(first.observations, [same(original)]);
        expect(first.capturing, isFalse);
        expect(first.received, [same(original)]);

        expect(preparations, 1);
        await _checkCachedReplay(preparation, first, failed, (error, stack));
        await _checkFreshPreparation(preparation);
      },
    );
  }
}

InputObservation _originalInput() => InputObservation(
  '/sdk/version',
  'file',
  'file:///sdk/version',
  'file:///sdk-real/version',
  'version-digest',
  'config',
  'first',
  [
    {'observed_uri': 'file:///sdk', 'canonical_uri': 'file:///sdk-real'},
  ],
);

// Immediate replay, stored-failure delivery and release inspect the same live
// journals; preserve their sequence instead of passing that context through wrappers.
// ignore: halstead-volume
Future<void> _checkCachedReplay(
  ObservationPreparation preparation,
  _RecordingSpy first,
  bool failed,
  (Object, StackTrace) failure,
) async {
  final original = first.observations.single;
  final (error, stack) = failure;
  final later = _RecordingSpy();
  final unrelated = InputObservation(
    '/other',
    'absent',
    'file:///other',
    'file:///other',
    null,
    'config',
    'later',
  );
  later.retain(unrelated);
  later.received.clear();
  final replay = preparation.prepare(later, 'later', () async {
    fail('A cached outcome must not repeat preparation.');
  });
  // Cached delivery records evidence before returning its future.
  expect(later.observations, hasLength(2));
  expect(later.observations.first, same(unrelated));
  final projected = later.observations.last;
  expect(projected, isNot(same(original)));
  _expectReplayedEvidence(projected, original);
  expect(later.received, [same(projected)]);
  await _settle(replay, failed, error, stack);

  preparation.release();
  expect(first.observations, [same(original)]);
  expect(later.observations, [same(unrelated), same(projected)]);
}

void _expectReplayedEvidence(
  InputObservation projected,
  InputObservation original,
) {
  expect(projected.native, '/sdk/version');
  expect(projected.kind, 'file');
  expect(projected.observed, 'file:///sdk/version');
  expect(projected.canonical, 'file:///sdk-real/version');
  expect(projected.hash, 'version-digest');
  expect(projected.role, 'config');
  expect(projected.project, 'later');
  expect(projected.symlinkHops, original.symlinkHops);
}

Future<void> _checkFreshPreparation(ObservationPreparation preparation) async {
  var prepared = false;
  final fresh = _RecordingSpy();
  final replacement = InputObservation(
    '/new',
    'file',
    'file:///new',
    'file:///new',
    'new-digest',
    'config',
    'fresh',
  );
  await preparation.prepare(fresh, 'fresh', () async {
    prepared = true;
    fresh.retain(replacement);
  });
  expect(prepared, isTrue);
  expect(fresh.observations, [same(replacement)]);
  expect(fresh.received, [same(replacement)]);
}

Future<void> _settle(
  Future<void> future,
  bool failed,
  Object error,
  StackTrace stack,
) async {
  Object? caught;
  StackTrace? caughtStack;
  try {
    await future;
  } on Object catch (failure, trace) {
    caught = failure;
    caughtStack = trace;
  }
  expect(caught, failed ? same(error) : isNull);
  if (failed) expect(caughtStack?.toString(), stack.toString());
}

// Observe calls while preserving real capture, journal admission and replay.
class _RecordingSpy extends ObservationRecording {
  final received = <InputObservation>[];

  @override
  void retain(InputObservation item, {bool allowShortcut = true}) {
    super.retain(item, allowShortcut: allowShortcut);
    received.add(item);
  }
}
