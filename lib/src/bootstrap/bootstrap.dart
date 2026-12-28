import 'dart:io';
import 'dart:async';

import 'package:path/path.dart' as p;

import '../io/file_output.dart';
import 'skill_file.dart';
import 'policy_version.g.dart';

class Bootstrap {
  Future<InitResult> initialize(
    String root,
    String template,
    bool dryRun, {
    String? skillBody,
  }) async {
    final policy = _starter(template);
    root = await _prepareRoot(root);
    final skill = skillBody == null ? null : SkillFile(skillBody);
    final files = [
      policy,
      if (skill != null) PlannedFile(skill.path, skill.content),
    ];
    final conflicts = await _findTargetConflicts(root);
    if (skill != null && skill.exists(root)) {
      conflicts.add(
        InitDiagnostic(
          'INIT_TARGET_EXISTS',
          'Skill already exists. Use --no-skill to keep it.',
          skill.path,
        ),
      );
    }
    if (conflicts.isNotEmpty || dryRun) {
      return InitResult(
        template: template,
        dryRun: dryRun,
        outcome: conflicts.isEmpty ? 'planned' : 'conflict',
        conflictingPaths: [for (final d in conflicts) d.path],
        files: files,
        diagnostics: conflicts,
      );
    }
    return _createFiles(root, template, files, skill);
  }
}

Future<String> _prepareRoot(String root) async {
  _fault('beforePrepare', root);
  root = await Directory(root).resolveSymbolicLinks();
  if (!await Directory(root).exists()) {
    throw FileSystemException('Root is not a directory', root);
  }
  return root;
}

Future<List<InitDiagnostic>> _findTargetConflicts(String root) async {
  // Listing reports inaccessible roots instead of silently treating a failed
  // stat as absence. Names alone suffice, including directories/dangling links.
  final matches = <String>[];
  final uppercase = RegExp('[A-Z]');
  await for (final entry in Directory(root).list(followLinks: false)) {
    final name = entry.path.split(Platform.pathSeparator).last;
    // Fold ASCII only, regardless of the host filesystem.
    final folded = name.replaceAllMapped(
      uppercase,
      (match) => (match[0] as String).toLowerCase(),
    );
    if (folded == _policy.path) matches.add(name);
  }
  return [
    if (matches.isNotEmpty)
      InitDiagnostic(
        'INIT_TARGET_EXISTS',
        'A startup target already exists: ${(matches..sort()).join(', ')}. Init never overwrites or merges it.',
        _policy.path,
      ),
  ];
}

InitResult _createFiles(
  String root,
  String template,
  List<PlannedFile> files,
  SkillFile? skill,
) {
  final created = <String>[];
  var path = _policy.path;
  try {
    for (final file in files) {
      path = file.path;
      final target = _reserve(root, path, skill);
      created.add(path);
      _fault('beforeWrite', path);
      writeFileOutput(target, file.content);
    }
  } on FileSystemException catch (error) {
    final residual = created.where((name) => _remains(root, name)).toList();
    return InitResult(
      template: template,
      dryRun: false,
      files: files,
      outcome: residual.isEmpty ? 'rolled_back' : 'partial',
      createdPaths: created,
      residualPaths: residual,
      conflictingPaths: !created.contains(path) && error is PathExistsException
          ? [path]
          : const [],
      diagnostics: _writeDiagnostics(error, path, residual),
    );
  }
  return InitResult(
    template: template,
    dryRun: false,
    files: files,
    outcome: 'created',
    createdPaths: created,
  );
}

File _reserve(String root, String path, SkillFile? skill) {
  _fault('beforeCreate', path);
  final target = skill != null && path == skill.path
      ? skill.target(root, createParents: true)
      : File(p.join(root, path));
  return target..createSync(exclusive: true);
}

bool _remains(String root, String path) {
  final target = File(p.join(root, path));
  try {
    return target.parent
        .listSync(followLinks: false)
        .any((entry) => p.basename(entry.path) == p.basename(target.path));
  } on FileSystemException {
    // An unreadable directory cannot establish that the created path is gone.
    return true;
  }
}

List<InitDiagnostic> _writeDiagnostics(
  FileSystemException error,
  String currentPath,
  List<String> residual,
) => [
  InitDiagnostic('INIT_WRITE_FAILED', error.toString(), currentPath),
  for (final path in residual)
    InitDiagnostic(
      'INIT_ROLLBACK_FAILED',
      'Init leaves created paths in place after failure. Inspect this residual path and decide manually whether to remove or recover it.',
      path,
    ),
];

const _policy = PlannedFile(
  'architecture.yaml',
  '# Archway: dart template\nversion: $policyVersion\nsubsystems: []\nprojects:\n  - id: app\n    adapter: dart\n    package_roots: [./]\nscope: []\nexclude: []\nnodes: []\n',
);

class PlannedFile {
  final String path;
  final String content;
  const PlannedFile(this.path, this.content);
}

class InitResult {
  final String template;
  final bool dryRun;
  final String outcome;
  final List<PlannedFile> files;
  final List<String> createdPaths;
  final List<String> residualPaths;
  final List<String> conflictingPaths;
  final List<InitDiagnostic> diagnostics;
  const InitResult({
    required this.template,
    required this.dryRun,
    required this.outcome,
    required this.files,
    this.createdPaths = const [],
    this.residualPaths = const [],
    this.conflictingPaths = const [],
    this.diagnostics = const [],
  });
  List<PlannedFile> get plannedFiles => dryRun ? files : const [];
  List<String> get plannedPaths => files.map((f) => f.path).toList();
}

class InitDiagnostic {
  final String code;
  final String message;
  final String path;
  const InitDiagnostic(this.code, this.message, this.path);
}

// Fault injection remains private to this owning module, with no CLI option
// or supported embedding interface. Tests observe initialize's returned outcome.
void _fault(String stage, String path) {
  final fault =
      Zone.current[#archwayBootstrapFault] as void Function(String, String)?;
  fault?.call(stage, path);
}

PlannedFile _starter(String template) => switch (template) {
  'dart' => _policy,
  'typescript' => PlannedFile(
    _policy.path,
    '# Archway: typescript template\nversion: $policyVersion\nsubsystems: []\nprojects:\n  - id: app\n    adapter: typescript\n    package_roots: [./]\n    tsconfig: tsconfig.json\nscope: []\nexclude: []\nnodes: []\n',
  ),
  _ => throw UnsupportedError(
    'Expected a Dart or TypeScript initialization template.',
  ),
};
