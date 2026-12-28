import '../../core/plan/project_format.dart';
import 'policy_selectors.g.dart';

const dartDependencySection = 'dependencies';
const dartDevelopmentSection = 'dev_dependencies';
const dartOverrideSection = 'dependency_overrides';
const dartStrictLibrariesOption = 'strict_libraries';

/// Detached Dart policy vocabulary; TypeScript keeps its own alphabet.
final dartProjectFormat = ProjectFormat(
  adapterId: 'dart',
  adapterLabel: 'Dart',
  sourceExtensions: {'.dart'},
  mainManifestBasename: 'pubspec.yaml',
  declarationSections: {
    dartDependencySection: true,
    dartDevelopmentSection: true,
    dartOverrideSection: false,
  },
  nativeNames: NativeNameAlphabet(
    starters: 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ_'.split(''),
    continuations:
        'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ_0123456789'.split(
          '',
        ),
  ),
  packageNamespace: 'package',
  additionalUseNamespaces: {'dart'},
  specifierComparison: SpecifierComparison.uriHead,
  policyUseSelectorPattern: policyUseSelectorPattern,
  policyPackageSelectorPattern: policyPackageSelectorPattern,
  structureOption: dartStrictLibrariesOption,
);

/// Native inventory and read roles use suffixes, including a bare extension.
bool hasDartSourceSuffix(String path) =>
    dartProjectFormat.sourceExtensions.any(path.endsWith);
