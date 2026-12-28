// The supplier joins compiler admission, manifest evidence and session lifetime.
// ignore_for_file: number-of-imports

import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../../core/assessment/project_evidence.dart';
import '../../core/plan/repository_path.dart';
import '../../inspection/inspection_adapter_binding.dart';
import '../../observations/physical_paths.dart';
import '../../runtime/runtime_process.dart';
import 'compiler_channel.dart';
import 'compiler_host.dart';
import 'compiler_identity.dart';
import 'project_format.dart';
import 'manifests.dart';
import 'acquisition.dart';

/// Trusted private composition; opening performs no native work.
InspectionAdapterBinding typescriptAdapterBinding(CompilerBuild build) =>
    InspectionAdapterBinding(
      format: typescriptProjectFormat,
      adapterVersion: '0.1.0',
      repeatedEvidenceCode: 'TYPESCRIPT_ANALYSIS_FAILED',
      contextDescriptorRecovery:
          'Restore consistent TypeScript configurations, then rerun check.',
      contextMembershipRecovery: 'Restore TypeScript configuration membership and source inventory, then rerun check.',
      open: (runtime, selectedMainRoot) {
        final channel = CompilerChannel(build, runtime);
        final invocation = 'typescript:${identityHashCode(Object())}';
        return InspectionAdapter(
          admit: (request) => _admit(channel, invocation, request),
        );
      },
    );

// The retained baseline, host journal and two terminal failure brackets belong
// to one project lifetime; the returned operations capture that same state.
// ignore: halstead-volume, source-lines-of-code, maintainability-index, cyclomatic-complexity, maximum-nesting-level
Future<ProjectSession> _admit(
  CompilerChannel channel,
  String invocation,
  ProjectRequest request,
) async {
  final manifests = await readTypeScriptManifests(
    request,
    () => channel.processes.cancelled,
  );
  final host = CompilerHost(request.selection.root, request.project.id);
  host.observations.addAll(manifests.observations);
  final errors = <Map<String, Object?>>[];
  final contexts = <ContextAdmission>[];
  String? expansionDigest;
  var complete = false;
  String? version;
  try {
    final result = await _expand(
      channel,
      invocation,
      request,
      host,
      'admission',
    );
    contexts.addAll(_contexts(request, result));
    errors.addAll(_configDiagnostics(result['diagnostics'] as List<Object?>));
    version = compilerVersion;
    expansionDigest = _expansionDigest(result);
    complete =
        (result['diagnostics'] as List<Object?>).isEmpty &&
        (result['refusals'] as List<Object?>).isEmpty &&
        host.refusals.isEmpty;
    if (!complete) errors.add(_diagnostic('TYPESCRIPT_CONFIG_INCOMPLETE'));
  } on Object catch (error) {
    host.release();
    errors.addAll(_failure('TYPESCRIPT_ADMISSION_FAILED', error));
  }
  final evidence = ProjectEvidence(
    request,
    contexts,
    host.observations,
    errors,
    discoveryComplete: complete,
    runtimeVersion: version,
    declarations: manifests.index,
  );
  evidence.unknowns.addAll(manifests.issues);
  var retired = false;
  Future<void>? pending;
  // The reconstruction barrier, source collection and drain share the same
  // liveness state. Detaching cannot leave another acquisition callback alive.
  // ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code, maintainability-index
  Future<void> acquire() async {
    if (retired || expansionDigest == null) return;
    try {
      host.beginComparison();
      final sources = <String, String>{};
      final issued = [
        for (final context in evidence.admission)
          for (final cell in context.cells)
            if (evidence.isEligible(context))
              {
                'context': cell.contextId,
                'config': '/project/${context.descriptor['config']}',
                'source': '/project/${cell.file}',
              },
      ];
      final paths = issued.map((cell) => cell['source']).toSet();
      var reconstructed = false;
      final result = await channel.request(
        CompilerExchange(
          invocation: invocation,
          project: request.project.id,
          phase: 'acquisition',
        ),
        {
          'operation': 'acquisition',
          'config': '/project/${request.project.configFile}',
          'cells': issued,
        },
        inspectedRoots: [request.selection.root],
        isActive: () => !retired,
        host: (operation) async {
          if (retired) throw StateError('TypeScript session is detached.');
          if (operation['operation'] == 'reconstruction') {
            if (reconstructed ||
                operation.length != 2 ||
                operation['expansion'] is! Map<String, Object?> ||
                _expansionDigest(
                      operation['expansion']! as Map<String, Object?>,
                    ) !=
                    expansionDigest) {
              throw const FormatException('TypeScript membership changed.');
            }
            host.finishComparison();
            reconstructed = true;
            return const {'status': 'ok', 'value': true};
          }
          final response = await host.call(operation);
          final content = response['content'];
          if (reconstructed &&
              operation['operation'] == 'read_file' &&
              content is String) {
            // The serialized callback's fresh journal row binds these bytes to
            // the canonical cell while retaining the compiler's original route.
            final canonical = host.observations.last.canonical;
            final relative = canonical == null
                ? null
                : repositoryRelativePath(
                    request.selection.root,
                    Uri.parse(canonical).toFilePath(),
                  );
            final path = relative == null ? null : '/project/$relative';
            if (path == null || !paths.contains(path)) return response;
            final previous = sources[path];
            if (previous != null && previous != content) {
              throw const FormatException('TypeScript source changed.');
            }
            sources[path] = content;
          }
          return response;
        },
      );
      await host.drain();
      if (!reconstructed) {
        throw const FormatException(
          'Missing TypeScript reconstruction barrier.',
        );
      }
      await collectTypeScriptFacts(
        evidence,
        result,
        sources,
        () => channel.processes.cancelled || retired,
        builtinSelectionComplete: host.refusals.isEmpty,
      );
    } on Object catch (error) {
      errors.addAll(_failure('TYPESCRIPT_RECONSTRUCTION_FAILED', error));
    } finally {
      await host.drain();
      expansionDigest = null;
      host.release();
    }
  }

  return ProjectSession(
    evidence,
    acquire: () => retired ? Future<void>.value() : pending ??= acquire(),
    retire: () async {
      retired = true;
      await pending;
      await host.drain();
      expansionDigest = null;
      host.release();
    },
  );
}

