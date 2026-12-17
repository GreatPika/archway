import 'package:path/path.dart' as p;

import '../../io/physical_paths.dart';

import '../../core/plan/policy_definition.dart';
import '../../core/plan/repository_path.dart';
import 'project_format.dart';
import 'provenance.dart';
import 'provenance_inputs.dart';
import 'resources.dart';
import '../../core/assessment/project_evidence.dart';
import '../../observations/physical_paths.dart';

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
  final roots = <String, _DeclarationRootBuilder>{};
  final issues = <Map<String, Object?>>[];
  final demands = <_PathDemand?>[];
  // Only path constraints can demand targets. Reuse selected MAIN names when a
  // fresh target read matches the canonical path and content identity.
  final targetNames =
      request.selectedDependencies.any(
        (selection) => selection.constraints.isNotEmpty,
      )
      ? <(String, String), _TargetName>{}
      : null;
  final work = {
    for (final selection in request.selectedDependencies)
      selection.root: selection,
  };
  for (final root in {
    ...request.structuralPackageRoots,
    ...request.mainPresenceRoots,
    ...request.mainNameRoots,
  }) {
    work.putIfAbsent(
      root,
      () => (root: root, sections: const {}, constraints: const {}),
    );
  }
  for (final selection in work.values) {
    final builder = roots.putIfAbsent(
      selection.root,
      _DeclarationRootBuilder.new,
    );
    builder.selectedForDeclarations = selection.sections.isNotEmpty;
    builder.nativeSections = selection.sections.keys.toSet();
    builder.presence = request.mainPresenceRoots.contains(selection.root);
    final mainSelection = (
      root: selection.root,
      sections: {
        if (builder.presence)
          for (final section in dartProjectFormat.declarationSections.keys)
            section: selection.sections[section] ?? selection.root,
        ...selection.sections,
      },
      constraints: selection.constraints,
    );
    if (request.structuralPackageRoots.contains(selection.root) &&
        !cancelled()) {
      try {
        builder.directory = resources.canonicalPath(
          _nativeBindingPath(request.selection.root, selection.root),
          expectedKind: 'directory',
        );
      } on Object {
        // Directory identity is independent of MAIN document/name validity.
      }
    }
    final prefix = selection.root == './' ? '' : selection.root;
    final overrides = selection.sections[dartOverrideSection];
    final files = [
      (
        path: '$prefix${dartProjectFormat.mainManifestBasename}',
        selection: mainSelection,
        optional: false,
      ),
      if (overrides != null)
        (
          path: '${prefix}pubspec_overrides.yaml',
          selection: (
            root: selection.root,
            sections: {dartOverrideSection: overrides},
            constraints: {
              dartOverrideSection:
                  selection.constraints[dartOverrideSection] ?? const {},
            },
          ),
          optional: true,
        ),
    ];
    for (final file in files) {
      if (!file.optional) builder.path = file.path;
      if (cancelled()) {
        issues.addAll(
          _bindingUnknowns(
            file.selection,
            file.path,
            _declarationRefusal(
              const _DeclarationCancelled(),
              file.path,
              'cancellation guard',
            ),
            nativeSections: builder.nativeSections,
          ),
        );
        continue;
      }
      final acquired = _readBinding(
        request,
        file.selection,
        file.path,
        resources,
        cancelled,
        targetNames,
        demands,
        optional: file.optional,
        nativeSections: builder.nativeSections,
      );
      builder.files.add(acquired.collections);
      if (!file.optional) {
        builder.mainFact = acquired.mainFact;
        builder.main = acquired.nativeComplete;
        builder.rawMain = acquired.rawComplete;
        final canonical = acquired.canonical;
        builder.manifest = canonical == null
            ? null
            : (
                canonical: canonical,
                path: publicPhysicalPath(
                  repositoryRelativePath(request.selection.root, canonical),
                ),
              );
      }
      issues.addAll(acquired.issues);
      // All native text/YAML has ended inside the synchronous transaction.
      await Future<void>.delayed(Duration.zero);
    }
  }
  // Source-first: demands are reduced in place without shifting a growing list.
  for (var i = 0; targetNames != null && i < demands.length; i++) {
    {
      final demand =
          demands[i] ?? (throw StateError('Demand was already consumed.'));
      final detail = _resolveDemand(
        request,
        demand,
        resources,
        cancelled,
        targetNames,
      );
      demand.occurrences[demand.position] = PackageDependencyOccurrence(
        demand.path,
        detail: detail,
        main: demand.main,
      );
      demands[i] = null;
    }
    await Future<void>.delayed(Duration.zero);
  }
  return (
    index: {for (final root in roots.entries) root.key: root.value.freeze()},
    issues: issues,
  );
}

