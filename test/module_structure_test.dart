// Pinned AST spelling and keyword checks plus YAML identity share this suite owner.
// ignore_for_file: number-of-external-imports

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/token.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

// These checks protect implementation ownership, not a public embedding API.
// The dependency inventory is checked against one owning module-boundary policy in a single suite.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index
void main() {
  final imports = readProductionGraph(Directory.current).edges;
  Set<String> dependencies(String start, [Set<String>? seen]) {
    final result = seen ?? <String>{};
    for (final target in imports[start] ?? <String>{}) {
      if (result.add(target) && imports.containsKey(target)) {
        dependencies(target, result);
      }
    }
    return result;
  }

  _admissionTests();
  test(
    'production files are independent libraries without handwritten parts',
    () {
      expect(imports, contains('bin/archway.dart'));
    },
  );
  test('production import and export graph is acyclic', () {
    for (final name in imports.keys) {
      expect(dependencies(name), isNot(contains(name)), reason: name);
    }
  });
  test(
    'policy model and evidence assessment are independent of acquisition',
    () {
      for (final name in [
        'lib/src/plan/plan.dart',
        'lib/src/inspection/assessment.dart',
      ]) {
        expect(imports, contains(name));
        final reachable = dependencies(name);
        expect(
          reachable.where(
            (s) =>
                s == 'dart:io' ||
                s.contains('package:analyzer/') ||
                s.endsWith('/policy_loader.dart') ||
                s.endsWith('/corpus.dart') ||
                s.endsWith('/observations.dart') ||
                s.endsWith('/runtime_process.dart') ||
                s.contains('/cli/'),
          ),
          isEmpty,
          reason: '$name reaches acquisition or transport',
        );
      }
    },
  );
  test('Dart facts cannot import policy evaluation or transport', () {
    final adapters = imports.keys.where(
      (s) => s.startsWith('lib/src/inspection/dart_'),
    );
    expect(adapters, isNotEmpty);
    for (final name in adapters) {
      expect(
        dependencies(name).where(
          (s) =>
              s == 'lib/src/plan/plan.dart' ||
              s.endsWith('/policy_loader.dart') ||
              s.endsWith('/assessment.dart') ||
              s.endsWith('/report.dart') ||
              s.endsWith('/inspection.dart') ||
              s.contains('/cli/'),
        ),
        isEmpty,
        reason: name,
      );
    }
  });
  test('responsibility seams exist and retain directional dependencies', () {
    for (final name in [
      'lib/src/plan/policy_loader.dart',
      'lib/src/plan/policy_yaml.dart',
      'lib/src/plan/policy_schema.dart',
      'lib/src/plan/policy_definition.dart',
      'lib/src/plan/repository_path.dart',
      'lib/src/inspection/assessment.dart',
      'lib/src/inspection/corpus.dart',
      'lib/src/inspection/input_observation.dart',
      'lib/src/inspection/dart_runtime.dart',
      'lib/src/inspection/dart_context.dart',
      'lib/src/inspection/dart_directives.dart',
      'lib/src/cli/invocation.dart',
      'lib/src/cli/cli_output.dart',
      'lib/src/cli/mermaid.dart',
    ]) {
      expect(imports, contains(name), reason: 'Missing owning library $name');
    }
    expect(
      dependencies('lib/src/inspection/dart_context.dart').where(
        (s) =>
            s.endsWith('/runtime_process.dart') ||
            s.endsWith('/dart_runtime.dart'),
      ),
      isEmpty,
    );
    expect(
      dependencies('lib/src/inspection/runtime_process.dart')
          .where((s) => s.startsWith('package:analyzer/')),
      isEmpty,
    );
    checkProductionDirections(imports);
  });
}

class ProductionGraph {
  const ProductionGraph(this.edges);
  final Map<String, Set<String>> edges;
}

