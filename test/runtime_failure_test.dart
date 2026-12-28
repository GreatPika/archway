// Typed binding composition requires its direct owning import beside native/test boundaries.
// ignore_for_file: number-of-imports

import 'package:archway/src/inspection/inspection_adapter_binding.dart';
import 'package:archway/src/adapters/dart/dart_adapter.dart';

import 'support/json_values.dart';
import 'dart_check_process_smoke.dart' show compileTripwire;

import 'dart:async';
import 'dart:io';

import 'package:archway/src/inspection/inspection.dart';
import 'package:archway/src/runtime/runtime_process.dart';
import 'package:archway/src/core/plan/policy_definition.dart';
import 'package:test/test.dart';

import 'support/dart_fixture.dart' show dartFixture, dartPolicy, layeredPolicy;

// Per-scenario launcher and signal faults assert bounded cleanup and recovery
// or blocked relaunch after unconfirmed cleanup. Cancellation probes retain
// independent facts while checking the same invocation lifetime boundary.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index
void main() {
  test(
    'duplex exchange flushes replies while both output pipes drain',
    () async {
      final temporary = Directory.systemTemp.createTempSync('archway-duplex-');
      addTearDown(() => temporary.deleteSync(recursive: true));
      final marker = File('${temporary.path}/child');
      final runtime = RuntimeProcesses(null, null);
      final seen = <int>[];
      final result = await runtime.exchange(
        Platform.resolvedExecutable,
        runtime.environment,
        [
          File('test/support/runtime/duplex_child.dart').absolute.path,
          'exchange',
          marker.path,
        ],
        (channel) async {
          // Both pipes fill before the child reads stdin. Runtime must drain
          // stdout independently while this flushed write is still pending.
          await channel.write(List.filled(262144, 9));
          while (seen.length < 262146) {
            final bytes = await channel.read();
            if (bytes == null) throw StateError('Missing flushed reply');
            seen.addAll(bytes);
          }
          return 'communicated';
        },
        timeout: const Duration(seconds: 5),
        stdinLimit: 262144,
        stdoutLimit: 262147,
        stderrLimit: 32768,
      );
      expect(result, 'communicated');
      expect(seen.take(262144), everyElement(11));
      expect(seen.skip(262144), [12, 13]);
      expect(marker.readAsLinesSync().last, 'closed:262144');
    },
  );
  test(
    'duplex cancellation retires pending callbacks and reaps the real child',
    () async {
      final temporary = Directory.systemTemp.createTempSync(
        'archway-duplex-cancel-',
      );
      addTearDown(() => temporary.deleteSync(recursive: true));
      final marker = File('${temporary.path}/child');
      final cancelled = Completer<void>();
      final release = Completer<void>();
      final late = Completer<Object>();
      final runtime = RuntimeProcesses(null, cancelled.future);
      await expectLater(
        runtime.exchange(
          Platform.resolvedExecutable,
          runtime.environment,
          [
            File('test/support/runtime/duplex_child.dart').absolute.path,
            'wait',
            marker.path,
          ],
          (channel) async {
            expect(await channel.read(), [21]);
            cancelled.complete();
            Timer(const Duration(milliseconds: 50), release.complete);
            await release.future;
            try {
              await channel.write([99]);
              late.complete('late write accepted');
            } on Object catch (error) {
              late.complete(error);
            }
          },
          timeout: const Duration(seconds: 5),
          stdinLimit: 100,
          stdoutLimit: 100,
          stderrLimit: 100,
        ),
        throwsA(
          isA<RuntimeFailure>().having(
            (e) => e.safeMessage,
            'cancellation',
            contains('cancelled'),
          ),
        ),
      );
      expect(
        await late.future,
        isA<StateError>().having(
          (e) => e.message,
          'retired channel',
          'Runtime channel is retired.',
        ),
      );
      expect(marker.readAsLinesSync(), hasLength(1));
      final childPid = int.parse(marker.readAsLinesSync().first);
      expect(Process.killPid(childPid, ProcessSignal.sigterm), false);
    },
  );
  test(
    'duplex input overflow is refused before bytes reach the child',
    () async {
      final temporary = Directory.systemTemp.createTempSync(
        'archway-duplex-limit-',
      );
      addTearDown(() => temporary.deleteSync(recursive: true));
      final marker = File('${temporary.path}/child');
      final runtime = RuntimeProcesses(null, null);
      await expectLater(
        runtime.exchange(
          Platform.resolvedExecutable,
          runtime.environment,
          [
            File('test/support/runtime/duplex_child.dart').absolute.path,
            'wait',
            marker.path,
          ],
          (channel) async {
            expect(await channel.read(), [21]);
            await channel.write([1, 2]);
          },
          timeout: const Duration(seconds: 5),
          stdinLimit: 1,
          stdoutLimit: 100,
          stderrLimit: 100,
        ),
        throwsA(
          isA<RuntimeFailure>().having(
            (e) => e.limitCode,
            'input budget',
            'RUNTIME_INPUT_LIMIT_EXCEEDED',
          ),
        ),
      );
      expect(marker.readAsLinesSync(), hasLength(1));
      expect(
        Process.killPid(
          int.parse(marker.readAsLinesSync().first),
          ProcessSignal.sigterm,
        ),
        false,
      );
    },
  );
  test(
    'duplex rejection prevents reentry and permits recovery after reaping',
    () async {
      final temporary = Directory.systemTemp.createTempSync(
        'archway-duplex-reject-',
      );
      addTearDown(() => temporary.deleteSync(recursive: true));
      var launches = 0;
      final runtime = RuntimeProcesses((
        executable,
        arguments, {
        required workingDirectory,
        required environment,
      }) {
        launches++;
        return Process.start(
          executable,
          arguments,
          workingDirectory: workingDirectory,
          environment: environment,
          includeParentEnvironment: false,
        );
      }, null);
      final marker = File('${temporary.path}/child');
      final failure = StateError('rejected callback');
      Future<void> emptyExchange() => runtime.exchange(
        Platform.resolvedExecutable,
        runtime.environment,
        [
          File('test/support/runtime/duplex_child.dart').absolute.path,
          'empty',
          marker.path,
        ],
        (channel) => channel.closeInput(),
        timeout: const Duration(seconds: 5),
        stdinLimit: 100,
        stdoutLimit: 100,
        stderrLimit: 100,
      );
      await expectLater(
        runtime.exchange(
          Platform.resolvedExecutable,
          runtime.environment,
          [
            File('test/support/runtime/duplex_child.dart').absolute.path,
            'wait',
            marker.path,
          ],
          (channel) async {
            expect(await channel.read(), [21]);
            await expectLater(
              emptyExchange(),
              throwsA(
                isA<RuntimeFailure>().having(
                  (e) => e.safeMessage,
                  'reentry',
                  contains('already active'),
                ),
              ),
            );
            throw failure;
          },
          timeout: const Duration(seconds: 5),
          stdinLimit: 100,
          stdoutLimit: 100,
          stderrLimit: 100,
        ),
        throwsA(
          isA<RuntimeFailure>().having(
            (e) => e.toString(),
            'original rejection',
            failure.toString(),
          ),
        ),
      );
      expect(launches, 1);
      expect(
        Process.killPid(
          int.parse(marker.readAsLinesSync().first),
          ProcessSignal.sigterm,
        ),
        false,
      );
      await emptyExchange();
      expect(launches, 2);
    },
  );
  test('duplex result waits for exit and both EOFs in either order', () async {
    for (final exitFirst in [true, false]) {
      final child = _ProcessFault();
      final runtime = RuntimeProcesses(
        (
          executable,
          arguments, {
          required workingDirectory,
          required environment,
        }) async => child,
        null,
      );
      var finished = false;
      final result = runtime
          .exchange(
            Platform.resolvedExecutable,
            const {},
            const [],
            (channel) async => 42,
            timeout: const Duration(seconds: 5),
            stdinLimit: 100,
            stdoutLimit: 100,
            stderrLimit: 100,
          )
          .then((value) {
            finished = true;
            return value;
          });
      await Future<void>.delayed(Duration.zero);
      if (exitFirst) {
        child.exited.complete(0);
      } else {
        await child.output.close();
      }
      await Future<void>.delayed(Duration.zero);
      expect(finished, false);
      if (exitFirst) {
        await child.output.close();
      } else {
        await child.errors.close();
      }
      await Future<void>.delayed(Duration.zero);
      expect(finished, false);
      if (exitFirst) {
        await child.errors.close();
      } else {
        child.exited.complete(0);
      }
      expect(await result, 42);
      expect(child.killed, false);
    }
  });
  test(
    'delivered runtime cancellation retains operation without launching',
    () async {
      final cancelled = Completer<void>();
      var launches = 0;
      final runtime = RuntimeProcesses((
        executable,
        arguments, {
        required workingDirectory,
        required environment,
      }) async {
        launches++;
        return _ProcessFault();
      }, cancelled.future);
      cancelled.complete();
      await Future<void>.delayed(Duration.zero);
      await expectLater(
        runtime.run(
          Platform.resolvedExecutable,
          const {},
          const [],
          const [],
          timeout: const Duration(milliseconds: 79),
          stdoutLimit: 31,
          stderrLimit: 43,
        ),
        throwsA(
          isA<RuntimeFailure>()
              .having(
                (error) => error.safeMessage,
                'original operation',
                'Runtime cancellation: Inspection cancelled.',
              )
              .having((error) => error.cleanupDiagnostic, 'no child', isNull),
        ),
      );
      expect(launches, 0);
    },
  );
  test('preflight preserves original operation for refused spawn and real exit', () async {
    final temporary = Directory.systemTemp.createTempSync(
      'archway-runtime-exit-',
    );
    addTearDown(() => temporary.deleteSync(recursive: true));
    final executable =
        '${temporary.path}/bin/${Platform.isWindows ? 'dart.exe' : 'dart'}';
    final marker = File('${temporary.path}/launches');
    await compileTripwire(
      File(Platform.resolvedExecutable).parent.parent.path,
      executable,
      marker,
    );
    for (final refused in [true, false]) {
      final root = await dartFixture(policy: _twoProjects);
      var launches = 0;
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
        startProcess:
            (
              selected,
              arguments, {
              required workingDirectory,
              required environment,
            }) {
              launches++;
              if (refused) {
                throw const ProcessException(
                  'private-secret',
                  [],
                  'credential-secret',
                  13,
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
      ).check(RepositorySelection(root.path));
      final message = refused
          ? 'Dart runtime preparation (Dart SDK version preflight): Runtime spawn failed (ProcessException, OS code 13).'
          : 'Dart runtime preparation (Dart SDK version preflight): Runtime exit wait: Helper exited with code 99.';
      expect(report.status, 'incomplete');
      expect(report.payload['analysis_complete'], false);
      expect(launches, 1);
      expect(
        jsonObjects(report.payload['tool_errors'])
            .map((row) => (row['project_id'], row['code'], row['message'])),
        [
          ('first', 'DART_SDK_UNAVAILABLE', message),
          ('second', 'DART_SDK_UNAVAILABLE', message),
        ],
      );
      expect(
        jsonObjects(report.payload['tool_errors'])
            .map((row) => row['recovery_hints']),
        everyElement(
          refused
              ? [
                  'Restore executable access to the external Dart SDK or select a usable external Dart SDK, then rerun check.',
                ]
              : [
                  'Repair or select an external Dart SDK whose version command succeeds, then rerun check.',
                ],
        ),
      );
      expect(report.payload.toString(), isNot(contains('credential-secret')));
      expect(report.payload.toString(), isNot(contains('private-secret')));
    }
    expect(marker.readAsLinesSync(), ['query']);
  });
  test('preflight publishes actual runtime limits for each warm project', () async {
    for (final aggregate in [true, false]) {
      final root = await dartFixture(policy: _twoProjects);
      final process = _ProcessFault();
      scheduleMicrotask(() {
        if (aggregate) {
          process.output.add(List.filled(40000, 1));
          process.errors.add(List.filled(30000, 2));
        } else {
          unawaited(process.errors.close());
        }
        process.exited.complete(0);
      });
      var launches = 0;
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
        startProcess:
            (
              executable,
              arguments, {
              required workingDirectory,
              required environment,
            }) async {
              launches++;
              return process;
            },
      ).check(RepositorySelection(root.path));
      expect(report.status, 'incomplete');
      expect(report.payload['analysis_complete'], false);
      expect(launches, 1);
      final code = aggregate
          ? 'RUNTIME_OUTPUT_LIMIT_EXCEEDED'
          : 'RUNTIME_DEADLINE_EXCEEDED';
      final message = aggregate
          ? 'Dart SDK version preflight: Helper combined output limit exceeded (65536 bytes).'
          : 'Dart SDK version preflight: Helper deadline exceeded (5000000 microseconds); pending: stdout EOF.';
      expect(
        jsonObjects(report.payload['tool_errors'])
            .map((row) => (row['project_id'], row['code'], row['message'])),
        [
          (
            'first',
            'DART_SDK_UNAVAILABLE',
            'Dart runtime preparation failed; see the specific operational causes. Failed source assignments for this project: 2.',
          ),
          (
            'second',
            'DART_SDK_UNAVAILABLE',
            'Dart runtime preparation failed; see the specific operational causes. Failed source assignments for this project: 2.',
          ),
          ('first', code, message),
          ('second', code, message),
        ],
      );
      final rows = jsonObjects(report.payload['tool_errors']);
      expect(
        rows.map(
          (row) => (row['path'], row['source_range'], row['rule_pointer']),
        ),
        everyElement((null, null, null)),
      );
      expect(
        rows
            .where((row) => row['code'] == code)
            .map((row) => row['recovery_hints']),
        everyElement([
          'Repair or select an external Dart SDK whose version preflight finishes within the reported limits, then rerun check.',
        ]),
      );
    }
  });
  test('configured deadlines identify the actual missing completion', () async {
    for (final (micros, missingStdout) in [(23000, true), (41000, false)]) {
      final process = _ProcessFault();
      final runtime = RuntimeProcesses((
        executable,
        arguments, {
        required workingDirectory,
        required environment,
      }) async {
        scheduleMicrotask(() {
          process.exited.complete(0);
          unawaited((missingStdout ? process.errors : process.output).close());
        });
        return process;
      }, null);
      var competingFailureDelivered = false;
      // A pipe error must lose to the configured deadline, without a tight
      // wall-clock assertion. EOF would itself recheck the elapsed deadline.
      final competingFailure = Timer(const Duration(milliseconds: 500), () {
        competingFailureDelivered = true;
        (missingStdout ? process.output : process.errors).addError(
          StateError('late pipe failure'),
        );
      });
      try {
        await expectLater(
          runtime.run(
            Platform.resolvedExecutable,
            const {},
            const [],
            const [],
            timeout: Duration(microseconds: micros),
            stdoutLimit: 47,
            stderrLimit: 59,
          ),
          throwsA(
            isA<RuntimeFailure>()
                .having(
                  (error) => error.safeMessage,
                  'actual deadline and pending EOF',
                  'Helper deadline exceeded ($micros microseconds); pending: ${missingStdout ? 'stdout' : 'stderr'} EOF.',
                )
                .having(
                  (error) => error.cleanupDiagnostic,
                  'confirmed exit',
                  isNull,
                ),
          ),
        );
        expect(process.killed, true);
        expect(competingFailureDelivered, false);
      } finally {
        competingFailure.cancel();
      }
    }
  });
  test(
    'configured output limits retain actual stream or aggregate bounds',
    () async {
      for (final (stdoutLimit, stderrLimit, totalLimit, chunks, message) in [
        (7, 19, 30, [(true, 8)], 'Helper stdout limit exceeded (7 bytes).'),
        (
          13,
          29,
          40,
          [(true, 4), (true, 10)],
          'Helper stdout limit exceeded (13 bytes).',
        ),
        (23, 5, 30, [(false, 6)], 'Helper stderr limit exceeded (5 bytes).'),
        (
          31,
          17,
          50,
          [(false, 8), (false, 10)],
          'Helper stderr limit exceeded (17 bytes).',
        ),
        (
          20,
          30,
          11,
          [(true, 6), (false, 6)],
          'Helper combined output limit exceeded (11 bytes).',
        ),
        (
          40,
          50,
          23,
          [(false, 10), (true, 14)],
          'Helper combined output limit exceeded (23 bytes).',
        ),
        (7, 19, 6, [(true, 8)], 'Helper stdout limit exceeded (7 bytes).'),
      ]) {
        final process = _ProcessFault();
        scheduleMicrotask(() {
          for (final (stdout, size) in chunks) {
            (stdout ? process.output : process.errors).add(
              List.filled(size, 1),
            );
          }
          process.exited.complete(0);
        });
        final runtime = RuntimeProcesses(
          (
            executable,
            arguments, {
            required workingDirectory,
            required environment,
          }) async => process,
          null,
        );
        await expectLater(
          runtime.run(
            Platform.resolvedExecutable,
            const {},
            const [],
            const [],
            timeout: const Duration(seconds: 1),
            stdoutLimit: stdoutLimit,
            stderrLimit: stderrLimit,
            totalLimit: totalLimit,
          ),
          throwsA(
            isA<RuntimeFailure>()
                .having((error) => error.safeMessage, 'actual limit', message)
                .having(
                  (error) => error.cleanupDiagnostic,
                  'confirmed cleanup',
                  isNull,
                ),
          ),
        );
        expect(process.killed, true);
      }
      final process = _ProcessFault();
      final runtime = RuntimeProcesses((
        executable,
        arguments, {
        required workingDirectory,
        required environment,
      }) async {
        scheduleMicrotask(() {
          process.output.add([1, 2, 3, 4]);
          process.errors.add([5, 6, 7]);
          process.exited.complete(0);
          unawaited(process.output.close());
          unawaited(process.errors.close());
        });
        return process;
      }, null);
      expect(
        await runtime.run(
          Platform.resolvedExecutable,
          const {},
          const [],
          const [],
          timeout: const Duration(seconds: 1),
          stdoutLimit: 4,
          stderrLimit: 3,
          totalLimit: 7,
        ),
        [1, 2, 3, 4],
      );
      expect(process.killed, false);
    },
  );

  test('delivered final cancellation reports unique facts and retains proof without absence warnings', () async {
    for (final positive in [true, false]) {
      final root = await dartFixture(
        main: positive
            ? "import '../core/private.dart'\n"
                  "    if (dart.library.io) '../core/private.dart';\n"
            : 'class Main {}\n',
        policy:
            '''${dartPolicy.replaceFirst('allows: []', 'allows: [core]').replaceFirst('owns: [lib/core/]\n    allows: []\n    public: []', 'owns: [lib/core/]\n    allows: []\n    public: [lib/core/private.dart]')}
forbidden_reachability:
  ban:
    from: [{path: lib/app/main.dart}]
    to: [{path: lib/core/private.dart}]
    ignore_edges: [{from: absent.dart, to: {path: missing.dart}}]
''',
      );
      final clean = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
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
          bindings: InspectionBindings([dartAdapterBinding]),
        ).check(RepositorySelection(root.path)),
        zoneValues: {#archwayBeforeInputRecheck: () => cancelled.complete()},
      );
      expect(cancelled.isCompleted, true);
      expect(
        jsonObject(late.payload['facts'])['edges'],
        hasLength(positive ? 1 : 0),
      );
      final cancellation = jsonObjects(late.payload['tool_errors']).single;
      expect(
        cancellation['message'],
        'Inspection cancellation observed during final input revalidation; retained known files: 2; analyzed files: 2; facts: ${positive ? 1 : 0}; projects: 1.',
      );
      expect(cancellation['recovery_hints'], [
        'Run check again without cancellation to complete the remaining work.',
      ]);
      expect(late.payload['coverage'], clean.payload['coverage']);
      expect(late.payload['facts'], clean.payload['facts']);
      expect(late.payload['observed'], {
        'files': 2,
        'analyzed_files': 2,
        'edges': positive ? 1 : 0,
      });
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
      final unreaped = _ProcessFault();
      var attempts = 0;
      final runtime = RuntimeProcesses((
        executable,
        arguments, {
        required workingDirectory,
        required environment,
      }) async {
        attempts++;
        scheduleMicrotask(() {
          unreaped.output.add(List.filled(8, 0));
          unreaped.errors.add(List.filled(50, 0));
        });
        return unreaped;
      }, null);
      await expectLater(
        runtime.run(
          Platform.resolvedExecutable,
          const {},
          const [],
          const [],
          timeout: const Duration(seconds: 1),
          stdoutLimit: 7,
          stderrLimit: 19,
        ),
        throwsA(
          isA<RuntimeFailure>()
              .having(
                (error) => error.safeMessage,
                'first cause',
                'Helper stdout limit exceeded (7 bytes).',
              )
              .having(
                (error) => error.cleanupDiagnostic?['code'],
                'independent cleanup',
                'RUNTIME_CLEANUP_UNCONFIRMED',
              ),
        ),
      );
      await expectLater(
        runtime.run(
          Platform.resolvedExecutable,
          const {},
          const [],
          const [],
          timeout: const Duration(seconds: 1),
          stdoutLimit: 7,
          stderrLimit: 19,
        ),
        throwsA(
          isA<RuntimeFailure>().having(
            (error) => error.safeMessage,
            'launch guard',
            'Runtime launch guard: Previous runtime termination was not confirmed.',
          ),
        ),
      );
      expect(attempts, 1);
      unreaped.exited.complete(0);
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
        bindings: InspectionBindings([dartAdapterBinding]),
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
      expect(
        jsonObjects(report.payload['tool_errors'])
            .map((row) => (row['project_id'], row['code'], row['message'])),
        [
          (
            'first',
            'DART_SDK_UNAVAILABLE',
            'Dart runtime preparation failed; see the specific operational causes. Failed source assignments for this project: 2.',
          ),
          (
            'second',
            'DART_SDK_UNAVAILABLE',
            'Dart runtime preparation failed; see the specific operational causes. Failed source assignments for this project: 2.',
          ),
          (
            'first',
            'RUNTIME_CLEANUP_UNCONFIRMED',
            'Dart SDK version preflight: Runtime termination could not be confirmed within 2 seconds; no further runtime or helper processes will be launched.',
          ),
          (
            'second',
            'RUNTIME_CLEANUP_UNCONFIRMED',
            'Dart SDK version preflight: Runtime termination could not be confirmed within 2 seconds; no further runtime or helper processes will be launched.',
          ),
          (
            'first',
            'RUNTIME_OUTPUT_LIMIT_EXCEEDED',
            'Dart SDK version preflight: Helper stderr limit exceeded (65536 bytes).',
          ),
          (
            'second',
            'RUNTIME_OUTPUT_LIMIT_EXCEEDED',
            'Dart SDK version preflight: Helper stderr limit exceeded (65536 bytes).',
          ),
        ],
      );
      expect(stuck.killed, true);
      expect(watch.elapsed, greaterThanOrEqualTo(const Duration(seconds: 2)));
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
      bindings: InspectionBindings([dartAdapterBinding]),
    );
    for (var i = 0; i < 2; i++) {
      final report = await inspection.check(RepositorySelection(root.path));
      expect(report.status, 'error');
      expect(report.policyHash, isNull);
      expect(report.payload['policy_valid'], false);
      expect(report.payload['analysis_complete'], false);
      expect(report.projectVersions, isEmpty);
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
        policy: 'version: 5\nsubsystems: []\nprojects: [{id: app, adapter: dart, package_roots: [./]}]\nscope: []\nexclude: []\nnodes: []\n',
      );
      final report = await Inspection(
        cancelled: Future.value(),
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(report.status, 'error');
      expect(report.policyHash, isNull);
      expect(report.payload['analysis_complete'], false);
      expect(report.payload['policy_valid'], false);
      expect(report.projectVersions, isEmpty);
      expect(
        report.diagnostics.map((e) => e['code']),
        contains('POLICY_LOAD_CANCELLED'),
      );
    },
  );

  test('a forbidden layer grant prevents inspection runtime startup', () async {
    final root = await dartFixture(
      policy: layeredPolicy.replaceFirst('allows: []', 'allows: [core]'),
    );
    final report = await Inspection(
      bindings: InspectionBindings([dartAdapterBinding]),
      startProcess: (
        executable,
        arguments, {
        required workingDirectory,
        required environment,
      }) async => fail('Invalid policy started a runtime process.'),
    ).check(RepositorySelection(root.path));
    expect(report.status, 'invalid_policy');
    expect(report.projectVersions, isEmpty);
    expect(report.payload['policy_valid'], false);
    expect(report.payload['analysis_complete'], false);
    expect(report.payload['observed'], {
      'files': 0,
      'analyzed_files': 0,
      'edges': 0,
    });
    expect(
      report.diagnostics.single,
      allOf(
        containsPair('code', 'POLICY_ALLOW_DENIED_BY_LAYER'),
        containsPair('rule_pointer', '/nodes/0/allows/0'),
      ),
    );
  });

  test('post-Plan cancellation retains independently acquired facts and violations', () async {
    final root = await dartFixture(policy: layeredPolicy);
    await File('${root.path}/lib/core/private.dart')
        .writeAsString("import '../app/main.dart';\n");
    final cancelled = Completer<void>();
    final report = await runZoned(
      () => Inspection(
        cancelled: cancelled.future,
        bindings: InspectionBindings([dartAdapterBinding]),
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
    expect(
      report.projectVersions.map((row) => row['adapter_version']),
      everyElement('0.1.0'),
    );
    expect(
      report.projectVersions.single['runtime_version'],
      Platform.version.split(' ').first,
    );
    expect(report.payload['policy_valid'], true);
    expect(report.payload['analysis_complete'], false);
    expect(
      (report.payload['facts'] as Map<String, Object?>)['edges'],
      hasLength(2),
    );
    expect(
      jsonObjects(report.payload['violations']).map((e) => e['code']),
      contains('DEPENDENCY_NOT_ALLOWED'),
    );
    expect(
      jsonObjects(report.payload['violations']).singleWhere(
        (row) =>
            row['code'] == 'DEPENDENCY_NOT_ALLOWED' &&
            row['path'] == 'lib/app/main.dart',
      )['rule_pointer'],
      '/nodes/0/allows',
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
    test('$fault preflight failure is bounded, reaped, and a later check can recover', () async {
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
                  switch (fault) {
                    'stdout' => SocketException(
                      'injected socket read failure',
                      osError: const OSError('injected OS failure', 5),
                      address: InternetAddress('192.0.2.24'),
                      port: 9417,
                    ),
                    'stderr' => const FileSystemException(
                      'injected pipe read failure',
                      '/injected/private/pipe',
                      OSError('injected OS failure', 13),
                    ),
                    _ => const FileSystemException(
                      'injected pipe read failure',
                    ),
                  },
                );
                Timer(
                  const Duration(milliseconds: 50),
                  () => failed.exited.complete(0),
                );
              });
              return failed;
            },
        bindings: InspectionBindings([dartAdapterBinding]),
      );
      final report = await inspection.check(RepositorySelection(root.path));
      expect(report.status, 'incomplete');
      expect(launches, 1);
      expect(failed.killed, true);
      final failureMessage = switch (fault) {
        'stdout' => 'Runtime stdout read failed (SocketException, OS code 5).',
        'stderr' =>
          'Runtime stderr read failed (FileSystemException, OS code 13).',
        'stdin' => 'Runtime stdin write failed (StateError).',
        'stdin async' => 'Runtime stdin close failed (StateError).',
        _ => 'Runtime stderr read failed (FileSystemException).',
      };
      final hint = fault == 'stdin' || fault == 'stdin async'
          ? 'Restore standard-input access for the external Dart SDK or select a usable external Dart SDK, then rerun check.'
          : 'Restore readable standard-output and standard-error pipes for the external Dart SDK or select a usable external Dart SDK, then rerun check.';
      expect(
        jsonObjects(report.payload['tool_errors'])
            .map((row) => (row['project_id'], row['code'], row['message'])),
        [
          for (final projectId in ['first', 'second'])
            (
              projectId,
              'DART_SDK_UNAVAILABLE',
              'Dart runtime preparation (Dart SDK version preflight): $failureMessage',
            ),
        ],
      );
      expect(
        jsonObjects(report.payload['tool_errors'])
            .map((row) => row['recovery_hints']),
        everyElement([hint]),
      );
      expect(report.payload.toString(), isNot(contains('injected')));
      expect(report.payload.toString(), isNot(contains('192.0.2.24')));
      expect(report.payload.toString(), isNot(contains('9417')));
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
    });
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
        bindings: InspectionBindings([dartAdapterBinding]),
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
        bindings: InspectionBindings([dartAdapterBinding]),
      );
      final failed = await inspection.check(RepositorySelection(root.path));
      expect(failed.status, 'incomplete');
      expect(failed.projectVersions.single['adapter_version'], '0.1.0');
      expect(failed.projectVersions.single['runtime_version'], isNull);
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
      expect(recovered.projectVersions.single['adapter_version'], '0.1.0');
      expect(
        recovered.projectVersions.single['runtime_version'],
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
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
    expect(report.status, 'incomplete');
    expect(launches, 1);
    expect(
      report.projectVersions.map((row) => row['adapter_version']),
      everyElement('0.1.0'),
    );
    expect(
      report.projectVersions.map((row) => row['runtime_version']),
      everyElement(isNull),
    );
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
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(report.status, 'incomplete');
      expect(watch.elapsed, lessThan(const Duration(seconds: 5)));
      expect(launches, 1);
      expect(
        jsonObjects(report.payload['tool_errors']).map((e) => e['code']),
        contains('RUNTIME_CLEANUP_UNCONFIRMED'),
      );
      expect(
        jsonObjects(report.payload['tool_errors'])
            .map((row) => (row['project_id'], row['code'], row['message'])),
        [
          (
            'first',
            'DART_SDK_UNAVAILABLE',
            'Dart runtime preparation (Dart SDK version preflight): Runtime cancellation: Inspection cancelled.',
          ),
          (
            null,
            'INSPECTION_CANCELLED',
            'Inspection cancellation observed during project admission; retained known files: 2; analyzed files: 0; facts: 0; projects: 2.',
          ),
          (
            'first',
            'RUNTIME_CLEANUP_UNCONFIRMED',
            'Dart SDK version preflight: Runtime termination could not be confirmed within 2 seconds; no further runtime or helper processes will be launched.',
          ),
        ],
      );
      pending.complete(late);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(late.killCount, 1);
      late.exited.complete(0);
    },
  );
}

const _twoProjects = '''version: 5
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