// Each expansion binds the transport to its invocation and project.
// Its host and phase stay explicit at the issued exchange.
// ignore: number-of-parameters
Future<Map<String, Object?>> _expand(
  CompilerChannel channel,
  String invocation,
  ProjectRequest request,
  CompilerHost host,
  String phase,
) async {
  try {
    final config = request.project.configFile;
    if (config == null) throw StateError('Missing admitted TypeScript config.');
    return await channel.request(
      CompilerExchange(
        invocation: invocation,
        project: request.project.id,
        phase: phase,
      ),
      {'operation': 'config', 'config': '/project/$config'},
      inspectedRoots: [request.selection.root],
      host: host.call,
    );
  } finally {
    // A terminated exchange can return before its abandoned host Future. Its
    // physical observation must settle before the session crosses a barrier.
    await host.drain();
  }
}

// Closed native descriptors and positive memberships are admitted atomically
// before any cells escape, retaining one source for their context identity.
// ignore: cyclomatic-complexity, halstead-volume
List<ContextAdmission> _contexts(
  ProjectRequest request,
  Map<String, Object?> result,
) {
  if (result.length != 4 ||
      result['contexts'] is! List<Object?> ||
      result['routes'] is! List<Object?> ||
      result['diagnostics'] is! List<Object?> ||
      result['refusals'] is! List<Object?>) {
    throw const FormatException('Invalid TypeScript expansion.');
  }
  final contexts = <ContextAdmission>[];
  for (final raw in result['contexts'] as List<Object?>) {
    final context = _context(raw);
    final descriptor = <String, Object?>{
      'config': _repositoryFile(context['config']),
      'references': [
        for (final path in context['references'] as List<Object?>)
          _repositoryFile(path),
      ],
      'options_digest': context['options_digest'],
      'compiler_version': context['compiler_version'],
    };
    final id =
        'typescript:${request.project.id}:${sha256.convert(utf8.encode(jsonEncode(descriptor)))}';
    final files = <String>{};
    for (final path in context['files'] as List<Object?>) {
      final file = _repositoryFile(path);
      if (request.admitsSource(file)) files.add(file);
    }
    contexts.add(
      ContextAdmission(id, descriptor, [
        for (final file in files.toList()..sort(comparePlanText))
          SourceCell(file, id),
      ]),
    );
  }
  return contexts;
}

