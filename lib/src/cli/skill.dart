import 'dart:io';

import '../bootstrap/skill_file.dart';
import 'cli_output.dart';
import 'invocation.dart';

String get skillBody =>
    '''---
name: archway
description: Use for architecture.yaml, file placement, imports, dependency changes, refactoring and architecture violations in Archway projects.
---

Run from the project root with root-relative paths. Planned files work too.
Init creates a v5 Dart app at ./ with empty scope. For TypeScript use
`init --template typescript` and prepare tsconfig.json. Mixed policies can
declare both adapters. TypeScript and mixed checks require system Node
and `setup typescript`. Keep prior components for rollback.
Save policy, release and readers before upgrading. Adapt readers to JSON v7,
including path priority_unknown, then set the Dart root version to 5 manually.
Run archway validate before check. Restore all saved inputs together to roll back.
Prepare packages before checking. Prepared Dart checks work offline without Node.

- Before creating or moving files, use `owner` or `node --path` for responsibility, public API and grants. Explore layers with `subsystem`.
- Before importing, use `allows --paths` from consumer to target. Module grants alone do not guarantee file access. Use `--dependency` for named dependencies.
- Queries evaluate policy only. Run `check` after changes on a prepared project for actual and transitive dependencies. Request full evidence only as needed.
- Validate policy edits. Do not relax boundaries to bypass violations.

```text
${commandGrammar.join('\n')}
```

Use `archway COMMAND --help` for details and `archway --version` for identity.
Read JSON status, diagnostics and payload even on nonzero exit. Export sends diagnostics to stderr.
Use `export --actual` on prepared projects to map observed links. It publishes a map on `ok`, `negative` and `incomplete`.
Read the status on exit 2. Only `incomplete` publishes a map. For `invalid_policy` or `error`, follow the diagnostics.

${CliStatus.values.map((status) => '${status.wireName}=${status.exitCode}').join(', ')}

Inspect policy_decision, reason and rule_pointer for permissions. Only allowed confirms permission.
Review violations and unknowns even when analysis is incomplete.
''';

CliOutcome syncSkill(Invocation invocation, String root) {
  final skill = SkillFile(
    skillBody,
    directory: invocation.options['--dir'] ?? defaultSkillDirectory,
  );
  final identity = CliIdentity('skill', root);
  try {
    final result = skill.sync(
      root,
      check: invocation.options.containsKey('--check'),
    );
    final negative = {'missing', 'modified', 'outdated'}.contains(result);
    return CliOutcome(
      identity,
      negative ? CliStatus.negative : CliStatus.ok,
      {'path': skill.path, 'outcome': result},
      [
        if (result == 'modified')
          cliDiagnostic(
            'SKILL_MODIFIED',
            'warning',
            'Local changes preserved. Move the file aside before syncing.',
            path: skill.path,
          ),
      ],
    );
  } on FileSystemException catch (error) {
    return CliOutcome(identity, CliStatus.error, null, [
      cliDiagnostic(
        'SKILL_IO_FAILED',
        'error',
        error.toString(),
        path: skill.path,
      ),
    ]);
  }
}