class _DeclarationRootBuilder {
  final files = <Map<String, Map<String, List<PackageDependencyOccurrence>>>>[];
  Set<String> main = const {};
  Set<String> rawMain = const {};
  Set<String> nativeSections = const {};
  bool presence = false;
  String? path;
  ({String canonical, String? path})? manifest;
  PackageMainFact? mainFact;
  String? directory;
  bool selectedForDeclarations = false;

  // Freeze one primary index and reference its objects from the MAIN view.
  // ignore: halstead-volume
  PackageDeclarationRoot freeze() {
    final collections =
        <String, Map<String, List<PackageDependencyOccurrence>>>{};
    for (final file in files) {
      for (final collection in file.entries) {
        final names = collections.putIfAbsent(collection.key, () => {});
        for (final name in collection.value.entries) {
          names.putIfAbsent(name.key, () => []).addAll(name.value);
        }
      }
    }
    final frozen = {
      for (final entry in collections.entries)
        entry.key: PackageDeclarationCollection(
          entry.value,
          mainNamesComplete: main.contains(entry.key),
          mainSourceNamesComplete: rawMain.contains(entry.key),
          selectedForDeclarations: nativeSections.contains(entry.key),
        ),
    };
    return PackageDeclarationRoot(
      frozen,
      mainManifest: manifest,
      mainFact: mainFact,
      mainPath: path,
      mainPresence: presence
          ? [
              for (final section in dartProjectFormat.declarationSections.keys)
                frozen[section] ??
                    PackageDeclarationCollection(
                      const {},
                      mainNamesComplete: false,
                    ),
            ]
          : null,
      canonicalDirectory: directory,
      selectedForDeclarations: selectedForDeclarations,
    );
  }
}

// Cancellation is an observed guard result, never inferred from failure prose.
class _DeclarationCancelled implements Exception {
  const _DeclarationCancelled();
}

class _InvalidDependencyName implements Exception {
  final String section;
  final int position;
  const _InvalidDependencyName(this.section, this.position);
}

class _PathDemand {
  final String path;
  final String native;
  final String name;
  final DependencyPathConstraint constraint;
  final List<PackageDependencyOccurrence> occurrences;
  final int position;
  final bool main;
  _PathDemand(
    this.path,
    this.native,
    this.name,
    this.constraint,
    this.occurrences,
    this.position,
    this.main,
  );
}

typedef _TargetName = ({
  String? name,
  String status,
  DeclarationInputRefusal? refusal,
});

_TargetName _targetName(Object? document) {
  if (document is! Map<Object?, Object?>) {
    return (name: null, status: 'invalid', refusal: null);
  }
  final name = document['name'];
  return (
    name: name is String ? name : null,
    status: dartProjectFormat.nativeNames.admits(name) ? 'valid' : 'invalid',
    refusal: null,
  );
}

