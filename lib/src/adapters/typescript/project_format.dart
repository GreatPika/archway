import '../../core/plan/project_format.dart';
import 'use_catalogs.g.dart';

/// Policy section to native package.json property; enforcing roles derive here.
const typescriptDeclarationSections = {
  'dependencies': 'dependencies',
  'dev_dependencies': 'devDependencies',
  'peer_dependencies': 'peerDependencies',
  'optional_dependencies': 'optionalDependencies',
  'overrides': 'overrides',
};

/// Detached policy vocabulary; this descriptor acquires no compiler or project.
final typescriptProjectFormat = ProjectFormat(
  adapterId: 'typescript',
  adapterLabel: 'TypeScript',
  sourceExtensions: {'.ts', '.tsx', '.mts', '.cts'},
  mainManifestBasename: 'package.json',
  configField: 'tsconfig',
  allowsMultipleContextsPerSource: true,
  declarationSections: {
    for (final section in typescriptDeclarationSections.keys)
      section: section != 'overrides',
  },
  nativeNames: NativeNameAlphabet(
    allowsScopes: true,
    starters: 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-'
        .split(''),
    continuations:
        'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-._'
            .split(''),
  ),
  packageNamespace: 'npm',
  additionalUseNamespaces: {'node', 'ts_lib'},
  // Only an explicit npm: head constrains the detached key. A bare spelling
  // can be a paths alias; original literals never prove package provenance.
  specifierComparison: SpecifierComparison.uriHead,
  useCatalogs: {
    'node': UseCatalog(nodeBuiltinSpecifiers),
    'ts_lib': UseCatalog({
      for (final name in typescriptLibraryNames) name: 'ts_lib:$name',
    }, lowercaseSpecifiers: true),
  },
  structureOption: 'strict_modules',
);

/// Native read roles use suffixes, including a bare extension.
bool hasTypeScriptSourceSuffix(String path) =>
    typescriptProjectFormat.sourceExtensions.any(path.endsWith);
