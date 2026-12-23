// Directive resolution joins compiler states with part, SDK, pub and physical-path evidence at this boundary.
// ignore_for_file: number-of-external-imports, number-of-imports

import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:unorm_dart/unorm_dart.dart' as unicode;
import 'package:analyzer/dart/analysis/analysis_context_collection.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/dart/ast/ast.dart' as ast;
// Pinned analyzer internals supply physical context and SDK evidence.
// ignore: implementation_imports
import 'package:analyzer/src/dart/analysis/driver_based_analysis_context.dart';
// Pinned analyzer internals supply physical context and SDK evidence.
// ignore: implementation_imports
import 'package:analyzer/src/dart/analysis/file_state.dart' as state;
// Pinned analyzer internals supply physical context and SDK evidence.
// ignore: implementation_imports
import 'package:analyzer/src/dart/sdk/sdk.dart';

import '../../io/physical_paths.dart' as native_paths;
import '../../core/plan/repository_path.dart';
import '../../core/assessment/project_evidence.dart';
import 'resources.dart';
import 'parts.dart';
import 'target_resolver.dart';
import 'flutter.dart';
import 'provenance.dart';
import 'provenance_inputs.dart';
import '../../observations/physical_paths.dart';
import 'diagnostic_uri.dart';
import 'project_format.dart';

final _importRelation = DependencyRelation('import', participatesInGraph: true);
final _exportRelation = DependencyRelation('export', participatesInGraph: true);
final _partRelation = DependencyRelation('part', participatesInGraph: true);
final _partOfRelation = DependencyRelation(
  'part_of',
  participatesInGraph: false,
);

const _partFinding = DependencyFinding(
  'LIBRARY_PART_FORBIDDEN',
  'Expected an independent library.',
  '/structure/strict_libraries',
);
const _noncanonicalFinding = DependencyFinding(
  'NONCANONICAL_DEPENDENCY_URI',
  'Expected a canonical dependency URI.',
  '/structure/strict_libraries',
);

typedef _PartRelation = ({
  DartTargetResolution? target,
  bool membershipProven,
  DartPartOwnership ownership,
});

typedef DartContextUseObserver = void Function(
  String project,
  String file,
  Object context,
  Object parsedContext,
);

typedef DartDirectiveAcquisition = ({
  DartContextUseObserver? observe,
  bool Function() cancelled,
  Future<bool> Function(Future<bool> Function())? scheduleNamespace,
});

typedef _NamespaceOperand = ({
  state.FileState? target,
  Uri? actualUri,
  Uri? sourceUri,
  bool canonical,
  String? specifier,
  int ordinal,
  int locus,
  DirectSpan span,
  DependencyRelation kind,
});

typedef _DirectiveSite = ({
  DriverBasedAnalysisContext context,
  CellRecorder recorder,
  String absolute,
});

bool dartNamespaceUnitCanOverlap(ParsedUnitResult parsed) => parsed
    .unit
    .directives
    .every((directive) => directive is ast.NamespaceDirective);

/// Per-project directive acquisition. Evidence is appended immediately so that
/// a later failed directive does not discard earlier factual observations.
// Compiler branch acquisition and independent part ownership share immediate
// publication and the one project part index without duplicating their state.
// The separate membership-proof phase still uses that same index and publisher.
// Native directive/part resolution deliberately publishes each retained factual cause
// at this single immediate-publication boundary, including its display projection.
// Staged completion adds a transport consumer while parts retain their inline proof.
// ignore: coupling-between-object-classes, weighted-methods-per-class, number-of-methods, response-for-class
class DartDirectives {
  final ProjectRequest _request;
  bool get _strictLibraries => _request.option == dartStrictLibrariesOption;
  final DartResources _resources;
  final DartTargetResolver _targets;
  final AnalysisContextCollection _collection;
  final Object? _partCandidateLimitOverride;
  final bool projectAdmissionComplete;
  DartParts? _partIndex;
  bool _complete = true;
  bool get complete => _complete;