ProductionGraph readProductionGraph(
  Directory checkout, {
  SourceAccess access = const SourceAccess(),
}) {
  for (final name in ['lib', 'bin']) {
    final FileSystemEntityType kind;
    try {
      kind = access.kind(p.join(checkout.path, name));
    } on FileSystemException catch (error) {
      throw _AdmissionFailure('root', name, '$error');
    }
    if (kind != FileSystemEntityType.directory) {
      throw _AdmissionFailure('root', name, 'expected ordinary directory');
    }
  }
  final packageName = _packageName(checkout, access);
  final files = <File>[];
  for (final name in ['lib', 'bin']) {
    _inventory(Directory(p.join(checkout.path, name)), checkout, files, access);
  }
  final names = files.map((file) => _sourceName(file.path, checkout)).toSet();
  if (!names.contains('bin/archway.dart')) {
    throw _AdmissionFailure(
      'entrypoint',
      'bin/archway.dart',
      'missing fixed executable source',
    );
  }
  return ProductionGraph(
    Map.unmodifiable({
      for (final file in files)
        _sourceName(file.path, checkout): Set<String>.unmodifiable(
          _sourceEdges(file, checkout, names, packageName, access),
        ),
    }),
  );
}

String _sourceName(String path, Directory checkout) =>
    p.relative(path, from: checkout.path).split(p.separator).join('/');

// Parsing owns declaration admission, never import resolution or compilation.
// ignore: number-of-parameters
Set<String> _sourceEdges(
  File file,
  Directory checkout,
  Set<String> names,
  String packageName,
  SourceAccess access,
) {
  final name = _sourceName(file.path, checkout);
  final String content;
  try {
    content = access.read(file.path);
  } on FileSystemException catch (error) {
    throw _AdmissionFailure('source-read', name, '$error');
  }
  final parsed = parseString(content: content, throwIfDiagnostics: false);
  if (parsed.errors.isNotEmpty) {
    throw _AdmissionFailure('syntax', name, '${parsed.errors}');
  }
  final edges = <String>{};
  for (final directive in parsed.unit.directives) {
    if (directive is PartDirective || directive is PartOfDirective) {
      throw _AdmissionFailure(
        'part',
        name,
        'production sources must be independent libraries',
      );
    }
    if (directive is! NamespaceDirective) continue;
    for (final uri in [
      directive.uri,
      ...directive.configurations.map((c) => c.uri),
    ]) {
      edges.add(
        _target(_exactUri(uri, content, name), name, names, packageName),
      );
    }
  }
  return edges;
}

void checkProductionDirections(Map<String, Set<String>> imports) {
  for (final entry in imports.entries) {
    if (entry.key.startsWith('bin/')) continue;
    final path = entry.key.split('/');
    final owner = path.length > 2 ? path[2] : '';
    final allowed = switch (owner) {
      'cli' => {'cli', 'plan', 'inspection', 'bootstrap', 'io'},
      'inspection' => {'inspection', 'plan', 'io'},
      'bootstrap' => {'bootstrap', 'io'},
      'plan' => {'plan'},
      'io' => {'io'},
      _ => <String>{},
    };
    for (final target in entry.value.where((s) => imports.containsKey(s))) {
      final path = target.split('/');
      if (!allowed.contains(path.length > 2 ? path[2] : '')) {
        throw StateError('direction: ${entry.key} -> $target');
      }
    }
  }
}

class _AdmissionFailure extends StateError {
  _AdmissionFailure(this.stage, this.path, String detail)
    : super('$stage: $path: $detail');
  final String stage;
  final String path;
}

void _inventory(
  Directory directory,
  Directory checkout,
  List<File> files,
  SourceAccess access,
) {
  for (final entry in access.entries(directory.path)) {
    final name = _sourceName(entry.path, checkout);
    final FileSystemEntityType kind;
    try {
      kind = access.kind(entry.path);
    } on FileSystemException catch (error) {
      throw _AdmissionFailure('native-kind', name, '$error');
    }
    if (kind == FileSystemEntityType.notFound) {
      throw _AdmissionFailure('native-kind', name, 'unavailable native kind');
    }
    if (kind == FileSystemEntityType.link) {
      throw _AdmissionFailure('inventory', name, 'lexical link');
    }
    if (kind == FileSystemEntityType.directory) {
      _inventory(Directory(entry.path), checkout, files, access);
    } else if (entry.path.endsWith('.dart')) {
      if (kind != FileSystemEntityType.file) {
        throw _AdmissionFailure(
          'native-kind',
          name,
          'expected regular Dart file',
        );
      }
      files.add(File(entry.path));
    }
  }
}