// A synchronous demand releases bytes/errors before yielding. Root/name/entry
// guards and compact result publication form one ordered native transaction.
// ignore: number-of-parameters, source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index
DeclarationPathDetail _resolveDemand(
  ProjectRequest request,
  _PathDemand demand,
  DartResources resources,
  bool Function() cancelled,
  Map<(String, String), _TargetName> names,
) {
  var stage = 'roots';
  var native = demand.native;
  var operation = 'canonicalPath(directory)';
  DeclarationInputRefusal? refusal;
  DeclarationInputRefusal? candidateRefusal;
  String resource(String path) =>
      _declarationResource(request.selection.root, path);
  final matched = <(String, String)>[];
  var rootCandidatesComplete = true;
  ({String canonical, String? path})? manifest;
  DeclarationPathDetail result(String status, {String? entry}) =>
      DeclarationPathDetail(
        stage,
        status,
        targets: matched,
        manifest: manifest,
        entry: entry,
        rootCandidatesComplete: rootCandidatesComplete,
        refusal:
            refusal ??
            (stage == 'roots' || status == 'valid' ? candidateRefusal : null),
      );
  try {
    void guard() {
      if (cancelled()) {
        throw const _DeclarationCancelled();
      }
    }

    guard();
    final actual = resources.canonicalPath(
      demand.native,
      expectedKind: 'directory',
    );
    guard();
    for (final ref in demand.constraint.roots.keys) {
      guard();
      try {
        final permitted = resources.canonicalPath(
          _nativeBindingPath(request.selection.root, ref.$2),
          expectedKind: 'directory',
        );
        guard();
        if (repositoryRelativePath(request.selection.root, permitted) != null &&
            actual == permitted) {
          matched.add(ref);
        }
      } on Object catch (error) {
        if (!_knownTargetInvalid(error)) {
          rootCandidatesComplete = false;
          candidateRefusal ??= _declarationRefusal(
            error,
            resource(_nativeBindingPath(request.selection.root, ref.$2)),
            operation,
            location: (repository: request.selection.root, range: null),
          );
        }
      }
    }
    if (matched.isEmpty) {
      return result(rootCandidatesComplete ? 'invalid' : 'unknown');
    }
    stage = 'name';
    guard();
    native =
        '${demand.native}${p.separator}${dartProjectFormat.mainManifestBasename}';
    operation = 'readInput';
    final input = resources.readInput(native, packageMain: true);
    manifest = (
      canonical: input.canonicalPath,
      path: publicPhysicalPath(
        repositoryRelativePath(request.selection.root, input.canonicalPath),
      ),
    );
    guard();
    final key = (input.canonicalPath, input.observation.contentIdentity);
    final fact = names[key] ??= _decodeTargetName(
      input.bytes,
      input.canonicalPath,
      resource(input.canonicalPath),
    );
    refusal = fact.refusal;
    guard();
    if (fact.status != 'valid') return result(fact.status);
    if (fact.name != demand.name) return result('invalid');
    stage = 'entrypoint';
    guard();
    native = '${demand.native}${p.separator}${demand.constraint.entrypoint}';
    operation = 'canonicalPath(file)';
    final entry = resources.canonicalPath(native, expectedKind: 'file');
    guard();
    final relative = repositoryRelativePath(request.selection.root, entry);
    final portable = publicPhysicalPath(relative);
    if (!p.isWithin(actual, entry) ||
        portable == null ||
        normalizeRepositoryPath(portable, file: true) != relative) {
      return result('invalid');
    }
    return result('valid', entry: portable);
  } on Object catch (error) {
    refusal = _declarationRefusal(
      error,
      resource(native),
      operation,
      location: (repository: request.selection.root, range: null),
    );
    return result(_knownTargetInvalid(error) ? 'invalid' : 'unknown');
  }
}

// Registered roots use portable directory keys. Join their native components
// without the key's trailing slash, which native Windows alias lookup rejects.
String _nativeBindingPath(String repository, String root) =>
    p.joinAll([repository, if (root != './') ...p.posix.split(root)]);

_TargetName _decodeTargetName(List<int> bytes, String path, String resource) {
  var operation = 'decodeInputText';
  try {
    final text = decodeInputText(bytes);
    operation = 'loadYaml';
    return _targetName(
      parseProvenanceYaml(text, path, ProvenanceOwner.sourceManifest),
    );
  } on Object catch (error) {
    return (
      name: null,
      status: error is ProvenanceDataFailure || error is InputTextDataFailure
          ? 'invalid'
          : 'unknown',
      refusal: _declarationRefusal(error, resource, operation),
    );
  }
}

