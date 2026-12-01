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
      issues.addAll(_bindingUnknowns(selection, path, 'Inspection cancelled.'));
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
// Whole-document admission and independent eager section transactions stay together
// so no text/YAML escapes into an async frame or section fault clears prior rows.
// ignore: source-lines-of-code, number-of-parameters, halstead-volume, cyclomatic-complexity, maintainability-index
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
  final Map<Object?, Object?> document;
  try {
    if (cancelled()) throw const FormatException('Inspection cancelled.');
    final native = p.normalize(p.join(request.selection.root, path));
    final text = readProvenanceText(
      native,
      ProvenanceOwner.sourceManifest,
      resources,
    );
    if (cancelled()) throw const FormatException('Inspection cancelled.');
    final parsed = parseProvenanceYaml(
      text,
      native,
      ProvenanceOwner.sourceManifest,
    );
    if (cancelled()) throw const FormatException('Inspection cancelled.');
    if (parsed is! Map<Object?, Object?>) {
      throw const FormatException('Manifest must be a mapping.');
    }
    document = parsed;
  } on Object catch (error) {
    return (
      rows: const [],
      issues: _bindingUnknowns(selection, path, error.toString()),
    );
  }
  for (final entry in selection.sections.entries) {
    final sectionName = entry.key;
    final sectionRows = <PackageDependencyFact>[];
    final sectionIssues = <Map<String, Object?>>[];
    try {
      if (cancelled()) throw const FormatException('Inspection cancelled.');
      final section = document[sectionName];
      if (section != null && section is! Map<Object?, Object?>) {
        throw FormatException('$sectionName must be a mapping.');
      }
      for (final name
          in (section as Map<Object?, Object?>?)?.keys ?? <Object?>[]) {
        if (!isDependencyName(name)) {
          sectionIssues.add(
            _unknown(
              entry.value,
              sectionName,
              path,
              'Invalid $sectionName name $name.',
            ),
          );
          continue;
        }
        sectionRows.add((
          root: selection.root,
          section: sectionName,
          name: name as String,
          path: path,
        ));
      }
      if (cancelled()) throw const FormatException('Inspection cancelled.');
      rows.addAll(sectionRows);
      issues.addAll(sectionIssues);
    } on Object catch (error) {
      issues.add(_unknown(entry.value, sectionName, path, error.toString()));
    }
  }
  return (rows: rows, issues: issues);
}

List<Map<String, Object?>> _bindingUnknowns(
  PackageDependencySelection selection,
  String path,
  String detail,
) => [
  for (final entry in selection.sections.entries)
    _unknown(entry.value, entry.key, path, detail),
];

Map<String, Object?> _unknown(
  String pointer,
  String section,
  String path,
  String detail,
) => {
  'code': 'PACKAGE_DEPENDENCY_ANALYSIS_FAILED',
  'message': 'Cannot analyze $section in $path ($pointer): $detail',
  'path': path,
  'rule_pointer': pointer,
};