  DartDirectives(
    this._request,
    this._resources,
    String sdkPath,
    FolderBasedDartSdk verifiedSdk,
    FlutterSdk? flutterSdk,
    this._collection, {
    required DartFolderReadSchedule scheduleFolderRead,
    this._partCandidateLimitOverride,
    this.projectAdmissionComplete = true,
  }) : _targets = DartTargetResolver(
         _request.selection.root,
         _resources,
         sdkPath,
         verifiedSdk,
         flutterSdk,
         scheduleFolderRead: scheduleFolderRead,
         entryFileKeys: _request.entryFileKeys,
       );

  DartDirectives.stage(DartDirectives project)
    : _request = project._request,
      _resources = project._resources,
      _targets = project._targets,
      _collection = project._collection,
      _partCandidateLimitOverride = project._partCandidateLimitOverride,
      projectAdmissionComplete = project.projectAdmissionComplete;

  DartParts get _namedPartIndex => _partIndex ??= DartParts(
    _collection,
    _resources,
    candidateLimitOverride: _partCandidateLimitOverride,
  );

  // The existing fact owns source/span/specifier; the AST proves its literal,
  // and the compiler supplies the original branch identity.
  EvidenceDiagnostic _provenanceDiagnostic(
    DartUnresolvedTarget outcome,
    DirectDependencyFact fact,
    int ordinal, {
    required bool uriProven,
  }) {
    _complete = false;
    final labels = [for (final cause in outcome.causes) _causeLabel(cause)];
    final uri = uriProven
        ? safeDiagnosticUri(fact.specifier, allowDart: true)
        : '(unavailable URI)';
    final message =
        "Dart directive URI '$uri' at branch $ordinal has unproven target provenance"
        "${labels.isEmpty ? '.' : ': ${labels.join('; ')}.'}";
    final hints = <String>[];
    for (final cause in outcome.causes) {
      final path = _safeInputPath(_request.selection.root, cause.inputPath);
      final input = _ownerLabel(cause.owner);
      final location = path == null ? '' : ' at $path';
      hints.add(_provenanceRecovery(cause, input, location));
    }
    return EvidenceDiagnostic(
      'UNRESOLVED_IMPORT',
      message,
      path: fact.source,
      range: directRangeWire(fact.source, fact.span),
      recoveryHints: hints,
    );
  }

  // Read compiler getters in source order. Only clean namespace units can
  // stage independent provenance work. Parts and observers remain serial.
  // ignore: halstead-volume, cyclomatic-complexity, source-lines-of-code, maintainability-index
  Future<void> collect(
    ParsedUnitResult parsed,
    DriverBasedAnalysisContext context,
    CellRecorder recorder,
    DartDirectiveAcquisition control,
  ) async {
    final cell = recorder.cell;
    final file = cell.file;
    final absolute = p.joinAll([_request.selection.root, ...file.split('/')]);
    _complete = true;
    final sourceState = context.driver.fsState.getFileForPath(absolute);
    control.observe?.call(
      _request.project.id,
      file,
      context,
      parsed.session.analysisContext,
    );
    final site = (context: context, recorder: recorder, absolute: absolute);
    var importIndex = 0, exportIndex = 0, partIndexInFile = 0;
    List<_NamespaceOperand> operands(ast.NamespaceDirective directive) {
      final uris = directive is ast.ImportDirective
          ? sourceState.kind.libraryImports[importIndex++].uris
          : sourceState.kind.libraryExports[exportIndex++].uris;
      return _namespaceOperands(directive, uris, parsed, _strictLibraries);
    }

    final schedule = control.scheduleNamespace;
    if (schedule != null) {
      final requests = parsed.unit.directives
          .cast<ast.NamespaceDirective>()
          .expand(operands);
      final batch = _NamespaceBatch(
        requests.iterator,
        control.cancelled,
        (operand) =>
            _collectNamespace(operand, site, cancelled: control.cancelled),
      );
      while (!batch.done) {
        if (control.cancelled() || !await schedule(batch.run)) {
          _complete = false;
          return;
        }
      }
      return;
    }

    for (final directive in parsed.unit.directives) {
      if (control.cancelled()) {
        _complete = false;
        return;
      }
      if (directive is ast.PartDirective) {
        final part = sourceState.kind.partIncludes[partIndexInFile++];
        final relation = _includedPart(part, context, absolute);
        _publishPart(relation, parsed, directive, recorder);
      } else if (directive is ast.PartOfDirective) {
        String? owner;
        var ownership = DartPartOwnership.admissionIncomplete;
        final before = _resources.failures.length;
        try {
          // A reduced own-project set cannot prove either kind of owner.
          if (projectAdmissionComplete && directive.uri != null) {
            ownership = dartUriPartOwner(absolute, _collection, _resources);
            owner = ownership.owner;
          } else if (projectAdmissionComplete) {
            final index = _namedPartIndex;
            ownership = await index.uniqueOwner(absolute, context);
            owner = ownership.owner;
          }
        } on Object catch (error) {
          ownership = DartPartOwnership.refused(error, 'Part-owner proof');
        }
        if (_resources.failures.length != before) {
          owner = null;
          if (!ownership.exhausted) {
            ownership = DartPartOwnership.listing(_resources.failures[before]);
          }
        }
        final relation = (
          target: owner == null
              ? null
              : _resolvePartOwner(directive, context, absolute, owner),
          membershipProven: owner != null,
          ownership: projectAdmissionComplete
              ? ownership
              : DartPartOwnership.admissionIncomplete,
        );
        _publishPart(relation, parsed, directive, recorder);
      } else if (directive is ast.NamespaceDirective) {
        for (final operand in operands(directive)) {
          if (control.cancelled()) {
            _complete = false;
            return;
          }
          _collectNamespace(operand, site).immediate();
        }
      }
    }
  }

