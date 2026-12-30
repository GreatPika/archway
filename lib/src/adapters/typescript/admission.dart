import 'package:path/path.dart' as p;

import '../../core/assessment/project_evidence.dart';
import '../../core/plan/policy_definition.dart';
import '../../core/plan/project_format.dart';
import '../../observations/guarded_inputs.dart';
import '../guarded_node/guarded_process.dart';
import '../guarded_scip/acquisition.dart';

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

String _configFile(ProjectRequest request) =>
    request.project.configFile ?? (throw const FormatException());

String typeScriptIndexConfig(ProjectRequest request) =>
    p.join(request.selection.root, _configFile(request));

GuardedInputs typeScriptInputs(String root) => GuardedInputs(
  root,
  closedSearchSuffixes: ['node_modules', p.join('node_modules', '@types')],
);

/// Retains the original compiler routes and detached options for acquisition.
/// A semantic gap does not erase membership or independent configurations.
final class TypeScriptContext {
  final ContextAdmission admission;
  final String options;
  final String? gap;
  final Map<String, SourceRoute> sources;
  TypeScriptContext._(this.admission, this.options, this.gap, this.sources);
}

typedef TypeScriptAdmission = ({
  List<TypeScriptContext> contexts,
  PackageDeclarationIndex declarations,
  List<Map<String, Object?>> unknowns,
  Set<String> entryFileKeys,
  Object? packages,
});

Future<TypeScriptAdmission> admitTypeScript(
  ProjectRequest request,
  GuardedProcess tool,
  GuardedInputs inputs,
) async {
  if (request.selection.root != inputs.root) {
    throw const FormatException();
  }
  final result = await tool.run(
    NodePhase.admission,
    inputs,
    data: {
      'config': _configFile(request),
      'roots': _packageRoots(request),
      'demands': [
        for (final demand in request.declarationDemands) _demand(demand),
      ],
      'files': request.expectedFiles,
      'extensions': typeScriptProjectFormat.sourceExtensions.toList(),
    },
  );
  return _admission(request, result);
}

TypeScriptAdmission _admission(ProjectRequest request, Object? result) {
  if (result
      case {
        'contexts': final List<Object?> rows,
        'declarations': final List<Object?> declarations,
        'packages': final Map<String, Object?> packages,
      }
      when rows.isNotEmpty &&
          declarations.length == request.declarationDemands.length) {
    final issues = <Map<String, Object?>>[];
    final index = <String, PackageDeclarationRoot>{};
    for (final (i, demand) in request.declarationDemands.indexed) {
      index[demand.selection.root] = _declarations(
        demand,
        declarations[i],
        issues,
      );
    }
    final contexts = List<TypeScriptContext>.unmodifiable(
      rows.map((row) => _context(request, row, issues)),
    );
    return (
      contexts: contexts,
      declarations: Map<String, PackageDeclarationRoot>.unmodifiable(index),
      unknowns: List<Map<String, Object?>>.unmodifiable(issues),
      entryFileKeys: request.entryFileKeys,
      packages: packages,
    );
  }
  throw const FormatException();
}

TypeScriptContext _context(
  ProjectRequest request,
  Object? row,
  List<Map<String, Object?>> issues,
) {
  if (row case {
    'descriptor': {
      'config_path': final String path,
      'options_hash': final String hash,
    },
    'options': final String options,
    'gap': final String? gap,
    'sources': final List<Object?> members,
  }) {
    // A configuration gap also applies to sources without dependency sites.
    if (gap != null && members.isNotEmpty) {
      issues.add({
        'code': 'TYPESCRIPT_CONFIGURATION_UNSUPPORTED',
        'message': 'Cannot establish TypeScript resolution: $gap.',
        'path': path,
      });
    }
    final id = '$path@$hash';
    final sources = _sources(request, members);
    final files = sources.keys.toList()..sort();
    return TypeScriptContext._(
      ContextAdmission(
        id,
        {'config_path': path, 'options_hash': hash},
        [for (final file in files) SourceCell(file, id)],
      ),
      options,
      gap,
      sources,
    );
  }
  throw const FormatException();
}

