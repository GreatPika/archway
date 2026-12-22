import 'package:archway/src/inspection/inspection_adapter_binding.dart';

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:archway/src/adapters/dart/dart_adapter.dart';
import 'package:archway/src/core/plan/policy_definition.dart';
import 'package:archway/src/inspection/inspection.dart';
import 'package:test/test.dart';

import '../support/dart_fixture.dart';
import '../support/json_values.dart';

// Direct completion, callback mutation and synchronous failure share the same
// publication seam and keep their literal expectations beside each invocation.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index
void main() {
  _incompletePublicationTests();
  for (final cancelled in [false, true]) {
    test(
      'pre-admission ${cancelled ? 'cancellation' : 'invalid policy'} never notifies',
      () async {
        final root = await dartFixture(main: '');
        if (!cancelled) {
          await File('${root.path}/architecture.yaml')
              .writeAsString('version: invalid\n');
        }
        final cancellation = Completer<void>()..complete();
        await Future<void>.delayed(Duration.zero);
        var calls = 0;
        final report = await Inspection(
          bindings: InspectionBindings([dartAdapterBinding]),
          cancelled: cancelled ? cancellation.future : null,
          onCheckedInputs: (_) => calls++,
        ).check(RepositorySelection(root.path));
        expect(report.status, cancelled ? 'error' : 'invalid_policy');
        expect(report.payload['analysis_complete'], false);
        expect(report.payload['policy_valid'], false);
        expect(report.payload['violations'], isEmpty);
        expect(report.payload['warnings'], isEmpty);
        expect(calls, 0);
      },
    );
  }
  for (final denied in [false, true]) {
    test(
      'callback recheck preserves committed ${denied ? 'denied' : 'clean'} report',
      () async {
        final root = await dartFixture(main: denied ? null : '');
        var calls = 0;
        late Future<bool> rechecking;
        final report = await Inspection(
          bindings: InspectionBindings([dartAdapterBinding]),
          onCheckedInputs: (recheck) {
            calls++;
            File('${root.path}/lib/app/main.dart')
                .writeAsStringSync('const changed = true;\n');
            rechecking = recheck();
          },
        ).check(RepositorySelection(root.path));
        final beforeReplaySettles = jsonEncode(report.payload);
        final fresh = await rechecking;
        expect(calls, 1);
        expect(
          fresh,
          false,
          reason: 'The callback must replay the original input afresh.',
        );
        expect(report.status, denied ? 'negative' : 'ok');
        expect(report.payload['analysis_complete'], true);
        expect(
          jsonObjects(report.payload['violations']),
          denied ? isNotEmpty : isEmpty,
        );
        expect(
          jsonObject(report.payload['input_identity'])['rechecked'],
          true,
          reason: 'The report commits successful replay before notifying the callback.',
        );
        expect(jsonEncode(report.payload), beforeReplaySettles);
        expect(report.payload['unknowns'], isEmpty);
        expect(report.payload['tool_errors'], isEmpty);
      },
    );
  }

  test(
    'a synchronous checked-input exception escapes without a report or retry',
    () async {
      final root = await dartFixture(main: '');
      final failure = StateError('unique checked-input failure');
      final stack = StackTrace.current;
      var calls = 0;
      var returned = false;
      Object? caught;
      StackTrace? caughtStack;
      try {
        await Inspection(
          bindings: InspectionBindings([dartAdapterBinding]),
          onCheckedInputs: (_) {
            calls++;
            Error.throwWithStackTrace(failure, stack);
          },
        ).check(RepositorySelection(root.path));
        returned = true;
      } on Object catch (error, trace) {
        caught = error;
        caughtStack = trace;
      }
      expect(calls, 1);
      expect(returned, false);
      expect(caught, same(failure));
      expect(caughtStack?.toString(), stack.toString());
    },
  );
}

// Each scenario keeps its healthy control, single fault and publication checks
// inside one fixture lifetime so incomplete evidence cannot hide a broken setup.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index, maximum-nesting-level
void _incompletePublicationTests() {
  for (final scenario in [
    'input-change',
    'replay-refusal',
    'cancel-acquisition',
    'cancel-replay',
    'missing-config',
    'unassigned',
  ]) {
    for (final denied in [false, true]) {
      test('$scenario suppresses completion publication with denied=$denied', () async {
        final root = await dartFixture(
          main: denied ? null : '',
          policy:
              '$dartPolicy\nstructure:\n  required_dependencies: [{from: lib/core/private.dart, to: lib/app/main.dart}]\nforbidden_reachability:\n  unused:\n    from: [{path: lib/app/main.dart}]\n    to: [{path: lib/core/private.dart}]\n    ignore_edges: [{from: absent.dart, to: {path: missing.dart}}]\n',
        );
        final complete = await Inspection(
          bindings: InspectionBindings([dartAdapterBinding]),
        ).check(RepositorySelection(root.path));
        expect(complete.payload['analysis_complete'], true);
        expect(
          jsonObjects(complete.payload['violations'])
              .where((row) => row['code'] == 'REQUIRED_DEPENDENCY_MISSING'),
          hasLength(1),
        );
        expect(
          jsonObjects(complete.payload['warnings'])
              .where((row) => row['code'] == 'REACHABILITY_EXCEPTION_UNUSED'),
          hasLength(1),
        );
        if (scenario == 'missing-config') {
          await File('${root.path}/.dart_tool/package_config.json').delete();
        }
        if (scenario == 'unassigned') {
          final policy = File('${root.path}/architecture.yaml');
          await policy.writeAsString(
            (await policy.readAsString()).replaceFirst(
              'package_roots: [./]',
              'package_roots: [elsewhere/]',
            ),
          );
        }
        final cancellation = Completer<void>();
        var calls = 0;
        final report = await runZoned(
          () => Inspection(
            bindings: InspectionBindings([dartAdapterBinding]),
            cancelled: cancellation.future,
            onCheckedInputs: (_) => calls++,
          ).check(RepositorySelection(root.path)),
          zoneValues: {
            #archwayDartContextUse:
                (
                  String project,
                  String file,
                  Object context,
                  Object parsedContext,
                ) {
                  if (scenario == 'cancel-acquisition' &&
                      !cancellation.isCompleted) {
                    cancellation.complete();
                  }
                },
            #archwayBeforeInputRecheck: () {
              if (scenario == 'cancel-replay') cancellation.complete();
              if (scenario == 'input-change') {
                File('${root.path}/lib/core/private.dart')
                    .writeAsStringSync('class Changed {}\n');
              }
              if (scenario == 'replay-refusal') {
                final path = '${root.path}/lib/core/private.dart';
                File(path).deleteSync();
                Link(path).createSync('private.dart');
              }
            },
          },
        );
        expect(report.status, 'incomplete');
        expect(report.payload['analysis_complete'], false);
        expect(calls, 0);
        expect(
          jsonObjects(report.payload['warnings'])
              .where((row) => row['code'] == 'REACHABILITY_EXCEPTION_UNUSED'),
          isEmpty,
        );
        final violations = jsonObjects(report.payload['violations']);
        expect(
          violations.where(
            (row) => row['code'] == 'REQUIRED_DEPENDENCY_MISSING',
          ),
          isEmpty,
        );
        if (denied &&
            [
              'input-change',
              'replay-refusal',
              'cancel-replay',
            ].contains(scenario)) {
          expect(
            violations.where((row) => row['code'] == 'DEPENDENCY_NOT_ALLOWED'),
            isNotEmpty,
          );
        }
      });
    }
  }
}