  _PartRelation _includedPart(
    state.PartIncludeState part,
    DriverBasedAnalysisContext context,
    String absolute,
  ) {
    DartTargetResolution? targetResolution;
    var membershipProven = false;
    var ownership = DartPartOwnership.reciprocalUnproven;
    if (part is state.PartIncludeWithFile && part.includedPart != null) {
      final target = part.includedFile;
      final branch = part.uris.primary;
      targetResolution = _targets
          .resolve(
            target,
            branch is state.DirectiveUriWithUri ? branch.relativeUri : null,
            branch.source?.uri,
            context: context,
            sourcePath: absolute,
            libraryTarget: false,
          )
          .immediate;
      final proof = _proveIncludedPart(part, absolute);
      membershipProven = proof.membershipProven;
      ownership = proof.ownership;
    }
    return (
      target: targetResolution,
      membershipProven: membershipProven,
      ownership: projectAdmissionComplete
          ? ownership
          : DartPartOwnership.admissionIncomplete,
    );
  }

  // One attempt retains the independent membership result, native refusal delta
  // and actual exhausted measure without repeating resolution or discovery.
  // ignore: halstead-volume
  ({bool membershipProven, DartPartOwnership ownership}) _proveIncludedPart(
    state.PartIncludeWithFile part,
    String absolute,
  ) {
    var membershipProven = false;
    var ownership = DartPartOwnership.reciprocalUnproven;
    final before = _resources.failures.length;
    try {
      final targetPath = File(part.includedFile.path)
          .resolveSymbolicLinksSync();
      if (!projectAdmissionComplete) {
        return (
          membershipProven: false,
          ownership: DartPartOwnership.admissionIncomplete,
        );
      }
      if (part.includedPart is state.PartOfUriFileKind) {
        ownership = dartUriPartOwner(targetPath, _collection, _resources);
        membershipProven =
            ownership.owner == File(absolute).resolveSymbolicLinksSync();
        if (!membershipProven && ownership.owner != null) {
          ownership = const DartPartOwnership.unproven(
            DartPartOwnerCause.reciprocalRejected,
            'The reciprocal URI owner differs from this including library.',
          );
        }
      } else {
        final index = _namedPartIndex;
        ownership = index.ownership(targetPath);
        membershipProven = ownership.owner != null;
      }
    } on Object catch (error) {
      ownership = DartPartOwnership.refused(error, 'Part membership proof');
    }
    if (_resources.failures.length != before) {
      membershipProven = false;
      if (!ownership.exhausted) {
        ownership = DartPartOwnership.listing(_resources.failures[before]);
      }
    }
    return (membershipProven: membershipProven, ownership: ownership);
  }