// The same native operations own ordinary discovery and bounded fixture probes.
class SourceAccess {
  const SourceAccess();
  FileSystemEntityType kind(String path) =>
      FileSystemEntity.typeSync(path, followLinks: false);
  List<FileSystemEntity> entries(String path) =>
      Directory(path).listSync(followLinks: false);
  String read(String path) => File(path).readAsStringSync();
}

// All spelling exclusions precede family and target classification.
// ignore: cyclomatic-complexity, halstead-volume, maintainability-index
String _exactUri(StringLiteral literal, String content, String source) {
  Never refuse() => throw _AdmissionFailure(
    'uri',
    source,
    'noncanonical namespace URI: $literal',
  );
  final value = literal.stringValue;
  if (literal is! SimpleStringLiteral || value == null || literal.isSynthetic) {
    refuse();
  }
  final raw = content.substring(literal.contentsOffset, literal.contentsEnd);
  if (raw != value ||
      value.isEmpty ||
      RegExp(r'[\\%?#\s]').hasMatch(value) ||
      value.startsWith('/')) {
    refuse();
  }
  if (value.startsWith('dart:')) {
    if (!RegExp(r'^dart:[a-z_][a-z0-9_]*$').hasMatch(value)) refuse();
    return value;
  }
  final path = value.startsWith('package:') ? value.substring(8) : value;
  final segments = path.split('/');
  if (segments.any((segment) => segment.isEmpty || segment.contains(':'))) {
    refuse();
  }
  if (value.startsWith('package:')) {
    if (segments.length < 2 ||
        !RegExp(r'^[a-z_][a-z0-9_]*$').hasMatch(segments.first) ||
        segments.any((segment) => segment == '.' || segment == '..')) {
      refuse();
    }
  }
  return value;
}

// Preserve relative traversal intent before canonical inventory lookup.
// ignore: cyclomatic-complexity, halstead-volume, maintainability-index
String _target(
  String uri,
  String source,
  Set<String> names,
  String packageName,
) {
  if (uri.startsWith('dart:')) return uri;
  if (uri.startsWith('package:') && !uri.startsWith('package:$packageName/')) {
    return uri;
  }
  final String target;
  if (uri.startsWith('package:')) {
    target = uri.replaceFirst('package:$packageName/', 'lib/');
  } else {
    final segments = uri.split('/');
    if (segments.last == '.' || segments.last == '..') {
      throw _AdmissionFailure('target', source, 'directory intent: $uri');
    }
    final path = p.posix.dirname(source).split('/');
    for (final segment in segments) {
      if (segment == '.') continue;
      if (segment == '..') {
        if (path.isEmpty) {
          throw _AdmissionFailure('target', source, 'checkout escape: $uri');
        }
        path.removeLast();
      } else {
        path.add(segment);
      }
    }
    target = path.join('/');
  }
  if (!names.contains(target)) {
    throw _AdmissionFailure(
      'target',
      source,
      'not an exact inventoried source: $uri -> $target',
    );
  }
  return target;
}

String _packageName(Directory checkout, SourceAccess access) {
  final path = p.join(checkout.path, 'pubspec.yaml');
  final FileSystemEntityType kind;
  try {
    kind = access.kind(path);
  } on FileSystemException catch (error) {
    throw _AdmissionFailure('manifest-kind', 'pubspec.yaml', '$error');
  }
  if (kind != FileSystemEntityType.file) {
    throw _AdmissionFailure(
      'manifest-kind',
      'pubspec.yaml',
      'expected ordinary manifest file',
    );
  }
  final String content;
  try {
    content = access.read(path);
  } on FileSystemException catch (error) {
    throw _AdmissionFailure('manifest-read', 'pubspec.yaml', '$error');
  }
  final Object? yaml;
  try {
    yaml = loadYaml(content);
  } on YamlException catch (error) {
    throw _AdmissionFailure('manifest-name', 'pubspec.yaml', '$error');
  }
  final name = yaml is YamlMap ? yaml['name'] : null;
  if (name is! String ||
      !RegExp(r'^[a-z_][a-z0-9_]*$').hasMatch(name) ||
      (Keyword.keywords[name]?.isReservedWord ?? false)) {
    throw _AdmissionFailure(
      'manifest-name',
      'pubspec.yaml',
      'invalid package name',
    );
  }
  return name;
}