Map<String, SourceRoute> _sources(
  ProjectRequest request,
  List<Object?> members,
) {
  final sources = <String, SourceRoute>{};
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

String _native(String section) =>
    section.replaceAll('_dependencies', 'Dependencies');

Map<String, Object> _demand(PackageDeclarationDemand demand) => {
  'root': demand.selection.root,
  'constraints': {
    for (final section in demand.selection.constraints.entries)
      _native(section.key): {
        for (final constraint in section.value.entries)
          constraint.key: {
            'roots': [for (final ref in constraint.value.roots.keys) ref.$2],
            'entry': constraint.value.entrypoint,
          },
      },
  },
};

({String canonical, String? path}) _manifest(Object? value) {
  if (value case [final String canonical, final String path]) {
    return (canonical: canonical, path: projectEntryFile(path).file);
  }
  throw const FormatException('Manifest identity');
}

PackageDeclarationRoot _declarations(
  PackageDeclarationDemand demand,
  Object? row,
  List<Map<String, Object?>> issues,
) {
  if (row is! Map<String, Object?>) throw const FormatException();
  final directory = row['directory'];
  final records = row['records'];
  if (directory is! String? || records is! Map<String, Object?>?) {
    throw const FormatException('Declaration root');
  }
  final selection = demand.selection;
  final path = selection.root == './'
      ? 'package.json'
      : '${selection.root}package.json';
  final builder = DeclarationRootBuilder()
    ..mainPath = path
    ..canonicalDirectory = directory
    ..selectedForDeclarations = selection.sections.isNotEmpty
    ..selectedSections = selection.sections.keys.toSet()
    ..mainPresenceSections = demand.mainPresence
        ? typeScriptProjectFormat.declarationSections.keys
        : null;
  if (records != null) _main(builder, row);
  _sections(builder, demand, records ?? const {}, issues);
  return builder.freeze();
}

void _main(DeclarationRootBuilder builder, Map<String, Object?> row) {
  final name = row['name'];
  final valid = typeScriptProjectFormat.nativeNames.admits(name);
  builder.mainManifest = _manifest(row['manifest']);
  builder.mainFact = PackageMainFact(
    'valid',
    valid ? name as String : null,
    valid ? 'valid' : 'invalid',
  );
}

void _sections(
  DeclarationRootBuilder builder,
  PackageDeclarationDemand demand,
  Map<String, Object?> records,
  List<Map<String, Object?>> issues,
) {
  final path = builder.mainPath ?? (throw const FormatException());
  final selection = demand.selection;
  final collections =
      <String, Map<String, List<PackageDependencyOccurrence>>>{};
  final complete = <String>{};
  for (final section in typeScriptProjectFormat.declarationSections.keys) {
    final native = _native(section);
    final names = collections[section] =
        <String, List<PackageDependencyOccurrence>>{};
    if (_collect(records[native], names, (
      path,
      native,
    ), selection.constraints[section])) {
      complete.add(section);
    } else if (selection.sections.containsKey(section) || demand.mainPresence) {
      issues.add(_incomplete(path, native, selection.sections[section]));
    }
  }
  builder.sourceCollections.add(collections);
  builder.mainNamesComplete = complete;
  builder.mainSourceNamesComplete = complete;
}

bool _collect(
  Object? rows,
  Map<String, List<PackageDependencyOccurrence>> names,
  (String, String) source,
  Map<String, DependencyPathConstraint>? constraints,
) {
  if (rows is! List<Object?>) return false;
  final (path, native) = source;
  var complete = true;
  for (final row in rows) {
    if (row case [final String name, final String range, final value]
        when typeScriptProjectFormat.nativeNames.admits(name)) {
      final constraint = constraints?[name];
      final pointer = '/$native/${name.replaceAll('/', '~1')}';
      names[name] = [
        PackageDependencyOccurrence(
          path,
          pointer: pointer,
          range: range,
          detail: constraint == null
              ? null
              : _detail(value, constraint.roots.keys),
        ),
      ];
    } else {
      complete = false;
    }
  }
  return complete;
}

DeclarationPathDetail _detail(Object? value, Iterable<(String, String)> roots) {
  if (value == null) return DeclarationPathDetail('roots', 'unknown');
  if (value case {
    'roots': final List<Object?> matched,
    'manifest': final manifest,
    'entry': final String? entry,
  }) {
    final selected = matched.toSet();
    final file = entry == null ? null : projectEntryFile(entry).file;
    return DeclarationPathDetail(
      selected.isEmpty ? 'roots' : 'entrypoint',
      selected.isEmpty || file == null ? 'invalid' : 'valid',
      targets: [
        for (final ref in roots)
          if (selected.contains(ref.$2)) ref,
      ],
      manifest: _manifest(manifest),
      entry: file,
    );
  }
  throw const FormatException('Declaration target');
}

Map<String, Object?> _incomplete(String path, String native, String? pointer) =>
    {
      'code': 'PACKAGE_DEPENDENCY_ANALYSIS_FAILED',
      'message': 'Cannot establish $native in $path.',
      'path': path,
      'rule_pointer': ?pointer,
    };

List<String> _packageRoots(ProjectRequest request) => {
  ...request.project.packageRoots,
  for (final demand in request.declarationDemands) demand.selection.root,
  for (final demand in request.declarationDemands)
    for (final section in demand.selection.constraints.values)
      for (final constraint in section.values)
        for (final root in constraint.roots.keys) root.$2,
}.toList();
