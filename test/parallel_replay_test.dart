import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:archway/src/core/assessment/input_observation.dart';
import 'package:archway/src/observations/observations.dart';
import 'package:archway/src/observations/observed_inputs.dart';
import 'package:test/test.dart';

void main() {
  test('large replay retains ordered failures and later changes', () async {
    final (:inputs, :failures, file: last) = await _orderedReplay();
    expect(inputs.rechecked, isFalse);
    expect(
      failures.values.map(
        (detail) => Uri.parse(detail.resource).pathSegments.last,
      ),
      ['row7', 'row8', 'row509'],
    );
    expect(inputs.changed, contains(last.uri.toString()));
  });

  test(
    'failed worker delivery cannot hide changes in the same group',
    () async {
      final (:inputs, :failures, :file) = await _failedDelivery();
      expect(inputs.changed, contains(file.uri.toString()));
      expect(inputs.rechecked, isFalse);
      expect(failures.values.single.operation, 'deliver input recheck');
    },
    skip: Platform.numberOfProcessors < 2
        ? 'Requires parallel execution.'
        : false,
  );
}

Future<Directory> _temporary() async {
  final temp = await Directory.systemTemp.createTemp('archway-replay-');
  addTearDown(() => temp.delete(recursive: true));
  return Directory(await temp.resolveSymbolicLinks());
}

class _LocalObservation extends InputObservation {
  final ReceivePort port;
  _LocalObservation(InputObservation row, this.port)
    : super(
        row.native,
        row.kind,
        row.observed,
        row.canonical,
        row.hash,
        row.role,
      );
}

Future<ObservedInputs> _brokenLedger(Directory root) async {
  final inputs = ObservedInputs(root.path);
  final file = File('${root.path}/stable')..writeAsStringSync('stable');
  final stable = await observeInput(file.path, 'config');
  final missing = <Directory>[];
  for (var i = 0; i < 520; i++) {
    if (i != 7 && i != 8 && i != 509) {
      inputs.add(stable);
      continue;
    }
    final parent = Directory('${root.path}/row$i')..createSync();
    final item = File('${parent.path}/config')..writeAsStringSync('ok');
    inputs.add(await observeInput(item.path, 'config'));
    missing.add(parent);
  }
  for (final parent in missing) {
    await parent.rename('${parent.path}-saved');
  }
  return inputs;
}

Future<ObservedInputs> _localLedger(
  Directory root,
  InputObservation observation,
) async {
  final port = ReceivePort();
  addTearDown(port.close);
  final inputs = ObservedInputs(root.path)
    ..add(_LocalObservation(observation, port));
  final stable = File('${root.path}/stable')..writeAsStringSync('stable');
  final unchanged = await observeInput(stable.path, 'config');
  for (var i = 0; i < 520; i++) {
    inputs.add(unchanged);
  }
  return inputs;
}

Future<({ObservedInputs inputs, InputReplayFailures failures, File file})>
_orderedReplay() async {
  final root = await _temporary();
  final inputs = await _brokenLedger(root);
  final last = File('${root.path}/last')..writeAsStringSync('before');
  inputs.add(await observeInput(last.path, 'config'));
  await last.writeAsString('after!');
  final failures = InputReplayFailures();
  await Zone.root.run(() => inputs.recheck(failures: failures));
  return (inputs: inputs, failures: failures, file: last);
}

Future<({ObservedInputs inputs, InputReplayFailures failures, File file})>
_failedDelivery() async {
  final root = await _temporary();
  final file = File('${root.path}/file')..writeAsStringSync('before');
  final observation = await observeInput(file.path, 'config');
  final inputs = await _localLedger(root, observation);
  await file.writeAsString('after!');
  final failures = InputReplayFailures();
  await Zone.root.run(() => inputs.recheck(failures: failures));
  return (inputs: inputs, failures: failures, file: file);
}