bool _knownTargetInvalid(Object error) =>
    error is ConfirmedAbsentInput ||
    error is NativeInputKindMismatch ||
    error is InvalidIntermediate ||
    error is ProvenanceDataFailure;

/// Only constrained occurrences demand native details; raw path text is retained.
String? _parsePathSource(Object? value) {
  if (value is! Map<Object?, Object?> ||
      value.keys.any((key) => key != 'path' && key != 'version')) {
    return null;
  }
  final path = value['path'];
  if (path is! String ||
      path.trim().isEmpty ||
      RegExp(r'[\x00-\x1f\x7f-\x9f]').hasMatch(path)) {
    return null;
  }
  final version = value['version'];
  if (version != null && version is! String) return null;
  return path;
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
  PackageMainFact mainFact,
  Set<String> nativeComplete,
  Set<String> rawComplete,
})
_readBinding(
  ProjectRequest request,
  PackageDependencySelection selection,
  String path,
  DartResources resources,
  bool Function() cancelled,
  Map<(String, String), _TargetName>? targetNames,
  List<_PathDemand?> demands, {
  required bool optional,
  required Set<String> nativeSections,
}) {
  final collections =
      <String, Map<String, List<PackageDependencyOccurrence>>>{};
  final issues = <Map<String, Object?>>[];
  final nativeComplete = <String>{};
  final rawComplete = <String>{};
  final Map<Object?, Object?> document;
  String? canonical;
  (String, String)? sourceKey;
  var mainFact = const PackageMainFact('unknown', null, 'unknown');
  var operation = 'readInput';
  String memoResource() => canonical == null
      ? path
      : _declarationResource(request.selection.root, canonical);
  try {
    if (cancelled()) {
      throw const _DeclarationCancelled();
    }
    final native = p.normalize(p.join(request.selection.root, path));
    final input = resources.readInput(native, packageMain: !optional);
    canonical = input.canonicalPath;
    if (targetNames != null && !optional) {
      sourceKey = (input.canonicalPath, input.observation.contentIdentity);
    }
    if (cancelled()) {
      throw const _DeclarationCancelled();
    }
    final String text;
    operation = 'decodeInputText';
    try {
      text = decodeInputText(input.bytes);
    } on InputTextDataFailure catch (error) {
      if (sourceKey != null) {
        targetNames?[sourceKey] = (
          name: null,
          status: 'invalid',
          refusal: _declarationRefusal(error, memoResource(), operation),
        );
      }
      rethrow;
    }
    if (cancelled()) {
      throw const _DeclarationCancelled();
    }
    operation = 'loadYaml';
    final parsed = parseProvenanceYaml(
      text,
      native,
      ProvenanceOwner.sourceManifest,
    );
    if (cancelled()) {
      throw const _DeclarationCancelled();
    }
    if (parsed is! Map<Object?, Object?>) {
      operation = 'manifest mapping validation';
      mainFact = const PackageMainFact('invalid', null, 'unknown');
      if (sourceKey != null) targetNames?[sourceKey] = _targetName(parsed);
      throw const DartDiagnosticFailure('Manifest must be a mapping.');
    }
    document = parsed;
    final name = _targetName(document);
    mainFact = PackageMainFact('valid', name.name, name.status);
    if (sourceKey != null) targetNames?[sourceKey] = name;
  } on Object catch (error) {
    if (error is ProvenanceDataFailure || error is InputTextDataFailure) {
      mainFact = const PackageMainFact('invalid', null, 'unknown');
    }
    if (sourceKey != null) {
      targetNames?.putIfAbsent(
        sourceKey,
        () => (
          name: null,
          status: error is ProvenanceDataFailure ? 'invalid' : 'unknown',
          refusal: _declarationRefusal(error, memoResource(), operation),
        ),
      );
    }
    if (optional && error is ConfirmedAbsentInput) {
      return (
        collections: const {},
        issues: const [],
        canonical: null,
        mainFact: mainFact,
        nativeComplete: nativeComplete,
        rawComplete: rawComplete,
      );
    }
    return (
      canonical: canonical,
      collections: const {},
      issues: _bindingUnknowns(
        selection,
        path,
        _declarationRefusal(
          error,
          path,
          operation,
          location: (repository: request.selection.root, range: null),
        ),
        nativeSections: nativeSections,
      ),
      mainFact: mainFact,
      nativeComplete: nativeComplete,
      rawComplete: rawComplete,
    );
  }
  for (final entry in selection.sections.entries) {
    final sectionName = entry.key;
    final names = <String, List<PackageDependencyOccurrence>>{};
    final sectionIssues = <Map<String, Object?>>[];
    try {
      if (cancelled()) {
        throw const _DeclarationCancelled();
      }
      final section = document[sectionName];
      if (section != null && section is! Map<Object?, Object?>) {
        rawComplete.add(sectionName);
        collections[sectionName] = names;
        throw DartDiagnosticFailure('$sectionName must be a mapping.');
      }
      var sectionPosition = 0;
      for (final name
          in (section as Map<Object?, Object?>?)?.keys ?? <Object?>[]) {
        sectionPosition++;
        if (!dartProjectFormat.nativeNames.admits(name)) {
          sectionIssues.add(
            _unknown(
              entry.value,
              sectionName,
              path,
              _declarationRefusal(
                _InvalidDependencyName(sectionName, sectionPosition),
                path,
                'section entry admission',
              ),
            ),
          );
          continue;
        }
        final constraint = selection.constraints[sectionName]?[name];
        final source = constraint == null
            ? null
            : _parsePathSource((section as Map<Object?, Object?>)[name]);
        final permittedSpelling =
            source != null && isConstrainedNativePath(source);
        final occurrences = names.putIfAbsent(name as String, () => []);
        final position = occurrences.length;
        occurrences.add(
          PackageDependencyOccurrence(
            path,
            main: !optional,
            detail: constraint == null
                ? null
                : DeclarationPathDetail(
                    'source',
                    permittedSpelling ? 'unknown' : 'invalid',
                  ),
          ),
        );
        if (constraint != null && permittedSpelling) {
          final nativeSource = '${request.selection.root}${p.separator}$path';
          demands.add(
            _PathDemand(
              path,
              p.isAbsolute(source)
                  ? source
                  : '${p.dirname(nativeSource)}${p.separator}$source',
              name,
              constraint,
              occurrences,
              position,
              !optional,
            ),
          );
        }
      }
      if (cancelled()) {
        throw const _DeclarationCancelled();
      }
      collections[sectionName] = names;
      nativeComplete.add(sectionName);
      rawComplete.add(sectionName);
      if (nativeSections.contains(sectionName)) issues.addAll(sectionIssues);
    } on Object catch (error) {
      if (nativeSections.contains(sectionName)) {
        issues.add(
          _unknown(
            entry.value,
            sectionName,
            path,
            _declarationRefusal(
              error,
              path,
              'declaration section acquisition',
              location: (
                repository: request.selection.root,
                range: provenanceYamlValueRange(document, sectionName, path),
              ),
            ),
          ),
        );
      }
    }
  }
  return (
    collections: collections,
    issues: issues,
    canonical: canonical,
    mainFact: mainFact,
    nativeComplete: nativeComplete,
    rawComplete: rawComplete,
  );
}

