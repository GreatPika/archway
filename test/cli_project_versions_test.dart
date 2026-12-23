import 'dart:convert';
import 'dart:io';

import 'package:archway/src/adapters/dart/project_format.dart';
import 'package:archway/src/cli/cli.dart';
import 'package:archway/src/core/assessment/project_evidence.dart';
import 'package:archway/src/inspection/inspection_adapter_binding.dart';
import 'package:test/test.dart';

import '../tool/validation/json_schema.dart';
import 'support/json_values.dart';

// Keep the literal wire oracle with its admission/retirement setup so a shared
// runtime cannot masquerade as each project's identity (69 SLOC, HV 2383.640).
// ignore: source-lines-of-code, halstead-volume
void main() {
  test('accepted checks retain ordered own runtime versions after failed admission', () async {
    final root = await Directory.systemTemp.createTemp(
      'archway-project-versions-',
    );
    addTearDown(() => root.delete(recursive: true));
    await File('${root.path}/architecture.yaml').writeAsString('''
version: 4
projects:
  - {id: z, adapter: dart, package_roots: [./]}
  - {id: a, adapter: dart, package_roots: [./]}
subsystems: []
scope: []
exclude: []
nodes: []
''');
    final events = <String>[];
    final binding = InspectionAdapterBinding(
      format: dartProjectFormat,
      adapterVersion: 'binding-7',
      repeatedEvidenceCode: 'DART_EVIDENCE_INCONSISTENT',
      contextDescriptorRecovery: 'Repair the context roots, options, package configuration and SDK so repeated admissions of this context agree, then rerun check.',
      contextMembershipRecovery: 'Repair analyzer inclusion, exclusion and source inventory so repeated admissions of this context agree, then rerun check.',
      open: (_, _) {
        events.add('open');
        return InspectionAdapter(
          admit: (request) async {
            final id = request.project.id;
            events.add('admit:$id');
            return ProjectSession(
              ProjectEvidence(
                request,
                const [],
                const [],
                const [],
                discoveryComplete: id == 'a',
                runtimeVersion: id == 'a' ? 'runtime-a-1' : 'runtime-z-9',
              ),
              acquire: () async => events.add('acquire:$id'),
              retire: () async => events.add('retire:$id'),
            );
          },
        );
      },
    );
    final out = StringBuffer(), err = StringBuffer();
    final code = await CLI(bindings: InspectionBindings([binding]))
        .run(['--root', root.path, 'check'], CliStreams(out, err));
    final result = jsonObject(jsonDecode(out.toString()));
    expect(code, 2);
    expect(result['status'], 'incomplete');
    expect(err.toString(), isEmpty);
    expect(events, [
      'open',
      'admit:a',
      'admit:z',
      'acquire:a',
      'acquire:z',
      'retire:a',
      'retire:z',
    ]);
    expect(jsonObject(result['tool_versions'])['projects'], [
      {
        'project_id': 'a',
        'adapter_version': 'binding-7',
        'runtime_version': 'runtime-a-1',
      },
      {
        'project_id': 'z',
        'adapter_version': 'binding-7',
        'runtime_version': 'runtime-z-9',
      },
    ], reason: jsonEncode(result));
    final schema = ContractSchema(
      jsonDecode(
        File('contracts/json/public-result.schema.json').readAsStringSync(),
      ),
    );
    expect(schema.errors(result), isEmpty);
  });
}