  DartTargetResolution _resolvePartOwner(
    ast.PartOfDirective directive,
    DriverBasedAnalysisContext context,
    String absolute,
    String owner,
  ) {
    final state.FileState ownerState;
    try {
      ownerState = context.driver.fsState.getFileForPath(owner);
    } on Object catch (error) {
      return _partOwnerFailure(
        ProvenanceFailure.pathFailure,
        owner,
        'FileSystemState.getFileForPath',
        safeDartFailure(error, 'FileSystemState.getFileForPath'),
      );
    }
    Uri? actualUri;
    if (directive.uri != null) {
      try {
        actualUri = Uri.parse(
          (directive.uri as ast.StringLiteral).stringValue ?? '',
        );
      } on Object catch (_) {
        return _partOwnerFailure(ProvenanceFailure.mappingConflict, owner);
      }
    } else {
      actualUri = ownerState.source.uri;
    }
    return _targets
        .resolve(
          ownerState,
          actualUri,
          ownerState.source.uri,
          context: context,
          sourcePath: absolute,
          expectedCanonical: owner,
        )
        .immediate;
  }

  // Publish the independently acquired relation against the existing cell that
  // owns its source/context identity and optional repeated-operand attribution.
  // Independent target proof, membership proof and the unchanged fact/operand
  // append remain one immediate publication transaction for this original span.
  // ignore: halstead-volume
  void _publishPart(
    _PartRelation relation,
    ParsedUnitResult parsed,
    ast.Directive directive,
    CellRecorder recorder,
  ) {
    final cell = recorder.cell;
    final locus = directive.offset;
    final span = _dartSpan(parsed, directive);
    final target = relation.target;
    final isInclude = directive is ast.PartDirective;
    final fact = DirectDependencyFact(
      contextId: cell.contextId,
      source: cell.file,
      span: span,
      branch: null,
      kind: isInclude ? _partRelation : _partOfRelation,
      specifier: _partSpecifier(directive),
      typeOnly: false,
      target: _directTarget(target),
      finding: _strictLibraries ? _partFinding : null,
    );
    final provenance = target is DartUnresolvedTarget
        ? _provenanceDiagnostic(
            target,
            fact,
            0,
            uriProven: switch (directive) {
              ast.PartDirective() => directive.uri.stringValue != null,
              ast.PartOfDirective() => directive.uri?.stringValue != null,
              _ => false,
            },
          )
        : null;
    final membership = _partMembershipDiagnostic(relation, fact);
    if (provenance != null) recorder.unknown(provenance);
    if (membership != null) {
      _complete = false;
      recorder.unknown(membership);
    }
    recorder.record(fact, locus);
  }

  DartProvenanceStep<void Function()> _collectNamespace(
    _NamespaceOperand operand,
    _DirectiveSite site, {
    bool Function()? cancelled,
  }) {
    final result = _targets.resolve(
      operand.target,
      operand.actualUri,
      operand.sourceUri,
      context: site.context,
      sourcePath: site.absolute,
      cancelled: cancelled,
    );
    return result.map(
      (result) => () {
        final recorder = site.recorder;
        final cell = recorder.cell;
        final locus = operand.locus;
        final fact = DirectDependencyFact(
          contextId: cell.contextId,
          source: cell.file,
          span: operand.span,
          branch: operand.ordinal,
          kind: operand.kind,
          finding: operand.canonical ? null : _noncanonicalFinding,
          specifier: operand.specifier ?? '',
          typeOnly: false,
          target: _directTarget(result),
        );
        final diagnostic = result is DartUnresolvedTarget
            ? _provenanceDiagnostic(
                result,
                fact,
                operand.ordinal,
                uriProven: operand.specifier != null,
              )
            : null;
        if (diagnostic != null) recorder.unknown(diagnostic);
        recorder.record(fact, locus);
      },
    );
  }
}

