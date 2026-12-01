import 'package:path/path.dart' as p;

import '../plan/policy_definition.dart';
import 'dart_provenance.dart';
import 'dart_provenance_inputs.dart';
import 'dart_resources.dart';
import 'project_evidence.dart';

/// Each bounded synchronous transaction releases text and YAML before yielding.
/// Only eager compact facts and attributed issues cross the SDK await boundary.
Future<({List<PackageDependencyFact> rows, List<Map<String, Object?>> issues})>
acquireDeclarations(
  ProjectRequest request,
  DartResources resources,
  bool Function() cancelled,
) async {
  final rows = <PackageDependencyFact>[];
  final issues = <Map<String, Object?>>[];
  for (final selection in request.selectedDependencies) {
    final path = selection.root == './'
        ? 'pubspec.yaml'
        : '${selection.root}pubspec.yaml';
    if (cancelled()) {
      issues.add(_unknown(selection, path, 'Inspection cancelled.'));
      continue;
    }
    final acquired = _readBinding(
      request,
      selection,
      path,
      resources,
      cancelled,
    );
    rows.addAll(acquired.rows);
    issues.addAll(acquired.issues);
    // Deliver cancellation between bindings and before even warm SDK preparation.
    await Future<void>.delayed(Duration.zero);
  }
  return (rows: rows, issues: issues);
}

// The read/decode/admit transaction must finish synchronously before its caller
// yields, so text, YAML and lazy iterators cannot enter the outer async frame.
// Cancellation and whole-document failure share this single admission boundary.
// ignore: source-lines-of-code, number-of-parameters, halstead-volume, cyclomatic-complexity
({List<PackageDependencyFact> rows, List<Map<String, Object?>> issues})
_readBinding(
  ProjectRequest request,
  PackageDependencySelection selection,
  String path,
  DartResources resources,
  bool Function() cancelled,
) {
  final rows = <PackageDependencyFact>[];
  final issues = <Map<String, Object?>>[];
  try {
    if (cancelled()) throw const FormatException('Inspection cancelled.');
    final native = p.join(request.selection.root, path);
    final text = readProvenanceText(
      native,
      ProvenanceOwner.sourceManifest,
      resources,
    );
    if (cancelled()) throw const FormatException('Inspection cancelled.');
    final document = parseProvenanceYaml(
      text,
      native,
      ProvenanceOwner.sourceManifest,
    );
    if (cancelled()) throw const FormatException('Inspection cancelled.');
    if (document is! Map<Object?, Object?>) {
      throw const FormatException('Manifest must be a mapping.');
    }
    final section = document['dependencies'];
    if (section != null) {
      if (section is! Map<Object?, Object?>) {
        throw const FormatException('Dependencies must be a mapping.');
      }
      for (final name in section.keys) {
        if (!isDependencyName(name)) {
          issues.add(
            _unknown(selection, path, 'Invalid dependencies name $name.'),
          );
          continue;
        }
        rows.add((
          root: selection.root,
          section: 'dependencies',
          name: name as String,
          path: path,
        ));
      }
    }
    if (cancelled()) throw const FormatException('Inspection cancelled.');
  } on Object catch (error) {
    return (
      rows: const [],
      issues: [_unknown(selection, path, error.toString())],
    );
  }
  return (rows: rows, issues: issues);
}

Map<String, Object?> _unknown(
  PackageDependencySelection selection,
  String path,
  String detail,
) => {
  'code': 'PACKAGE_DEPENDENCY_ANALYSIS_FAILED',
  'message': 'Cannot analyze dependencies in $path: $detail',
  'path': path,
  'rule_pointer': selection.sectionPointer,
};
