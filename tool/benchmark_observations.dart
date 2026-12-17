import 'dart:io';

import 'package:archway/src/core/assessment/input_observation.dart';
import 'package:archway/src/observations/observed_inputs.dart';

// Isolates add cost for unrelated inputs; construction and output are untimed.
// Usage: dart run tool/benchmark_observations.dart [1000,2000,4000,8000] [5] [2]
// The last two arguments select measured repeats and warmup runs per size.
// Arguments, per-size sampling and cross-size reporting have separate owners.
void main(List<String> arguments) {
  if (arguments.contains('--help')) {
    stdout.writeln(
      'Usage: dart run tool/benchmark_observations.dart '
      '[comma-separated sizes] [repeats=5] [warmups=2]',
    );
    return;
  }
  final (:sizes, :repeats, :warmups) = _parseArguments(arguments);

  final root = Directory.fromUri(
    Directory.systemTemp.uri.resolve('archway-observation-benchmark/'),
  );
  stdout.writeln(
    'Dart ${Platform.version.split(' ').first}; unrelated inputs; '
    '$repeats repeats; $warmups warmups per size',
  );
  stdout.writeln('N\tmedian_add_us\tratio');
  _reportMedians(root, sizes, repeats, warmups);
}

({List<int> sizes, int repeats, int warmups}) _parseArguments(
  List<String> arguments,
) {
  final sizes = (arguments.isEmpty ? '1000,2000,4000,8000' : arguments[0])
      .split(',')
      .map(int.parse)
      .toList();
  final repeats = arguments.length > 1 ? int.parse(arguments[1]) : 5;
  final warmups = arguments.length > 2 ? int.parse(arguments[2]) : 2;
  if (arguments.length > 3 ||
      sizes.any((size) => size <= 0) ||
      repeats <= 0 ||
      warmups < 0) {
    throw ArgumentError('Sizes/repeats must be positive; warmups nonnegative.');
  }
  return (sizes: sizes, repeats: repeats, warmups: warmups);
}

void _reportMedians(Directory root, List<int> sizes, int repeats, int warmups) {
  int? previous;
  for (final size in sizes) {
    final median = _sampleMedian(root, size, repeats, warmups);
    final ratio = previous == null
        ? '-'
        : (median / previous).toStringAsFixed(2);
    stdout.writeln('$size\t$median\t$ratio');
    previous = median;
  }
}

// One reused observation set binds warmup exclusion, validated samples and their
// median. Construction and correctness checks stay outside the original add timer.
// ignore: halstead-volume
int _sampleMedian(Directory root, int size, int repeats, int warmups) {
  final observations = List.generate(size, (index) {
    final native = '${root.path}${Platform.pathSeparator}$index.dart';
    final uri = File(native).uri.toString();
    return InputObservation(
      native,
      'file',
      uri,
      uri,
      'hash-$index',
      'source',
      'app',
    );
  });
  final samples = <int>[];
  for (var run = 0; run < warmups + repeats; run++) {
    final inputs = ObservedInputs(root.path);
    final watch = Stopwatch()..start();
    for (final item in observations) {
      inputs.add(item);
    }
    watch.stop();
    final output = inputs.toJson();
    if (inputs.changed.isNotEmpty ||
        inputs.conflictedProjects.isNotEmpty ||
        (output['inputs'] as List).length != size ||
        (output['aliases'] as List).isNotEmpty) {
      throw StateError('Unexpected observation result for N=$size.');
    }
    if (run >= warmups) samples.add(watch.elapsedMicroseconds);
  }
  samples.sort();
  return samples[samples.length ~/ 2];
}