/// Snapshot compiler getters and lexical branch identity before suspension.
List<_NamespaceOperand> _namespaceOperands(
  ast.NamespaceDirective directive,
  state.DirectiveUris uris,
  ParsedUnitResult parsed,
  bool strict,
) {
  final count = _namespaceOperandCount(directive, uris);
  final span = _dartSpan(parsed, directive);
  final kind = directive is ast.ImportDirective
      ? _importRelation
      : _exportRelation;
  return List.generate(count, (i) {
    final branch = i == 0 ? uris.primary : uris.configurations[i - 1];
    final literal = i == 0
        ? directive.uri
        : directive.configurations[i - 1].uri;
    final value = literal.stringValue;
    return (
      target: branch is state.DirectiveUriWithFile ? branch.file : null,
      actualUri: branch is state.DirectiveUriWithUri
          ? branch.relativeUri
          : null,
      sourceUri: branch.source?.uri,
      canonical: !strict || _canonicalUri(literal, value, parsed.content),
      specifier: value,
      ordinal: i,
      locus: directive.offset,
      span: span,
      kind: kind,
    );
  }, growable: false);
}

int _namespaceOperandCount(
  ast.NamespaceDirective directive,
  state.DirectiveUris uris,
) {
  if (uris.configurations.length != directive.configurations.length) {
    throw const FormatException(
      'Compiler conditional URI evidence is inconsistent.',
    );
  }
  return uris.configurations.length + 1;
}

DartTargetResolution _partOwnerFailure(
  ProvenanceFailure failure,
  String owner, [
  String? operation,
  String? detail,
]) => DartUnresolvedTarget([
  ProvenanceCause(ProvenanceOwner.target, failure, owner, operation, detail),
]);

DirectTarget _directTarget(DartTargetResolution? target) => switch (target) {
  DartLocalTarget() => DirectLocalTarget(
    canonicalFileUri: target.canonicalFileUri,
    path: target.path,
    viaPath: target.viaPath,
  ),
  DartExternalTarget() => DirectNamedTarget(
    DirectNamedTargetKind.external,
    target.identity,
    target.dependencyKey,
    entryFile: target.entryFile,
    entryFileFailure: target.entryFileFailure,
  ),
  DartBuiltinTarget() => DirectNamedTarget(
    DirectNamedTargetKind.builtin,
    target.identity,
    target.dependencyKey,
    entryFile: target.entryFile,
    entryFileFailure: target.entryFileFailure,
  ),
  DartUnresolvedTarget() || null => const DirectUnresolvedTarget(),
};

EvidenceDiagnostic? _partMembershipDiagnostic(
  _PartRelation relation,
  DirectDependencyFact fact,
) => relation.membershipProven
    ? null
    : EvidenceDiagnostic(
        'DART_PART_OWNER_UNPROVEN',
        'A unique compatible physical part owner is not proven. ${relation.ownership.detail}',
        path: fact.source,
        range: directRangeWire(fact.source, fact.span),
        recoveryHints: relation.ownership.recoveryHints,
      );

String _partSpecifier(ast.Directive directive) => switch (directive) {
  ast.PartDirective() => directive.uri.stringValue ?? '',
  ast.PartOfDirective() =>
    directive.uri?.stringValue ?? directive.libraryName?.toSource() ?? '',
  _ => throw StateError('Expected a Dart part relation.'),
};

DirectSpan _dartSpan(ParsedUnitResult parsed, ast.AstNode node) {
  final start = parsed.lineInfo.getLocation(node.offset);
  final end = parsed.lineInfo.getLocation(node.end);
  return (
    startLine: start.lineNumber,
    startColumn: start.columnNumber,
    endLine: end.lineNumber,
    endColumn: end.columnNumber,
  );
}

