import 'dart:convert';
import 'dart:io';

import 'package:archway/src/adapters/typescript/manifests.dart';
import 'package:archway/src/adapters/typescript/project_format.dart';
import 'package:archway/src/core/assessment/project_evidence.dart';
import 'package:archway/src/core/plan/policy_definition.dart';

/// Prepared metadata, never a package-manager invocation or an issued proof.
class TypeScriptManifestFixture {
  final Directory root;
  TypeScriptManifestFixture(this.root);

  Future<void> write(String path, Object value) async {
    final file = File('${root.path}/$path');
    await file.parent.create(recursive: true);
    await file.writeAsString(value is String ? value : jsonEncode(value));
  }

  ProjectRequest request({
    String packageRoot = 'packages/app/',
    Set<String>? sections,
    bool presence = true,
    bool nameOnly = false,
  }) => ProjectRequest(
    RepositorySelection(root.path),
    PlanProject(
      'app',
      typescriptProjectFormat,
      [packageRoot],
      0,
      configFile: 'tsconfig.json',
    ),
    CanonicalCorpus.fromAdmitted({})
        .sourceViews([typescriptProjectFormat])[typescriptProjectFormat]!,
    adapterLabel: 'TypeScript',
    repeatedEvidenceCode: 'TYPESCRIPT_ANALYSIS_FAILED',
    contextDescriptorRecovery: 'Restore configuration.',
    contextMembershipRecovery: 'Restore membership.',
    selectedDependencies: [
      if (!nameOnly && (sections == null || sections.isNotEmpty))
        (
          root: packageRoot,
          sections: {
            for (final section
                in sections ??
                    typescriptProjectFormat.declarationSections.keys.toSet())
              section: '/binding/$section',
          },
          constraints: const {},
        ),
    ],
    mainPresenceRoots: {if (presence && !nameOnly) packageRoot},
    mainNameRoots: {if (nameOnly) packageRoot},
  );

  Future<TypeScriptManifestAdmission> read({
    String packageRoot = 'packages/app/',
    Set<String>? sections,
    bool presence = true,
  }) => readTypeScriptManifests(
    request(packageRoot: packageRoot, sections: sections, presence: presence),
    () => false,
  );

  Future<void> workspace(
    String manager, {
    Map<String, Object?>? manifest,
  }) async {
    await write('package.json', {
      'name': 'workspace',
      'private': true,
      'packageManager': manager == 'npm' ? 'npm@10.9.2' : 'pnpm@10.2.0',
      if (manager == 'npm') 'workspaces': ['packages/*'],
      ...?manifest,
    });
    if (manager == 'npm') {
      await write('package-lock.json', {
        'name': 'workspace',
        'lockfileVersion': 3,
        'packages': {
          '': {'name': 'workspace'},
          'packages/app': {'name': 'app'},
          'node_modules/app': {'resolved': 'packages/app', 'link': true},
        },
      });
    } else {
      await write('pnpm-workspace.yaml', 'packages:\n  - packages/*\n');
      await write(
        'pnpm-lock.yaml',
        "lockfileVersion: '9.0'\nimporters:\n  .: {}\n  packages/app: {}\n",
      );
    }
  }
}
