import 'dart:io';
import 'dart:async';

import 'package:path/path.dart' as p;

import '../io/file_output.dart';

/// Owns startup file contents and the two-file initialization operation.
class Bootstrap {
  Future<InitResult> initialize(
    String root,
    String template,
    bool dryRun,
  ) async {
    if (template != 'dart') {
      throw UnsupportedError(
        'Only the Dart initialization template is supported.',
      );
    }
    root = await _prepareRoot(root);
    final conflicts = await _findTargetConflicts(root);
    if (conflicts.isNotEmpty || dryRun) {
      return InitResult(
        template: template,
        dryRun: dryRun,
        outcome: conflicts.isEmpty ? 'planned' : 'conflict',
        conflictingPaths: [
          for (final conflict in conflicts) conflict.path as String,
        ],
        plannedFiles: dryRun ? _startupFiles.toList() : const [],
        diagnostics: conflicts,
      );
    }
    return _createStartupFiles(root, template);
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
  final present = <String, List<String>>{};
  await for (final entry in Directory(root).list(followLinks: false)) {
    final name = entry.path.split(Platform.pathSeparator).last;
    // Only init's two fixed ASCII names use this conservative collision rule.
    final folded = name.replaceAllMapped(
      RegExp('[A-Z]'),
      (match) => (match[0] as String).toLowerCase(),
    );
    (present[folded] ??= []).add(name);
  }
  return [
    for (final file in _startupFiles)
      if (present[file.path.toLowerCase()] case final matches?)
        InitDiagnostic(
          'INIT_TARGET_EXISTS',
          'A startup target already exists: ${(matches..sort()).join(', ')}. Init never overwrites or merges it.',
          file.path,
        ),
  ];
}

// Exclusive creation records its path before writing; the same operation keeps
// the failing path and reports residuals without deleting or restoring files.
// ignore: halstead-volume
InitResult _createStartupFiles(String root, String template) {
  final created = <String>[];
  String? currentPath;
  try {
    for (final file in _startupFiles) {
      currentPath = file.path;
      _fault('beforeCreate', file.path);
      final target = File(p.join(root, file.path));
      target.createSync(exclusive: true);
      created.add(file.path);
      _fault('beforeWrite', file.path);
      writeFileOutput(target, file.content);
    }
  } on FileSystemException catch (error) {
    final residual = _remainingCreatedPaths(root, created);
    return InitResult(
      template: template,
      dryRun: false,
      outcome: residual.isEmpty ? 'rolled_back' : 'partial',
      createdPaths: created,
      residualPaths: residual,
      conflictingPaths: error is PathExistsException && currentPath != null
          ? [currentPath]
          : const [],
      diagnostics: _writeDiagnostics(error, currentPath, residual),
    );
  }
  return InitResult(
    template: template,
    dryRun: false,
    outcome: 'created',
    createdPaths: created,
  );
}

List<String> _remainingCreatedPaths(String root, List<String> created) {
  try {
    final remaining = Directory(root)
        .listSync(followLinks: false)
        .map((entry) => p.basename(entry.path))
        .toSet();
    return created.where(remaining.contains).toList();
  } on FileSystemException {
    // An unreadable directory cannot establish that a created path is gone.
    return created.toList();
  }
}

List<InitDiagnostic> _writeDiagnostics(
  FileSystemException error,
  String? currentPath,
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

const _startupFiles = [
  PlannedFile(
    'architecture.yaml',
    '# Archway: dart template\nversion: 2\nsubsystems: []\nprojects: []\nscope: []\nexclude: []\nnodes: []\n',
  ),
  PlannedFile('ARCHITECTURE.md', _guide),
];

class PlannedFile {
  final String path;
  final String content;
  const PlannedFile(this.path, this.content);
}

class InitResult {
  final String template;
  final bool dryRun;
  final String outcome;
  final List<PlannedFile> plannedFiles;
  final List<String> createdPaths;
  final List<String> residualPaths;
  final List<String> conflictingPaths;
  final List<InitDiagnostic> diagnostics;
  const InitResult({
    required this.template,
    required this.dryRun,
    required this.outcome,
    this.plannedFiles = const [],
    this.createdPaths = const [],
    this.residualPaths = const [],
    this.conflictingPaths = const [],
    this.diagnostics = const [],
  });
  List<String> get plannedPaths =>
      List<String>.unmodifiable(_startupFiles.map((file) => file.path));
}

const _guide = '''# Architecture agent workflow

1. Select the repository explicitly with `archway --root ROOT`. Read commands
   use `architecture.yaml` unless you choose `--policy PATH`. No parent search
   occurs. If either startup file exists, inspect it and ask the user whether
   to keep it or recover it manually. Init never overwrites or merges files.
2. Agree the architecture plan before changing application code. An empty
   policy is a starting point, not a description of the application.
3. Use `archway validate`, `archway node`, `archway node ID`, and
   `archway owner PATH` to obtain complete direct context for proposed files.
4. Check every proposed file dependency with `archway allows --paths FROM TO`.
   Module permission alone does not expose a private target file.
5. Run `archway check` and the application's own tests after changes.
   Incomplete analysis is not a clean result; retain and address known violations.
6. Ask for separate approval before changing policy. Never weaken policy
   automatically to make implementation pass.

You may manually add a pointer to this guide in AGENTS.md after review.
Init does not edit AGENTS.md, CI, or editor settings. Two-file creation is not
crash-atomic; init leaves created files in place after failure. Inspect reported
residual paths and decide manually whether to keep, recover, or remove them.
''';

class InitDiagnostic {
  final String code;
  final String message;
  final String? path;
  const InitDiagnostic(this.code, this.message, this.path);
}

// Fault injection remains private to this owning module, with no CLI option
// or supported embedding interface. Tests observe initialize's returned outcome.
void _fault(String stage, String path) {
  final fault =
      Zone.current[#archwayBootstrapFault] as void Function(String, String)?;
  fault?.call(stage, path);
}