// Typed reasons and actual operations form one exhaustive display table.
// ignore: cyclomatic-complexity
String _causeLabel(ProvenanceCause cause) {
  final label = switch (cause.failure) {
    ProvenanceFailure.invalidEncoding => 'required input has invalid UTF-8',
    ProvenanceFailure.absentInput => 'required input is confirmed absent',
    ProvenanceFailure.unexpectedFailure => 'required proof failed unexpectedly',
    ProvenanceFailure.wrongInputKind =>
      'required input has the wrong native kind',
    ProvenanceFailure.compilerTargetUnavailable =>
      'compiler target is unavailable',
    ProvenanceFailure.missingTarget => 'physical target is missing',
    ProvenanceFailure.invalidTarget =>
      'physical target is not a compatible library',
    ProvenanceFailure.missingLock => 'required pub lock is missing',
    ProvenanceFailure.versionConflict =>
      'installed version conflicts with selected metadata',
    ProvenanceFailure.mappingConflict =>
      'package or SDK mapping conflicts with the physical target',
    ProvenanceFailure.readFailure =>
      cause.operation == 'File.exists' ||
              cause.operation == provenanceFolderExistsOperation
          ? 'required input could not be checked'
          : 'required input could not be read',
    ProvenanceFailure.parseFailure => 'required input could not be parsed',
    ProvenanceFailure.pathFailure => 'physical path could not be verified',
  };
  final operation = cause.operation;
  final detail = cause.detail;
  return '$label${operation == null ? '' : ' during $operation'}'
      '${detail == null ? '' : ': $detail'}';
}

// The exhaustive typed-cause mapping keeps each recovery category explicit.
// ignore: cyclomatic-complexity
String _provenanceRecovery(
  ProvenanceCause cause,
  String owner,
  String location,
) {
  final directory =
      cause.operation == provenanceCanonicalFolderOperation ||
      cause.operation == provenanceFolderExistsOperation;
  final input = '$owner$location';
  return switch (cause.failure) {
    ProvenanceFailure.compilerTargetUnavailable =>
      'Verify the directive URI and the prepared compiler target$location, then rerun check.',
    ProvenanceFailure.pathFailure =>
      'Repair the canonical path and aliases for $input, then rerun check.',
    ProvenanceFailure.invalidEncoding =>
      'Restore valid UTF-8 for $input, then rerun check.',
    ProvenanceFailure.absentInput || ProvenanceFailure.missingTarget =>
      directory
          ? 'Restore the required directory$location and verify $owner, then rerun check.'
          : 'Restore $input, then rerun check.',
    ProvenanceFailure.parseFailure =>
      'Repair $input using valid metadata syntax and shape, then rerun check.',
    ProvenanceFailure.readFailure =>
      directory
          ? 'Restore access to the required directory$location and verify $owner, then rerun check.'
          : 'Restore readable regular input for $input and rerun check.',
    ProvenanceFailure.wrongInputKind =>
      directory
          ? 'Replace the input$location with the required directory and verify $owner, then rerun check.'
          : 'Replace $input with the required regular input, then rerun check.',
    ProvenanceFailure.invalidTarget =>
      'Select a compatible Dart library for $input, then rerun check.',
    ProvenanceFailure.missingLock =>
      'Prepare $input outside check with the package resolver, then rerun check.',
    ProvenanceFailure.versionConflict =>
      'Align the installed version and selected constraints for $input outside check, then rerun check.',
    ProvenanceFailure.mappingConflict =>
      'Repair the mapping evidence for $input outside check, then rerun check.',
    ProvenanceFailure.unexpectedFailure =>
      'Verify $input with the supported toolchain outside check, then rerun check.',
  };
}

// This exhaustive owner-to-recovery-label mapping keeps every provenance category explicit.
// ignore: cyclomatic-complexity
String _ownerLabel(ProvenanceOwner owner) => switch (owner) {
  ProvenanceOwner.target => 'the physical target',
  ProvenanceOwner.packageConfig => 'the selected package configuration',
  ProvenanceOwner.targetManifest => 'the installed target manifest',
  ProvenanceOwner.sourceManifest => 'the source package manifest',
  ProvenanceOwner.sourceOverrides => 'the effective package overrides',
  ProvenanceOwner.workspaceManifest => 'the workspace manifest',
  ProvenanceOwner.lock => 'the selected pub lock',
  ProvenanceOwner.gitMetadata => 'the installed Git metadata',
  ProvenanceOwner.flutterManifest => 'the selected Flutter package manifest',
  ProvenanceOwner.flutterEmbedder => 'the selected Flutter embedder mapping',
  ProvenanceOwner.sdk => 'the verified Dart SDK mapping',
  ProvenanceOwner.origin => 'the dependency origin proof',
};

