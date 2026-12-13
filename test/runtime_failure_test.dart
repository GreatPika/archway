import 'package:archway/src/inspection/dart_adapter.dart';

import 'support/json_values.dart';

import 'dart:async';
import 'dart:io';

import 'package:archway/src/inspection/inspection.dart';
import 'package:archway/src/plan/policy_definition.dart';
import 'package:test/test.dart';

import 'support/dart_fixture.dart' show dartFixture, dartPolicy, layeredPolicy;

// Per-scenario launcher and signal faults assert bounded cleanup and recovery
// or blocked relaunch after unconfirmed cleanup. Cancellation probes retain
// independent facts while checking the same invocation lifetime boundary.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index
void main() {
  test('delivered final cancellation suppresses reachability absence warnings and retains proof', () async {
    for (final positive in [true, false]) {
      final root = await dartFixture(
        main: positive ? "import '../core/private.dart';\n" : 'class Main {}\n',
        policy:
            '''${dartPolicy.replaceFirst('allows: []', 'allows: [core]').replaceFirst('owns: [lib/core/]\n    allows: []\n    public: []', 'owns: [lib/core/]\n    allows: []\n    public: [lib/core/private.dart]')}
forbidden_reachability:
  ban:
    from: [{path: lib/app/main.dart}]
    to: [{path: lib/core/private.dart}]
    ignore_edges: [{from: absent.dart, to: {path: missing.dart}}]
''',
      );
      final clean = await Inspection(adapter: dartAdapterBinding)
          .check(RepositorySelection(root.path));
      expect(clean.status, positive ? 'negative' : 'ok');
      expect(clean.payload['analysis_complete'], true);
      expect(clean.payload['warnings'], [
        {
          'code': 'REACHABILITY_EXCEPTION_UNUSED',
          'severity': 'warning',
          'message': 'Unused reachability exception for rule "ban": "absent.dart" → "missing.dart".',
          'rule_pointer': '/forbidden_reachability/ban/ignore_edges/0',
          'source_range': null,
          'project_id': null,
          'path': null,
          'recovery_hints': <String>[],
        },
      ]);
      expect(
        jsonObjects(clean.payload['violations']).map((row) => row['code']),
        positive ? ['REACHABILITY_FORBIDDEN'] : isEmpty,
      );
      final cancelled = Completer<void>();
      final late = await runZoned(
        () => Inspection(
          cancelled: cancelled.future,
          adapter: dartAdapterBinding,
        ).check(RepositorySelection(root.path)),
        zoneValues: {#archwayBeforeInputRecheck: () => cancelled.complete()},
      );
      expect(cancelled.isCompleted, true);
      expect(late.status, 'incomplete');
      expect(late.payload['analysis_complete'], false);
      expect(jsonObject(late.payload['input_identity'])['rechecked'], true);
      expect(late.payload['warnings'], isEmpty);
      expect(late.payload['violations'], clean.payload['violations']);
      expect(
        jsonObjects(late.payload['tool_errors']).map((row) => row['code']),
        ['INSPECTION_CANCELLED'],
      );
    }
  });
  test(
    'unconfirmed cleanup is explicit and blocks later runtime launches',
    () async {
      final root = await dartFixture(policy: _twoProjects);
      var launches = 0;
      final stuck = _ProcessFault();
      final watch = Stopwatch()..start();
      final report = await Inspection(
        startProcess:
            (
              executable,
              arguments, {
              required workingDirectory,
              required environment,
            }) async {
              launches++;

              scheduleMicrotask(
                () => stuck.errors.add(List.filled(256 * 1024 + 1, 0)),
              );
              return stuck;
            },
        adapter: dartAdapterBinding,
      ).check(RepositorySelection(root.path));
      expect(report.status, 'incomplete');
      expect(report.payload['analysis_complete'], false);
      expect(
        (report.payload['facts'] as Map<String, Object?>)['edges'],
        isEmpty,
      );
      expect(
        jsonObjects(report.payload['tool_errors']).map((e) => e['code']),
        contains('RUNTIME_CLEANUP_UNCONFIRMED'),
      );
      expect(
        launches,
        1,
        reason: 'one failed Dart preflight, no later launches',
      );
      expect(stuck.killed, true);
      expect(watch.elapsed, lessThan(const Duration(seconds: 5)));
    },
  );
  test('pre-completed cancellation remains an early load error across reused checks', () async {
    final root = await dartFixture();
    var launches = 0;
    final inspection = Inspection(
      cancelled: Future.value(),
      startProcess:
          (
            executable,
            arguments, {
            required workingDirectory,
            required environment,
          }) async {
            launches++;
            throw StateError('must not launch');
          },
      adapter: dartAdapterBinding,
    );
    for (var i = 0; i < 2; i++) {
      final report = await inspection.check(RepositorySelection(root.path));
      expect(report.status, 'error');
      expect(report.policyHash, isNull);
      expect(report.payload['policy_valid'], false);
      expect(report.payload['analysis_complete'], false);
      expect(report.adapterVersion, isNull);
      expect(report.analysisRuntimeVersion, isNull);
      expect(
        report.diagnostics.map((e) => e['code']),
        contains('POLICY_LOAD_CANCELLED'),
      );
    }
    expect(launches, 0);
  });

  test(
    'pre-completed cancellation cannot publish even an empty Plan',
    () async {
      final root = await dartFixture(
        policy: 'version: 2\nsubsystems: []\nprojects: []\nscope: []\nexclude: []\nnodes: []\n',
      );
      final report = await Inspection(
        cancelled: Future.value(),
        adapter: dartAdapterBinding,
      ).check(RepositorySelection(root.path));
      expect(report.status, 'error');
      expect(report.policyHash, isNull);
      expect(report.payload['analysis_complete'], false);
      expect(report.payload['policy_valid'], false);
      expect(report.adapterVersion, isNull);
      expect(report.analysisRuntimeVersion, isNull);
      expect(
        report.diagnostics.map((e) => e['code']),
        contains('POLICY_LOAD_CANCELLED'),
      );
    },
  );

  test('post-Plan cancellation retains independently acquired facts and violations', () async {
    final root = await dartFixture(policy: layeredPolicy);
    await File('${root.path}/lib/core/private.dart')
        .writeAsString("import '../app/main.dart';\n");
    final cancelled = Completer<void>();
    final report = await runZoned(
      () => Inspection(
        cancelled: cancelled.future,
        adapter: dartAdapterBinding,
      ).check(RepositorySelection(root.path)),
      zoneValues: {#archwayBeforeInputRecheck: () => cancelled.complete()},
    );
    expect(report.status, 'incomplete');
    expect(
      jsonObjects(report.payload['violations'])
          .where((row) => row['code'] == 'MODULE_DEPENDENCY_CYCLE')
          .map((row) => row['message']),
      [
        'Module dependency cycle: app → core → app. Edges: "lib/app/main.dart":1:1-1:31; "lib/core/private.dart":1:1-1:27.',
      ],
    );
    expect(report.adapterVersion, '0.1.0');
    expect(report.analysisRuntimeVersion, Platform.version.split(' ').first);
    expect(report.payload['policy_valid'], true);
    expect(report.payload['analysis_complete'], false);
    expect(
      (report.payload['facts'] as Map<String, Object?>)['edges'],
      hasLength(2),
    );
    expect(
      jsonObjects(report.payload['violations']).map((e) => e['code']),
      contains('LAYER_DEPENDENCY_NOT_ALLOWED'),
    );
    expect(
      jsonObjects(report.payload['violations']).singleWhere(
        (row) => row['code'] == 'LAYER_DEPENDENCY_NOT_ALLOWED',
      )['rule_pointer'],
      '/subsystems/1/layers',
    );
    expect(
      jsonObjects(report.payload['tool_errors']).map((e) => e['code']),
      contains('INSPECTION_CANCELLED'),
    );
  });

  for (final fault in [
    'stdout',
    'stderr',
    'stdin',
    'stdin async',
    'kill throws',
  ]) {
    test(
      '$fault preflight failure is bounded, reaped, and a later check can recover',
      () async {
        final root = await dartFixture(policy: _twoProjects);
        var launches = 0;
        final failed = _ProcessFault()
          ..throwOnKill = fault == 'kill throws'
          ..brokenInput = switch (fault) {
            'stdin' => _FailingSink(),
            'stdin async' => _AsyncFailingSink(),
            _ => null,
          };
        final inspection = Inspection(
          startProcess:
              (
                executable,
                arguments, {
                required workingDirectory,
                required environment,
              }) async {
                launches++;
                if (launches > 1) {
                  return Process.start(
                    executable,
                    arguments,
                    workingDirectory: workingDirectory,
                    environment: environment,
                    includeParentEnvironment: false,
                  );
                }
                Timer(const Duration(milliseconds: 10), () {
                  (fault == 'stdout' ? failed.output : failed.errors).addError(
                    const FileSystemException('injected pipe read failure'),
                  );
                  Timer(
                    const Duration(milliseconds: 50),
                    () => failed.exited.complete(0),
                  );
                });
                return failed;
              },
          adapter: dartAdapterBinding,
        );
        final report = await inspection.check(RepositorySelection(root.path));
        expect(report.status, 'incomplete');
        expect(launches, 1);
        expect(failed.killed, true);
        if (fault == 'stdin' || fault == 'stdin async') {
          expect(
            jsonObjects(report.payload['tool_errors']).map((e) => e['message']),
            contains(
              contains(
                fault == 'stdin'
                    ? 'Runtime stdin write failed (StateError).'
                    : 'Runtime stdin close failed (StateError).',
              ),
            ),
          );
        }
        expect(
          jsonObjects(report.payload['tool_errors']).map((e) => e['code']),
          isNot(contains('RUNTIME_CLEANUP_UNCONFIRMED')),
        );
        final recoveryRoot = await dartFixture();
        final recovered = await inspection.check(
          RepositorySelection(recoveryRoot.path),
        );
        expect(launches, 2);
        expect(recovered.status, 'negative');
        expect(recovered.payload['analysis_complete'], true);
      },
    );
  }

  test(
    'confirmed preflight exit is distinguished from stalled stdin disposal',
    () async {
      final root = await dartFixture(policy: _twoProjects);
      final failed = _ProcessFault()..brokenInput = _HangingCloseSink();
      var launches = 0;
      final report = await Inspection(
        startProcess:
            (
              executable,
              arguments, {
              required workingDirectory,
              required environment,
            }) async {
              launches++;

              Timer(
                const Duration(milliseconds: 10),
                () => failed.exited.complete(9),
              );
              return failed;
            },
        adapter: dartAdapterBinding,
      ).check(RepositorySelection(root.path));
      expect(report.status, 'incomplete');
      expect(launches, 1);
      expect(
        jsonObjects(report.payload['tool_errors']).map((e) => e['code']),
        isNot(contains('RUNTIME_CLEANUP_UNCONFIRMED')),
      );
    },
  );

  test(
    'a synchronous Dart spawn rejection allows a later check to recover',
    () async {
      final root = await dartFixture();
      var launches = 0;
      final inspection = Inspection(
        startProcess:
            (
              executable,
              arguments, {
              required workingDirectory,
              required environment,
            }) {
              launches++;
              if (launches == 1) {
                throw const ProcessException(
                  'dart',
                  [],
                  'injected startup failure',
                );
              }
              return Process.start(
                executable,
                arguments,
                workingDirectory: workingDirectory,
                environment: environment,
                includeParentEnvironment: false,
              );
            },
        adapter: dartAdapterBinding,
      );
      final failed = await inspection.check(RepositorySelection(root.path));
      expect(failed.status, 'incomplete');
      expect(failed.adapterVersion, '0.1.0');
      expect(failed.analysisRuntimeVersion, isNull);
      expect(
        (failed.payload['facts'] as Map<String, Object?>)['edges'],
        isEmpty,
      );
      expect(
        jsonObjects(failed.payload['tool_errors']).map((e) => e['code']),
        isNot(contains('RUNTIME_CLEANUP_UNCONFIRMED')),
      );
      final recovered = await inspection.check(RepositorySelection(root.path));
      expect(launches, 2);
      expect(recovered.status, 'negative');
      expect(recovered.adapterVersion, '0.1.0');
      expect(
        recovered.analysisRuntimeVersion,
        Platform.version.split(' ').first,
      );
      expect(
        (recovered.payload['facts'] as Map<String, Object?>)['edges'],
        hasLength(1),
      );
    },
  );

  test('an unreaped preflight leaves all Dart projects incomplete without relaunch', () async {
    final root = await dartFixture(policy: _twoProjects);
    final failed = _ProcessFault();
    var launches = 0;
    final report = await Inspection(
      startProcess:
          (
            executable,
            arguments, {
            required workingDirectory,
            required environment,
          }) async {
            launches++;
            scheduleMicrotask(() => failed.errors.add(List.filled(65537, 0)));
            return failed;
          },
      adapter: dartAdapterBinding,
    ).check(RepositorySelection(root.path));
    expect(report.status, 'incomplete');
    expect(launches, 1);
    expect(report.adapterVersion, '0.1.0');
    expect(report.analysisRuntimeVersion, isNull);
    expect(
      jsonObjects(report.payload['tool_errors']).map((e) => e['code']),
      contains('RUNTIME_CLEANUP_UNCONFIRMED'),
    );
  });

  test(
    'a cancelled pending spawn is bounded and late arrival is killed',
    () async {
      final root = await dartFixture(policy: _twoProjects);
      final cancelled = Completer<void>();
      final pending = Completer<Process>();
      final late = _ProcessFault();
      var launches = 0;
      final watch = Stopwatch()..start();
      final report = await Inspection(
        cancelled: cancelled.future,
        startProcess:
            (
              executable,
              arguments, {
              required workingDirectory,
              required environment,
            }) {
              launches++;
              scheduleMicrotask(cancelled.complete);
              return pending.future;
            },
        adapter: dartAdapterBinding,
      ).check(RepositorySelection(root.path));
      expect(report.status, 'incomplete');
      expect(watch.elapsed, lessThan(const Duration(seconds: 5)));
      expect(launches, 1);
      expect(
        jsonObjects(report.payload['tool_errors']).map((e) => e['code']),
        contains('RUNTIME_CLEANUP_UNCONFIRMED'),
      );
      pending.complete(late);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(late.killCount, 1);
      late.exited.complete(0);
    },
  );
}

const _twoProjects = '''version: 2
subsystems: []
projects:
  - {id: first, adapter: dart, package_roots: [./]}
  - {id: second, adapter: dart, package_roots: [./]}
scope: [lib/]
exclude: []
nodes:
  - {id: app, responsibility: App, owns: [lib/app/], allows: [], public: []}
  - {id: core, responsibility: Core, owns: [lib/core/], allows: [], public: []}
''';

// A never-reaped process cannot be induced reliably with real SIGKILL on Linux.
// Inject only the OS boundary; assertions remain at Inspection.check.
class _ProcessFault implements Process {
  // Stdout may deliberately never reach EOF; Inspection must bound its drain.
  // ignore: close_sinks
  final output = StreamController<List<int>>();
  // Stderr shares the injected process lifetime, including deliberately missing EOF.
  // ignore: close_sinks
  final errors = StreamController<List<int>>();
  // This controller backs stdin; the runner owns its tested shutdown attempt.
  // ignore: close_sinks
  final input = StreamController<List<int>>();
  final exited = Completer<int>();
  // Exposed stdin must be closed by the runner, not pre-closed by its fault fake.
  // ignore: close_sinks
  late final IOSink sink = IOSink(input.sink);
  // Injected stdin preserves the close-failure or close-stall being measured.
  // ignore: close_sinks
  IOSink? brokenInput;
  bool killed = false;
  bool throwOnKill = false;
  int killCount = 0;
  _ProcessFault() {
    // Consume stdin without producing output; shutdown remains runner-owned.
    // ignore: no-empty-block
    input.stream.listen((_) {});
  }
  @override
  Stream<List<int>> get stdout => output.stream;
  @override
  Stream<List<int>> get stderr => errors.stream;
  @override
  IOSink get stdin => brokenInput ?? sink;
  @override
  Future<int> get exitCode => exited.future;
  @override
  int get pid => 12345;
  @override
  bool kill([ProcessSignal signal = ProcessSignal.sigterm]) {
    killed = true;
    killCount++;
    if (throwOnKill) throw StateError('kill refused');
    return false;
  }
}

class _FailingSink implements IOSink {
  @override
  void add(List<int> data) => throw StateError('injected stdin failure');
  @override
  Future<void> close() => Future<void>.value();
  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _HangingCloseSink extends _FailingSink {
  final closed = Completer<void>();
  @override
  // Accept writes so this fake isolates stalled stdin closure from write failure.
  // ignore: no-empty-block
  void add(List<int> data) {}
  @override
  Future<void> close() => closed.future;
}

class _AsyncFailingSink extends _FailingSink {
  @override
  // Accept writes so this fake isolates the close failure, rather than write failure.
  // ignore: no-empty-block
  void add(List<int> data) {}
  @override
  Future<void> close() =>
      Future.error(StateError('injected asynchronous stdin failure'));
}
