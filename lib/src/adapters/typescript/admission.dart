import '../../core/assessment/project_evidence.dart';
import '../../core/plan/project_format.dart';
import '../../observations/guarded_inputs.dart';
import 'guarded_process.dart';

const _starters =
    'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-';
final typeScriptProjectFormat = ProjectFormat(
  adapterId: 'typescript',
  adapterLabel: 'TypeScript',
  sourceExtensions: {'.ts', '.tsx', '.mts', '.cts'},
  mainManifestBasename: 'package.json',
  configField: 'tsconfig',
  supportsTypeOnly: true,
  allowsMultipleContextsPerSource: true,
  declarationSections: {
    'dependencies': true,
    'dev_dependencies': true,
    'optional_dependencies': true,
    'peer_dependencies': true,
  },
  nativeNames: NativeNameAlphabet(
    starters: _starters.split(''),
    continuations: '$_starters.'.split(''),
    allowsScopes: true,
  ),
  packageNamespace: 'npm',
  additionalUseNamespaces: {'node'},
  specifierComparison: SpecifierComparison.literal,
);

typedef TypeScriptSource = ({String route, String physical});

/// Retains the original compiler routes and detached options for acquisition.
/// A semantic gap does not erase membership or independent configurations.
final class TypeScriptContext {
  final ContextAdmission admission;
  final String config;
  final String options;
  final String? gap;
  final Map<String, TypeScriptSource> sources;
  TypeScriptContext._(
    this.admission,
    this.config,
    this.options,
    this.gap,
    this.sources,
  );
}

Future<List<TypeScriptContext>> admitTypeScript(
  ProjectRequest request,
  GuardedProcess tool,
  GuardedInputs inputs,
) async {
  final config = request.project.configFile;
  if (config == null || request.selection.root != inputs.root) {
    throw const FormatException();
  }
  final result = await tool.run(
    TypeScriptPhase.admission,
    inputs,
    data: {
      'config': config,
      'files': request.expectedFiles,
      'extensions': typeScriptProjectFormat.sourceExtensions.toList(),
    },
  );
  if (result is! List<Object?> || result.isEmpty) throw const FormatException();
  return List.unmodifiable(result.map((row) => _context(request, row)));
}

TypeScriptContext _context(ProjectRequest request, Object? row) {
  if (row case {
    'descriptor': {
      'config_path': final String path,
      'options_hash': final String hash,
    },
    'config': final String config,
    'options': final String options,
    'gap': final String? gap,
    'sources': final List<Object?> members,
  }) {
    final id = '$path@$hash';
    final sources = _sources(request, members);
    final files = sources.keys.toList()..sort();
    return TypeScriptContext._(
      ContextAdmission(
        id,
        {'config_path': path, 'options_hash': hash},
        [for (final file in files) SourceCell(file, id)],
      ),
      config,
      options,
      gap,
      sources,
    );
  }
  throw const FormatException();
}

Map<String, TypeScriptSource> _sources(
  ProjectRequest request,
  List<Object?> members,
) {
  final sources = <String, TypeScriptSource>{};
  for (final member in members) {
    if (member
        case [final String file, final String route, final String physical]
        when request.admitsSource(file) && !sources.containsKey(file)) {
      sources[file] = (route: route, physical: physical);
    } else {
      throw const FormatException();
    }
  }
  return Map.unmodifiable(sources);
}