// Quarantined U1 evidence: ordinary temporary trees, no shipping-source fixtures.
Directory _fixture() {
  final root = Directory.systemTemp.createTempSync('archway-source-admission-');
  addTearDown(() => root.deleteSync(recursive: true));
  _write(root, 'pubspec.yaml', 'name: archway\n');
  _write(root, 'bin/archway.dart', "import '../lib/src/cli/cli.dart';");
  _write(root, 'lib/src/cli/cli.dart', "import '../plan/plan.dart';");
  _write(root, 'lib/src/plan/plan.dart', 'class Plan {}');
  return root;
}

void _write(Directory root, String name, String source) {
  final file = File(p.join(root.path, name));
  file.parent.createSync(recursive: true);
  file.writeAsStringSync(source);
}

// Contract U1 pairs each refusal with its ordinary native/AST control in this owner.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index
void _admissionTests() {
  test('native kinds precede suffix and listed class without omission', () {
    final root = _fixture();
    _write(
      root,
      'lib/container.dart/inside.dart',
      "import '../src/cli/cli.dart';",
    );
    _write(root, 'lib/plain/inside.dart', 'class Ordinary {}');
    _write(root, 'ignored/not-production.dart', 'import ;');
    _write(root, 'lib/ordinary.log', 'import ;');
    final access = _ObservedAccess();
    final control = readProductionGraph(root, access: access);
    expect(
      control.edges.keys,
      unorderedEquals([
        'bin/archway.dart',
        'lib/src/cli/cli.dart',
        'lib/src/plan/plan.dart',
        'lib/container.dart/inside.dart',
        'lib/plain/inside.dart',
      ]),
    );
    expect(
      access.reads.map(
        (path) => p.relative(path, from: root.path).replaceAll('\\', '/'),
      ),
      unorderedEquals(['pubspec.yaml', ...control.edges.keys]),
    );
    expect(
      () => checkProductionDirections(control.edges),
      throwsA(
        isA<StateError>().having(
          (error) => error.message,
          'nested edge is governed',
          'direction: lib/container.dart/inside.dart -> lib/src/cli/cli.dart',
        ),
      ),
    );
    for (final name in ['lib/plain', 'lib/src/plan/plan.dart']) {
      for (final missing in [true, false]) {
        for (final unhinted in [false, true]) {
          final unavailable = _UnavailableKind(
            p.join(root.path, name),
            missing: missing,
            unhinted: unhinted,
          );
          expect(
            () => readProductionGraph(root, access: unavailable),
            _refuses('native-kind', name),
            reason: '$name missing=$missing unhinted=$unhinted',
          );
          expect(unavailable.reads, [p.join(root.path, 'pubspec.yaml')]);
          expect(
            unavailable.listedDirectories,
            isNot(contains(unavailable.unavailablePath)),
            reason:
                '$name must not be listed; missing=$missing unhinted=$unhinted',
          );
        }
      }
    }
  });
  test(
    'native Dart FIFO is rejected before any source open',
    () async {
      final root = _fixture();
      final fifo = p.join(root.path, 'lib/blocked.dart');
      final healthyAccess = _ObservedAccess();
      final healthy = readProductionGraph(root, access: healthyAccess);
      checkProductionDirections(healthy.edges);
      final created = await Process.run('mkfifo', [fifo]);
      expect(created.exitCode, 0, reason: '${created.stderr}');
      expect(
        FileSystemEntity.typeSync(fifo, followLinks: false),
        FileSystemEntityType.pipe,
      );
      final result = await _boundedGate(root);
      expect(result['exit'], 1);
      expect(result['stderr'], contains('native-kind: lib/blocked.dart:'));
      expect(
        (jsonDecode(result['stdout']! as String)
            as Map<String, Object?>)['reads'],
        [p.join(root.path, 'pubspec.yaml')],
      );
      File(fifo).deleteSync();
      final harmless = p.join(root.path, 'lib/harmless.log');
      final paired = await Process.run('mkfifo', [harmless]);
      expect(paired.exitCode, 0, reason: '${paired.stderr}');
      expect(
        FileSystemEntity.typeSync(harmless, followLinks: false),
        FileSystemEntityType.pipe,
      );
      final admitted = await _boundedGate(root);
      expect(admitted['exit'], 0, reason: '${admitted["stderr"]}');
      final decoded =
          jsonDecode(admitted['stdout']! as String) as Map<String, Object?>;
      expect(decoded['sources'], unorderedEquals(healthy.edges.keys));
      expect(decoded['reads'], unorderedEquals(healthyAccess.reads));
      expect(decoded['reads'], isNot(contains(harmless)));
    },
    timeout: const Timeout(Duration(minutes: 2)),
    skip: Platform.isWindows ? 'Requires a POSIX FIFO and mkfifo.' : false,
  );
  test('each import and export default first and later arm is independently governed', () {
    for (final directive in ['import', 'export']) {
      final root = _fixture();
      const name = 'lib/src/plan/plan.dart';
      for (final leaf in ['first.dart', 'second.dart', 'third.dart']) {
        _write(root, 'lib/src/plan/$leaf', 'class Leaf {}');
      }
      final allowed = ['first.dart', 'second.dart', 'third.dart'];
      void declaration(List<String> uris) => _write(
        root,
        name,
        "$directive '${uris[0]}' if (dart.library.io) '${uris[1]}' if (dart.library.html) '${uris[2]}';",
      );
      declaration(allowed);
      final control = readProductionGraph(root);
      expect(control.edges[name], {
        'lib/src/plan/first.dart',
        'lib/src/plan/second.dart',
        'lib/src/plan/third.dart',
      });
      checkProductionDirections(control.edges);
      for (var arm = 0; arm < 3; arm++) {
        final uris = [...allowed];
        uris[arm] = '../cli/cli.dart';
        declaration(uris);
        final graph = readProductionGraph(root);
        expect(graph.edges[name], contains('lib/src/cli/cli.dart'));
        expect(
          () => checkProductionDirections(graph.edges),
          throwsA(
            isA<StateError>().having(
              (error) => error.message,
              'retained direction verdict',
              'direction: $name -> lib/src/cli/cli.dart',
            ),
          ),
          reason: '$directive arm $arm',
        );
      }
    }
  });
  test('local targets preserve file intent containment and exact inventory identity', () {
    final root = _fixture();
    const source = 'lib/src/plan/plan.dart';
    for (final value in [
      'missing.dart',
      'Plan.dart',
      '../../../../outside/../lib/src/plan/plan.dart',
      'plan.dart/.',
      'plan.dart/next/..',
    ]) {
      _write(root, source, "import '$value';");
      expect(
        () => readProductionGraph(root),
        _refuses('target', source),
        reason: value,
      );
    }
    _write(root, source, "import '../plan/plan.dart';");
    expect(readProductionGraph(root).edges[source], {'lib/src/plan/plan.dart'});
    _write(root, source, 'class Plan {}');
    _write(
      root,
      'bin/archway.dart',
      "import '../lib/src/cli/cli.dart'; export 'package:archway/src/cli/cli.dart';",
    );
    final graph = readProductionGraph(root);
    expect(graph.edges['bin/archway.dart'], {'lib/src/cli/cli.dart'});
    expect(graph.edges.keys.where((name) => name.endsWith('/cli.dart')), [
      'lib/src/cli/cli.dart',
    ]);
  });
  test('URI spelling is exact before SDK package or local classification', () {
    final root = _fixture();
    const name = 'lib/src/plan/policy_yaml.dart';
    const plan = 'lib/src/plan/plan.dart';
    _write(
      root,
      'pubspec.yaml',
      'name: archway\ndependencies: {yaml: 3.1.4}\n',
    );
    final rejected = <String>[
      "'dart:io?query'",
      "'dart:io#fragment'",
      "'dart:%69o'",
      r"'dart:\x69o'",
      r"r'dart:\io'",
      "''",
      "'/absolute.dart'",
      "'file:local.dart'",
      "'https://example.test/file.dart'",
      "'unknown:item'",
      "'//network/file.dart'",
      "'package:yaml//yaml.dart'",
      "'package:yaml/./yaml.dart'",
      "'package:yaml/src/../yaml.dart'",
      "'package:archway/src/./plan/plan.dart'",
      "'package:archway/src/plan/../plan/plan.dart'",
      r"'${name}'",
    ];
    for (final literal in rejected) {
      _write(root, name, 'import $literal;');
      expect(
        () => readProductionGraph(root),
        _refuses('uri', name),
        reason: literal,
      );
    }
    const executable = 'bin/archway.dart';
    _write(root, executable, "import 'dart:io';");
    _write(root, name, 'library ordinary;');
    expect(readProductionGraph(root).edges[executable], {'dart:io'});
    for (final (uri, target) in [
      ('package:yaml/yaml.dart', 'package:yaml/yaml.dart'),
      ('plan.dart', plan),
      ('package:archway/src/plan/plan.dart', plan),
    ]) {
      _write(root, name, "import '$uri';");
      expect(readProductionGraph(root).edges[name], {target}, reason: uri);
    }
  });
  test(
    'namespace syntax rejects both part directives and malformed declarations',
    () {
      final root = _fixture();
      final name = 'lib/src/plan/plan.dart';
      for (final source in [
        "part 'neighbor.dart';",
        "part of ordinary;",
        'import ;',
      ]) {
        _write(root, name, source);
        expect(
          () => readProductionGraph(root),
          _refuses(source.startsWith('part') ? 'part' : 'syntax', name),
        );
      }
      _write(root, name, 'library ordinary; class Plan {}');
      expect(readProductionGraph(root).edges, contains(name));
    },
  );
  test(
    'read failure after ordinary source admission cannot omit the source',
    () {
      final root = _fixture();
      final name = 'lib/src/plan/plan.dart';
      final access = _ReadFailure(p.join(root.path, name));
      expect(
        () => readProductionGraph(root, access: access),
        _refuses('source-read', name),
      );
      expect(access.reads, contains(p.join(root.path, name)));
      expect(readProductionGraph(root).edges, contains(name));
    },
  );
  test(
    'links fail at their lexical boundary without following targets',
    () {
      for (final name in ['lib', 'bin']) {
        final root = _fixture();
        Directory(p.join(root.path, name))
            .renameSync(p.join(root.path, 'target'));
        Link(p.join(root.path, name)).createSync('target');
        final access = _ObservedAccess();
        expect(
          () => readProductionGraph(root, access: access),
          _refuses('root', name),
        );
        expect(access.reads, isEmpty);
      }
      for (final name in [
        'lib/nested',
        'bin/alias.dart',
        r'lib/dangling\name.log',
      ]) {
        final root = _fixture();
        final target = name.endsWith('.log') ? 'absent' : '../lib/src/plan';
        if (name.endsWith('.dart')) {
          _write(root, 'target.dart', 'class Target {}');
        }
        Link(p.join(root.path, name))
            .createSync(name.endsWith('.dart') ? '../target.dart' : target);
        final access = _ObservedAccess();
        expect(
          () => readProductionGraph(root, access: access),
          _refuses('inventory', name),
        );
        expect(access.reads, [p.join(root.path, 'pubspec.yaml')]);
      }
    },
    skip: Platform.isWindows
        ? 'Native links require host permission; POSIX route is covered separately.'
        : false,
  );
  test('both production roots require ordinary directory admission', () {
    for (final name in ['lib', 'bin']) {
      for (final replacement in ['missing', 'file']) {
        final root = _fixture();
        Directory(p.join(root.path, name)).deleteSync(recursive: true);
        if (replacement == 'file') _write(root, name, 'not a root');
        final access = _ObservedAccess();
        expect(
          () => readProductionGraph(root, access: access),
          _refuses('root', name),
        );
        expect(access.reads, isEmpty);
      }
    }
  });
  test('lexical inventory includes both roots and newly unwired sources', () {
    final root = _fixture();
    expect(
      readProductionGraph(root).edges.keys,
      unorderedEquals([
        'bin/archway.dart',
        'lib/src/cli/cli.dart',
        'lib/src/plan/plan.dart',
      ]),
    );
    for (final name in [
      'lib/new/deep/generated.g.dart',
      'bin/new/deep/tool.dart',
    ]) {
      _write(root, name, "part 'hidden.dart';");
      expect(() => readProductionGraph(root), throwsStateError, reason: name);
      File(p.join(root.path, name)).deleteSync();
    }
  });
}