// Keep raw-route admission and portable/lossless fallbacks in one ordered safe
// projection; splitting these checks would obscure their fallback semantics.
// ignore: cyclomatic-complexity
String? _safeInputPath(String root, String? native) {
  if (native == null) return null;
  try {
    // Dot removal can name another input after native alias traversal.
    if (p.isAbsolute(native) && hasNativeDotSegments(native)) {
      return observedFileUri(native);
    }
    final relative = repositoryRelativePath(root, native);
    if (relative != null &&
        !relative.contains('\\') &&
        !relative.contains('\x00') &&
        unicode.nfc(relative) == relative &&
        normalizeRepositoryPath(relative) == relative) {
      return relative;
    }
    final uri = File(native).uri;
    if (native_paths.PhysicalPaths.fromFileUri(uri) == native) {
      return uri.toString();
    }
  } on Object catch (_) {
    // Recovery presentation cannot change the factual outcome.
  }
  return null;
}

// Only advance the lazy iterator after the preceding operand has acquired
// its compiler target. Stop on a synchronous failure, drain all issued work
// and publish in source order even if cancellation interrupts a later read.
class _NamespaceBatch {
  static const _limit = 24;
  final Iterator<_NamespaceOperand> _operands;
  final bool Function() _cancelled;
  final DartProvenanceStep<void Function()> Function(_NamespaceOperand)
  _acquire;
  bool done = false;

  _NamespaceBatch(this._operands, this._cancelled, this._acquire);

  Future<bool> run() async {
    final results = <Future<void Function()?>>[];
    var complete = true;
    try {
      while (results.length < _limit && !_cancelled()) {
        if (!_operands.moveNext()) {
          done = true;
          break;
        }
        if (_cancelled()) break;
        results.add(_settle(_acquire(_operands.current)));
      }
    } on DartProvenanceCancelled {
      complete = false;
    } finally {
      for (final publish in await Future.wait(results)) {
        if (publish == null) {
          complete = false;
        } else {
          publish();
        }
      }
    }
    return complete && (done || !_cancelled());
  }

  static Future<void Function()?> _settle(
    DartProvenanceStep<void Function()> step,
  ) async {
    try {
      final pending = step.pending;
      return pending == null ? step.immediate : await pending;
    } on DartProvenanceCancelled {
      return null;
    } on Object catch (error, stack) {
      return () => Error.throwWithStackTrace(error, stack);
    }
  }
}

final _invalidUriText = RegExp(r'[\\%?#\s]');
final _sdkUri = RegExp(r'^dart:[a-z_][a-z0-9_]*$');
final _packageName = RegExp(r'^[a-z_][a-z0-9_]*$');

bool _canonicalUri(ast.StringLiteral literal, String? value, String content) {
  if (literal is! ast.SimpleStringLiteral || literal.isSynthetic) return false;
  if (value == null || value.isEmpty || _invalidUriText.hasMatch(value)) {
    return false;
  }
  if (literal.contentsEnd - literal.contentsOffset != value.length ||
      !content.startsWith(value, literal.contentsOffset)) {
    return false;
  }
  return _canonicalPath(value);
}

bool _canonicalPath(String value) {
  if (value.startsWith('dart:')) return _sdkUri.hasMatch(value);
  final package = value.startsWith('package:');
  final path = package ? value.replaceFirst('package:', '') : value;
  final segments = path.split('/');
  if (segments.any((part) => part.isEmpty || part.contains(':'))) return false;
  if (!package) return segments.last != '.' && segments.last != '..';
  return segments.length > 1 &&
      _packageName.hasMatch(segments.first) &&
      !segments.any((part) => part == '.' || part == '..');
}
