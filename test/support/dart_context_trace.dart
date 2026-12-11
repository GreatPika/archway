import 'dart:async';

import 'package:analyzer/dart/analysis/analysis_context.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

typedef _Event = ({
  String stage,
  String project,
  AnalysisContext context,
  String? file,
  Object? parsedContext,
});

/// Observe real analyzer objects without replacing any acquisition operation.
class DartContextTrace {
  final String root;
  final _events = <_Event>[];

  DartContextTrace(this.root);

  Future<T> observe<T>(Future<T> Function() check) => runZoned(
    check,
    zoneValues: {
      #archwayDartContextAdmission:
          (String stage, String project, Object context) {
            _events.add((
              stage: stage,
              project: project,
              context: context as AnalysisContext,
              file: null,
              parsedContext: null,
            ));
          },
      #archwayDartContextUse:
          (String project, String file, Object context, Object parsedContext) {
            _events.add((
              stage: 'collect',
              project: project,
              context: context as AnalysisContext,
              file: file,
              parsedContext: parsedContext,
            ));
          },
    },
  );

  /// Null denotes a rejected candidate. An empty list denotes a published
  /// context that contributes no dependency extraction.
  void expectContexts(Map<(String, String), List<String>?> expected) {
    final byContext = <(String, String), List<_Event>>{};
    for (final event in _events) {
      final relative = p.relative(
        event.context.contextRoot.root.path,
        from: root,
      );
      byContext.putIfAbsent((event.project, relative), () => []).add(event);
    }
    expect(byContext.keys, unorderedEquals(expected.keys));
    final lastAdmission = _events.lastIndexWhere((e) => e.stage != 'collect');
    expect(
      _events.take(lastAdmission + 1).map((e) => e.stage),
      isNot(contains('collect')),
    );
    for (final entry in expected.entries) {
      _expectContext(entry.key, byContext[entry.key]!, entry.value);
    }
  }

  void _expectContext(
    (String, String) key,
    List<_Event> events,
    List<String>? files,
  ) {
    expect(events.map((e) => e.stage), [
      'candidate',
      if (files != null) ...[
        'complete',
        'publish',
        for (final _ in files) 'collect',
      ],
    ], reason: '$key');
    if (files == null) return;
    expect(events.skip(3).map((e) => e.file), unorderedEquals(files));
    _expectOriginal(events);
  }

  void _expectOriginal(List<_Event> events) {
    final original = events.first.context;
    for (final event in events.skip(1)) {
      expect(
        event.context,
        same(original),
        reason: '${event.stage} ${event.file}',
      );
      if (event.stage == 'collect') {
        expect(
          event.parsedContext,
          same(original),
          reason: 'parsed ${event.file}',
        );
      }
    }
  }
}
