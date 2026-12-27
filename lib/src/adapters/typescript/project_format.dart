import '../../core/plan/project_format.dart';
import 'use_catalogs.g.dart';

/// Detached policy vocabulary; this descriptor acquires no compiler or project.
final typescriptProjectFormat = ProjectFormat(
  adapterId: 'typescript',
  adapterLabel: 'TypeScript',
  sourceExtensions: {'.ts', '.tsx', '.mts', '.cts'},
  mainManifestBasename: 'package.json',
  configField: 'tsconfig',
  allowsMultipleContextsPerSource: true,
  declarationSections: {
    'dependencies': true,
    'dev_dependencies': true,
    'peer_dependencies': true,
    'optional_dependencies': true,
    'overrides': false,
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
