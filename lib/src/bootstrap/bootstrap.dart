import 'dart:io';
import 'dart:async';

import 'package:path/path.dart' as p;

import '../io/file_output.dart';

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
        conflictingPaths: conflicts.isEmpty ? const [] : [_policy.path],
        plannedFiles: dryRun ? const [_policy] : const [],
        diagnostics: conflicts,
      );
    }
    return _createPolicy(root, template);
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

InitResult _createPolicy(String root, String template) {
  final path = _policy.path;
  final target = File(p.join(root, path));
  var created = false;
  try {
    _fault('beforeCreate', path);
    target.createSync(exclusive: true);
    created = true;
    _fault('beforeWrite', path);
    writeFileOutput(target, _policy.content);
  } on FileSystemException catch (error) {
    final residual = created && _policyRemains(root)
        ? [path]
        : const <String>[];
    return InitResult(
      template: template,
      dryRun: false,
      outcome: residual.isEmpty ? 'rolled_back' : 'partial',
      createdPaths: created ? [path] : const [],
      residualPaths: residual,
      conflictingPaths: !created && error is PathExistsException
          ? [path]
          : const [],
      diagnostics: _writeDiagnostics(error, path, residual),
    );
  }
  return InitResult(
    template: template,
    dryRun: false,
    outcome: 'created',
    createdPaths: [path],
  );
}

bool _policyRemains(String root) {
  try {
    return Directory(root)
        .listSync(followLinks: false)
        .any((entry) => p.basename(entry.path) == _policy.path);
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
  '# Archway: dart template\nversion: 3\nsubsystems: []\nprojects: []\nscope: []\nexclude: []\nnodes: []\n',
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
  List<String> get plannedPaths => [_policy.path];
}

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
