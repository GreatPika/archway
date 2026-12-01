import 'dart:io';

import 'package:archway/src/inspection/dart_provenance.dart';
import 'package:archway/src/inspection/dart_provenance_inputs.dart';
import 'package:archway/src/inspection/dart_resources.dart';
import 'package:archway/src/inspection/observations.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

// Each witness receives a fresh root and DartResources from setUp. Native reads
// retain literal failure attribution and stack origins, while fresh bytes and
// alias observations and absence rechecks verify observation behavior.
// ignore: source-lines-of-code, halstead-volume, maintainability-index
void main() {
  late Directory root;
  late DartResources resources;
  setUp(() {
    final temporary = Directory.systemTemp.createTempSync(
      'archway-provenance-inputs-',
    );
    root = Directory(temporary.resolveSymbolicLinksSync());
    resources = DartResources(root.path);
    addTearDown(() => root.deleteSync(recursive: true));
  });

  test('refused native read retains phase, path, owner and origin', () async {
    final path = p.join(root.path, 'missing.yaml');
    final captured = resources.captureReadAttempts(
      () => _failure(
        () => readProvenanceYaml(path, ProvenanceOwner.lock, resources),
      ),
    );
    expect(captured.paths, [path]);
    _expectCause(
      captured.value,
      ProvenanceOwner.lock,
      ProvenanceFailure.readFailure,
      path,
    );
    final origin = captured.value.stack.toString().split('\n').first;
    expect(origin, contains('dart_resources.dart'));
    expect(captured.value.stack.toString(), isNot(contains('package:yaml/')));

    final file = File(path);
    final uri = file.uri.toString();
    final requested = resources.observations.where(
      (item) => item.observed == uri,
    );
    expect(requested, hasLength(1));
    final item = requested.single;
    expect(item.kind, 'absent');
    expect(item.observed, uri);
    expect(item.project, root.path);
    expect(item.role, 'config');
    expect(item.canonical, isNull);
    expect(item.hash, isNull);

    final inputs = ObservedInputs(root.path)..add(item);
    file.writeAsStringSync('name: appeared\n');
    await inputs.recheck();
    expect(inputs.rechecked, isTrue);
    expect(inputs.changed, {uri});
  });

  test('YAML parses freshly observed native bytes at each demand', () {
    final file = File(p.join(root.path, 'metadata.yaml'))
      ..writeAsStringSync('name: first\nversion: 7\n');
    final first = resources.captureReadAttempts(
      () => readProvenanceYaml(
        file.path,
        ProvenanceOwner.targetManifest,
        resources,
      ),
    );
    expect(first.paths, [file.path]);
    expect(first.value, {'name': 'first', 'version': 7});
    file.writeAsStringSync('name: second\nversion: 8\n');
    final second = resources.captureReadAttempts(
      () => readProvenanceYaml(
        file.path,
        ProvenanceOwner.targetManifest,
        resources,
      ),
    );
    expect(second.paths, [file.path]);
    expect(second.value, {'name': 'second', 'version': 8});
    final observations = resources.observations
        .where((item) => item.observed == file.uri.toString())
        .toList();
    expect(observations, hasLength(2));
    expect(observations.first.hash, isNot(observations.last.hash));
  });

  test('malformed native YAML retains parser origin after one read', () {
    final file = File(p.join(root.path, 'malformed.yaml'))
      ..writeAsStringSync('name: [unterminated\n');
    final captured = resources.captureReadAttempts(
      () => _failure(
        () => readProvenanceYaml(
          file.path,
          ProvenanceOwner.sourceOverrides,
          resources,
        ),
      ),
    );
    expect(captured.paths, [file.path]);
    _expectCause(
      captured.value,
      ProvenanceOwner.sourceOverrides,
      ProvenanceFailure.parseFailure,
      file.path,
    );
    expect(
      captured.value.stack.toString().split('\n').first,
      contains('package:yaml/'),
    );
    expect(resources.observations.single.observed, file.uri.toString());
  });

  test('canonical folders observe ordinary and original alias routes', () {
    final target = Directory(p.join(root.path, 'target'))..createSync();
    final alias = Link(p.join(root.path, 'alias'))..createSync(target.path);
    final canonical = target.resolveSymbolicLinksSync();
    expect(
      canonicalProvenanceFolder(target.path, ProvenanceOwner.target, resources),
      canonical,
    );
    final ordinary = resources.observations.singleWhere(
      (item) => item.observed == File(target.path).uri.toString(),
    );
    expect(ordinary.canonical, File(canonical).uri.toString());
    expect(
      canonicalProvenanceFolder(
        alias.path,
        ProvenanceOwner.packageConfig,
        resources,
      ),
      canonical,
    );
    final observed = resources.observations.singleWhere(
      (item) => item.observed == alias.uri.toString(),
    );
    expect(observed.canonical, File(canonical).uri.toString());
    expect(observed.symlinkHops, [
      {'observed_uri': alias.uri.toString(), 'target': target.path},
    ]);
  });

  test('missing native folder retains resolution origin and absence', () {
    final path = p.join(root.path, 'missing-folder');
    final failure = _failure(
      () => canonicalProvenanceFolder(
        path,
        ProvenanceOwner.gitMetadata,
        resources,
      ),
    );
    _expectCause(
      failure,
      ProvenanceOwner.gitMetadata,
      ProvenanceFailure.pathFailure,
      path,
    );
    expect(
      failure.stack.toString().split('\n').first,
      contains('package:analyzer/file_system/physical_file_system.dart'),
    );
    expect(failure.stack.toString(), contains('resolveSymbolicLinksSync'));
    final observed = resources.observations.single;
    expect(observed.observed, File(path).uri.toString());
    expect(observed.kind, 'absent');
  });
}

({ProvenanceInputFailure error, StackTrace stack}) _failure(
  Object? Function() action,
) {
  try {
    action();
  } on ProvenanceInputFailure catch (error, stack) {
    return (error: error, stack: stack);
  }
  throw StateError('Expected an attributed native failure.');
}

// One assertion group keeps each independently supplied failure identity visible.
void _expectCause(
  ({ProvenanceInputFailure error, StackTrace stack}) actual,
  ProvenanceOwner owner,
  ProvenanceFailure kind,
  String path,
) {
  expect(actual.error.cause.owner, owner);
  expect(actual.error.cause.failure, kind);
  expect(actual.error.cause.inputPath, path);
}