Matcher _refuses(String stage, String path) => throwsA(
  isA<_AdmissionFailure>()
      .having((error) => error.stage, 'admission stage', stage)
      .having((error) => error.path, 'lexical path', path),
);

class _ObservedAccess extends SourceAccess {
  final reads = <String>[];
  @override
  String read(String path) {
    reads.add(path);
    return super.read(path);
  }
}

Future<Map<String, Object?>> _boundedGate(Directory root) async {
  final child = File(p.join(root.path, 'probe.dart'));
  child.writeAsStringSync('''
import 'dart:convert';
import 'dart:io';
import '${File('test/module_structure_test.dart').absolute.uri}';
class Observed extends SourceAccess {
  final reads = <String>[];
  @override
  String read(String path) { reads.add(path); return super.read(path); }
}
void main() {
  final access = Observed();
  try {
    final graph = readProductionGraph(Directory(${jsonEncode(root.path)}), access: access);
    checkProductionDirections(graph.edges);
    print(jsonEncode({'sources': graph.edges.keys.toList(), 'reads': access.reads}));
  } on StateError catch (error) {
    print(jsonEncode({'reads': access.reads}));
    stderr.write(error);
    exitCode = 1;
  }
}
''');
  final childProcess = await Process.start(Platform.resolvedExecutable, [
    '--packages=${File('.dart_tool/package_config.json').absolute.path}',
    child.path,
  ]);
  final output = childProcess.stdout.transform(utf8.decoder).join();
  final errors = childProcess.stderr.transform(utf8.decoder).join();
  final int exit;
  try {
    exit = await childProcess.exitCode.timeout(const Duration(seconds: 25));
  } on TimeoutException {
    childProcess.kill(ProcessSignal.sigkill);
    await childProcess.exitCode;
    rethrow;
  }
  return {'exit': exit, 'stdout': await output, 'stderr': await errors};
}

class _ReadFailure extends _ObservedAccess {
  _ReadFailure(this.failedPath);
  final String failedPath;
  @override
  String read(String path) {
    if (path == failedPath) {
      reads.add(path);
      throw FileSystemException(
        'bounded read failure after native admission',
        path,
      );
    }
    return super.read(path);
  }
}

class _UnavailableKind extends _ObservedAccess {
  _UnavailableKind(
    this.unavailablePath, {
    required this.missing,
    required this.unhinted,
  });
  final String unavailablePath;
  final listedDirectories = <String>[];
  final bool missing;
  final bool unhinted;
  @override
  FileSystemEntityType kind(String path) {
    if (path == unavailablePath) {
      if (missing) return FileSystemEntityType.notFound;
      throw FileSystemException(
        'bounded unavailable native classification',
        path,
      );
    }
    return super.kind(path);
  }

  @override
  List<FileSystemEntity> entries(String path) {
    listedDirectories.add(path);
    return super
        .entries(path)
        .map(
          (entry) => unhinted && entry.path == unavailablePath
              ? File(entry.path)
              : entry,
        )
        .toList();
  }
}
