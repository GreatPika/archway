import 'package:path/path.dart' as p;

import 'manifest_inputs.dart';
import 'project_format.dart';

/// Source-side authority only; installed instances require a separate lock join.
class TypeScriptWorkspace {
  final String root, manager, lockfile, importer;
  const TypeScriptWorkspace(
    this.root,
    this.manager,
    this.lockfile,
    this.importer,
  );
}

typedef TypeScriptWorkspaceAuthority = ({
  TypeScriptWorkspace? workspace,
  Map<String, TypeScriptOverride> overrides,
  String? failure,
});

// pnpm v9 records auto-installed peers in its regular dependency section.
Object? pnpmImporterSection(
  Map<Object?, Object?> importer,
  String nativeSection,
) =>
    importer[nativeSection] ??
    (nativeSection == 'peerDependencies' ? importer['dependencies'] : null);

// Every ancestor contributes competing authority evidence before one selection.
// The same traversal retains negative probes and refuses unsupported managers.
// ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code, maintainability-index
Future<TypeScriptWorkspaceAuthority> readTypeScriptWorkspace(
  TypeScriptManifestInputs inputs,
  String? physical,
  Map<Object?, Object?> source,
) async {
  if (physical == null) {
    return (
      workspace: null,
      overrides: const <String, TypeScriptOverride>{},
      failure: 'Portable physical source manifest is unavailable.',
    );
  }
  final sourceDirectory = p.posix.dirname(physical);
  var directory = sourceDirectory;
  final candidates = <TypeScriptWorkspaceAuthority>[];
  final failures = <String>[];
  while (true) {
    final prefix = directory == '.' ? '' : '$directory/';
    final manifest = await inputs.read('${prefix}package.json');
    final metadata = await inputs.read('${prefix}pnpm-workspace.yaml');
    final npm = await inputs.read('${prefix}package-lock.json');
    final pnpm = await inputs.read('${prefix}pnpm-lock.yaml');
    final foreign = await inputs.read('${prefix}yarn.lock');
    final shrinkwrap = await inputs.read('${prefix}npm-shrinkwrap.json');
    final relative = p.posix.relative(sourceDirectory, from: directory);
    final npmMember = relative == '.'
        ? true
        : _workspaceMatches(manifest.value?['workspaces'], relative);
    final pnpmMember = relative == '.'
        ? true
        : _workspaceMatches(metadata.value?['packages'], relative);
    final present = [
      if (npm.status != 'absent') 'npm',
      if (pnpm.status != 'absent') 'pnpm',
    ];
    final unreadableMembership =
        (manifest.status != 'valid' && manifest.status != 'absent') ||
        (pnpm.status != 'absent' &&
            metadata.status != 'valid' &&
            metadata.status != 'absent');
    if ((npmMember != false || pnpmMember != false || unreadableMembership) &&
        (present.isNotEmpty ||
            foreign.status != 'absent' ||
            shrinkwrap.status != 'absent')) {
      if (unreadableMembership || npmMember == null || pnpmMember == null) {
        failures.add(
          'Workspace membership is unproved at ${prefix}package.json.',
        );
      }
      if (foreign.status != 'absent' || shrinkwrap.status != 'absent') {
        failures.add('Unsupported manager metadata at ${prefix}package.json.');
      }
      final candidate = _candidate(
        (directory: directory, relative: relative),
        source,
        manifest,
        metadata,
        npm,
        pnpm,
      );
      if (candidate.failure == null) {
        candidates.add(candidate);
      } else {
        failures.add(candidate.failure ?? 'Unproved workspace.');
      }
    }
    if (directory == '.') break;
    directory = p.posix.dirname(directory);
  }
  if (failures.isNotEmpty || candidates.length != 1) {
    return (
      workspace: null,
      overrides: const <String, TypeScriptOverride>{},
      failure: failures.isNotEmpty
          ? failures.join(' ')
          : 'Expected one proved owning workspace and manager; found ${candidates.length}.',
    );
  }
  return candidates.single;
}

