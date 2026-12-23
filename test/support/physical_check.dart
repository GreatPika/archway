import 'dart:convert';
import 'dart:io';

import 'package:archway/src/cli/cli.dart';
import 'package:archway/src/adapters/dart/project_format.dart';
import 'package:archway/src/core/assessment/project_evidence.dart';
import 'package:archway/src/inspection/inspection_adapter_binding.dart';
import 'package:test/test.dart';

import 'json_values.dart';

// Corpus/ledger fixtures opt in explicitly; native compiler cases retain the
// real CLI default. Empty admissions supply no facts, observations or runtime.
final inertDartBindings = InspectionBindings([
  InspectionAdapterBinding(
    format: dartProjectFormat,
    adapterVersion: 'inert-fixture',
    repeatedEvidenceCode: 'DART_ANALYSIS_FAILED',
    contextDescriptorRecovery: 'Repair the context roots, options, package configuration and SDK so repeated admissions of this context agree, then rerun check.',
    contextMembershipRecovery: 'Repair analyzer inclusion, exclusion and source inventory so repeated admissions of this context agree, then rerun check.',
    open: (_, _) => InspectionAdapter(
      admit: (request) async => ProjectSession(
        ProjectEvidence(request, [], [], [], discoveryComplete: true),
        acquire: () => Future<void>.value(),
        retire: () => Future<void>.value(),
      ),
    ),
  ),
]);

Future<Map<String, Object?>> checkPhysical(
  Directory root,
  int expectedExit, {
  InspectionBindings? bindings,
}) async {
  final stdout = StringBuffer(), stderr = StringBuffer();
  final exit = await CLI(bindings: bindings).run([
    '--root',
    root.path,
    'check',
    '--detail',
    'full',
  ], CliStreams(stdout, stderr));
  expect(exit, expectedExit, reason: stdout.toString());
  expect(stderr.toString(), '');
  expect(stdout.toString().split('\n'), hasLength(2));
  final report = jsonObject(jsonDecode(stdout.toString()));
  expect(report['exit_code'], expectedExit);
  expect(report['command'], 'check');
  expect(report['schema_version'], 6);
  return report;
}
