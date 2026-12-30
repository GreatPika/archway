import 'dart:io';

import 'package:archway/src/adapters/typescript/admission.dart';
import 'package:archway/src/adapters/typescript/guarded_process.dart';
import 'package:archway/src/core/assessment/project_evidence.dart';
import 'package:archway/src/core/plan/policy_definition.dart';
import 'package:archway/src/runtime/runtime_process.dart';
import 'package:test/test.dart';

String temporaryProject() {
  final temp = Directory.systemTemp.createTempSync();
  addTearDown(() => temp.deleteSync(recursive: true));
  return temp.resolveSymbolicLinksSync();
}

GuardedProcess installedTypeScriptTool() =>
    installedProcess(RuntimeProcesses(null, null), Directory.current.path);

ProjectRequest fixtureRequest(
  String root,
  Set<String> files, {
  String id = 'app',
}) {
  final format = typeScriptProjectFormat;
  return ProjectRequest(
    RepositorySelection(root),
    PlanProject(id, format, ['./'], 0, configFile: 'app.json'),
    CanonicalCorpus.fromAdmitted(files).sourceViews([format])[format]!,
    adapterLabel: 'TypeScript',
    repeatedEvidenceCode: 'repeat',
    contextDescriptorRecovery: 'descriptor',
    contextMembershipRecovery: 'membership',
  );
}