// D-008 manager, importer, workspace and lock guards form one admission table.
// Partial success must never escape as an authoritative workspace.
// ignore: cyclomatic-complexity, halstead-volume, number-of-parameters, source-lines-of-code, maintainability-index
TypeScriptWorkspaceAuthority _candidate(
  ({String directory, String relative}) location,
  Map<Object?, Object?> source,
  TypeScriptManifestDocument manifest,
  TypeScriptManifestDocument metadata,
  TypeScriptManifestDocument npm,
  TypeScriptManifestDocument pnpm,
) {
  final root = location.directory == '.' ? './' : '${location.directory}/';
  final prefix = root == './' ? '' : root;
  final managers = [
    if (npm.status != 'absent') 'npm',
    if (pnpm.status != 'absent') 'pnpm',
  ];
  if (managers.length != 1 || manifest.value == null) {
    return (
      workspace: null,
      overrides: const <String, TypeScriptOverride>{},
      failure: 'Conflicting or invalid manager evidence at $root.',
    );
  }
  final manager = managers.single;
  final lock = manager == 'npm' ? npm : pnpm;
  final packages = lock.value?[manager == 'npm' ? 'packages' : 'importers'];
  final importer = location.relative;
  final row = packages is Map<Object?, Object?>
      ? packages[manager == 'npm' && importer == '.' ? '' : importer]
      : null;
  final supported = manager == 'npm'
      ? (lock.value?['lockfileVersion']) == 3
      : (lock.value?['lockfileVersion'])?.toString() == '9.0';
  final member =
      importer == '.' ||
      _workspaceMatches(
            manager == 'npm'
                ? (manifest.value?['workspaces'])
                : (metadata.value?['packages']),
            importer,
          ) ==
          true;
  final managerFields = [
    manifest.value?['packageManager'],
    source['packageManager'],
  ];
  final disagrees = managerFields.any(
    (v) => v != null && (v is! String || !v.startsWith('$manager@')),
  );
  if (!supported ||
      (manager == 'pnpm' &&
          metadata.status != 'absent' &&
          metadata.value == null) ||
      !member ||
      row is! Map<Object?, Object?> ||
      disagrees ||
      (row['name'] != null && row['name'] != source['name'])) {
    return (
      workspace: null,
      overrides: const <String, TypeScriptOverride>{},
      failure:
          'Workspace membership, manager or lock metadata disagree at $root.',
    );
  }
  final pnpmOptions = manifest.value?['pnpm'];
  if (manager == 'pnpm' &&
      pnpmOptions != null &&
      pnpmOptions is! Map<Object?, Object?>) {
    return (
      workspace: null,
      overrides: const <String, TypeScriptOverride>{},
      failure: 'Invalid pnpm configuration at $root.',
    );
  }
  final overrides = manager == 'npm'
      ? (manifest.value?['overrides'])
      : (metadata.value?['overrides']) ??
            (pnpmOptions is Map<Object?, Object?>
                ? pnpmOptions['overrides']
                : null);
  if (overrides != null && overrides is! Map<Object?, Object?>) {
    return (
      workspace: null,
      overrides: const <String, TypeScriptOverride>{},
      failure: 'Invalid override constraints at $root.',
    );
  }
  return (
    workspace: TypeScriptWorkspace(
      root,
      manager,
      '$prefix${manager == 'npm' ? 'package-lock.json' : 'pnpm-lock.yaml'}',
      importer,
    ),
    overrides: _effectiveOverrides(
      overrides as Map<Object?, Object?>? ?? const <Object?, Object?>{},
      manager,
      source,
      manifest.value ?? const <Object?, Object?>{},
    ),
    failure: null,
  );
}

// Inclusion and exclusion share native directory-component semantics; neither
// a nearest ancestor nor a partial pattern match establishes membership.
// ignore: cyclomatic-complexity, halstead-volume
bool? _workspaceMatches(Object? value, String path) {
  if (value == null) return false;
  final patterns = value is Map<Object?, Object?> ? value['packages'] : value;
  if (patterns is! List<Object?> || patterns.any((v) => v is! String)) {
    return null;
  }
  var included = false;
  for (final raw in patterns.cast<String>()) {
    final excluded = raw.startsWith('!');
    final pattern = excluded ? raw.replaceFirst('!', '') : raw;
    if (RegExp(r'[?\[\]{}()]').hasMatch(pattern)) return null;
    final parts = pattern.replaceFirst(RegExp(r'^\./'), '').split('/');
    if (parts.any((part) => part.isEmpty || part == '..' || part == '.')) {
      return null;
    }
    final expression = StringBuffer();
    for (var index = 0; index < parts.length; index++) {
      final part = parts[index];
      if (part == '**') {
        expression.write(index == parts.length - 1 ? '.*' : '(?:[^/]+/)*');
      } else {
        expression.write(part.split('*').map(RegExp.escape).join('[^/]*'));
        if (index < parts.length - 1) expression.write('/');
      }
    }
    if (RegExp('^$expression\$').hasMatch(path)) {
      if (excluded) return false;
      included = true;
    }
  }
  return included;
}

