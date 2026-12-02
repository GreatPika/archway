import 'package:path/path.dart' as p;

import '../plan/policy_definition.dart';
import '../plan/pub_policy_codec.dart';
import 'dart_provenance.dart';
import 'dart_provenance_inputs.dart';
import 'dart_resources.dart';
import 'project_evidence.dart';
import 'physical_paths.dart';

/// Each bounded synchronous transaction releases text and YAML before yielding.
/// Only eager compact facts and attributed issues cross the SDK await boundary.
// Binding order, cancellation and compact occurrence publication share this
// coordinator so each file completes before its event-loop handoff.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index
Future<({PackageDeclarationIndex index, List<Map<String, Object?>> issues})>
acquireDeclarations(
  ProjectRequest request,
  DartResources resources,
  bool Function() cancelled,
) async {
  final index = <String, PackageDeclarationRoot>{};
  final issues = <Map<String, Object?>>[];
  for (final selection in request.selectedDependencies) {
    final prefix = selection.root == './' ? '' : selection.root;
    final overrides = selection.sections['dependency_overrides'];
    final files = [
      (path: '${prefix}pubspec.yaml', selection: selection, optional: false),
      if (overrides != null)
        (
          path: '${prefix}pubspec_overrides.yaml',
          selection: (
            root: selection.root,
            sections: {'dependency_overrides': overrides},
          ),
          optional: true,
        ),
    ];
    for (final file in files) {
      if (cancelled()) {
        issues.addAll(
          _bindingUnknowns(file.selection, file.path, 'Inspection cancelled.'),
        );
        continue;
      }
      final acquired = _readBinding(
        request,
        file.selection,
        file.path,
        resources,
        cancelled,
        optional: file.optional,
      );
      final previousRoot = index[selection.root];
      final collections = <String, PackageDeclarationCollection>{
        ...?previousRoot?.collections,
      };
      for (final collection in acquired.collections.entries) {
        final previous = collections[collection.key];
        final names = <String, List<PackageDependencyOccurrence>>{
          for (final entry
              in previous?.names.entries ??
                  <MapEntry<String, List<PackageDependencyOccurrence>>>[])
            entry.key: [...entry.value],
        };
        for (final name in collection.value.entries) {
          names.putIfAbsent(name.key, () => []).addAll(name.value);
        }
        collections[collection.key] = PackageDeclarationCollection(
          names,
          mainNamesComplete:
              !file.optional || (previous?.mainNamesComplete ?? false),
        );
      }
      final canonical = acquired.canonical;
      index[selection.root] = PackageDeclarationRoot(
        collections,
        mainManifest: file.optional
            ? previousRoot?.mainManifest
            : canonical == null
            ? null
            : (
                canonical: canonical,
                path: publicPhysicalPath(
                  repositoryRelativePath(request.selection.root, canonical),
                ),
              ),
      );
      issues.addAll(acquired.issues);
      // The complete transaction has dropped native text/YAML before yielding.
      await Future<void>.delayed(Duration.zero);
    }
  }
  return (index: index, issues: issues);
}

// The read/decode/admit transaction must finish synchronously before its caller
// yields, so text, YAML and lazy iterators cannot enter the outer async frame.
// Whole-document admission and independent eager section transactions stay together
// so no text/YAML escapes into an async frame or section fault clears prior rows.
// ignore: source-lines-of-code, number-of-parameters, halstead-volume, cyclomatic-complexity, maintainability-index
({
  Map<String, Map<String, List<PackageDependencyOccurrence>>> collections,
  List<Map<String, Object?>> issues,
  String? canonical,
})
_readBinding(
  ProjectRequest request,
  PackageDependencySelection selection,
  String path,
  DartResources resources,
  bool Function() cancelled, {
  required bool optional,
}) {
  final collections =
      <String, Map<String, List<PackageDependencyOccurrence>>>{};
  final issues = <Map<String, Object?>>[];
  final Map<Object?, Object?> document;
  String? canonical;
  try {
    if (cancelled()) throw const FormatException('Inspection cancelled.');
    final native = p.normalize(p.join(request.selection.root, path));
    final input = resources.readTextInput(native);
    canonical = input.canonicalPath;
    final text = input.text;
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
    if (optional && error is ConfirmedAbsentInput) {
      return (collections: const {}, issues: const [], canonical: null);
    }
    return (
      canonical: canonical,
      collections: const {},
      issues: _bindingUnknowns(selection, path, error.toString()),
    );
  }
  for (final entry in selection.sections.entries) {
    final sectionName = entry.key;
    final names = <String, List<PackageDependencyOccurrence>>{};
    final sectionIssues = <Map<String, Object?>>[];
    try {
      if (cancelled()) throw const FormatException('Inspection cancelled.');
      final section = document[sectionName];
      if (section != null && section is! Map<Object?, Object?>) {
        throw FormatException('$sectionName must be a mapping.');
      }
      for (final name
          in (section as Map<Object?, Object?>?)?.keys ?? <Object?>[]) {
        if (!isPubDependencyName(name)) {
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
        names
            .putIfAbsent(name as String, () => [])
            .add(PackageDependencyOccurrence(path));
      }
      if (cancelled()) throw const FormatException('Inspection cancelled.');
      collections[sectionName] = names;
      issues.addAll(sectionIssues);
    } on Object catch (error) {
      issues.add(_unknown(entry.value, sectionName, path, error.toString()));
    }
  }
  return (collections: collections, issues: issues, canonical: canonical);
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