List<Map<String, Object?>> _bindingUnknowns(
  PackageDependencySelection selection,
  String path,
  DeclarationInputRefusal refusal, {
  Set<String>? nativeSections,
}) => [
  for (final entry in selection.sections.entries)
    if (nativeSections == null || nativeSections.contains(entry.key))
      _unknown(entry.value, entry.key, path, refusal),
];

// Pure projection of an already observed native resource; never repair a route.
String _declarationResource(String repository, String native) =>
    (hasNativeDotSegments(native)
        ? null
        : publicPhysicalPath(repositoryRelativePath(repository, native))) ??
    observedFileUri(native);

// Reduce only captured typed causes; arbitrary native exception bodies are unsafe.
// Whole-document, section and demanded input refusals use the same safe reduction.
// This exhaustive reduction keeps typed classification and safe recovery together.
// Obstruction identity, kind and traversal stage must stay with their repair; a
// separate formatter would hide which captured route facts actually justify it.
// A single projection keeps each safe YAML reason with its resource and recovery.
// ignore: cyclomatic-complexity, source-lines-of-code, halstead-volume, maintainability-index
DeclarationInputRefusal _declarationRefusal(
  Object failure,
  String input,
  String operation, {
  ({String repository, Map<String, Object?>? range})? location,
}) {
  final blocked = failure is InvalidIntermediate ? failure.path : null;
  final resource = blocked == null
      ? input
      : location == null
      ? observedFileUri(blocked)
      : _declarationResource(location.repository, blocked);
  final osCode = nativeFileSystemErrorCode(failure);
  final (reason, recovery) = switch (failure) {
    ProvenanceDataFailure() => (
      failure.cause.detail ?? 'Invalid YAML.',
      'Repair YAML syntax in $resource and rerun check.',
    ),
    ConfirmedAbsentInput() => (
      'Required input is absent.',
      'Restore the required manifest $resource and rerun check.',
    ),
    NativeInputKindMismatch() => (
      'Expected ${failure.expectedKind} at $resource; observed ${failure.observedKind ?? 'unknown kind'}.',
      'Replace ${failure.observedKind ?? 'unknown kind'} at $resource with a ${failure.expectedKind} and rerun check.',
    ),
    InvalidIntermediate() => (
      'Invalid intermediate filesystem component (${failure.kind}) blocks ${failure.targetFailure ? 'alias target' : 'prefix'} traversal.',
      'Restore a traversable directory or valid alias at $resource and rerun check.',
    ),
    InputTextDataFailure() => (
      'Invalid UTF-8.',
      'Save $resource as valid UTF-8 and rerun check.',
    ),
    _DeclarationCancelled() => (
      'Inspection cancelled.',
      'Rerun check after cancellation with stable selected manifests.',
    ),
    _InvalidDependencyName() => (
      'Invalid ${failure.section} name at entry ${failure.position}.',
      'Repair the invalid dependency name in $resource and rerun check.',
    ),
    DartDiagnosticFailure() => (
      failure.message,
      'Repair the manifest mapping in $resource and rerun check.',
    ),
    _ => (
      isDartInputReadFailure(failure)
          ? 'Input read failed${osCode == null ? '' : ' (OS code $osCode)'}.'
          : 'Declaration acquisition failed (${failure.runtimeType}).',
      isDartInputReadFailure(failure)
          ? 'Check access to $resource and rerun check against stable inputs.'
          : 'Rerun check against stable selected declaration inputs; inspect the reported operation if the failure persists.',
    ),
  };
  return DeclarationInputRefusal(
    resource,
    failure is ProvenanceDataFailure
        ? 'loadYaml'
        : failure is _DeclarationCancelled
        ? 'cancellation guard'
        : operation,
    reason,
    recovery,
    sourceRange: failure is ProvenanceDataFailure
        ? failure.sourceRange(resource)
        : failure is InvalidIntermediate
        ? null
        : location?.range,
  );
}

Map<String, Object?> _unknown(
  String pointer,
  String section,
  String path,
  DeclarationInputRefusal refusal,
) {
  return {
    'code': 'PACKAGE_DEPENDENCY_ANALYSIS_FAILED',
    'message':
        'Cannot analyze $section in $path ($pointer): ${refusal.operation}${refusal.resource == path ? '' : ' at ${refusal.resource}'}: ${refusal.reason}',
    'path': path,
    'rule_pointer': pointer,
    'source_range': refusal.sourceRange,
    'recovery_hints': [refusal.recoveryHint],
  };
}