class TypeScriptOverride {
  final Object? effective;
  final bool reference;
  final String? failure;
  const TypeScriptOverride(
    this.effective, {
    this.reference = false,
    this.failure,
  });
}

// Keep npm references, source-parent selectors and pnpm selectors in the same
// constraint table so unsupported variants stay local to their target name.
// ignore: cyclomatic-complexity, halstead-volume, maximum-nesting-level, source-lines-of-code, maintainability-index
Map<String, TypeScriptOverride> _effectiveOverrides(
  Map<Object?, Object?> values,
  String manager,
  Map<Object?, Object?> source,
  Map<Object?, Object?> root,
) {
  final result = <String, TypeScriptOverride>{};
  final references = <Object?, Object?>{};
  for (final section in typescriptDeclarationSections.entries.where(
    (e) => e.key != 'overrides',
  )) {
    final names = root[section.value];
    if (names is! Map<Object?, Object?>) continue;
    for (final entry in names.entries) {
      if (references.containsKey(entry.key) &&
          references[entry.key] != entry.value) {
        references[entry.key] = null;
      } else {
        references[entry.key] = entry.value;
      }
    }
  }
  void add(String name, Object? raw) {
    // A nested npm container without a dot has no direct replacement.
    // Explicit nulls and non-string pnpm replacements stay unproved.
    if (manager == 'npm' &&
        raw is Map<Object?, Object?> &&
        !raw.containsKey('.')) {
      return;
    }
    final value = manager == 'npm' && raw is Map<Object?, Object?>
        ? raw['.']
        : raw;
    final reference = value is String && value.startsWith(r'$');
    final effective = reference
        ? references[value.replaceFirst(r'$', '')]
        : value;
    result[name] = TypeScriptOverride(
      effective,
      reference: reference,
      failure: effective is String
          ? null
          : 'Unsupported override constraint for $name.',
    );
  }

  final selectedParents = <String>{};
  void select(
    String selector,
    Object? value, {
    bool uncertain = false,
    bool parent = false,
  }) {
    final name = _overrideName(selector);
    if (name == null) return;
    if (uncertain || name.qualified) {
      result[name.name] = TypeScriptOverride(
        null,
        failure:
            'Version-qualified override for ${name.name} requires instance proof.',
      );
    } else {
      if (manager == 'pnpm') {
        // Unsupported applicable selectors stay unknown; supported parent rules
        // precede generic replacements independently of manifest key order.
        if (result[name.name]?.failure != null) return;
        if (!parent && selectedParents.contains(name.name)) return;
      }
      add(name.name, value);
      if (parent) selectedParents.add(name.name);
    }
  }

  for (final entry in values.entries) {
    final key = entry.key;
    if (key is! String) continue;
    if (manager == 'pnpm' && key.contains('>')) {
      final parts = key.split('>');
      final parent = _overrideName(parts.first);
      if (parts.length == 2 && parent?.name == source['name']) {
        select(
          parts.last,
          entry.value,
          uncertain: parent?.qualified ?? true,
          parent: true,
        );
      }
    } else {
      select(key, entry.value);
      final parent = _overrideName(key);
      if (manager == 'npm' &&
          parent?.name == source['name'] &&
          entry.value is Map<Object?, Object?>) {
        for (final child in (entry.value as Map<Object?, Object?>).entries) {
          final childKey = child.key;
          if (childKey is String && childKey != '.') {
            select(childKey, child.value, uncertain: parent?.qualified ?? true);
          }
        }
      }
    }
  }
  return result;
}

({String name, bool qualified})? _overrideName(String value) {
  final match = RegExp(r'^(@[^/]+/[^@]+|[^@]+)(?:@(.+))?$').firstMatch(value);
  final name = match?.group(1);
  if (name == null || !typescriptProjectFormat.nativeNames.admits(name)) {
    return null;
  }
  return (name: name, qualified: match?.group(2) != null);
}