Map<String, Object?> _context(Object? value) {
  if (value is! Map<String, Object?> ||
      value.length != 7 ||
      value['compiler_version'] != compilerVersion ||
      value['options_digest'] is! String ||
      !RegExp(r'^[a-f0-9]{64}$').hasMatch(value['options_digest'] as String) ||
      !['references', 'files', 'include', 'exclude'].every(
        (key) =>
            value[key] is List<Object?> &&
            (value[key] as List<Object?>).every((entry) => entry is String),
      )) {
    throw const FormatException('Invalid TypeScript context descriptor.');
  }
  return value;
}

String _repositoryFile(Object? value) {
  if (value is! String || !value.startsWith('/project/')) {
    throw const FormatException('Invalid TypeScript context path.');
  }
  // The validated prefix is ASCII; its boundary cannot split a surrogate pair.
  // ignore: avoid-substring
  final path = value.substring('/project/'.length);
  if (normalizeRepositoryPath(path, file: true) != path) {
    throw const FormatException('Noncanonical TypeScript context path.');
  }
  return path;
}

// Validate each closed native issue before publishing its redacted paths and
// include route together; generic admission failure must not erase its cause.
// ignore: halstead-volume
List<Map<String, Object?>> _configDiagnostics(List<Object?> diagnostics) {
  const descriptions = {
    'reference_cycle': 'TypeScript project references contain a cycle.',
    'required_plugin':
        'TypeScript configuration requires an unsupported plugin.',
    'missing_source': 'TypeScript configuration names a missing source.',
    'compiler': 'TypeScript configuration has a compiler diagnostic.',
  };
  final result = <Map<String, Object?>>[];
  for (final raw in diagnostics) {
    if (raw is! Map<String, Object?> ||
        raw.length != 7 ||
        !descriptions.containsKey(raw['kind']) ||
        raw['route'] is! List<Object?> ||
        !['code', 'start', 'length'].every((key) => raw[key] is int)) {
      throw const FormatException('Invalid TypeScript config diagnostic.');
    }
    final kind = raw['kind'] as String;
    final route = [
      for (final path in raw['route'] as List<Object?>) _repositoryFile(path),
    ];
    final config = _repositoryFile(raw['config']);
    result.add({
      ..._diagnostic('TYPESCRIPT_CONFIG_${kind.toUpperCase()}'),
      'path': raw['file'] == '' ? config : _repositoryFile(raw['file']),
      'message':
          '${descriptions[kind]}${kind == 'compiler' ? ' TS${raw['code']}.' : ''} Include route: ${route.join(' → ')}.',
    });
  }
  return result;
}

Map<String, Object?> _diagnostic(String code) => {
  'code': code,
  'message': switch (code) {
    'TYPESCRIPT_ACQUISITION_UNAVAILABLE' =>
      'TypeScript dependency collection has not been performed.',
    'TYPESCRIPT_CONFIG_INCOMPLETE' =>
      'TypeScript configuration expansion has diagnostics or refused inputs.',
    'TYPESCRIPT_RECONSTRUCTION_FAILED' =>
      'TypeScript reconstruction could not confirm the admitted project.',
    _ => 'TypeScript configuration admission failed.',
  },
  'recovery_hints': const [
    'Restore supported prepared configurations and the trusted paired compiler, then rerun check.',
  ],
};

String _expansionDigest(Map<String, Object?> result) =>
    sha256.convert(utf8.encode(jsonEncode(result))).toString();

List<Map<String, Object?>> _failure(String code, Object error) => [
  if (error case RuntimeFailure(cleanupDiagnostic: final diagnostic?))
    diagnostic,
  if (error case RuntimeFailure(limitCode: final limit?))
    {'code': limit, 'message': error.safeMessage},
  _diagnostic(code),
];
