// The suite directly exercises the package, filesystem/process, and test APIs whose integration it proves.
// ignore_for_file: number-of-external-imports

import 'dart:async';
import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:archway/src/plan/policy_definition.dart';
import 'package:archway/src/plan/policy_loader.dart';
import 'package:test/test.dart';

import '../contracts/json/entrypoint_oracle.dart' as reference;

// Plan ownership, permissions, validation, and loading lifetimes remain registered at the Plan seam.
// ignore: source-lines-of-code, halstead-volume, maximum-nesting-level, cyclomatic-complexity, maintainability-index
void main() {
  test(
    'unlayered hierarchy preserves module ownership and node ancestry',
    () async {
      final result = await loadPolicy({
        'version': 2,
        'projects': [
          {
            'id': 'root',
            'adapter': 'dart',
            'package_roots': ['future/'],
          },
        ],
        'scope': ['src/'],
        'exclude': ['src/app/generated/'],
        'nodes': [
          {
            'id': 'app',
            'responsibility': 'App',
            'owns': ['src/app/'],
            'public': <Object?>[],
            'allows': ['core'],
            'parent': 'inner',
          },
          {
            'id': 'core',
            'responsibility': 'Core',
            'owns': ['src/core/'],
            'public': ['src/core/api'],
            'allows': <Object?>[],
          },
        ],
        'subsystems': [
          {'id': 'inner', 'responsibility': 'Inner', 'parent': 'root'},
          {'id': 'root', 'responsibility': 'Outer'},
          {'id': 'empty', 'responsibility': 'Empty'},
        ],
      });
      expect(result.status, 'ok');
      final plan = result.plan ?? fail('Expected a published hierarchy.');
      expect(plan.nodeCount, 2);
      expect(plan.projectCount, 1);
      expect(plan.node('app')?['parent_id'], 'inner');
      expect(plan.node('app')?['ancestor_ids'], ['root', 'inner']);
      expect(plan.node('core')?['ancestor_ids'], isEmpty);
      expect(plan.node('root'), isNull);
      expect(plan.owner('src/app/future.dart').ownerId, 'app');
      expect(plan.owner('src/future.dart').ownership, 'unowned');
      expect(plan.owner('src/app/generated/future.dart').ownership, 'excluded');
      expect(plan.owner('outside/future.dart').ownership, 'outside_scope');
      expect(
        plan.allowsPaths('src/app/future.dart', 'src/core/private').reason,
        'target_not_public',
      );
      expect(plan.allows('app', 'core').reason, 'declared_allow');
      expect(
        plan.allowsPaths('src/app/future.dart', 'src/core/api').decision,
        'allowed',
      );
      expect(() => plan.allows('app', 'root'), throwsArgumentError);
    },
  );
  test(
    'hierarchy rejects IDs parents and every cycle at original locations',
    () async {
      Map<String, Object?> subsystem(String id, [String? parent]) => {
        'id': id,
        'responsibility': id,
        'parent': ?parent,
      };
      final module = {
        'id': 'app',
        'responsibility': 'App',
        'owns': <Object?>[],
        'public': <Object?>[],
        'allows': <Object?>[],
      };
      for (final (changes, code, pointer)
          in <(Map<String, Object?>, String, String)>[
            (
              {
                'subsystems': [subsystem('app')],
              },
              'DUPLICATE_ARCHITECTURE_ID',
              '/subsystems/0/id',
            ),
            (
              {
                'nodes': [module, module],
                'subsystems': [subsystem('app')],
              },
              'DUPLICATE_NODE_ID',
              '/nodes/1/id',
            ),
            (
              {
                'subsystems': [subsystem('z'), subsystem('z')],
              },
              'DUPLICATE_ARCHITECTURE_ID',
              '/subsystems/1/id',
            ),
            (
              {
                'subsystems': [subsystem('z', 'absent')],
              },
              'UNKNOWN_SUBSYSTEM_ID',
              '/subsystems/0/parent',
            ),
            (
              {
                'nodes': [
                  {...module, 'parent': 'absent'},
                ],
              },
              'UNKNOWN_SUBSYSTEM_ID',
              '/nodes/0/parent',
            ),
            (
              {
                'nodes': [
                  {...module, 'parent': 'app'},
                ],
              },
              'PARENT_NOT_SUBSYSTEM',
              '/nodes/0/parent',
            ),
            (
              {
                'subsystems': [subsystem('z', 'app')],
              },
              'PARENT_NOT_SUBSYSTEM',
              '/subsystems/0/parent',
            ),
            (
              {
                'subsystems': [subsystem('z', 'z')],
              },
              'SUBSYSTEM_PARENT_CYCLE',
              '/subsystems/0/parent',
            ),
            // The first walk reaches a later cycle; the second contains index one.
            (
              {
                'subsystems': [
                  subsystem('a', 'd'),
                  subsystem('b', 'c'),
                  subsystem('c', 'b'),
                  subsystem('d', 'e'),
                  subsystem('e', 'd'),
                ],
              },
              'SUBSYSTEM_PARENT_CYCLE',
              '/subsystems/1/parent',
            ),
            (
              {
                'subsystems': [subsystem('a', 'a'), subsystem('b', 'absent')],
              },
              'UNKNOWN_SUBSYSTEM_ID',
              '/subsystems/1/parent',
            ),
          ]) {
        final policy = <String, Object?>{
          'version': 2,
          'projects': <Object?>[],
          'scope': <Object?>[],
          'exclude': <Object?>[],
          'nodes': [module],
          'subsystems': <Object?>[],
          ...changes,
        };
        final result = await loadPolicy(policy);
        expect(result.status, 'invalid_policy', reason: changes.toString());
        expect(result.plan, isNull);
        expect(result.diagnostics.single.code, code);
        expect(result.diagnostics.single.rulePointer, pointer);
        expect(
          () => reference.validatePolicy(policy),
          throwsA(
            isA<FormatException>().having(
              (error) => error.message,
              'code and original pointer',
              '$code: $pointer',
            ),
          ),
        );
      }
    },
  );
  test(
    'published hierarchy survives alias mutation and later policy bytes',
    () async {
      final root = await Directory.systemTemp.createTemp('archway-generation-');
      addTearDown(() => root.delete(recursive: true));
      final file = File('${root.path}/architecture.yaml');
      final policy = <String, Object?>{
        'version': 2,
        'projects': <Object?>[],
        'scope': ['src/'],
        'exclude': <Object?>[],
        'nodes': [
          {
            'id': 'app',
            'responsibility': 'App',
            'owns': ['src/app/'],
            'public': <Object?>[],
            'allows': ['core'],
            'parent': 'group',
          },
          {
            'id': 'core',
            'responsibility': 'Core',
            'owns': ['src/core/'],
            'public': ['src/core/api'],
            'allows': <Object?>[],
          },
        ],
        'subsystems': [
          {'id': 'group', 'responsibility': 'Group'},
        ],
      };
      await file.writeAsString(jsonEncode(policy));
      final loaded = await loadPlan(RepositorySelection(root.path));
      expect(loaded.status, 'ok');
      final plan = loaded.plan ?? fail('Expected a published hierarchy.');
      final original = jsonEncode(plan.node('app'));
      final context = plan.node('app') ?? fail('Expected module context.');
      for (final mutate in <void Function()>[
        () => plan.nodes.clear(),
        () => plan.nodes.first.allows.clear(),
        () => (context['ancestor_ids'] as List<String>).clear(),
        () => (context['owns'] as List<String>).clear(),
      ]) {
        try {
          mutate();
        } on Object catch (error) {
          expect(error, isA<UnsupportedError>());
          /* Immutable aliases may reject mutation. */
        }
      }
      context['parent_id'] = null;
      final app = (policy['nodes'] as List<Map<String, Object?>>).first;
      app.remove('parent');
      app['allows'] = <Object?>[];
      app['owns'] = ['src/moved/'];
      await file.writeAsString(jsonEncode(policy));
      expect(jsonEncode(plan.node('app')), original);
      expect(plan.owner('src/app/future').ownerId, 'app');
      expect(
        plan.allowsPaths('src/app/future', 'src/core/api').decision,
        'allowed',
      );
      final fresh = await loadPlan(RepositorySelection(root.path));
      expect(fresh.policyHash, isNot(loaded.policyHash));
      expect(fresh.plan?.node('app')?['ancestor_ids'], isEmpty);
      expect(fresh.plan?.owner('src/app/future').ownership, 'unowned');
      expect(fresh.plan?.allows('app', 'core').reason, 'not_allowed');
    },
  );
  test('pre-completed load cancellation starts no policy admission', () async {
    final root = await Directory.systemTemp.createTemp(
      'archway-cancel-before-',
    );
    addTearDown(() => root.delete(recursive: true));
    var typeRequests = 0;
    final result = await IOOverrides.runZoned(
      () => loadPlan(RepositorySelection(root.path), cancelled: Future.value()),
      fseGetType: (path, followLinks) {
        typeRequests++;
        return Future.value(FileSystemEntityType.file);
      },
    );
    expect(typeRequests, 0);
    expect(result.status, 'error');
    expect(result.policyHash, isNull);
    expect(result.plan, isNull);
    expect(result.diagnostics.single.code, 'POLICY_LOAD_CANCELLED');
  });

  for (final order in [
    'accepted first',
    'cancel first',
    'completed before handler',
  ]) {
    test('cancelled byte acquisition keeps the right hash: $order', () async {
      final root = await Directory.systemTemp.createTemp(
        'archway-cancel-order-',
      );
      addTearDown(() => root.delete(recursive: true));
      final policy =
          'version: 1\nprojects: []\nscope: []\nexclude: []\nnodes: []\n';
      final bytes = Uint8List.fromList(utf8.encode(policy));
      await File('${root.path}/architecture.yaml').writeAsBytes(bytes);
      final cancellation = Completer<void>();
      final read = Completer<Uint8List>();
      final active = Completer<void>();
      final resultFuture = IOOverrides.runZoned(
        () => loadPlan(
          RepositorySelection(root.path),
          cancelled: cancellation.future,
        ),
        createFile: (path) => path == '${root.path}/architecture.yaml'
            ? _ControlledReadFile(path, () {
                if (!active.isCompleted) active.complete();
                if (order == 'completed before handler') {
                  final completed = Completer<Uint8List>.sync()
                    ..complete(bytes);
                  cancellation.complete();
                  return completed.future;
                }
                return read.future;
              })
            : Zone.root.run(() => File(path)),
      );
      await active.future;
      if (order == 'accepted first') {
        read.complete(bytes);
        cancellation.complete();
      } else if (order == 'cancel first') {
        cancellation.complete();
        read.complete(bytes);
      }
      final result = await resultFuture;
      expect(result.status, 'error');
      expect(result.plan, isNull);
      expect(result.diagnostics.single.code, 'POLICY_LOAD_CANCELLED');
      expect(
        result.policyHash,
        order == 'accepted first' ? 'sha256:${sha256.convert(bytes)}' : null,
      );
    });
  }

  for (final lateError in [false, true]) {
    test(
      'cancelled loading retires later I/O and consumes late ${lateError ? 'error' : 'success'}',
      () async {
        final root = await Directory.systemTemp.createTemp(
          'archway-cancel-late-',
        );
        addTearDown(() => root.delete(recursive: true));
        final policy =
            'version: 1\nprojects: []\nscope: []\nexclude: []\nnodes:\n  - id: app\n    responsibility: App\n    owns: [src/]\n    public: []\n    allows: []\n    contracts: [reference.md]\n';
        final bytes = Uint8List.fromList(utf8.encode(policy));
        await File('${root.path}/architecture.yaml').writeAsBytes(bytes);
        final cancellation = Completer<void>();
        var referenceProbes = 0;
        final uncaught = <Object>[];
        final pending = runZonedGuarded<Future<PlanLoad>>(() async {
          final read = Completer<Uint8List>();
          final active = Completer<void>();
          final loading = IOOverrides.runZoned(
            () => loadPlan(
              RepositorySelection(root.path),
              cancelled: cancellation.future,
            ),
            createFile: (path) {
              if (path == '${root.path}/architecture.yaml') {
                return _ControlledReadFile(path, () {
                  active.complete();
                  return read.future;
                });
              }
              if (path == '${root.path}/reference.md') referenceProbes++;
              return Zone.root.run(() => File(path));
            },
          );
          await active.future;
          cancellation.complete();
          final result = await loading;
          if (lateError) {
            read.completeError(StateError('late read failure'));
          } else {
            read.complete(bytes);
          }
          await Future<void>.delayed(Duration.zero);
          return result;
        }, (error, stack) => uncaught.add(error));
        final result =
            await (pending ?? fail('Expected a guarded asynchronous load.'));
        expect(result.status, 'error');
        expect(result.plan, isNull);
        expect(result.policyHash, isNull);
        expect(referenceProbes, 0);
        expect(uncaught, isEmpty);
        final next = await loadPlan(RepositorySelection(root.path));
        expect(next.status, 'ok');
        expect(next.plan, isNotNull);
      },
    );
  }
  test('loads exact empty policy bytes with counts and EMPTY_PLAN warning', () async {
    final root = await Directory.systemTemp.createTemp('archway-plan-');
    addTearDown(() => root.delete(recursive: true));
    await File('${root.path}/architecture.yaml').writeAsString(
      'version: 1\nprojects: []\nscope: []\nexclude: []\nnodes: []\n',
    );
    final result = await loadPlan(RepositorySelection(root.path));
    expect(
      result.status,
      'ok',
      reason: result.diagnostics
          .map((d) => '${d.code}:${d.message}:${d.rulePointer}')
          .join(';'),
    );
    expect((result.plan ?? fail('Expected a loaded Plan.')).projectCount, 0);
    expect((result.plan ?? fail('Expected a loaded Plan.')).nodeCount, 0);
    expect(
      result.policyHash,
      'sha256:dd24d440ea8b75a3cce173d5740155e0f2e9d8387fd9c0410b5a5664ad23c95b',
    );
    expect(result.diagnostics.single.code, 'EMPTY_PLAN');
    expect(result.diagnostics.single.severity, 'warning');
  });
  test(
    'owns future paths lexically with exclusion and scope precedence',
    () async {
      final result = await loadPolicy({
        'version': 1,
        'projects': <Object?>[],
        'scope': ['src/'],
        'exclude': ['src/app/generated/'],
        'nodes': [
          {
            'id': 'app',
            'responsibility': 'Compose app',
            'owns': ['src/app/', 'outside/'],
            'public': <Object?>[],
            'allows': <Object?>[],
          },
        ],
      });
      expect(
        result.status,
        'ok',
        reason: result.diagnostics
            .map((d) => '${d.code}:${d.message}:${d.rulePointer}')
            .join(';'),
      );
      expect(
        (result.plan ?? fail('Expected a loaded Plan.'))
            .owner(r'./src\app\future.ts')
            .toJson(),
        {'path': 'src/app/future.ts', 'ownership': 'owned', 'owner_id': 'app'},
      );
      expect(
        (result.plan ?? fail('Expected a loaded Plan.'))
            .owner('src/app/generated/a.ts')
            .ownership,
        'excluded',
      );
      expect(
        (result.plan ?? fail('Expected a loaded Plan.'))
            .owner('outside/a.ts')
            .ownership,
        'outside_scope',
      );
      expect(
        (result.plan ?? fail('Expected a loaded Plan.'))
            .owner('src/app2/a.ts')
            .ownership,
        'unowned',
      );
      expect(result.diagnostics, isEmpty);
    },
  );
  test('rejects overlapping future ownership even when excluded', () async {
    final result = await loadPolicy({
      'version': 1,
      'projects': <Object?>[],
      'scope': <Object?>[],
      'exclude': ['./'],
      'nodes': [
        {
          'id': 'app',
          'responsibility': 'App',
          'owns': ['src/'],
          'public': <Object?>[],
          'allows': <Object?>[],
        },
        {
          'id': 'core',
          'responsibility': 'Core',
          'owns': ['src/future.ts'],
          'public': <Object?>[],
          'allows': <Object?>[],
        },
      ],
    });
    expect(result.status, 'invalid_policy');
    expect(result.diagnostics.single.code, 'OWNERSHIP_OVERLAP');
    expect(result.diagnostics.single.rulePointer, '/nodes/1/owns/0');
  });
  test(
    'node detail returns normalized direct context without transitive grants',
    () async {
      final result = await loadPolicy({
        'version': 1,
        'projects': <Object?>[],
        'scope': ['./'],
        'exclude': <Object?>[],
        'nodes': [
          {
            'id': 'app',
            'responsibility': 'App',
            'owns': ['src/app/', 'src/app/a.ts', 'src/app/'],
            'public': ['src/app/index.ts'],
            'allows': ['core', 'app', 'core'],
          },
          {
            'id': 'core',
            'responsibility': 'Core',
            'owns': ['src/core/'],
            'public': <Object?>[],
            'allows': ['data'],
          },
          {
            'id': 'data',
            'responsibility': 'Data',
            'owns': <Object?>[],
            'public': <Object?>[],
            'allows': <Object?>[],
          },
        ],
      });
      expect(result.status, 'ok');
      expect((result.plan ?? fail('Expected a loaded Plan.')).node('app'), {
        'id': 'app',
        'responsibility': 'App',
        'parent_id': null,
        'ancestor_ids': <Object?>[],
        'owns': ['src/app/'],
        'public': ['src/app/index.ts'],
        'contracts': <Object?>[],
        'allows': [
          {'id': 'core', 'responsibility': 'Core'},
        ],
        'allowed_dependents': <Object?>[],
      });
      expect(
        ((result.plan ?? fail('Expected a loaded Plan.')).node('data') ??
            fail('Expected a declared node.'))['allowed_dependents'],
        [
          {'id': 'core', 'responsibility': 'Core'},
        ],
      );
      expect(
        (result.plan ?? fail('Expected a loaded Plan.')).node('absent'),
        isNull,
      );
    },
  );
  test(
    'public declarations reject directory intent before lexical normalization',
    () async {
      final result = await loadPolicy({
        'version': 1,
        'projects': <Object?>[],
        'scope': ['./'],
        'exclude': <Object?>[],
        'nodes': [
          {
            'id': 'app',
            'responsibility': 'App',
            'owns': ['src/'],
            'public': ['src/a/..'],
            'allows': <Object?>[],
          },
        ],
      });
      expect(result.status, 'invalid_policy');
      expect(result.diagnostics.single.code, 'PUBLIC_PATH_NOT_FILE');
      expect(result.diagnostics.single.rulePointer, '/nodes/0/public/0');
    },
  );
  test(
    'public files must be owned in scope and exclusion has precedence',
    () async {
      for (final entry in {
        'src/private/a.ts': 'PUBLIC_PATH_EXCLUDED',
        'outside/a.ts': 'PUBLIC_PATH_OUTSIDE_SCOPE',
        'src/other/a.ts': 'PUBLIC_PATH_NOT_OWNED',
      }.entries) {
        final result = await loadPolicy({
          'version': 1,
          'projects': <Object?>[],
          'scope': ['src/'],
          'exclude': ['src/private/'],
          'nodes': [
            {
              'id': 'app',
              'responsibility': 'App',
              'owns': ['src/app/'],
              'public': [entry.key],
              'allows': <Object?>[],
            },
          ],
        });
        expect(result.status, 'invalid_policy');
        expect(result.diagnostics.single.code, entry.value);
        expect(result.diagnostics.single.rulePointer, '/nodes/0/public/0');
      }
    },
  );
  test(
    'invalid nested lexical paths report their original policy pointer',
    () async {
      final result = await loadPolicy({
        'version': 1,
        'projects': [
          {
            'id': 'app',
            'adapter': 'dart',
            'package_roots': ['a/../../'],
          },
        ],
        'scope': <Object?>[],
        'exclude': <Object?>[],
        'nodes': <Object?>[],
      });
      expect(result.status, 'invalid_policy');
      expect(result.diagnostics.single.code, 'POLICY_PATH_INVALID');
      expect(
        result.diagnostics.single.rulePointer,
        '/projects/0/package_roots/0',
      );
    },
  );
  test(
    'file permission needs a direct grant and exact target public file',
    () async {
      final result = await loadPolicy({
        'version': 1,
        'projects': <Object?>[],
        'scope': ['src/'],
        'exclude': <Object?>[],
        'nodes': [
          {
            'id': 'core',
            'responsibility': 'Core',
            'owns': ['src/core/'],
            'public': ['src/core/api'],
            'allows': ['data'],
          },
          {
            'id': 'data',
            'responsibility': 'Data',
            'owns': ['src/data/'],
            'public': ['src/data/api'],
            'allows': <Object?>[],
          },
          {
            'id': 'app',
            'responsibility': 'App',
            'owns': ['src/app/'],
            'public': <Object?>[],
            'allows': ['core'],
          },
        ],
      });
      final plan = (result.plan ?? fail('Expected a loaded Plan.'));
      expect(plan.allows('app', 'data').reason, 'not_allowed');
      expect(plan.allows('app', 'data').rulePointer, '/nodes/2/allows');
      expect(plan.allows('core', 'data').reason, 'declared_allow');
      expect(plan.allows('core', 'data').rulePointer, isNull);
      expect(plan.allows('app', 'app').reason, 'same_owner');
      expect(plan.allows('app', 'app').rulePointer, isNull);
      expect(
        plan.allowsPaths('src/app/new', 'src/core/api').decision,
        'allowed',
      );
      expect(
        plan.allowsPaths('src/app/new', 'src/core/api').rulePointer,
        isNull,
      );
      expect(
        plan.allowsPaths('src/app/new', 'src/core/private').reason,
        'target_not_public',
      );
      expect(
        plan.allowsPaths('src/app/new', 'src/core/private').rulePointer,
        '/nodes/0/public',
      );
      expect(
        plan.allowsPaths('src/core/a', 'src/core/private').reason,
        'same_owner',
      );
      expect(
        plan.allowsPaths('src/core/a', 'src/core/private').rulePointer,
        isNull,
      );
      expect(
        plan.allowsPaths('src/app/a', 'src/data/private').reason,
        'not_allowed',
      );
      expect(
        plan.allowsPaths('src/app/a', 'src/data/private').rulePointer,
        '/nodes/2/allows',
      );
      expect(
        plan.allowsPaths('src/unowned/a', 'src/core/api').decision,
        'undetermined',
      );
      expect(
        plan.allowsPaths('src/unowned/a', 'src/core/api').rulePointer,
        isNull,
      );
      expect(
        plan.allowsPaths('src/app/a', 'src/unowned/api').rulePointer,
        isNull,
      );
    },
  );
  test(
    'unknown permission targets fail at the original allows pointer',
    () async {
      final result = await loadPolicy({
        'version': 1,
        'projects': <Object?>[],
        'scope': <Object?>[],
        'exclude': <Object?>[],
        'nodes': [
          {
            'id': 'app',
            'responsibility': 'App',
            'owns': <Object?>[],
            'public': <Object?>[],
            'allows': ['missing'],
          },
        ],
      });
      expect(result.status, 'invalid_policy');
      expect(result.diagnostics.single.code, 'UNKNOWN_NODE_ID');
      expect(result.diagnostics.single.rulePointer, '/nodes/0/allows/0');
    },
  );
  test('duplicate IDs fail independently within each namespace', () async {
    for (final kind in ['projects', 'nodes']) {
      final item = kind == 'projects'
          ? {
              'id': 'app',
              'adapter': 'dart',
              'package_roots': ['./'],
            }
          : {
              'id': 'app',
              'responsibility': 'App',
              'owns': <Object?>[],
              'public': <Object?>[],
              'allows': <Object?>[],
            };
      final result = await loadPolicy({
        'version': 1,
        'projects': <Object?>[],
        'scope': <Object?>[],
        'exclude': <Object?>[],
        'nodes': <Object?>[],
        kind: [item, item],
      });
      expect(result.status, 'invalid_policy');
      expect(
        result.diagnostics.single.code,
        kind == 'nodes' ? 'DUPLICATE_NODE_ID' : 'DUPLICATE_PROJECT_ID',
      );
      expect(result.diagnostics.single.rulePointer, '/$kind/1/id');
    }
  });
  test(
    'missing local contracts warn while remote references remain metadata',
    () async {
      final requests = <Uri>[];
      final result = await HttpOverrides.runZoned(
        () => loadPolicy({
          'version': 1,
          'projects': <Object?>[],
          'scope': <Object?>[],
          'exclude': <Object?>[],
          'nodes': [
            {
              'id': 'app',
              'responsibility': 'App',
              'owns': <Object?>[],
              'public': <Object?>[],
              'allows': <Object?>[],
              'contracts': [
                'docs/./missing.md',
                'https://invalid.example/never-fetch',
                'docs/missing.md',
              ],
            },
          ],
        }),
        createHttpClient: (_) => _RecordingHttpClient(requests),
      );
      expect(result.status, 'ok');
      expect(
        ((result.plan ?? fail('Expected a loaded Plan.')).node('app') ??
            fail('Expected a declared node.'))['contracts'],
        ['docs/missing.md', 'https://invalid.example/never-fetch'],
      );
      expect(result.diagnostics.single.code, 'CONTRACT_NOT_FOUND');
      expect(result.diagnostics.single.severity, 'warning');
      expect(result.diagnostics.single.rulePointer, '/nodes/0/contracts/0');
      expect(result.diagnostics.single.path, 'docs/missing.md');
      expect(requests, isEmpty, reason: 'Remote contracts remain metadata.');
    },
  );
  test(
    'declared dependency cycles warn without invalidating the plan',
    () async {
      final result = await loadPolicy({
        'version': 1,
        'projects': <Object?>[],
        'scope': <Object?>[],
        'exclude': <Object?>[],
        'nodes': [
          {
            'id': 'app',
            'responsibility': 'App',
            'owns': <Object?>[],
            'public': <Object?>[],
            'allows': ['core'],
          },
          {
            'id': 'core',
            'responsibility': 'Core',
            'owns': <Object?>[],
            'public': <Object?>[],
            'allows': ['app'],
          },
        ],
      });
      expect(result.status, 'ok');
      expect(result.diagnostics.single.code, 'POLICY_CYCLE');
      expect(result.diagnostics.single.severity, 'warning');
      expect(
        (result.plan ?? fail('Expected a loaded Plan.'))
            .allows('app', 'core')
            .decision,
        'allowed',
      );
    },
  );
  test(
    'unknown mapping keys identify their RFC6901 escaped property',
    () async {
      final result = await loadPolicy({
        'version': 1,
        'projects': <Object?>[],
        'scope': <Object?>[],
        'exclude': <Object?>[],
        'nodes': [
          {
            'id': 'app',
            'responsibility': 'App',
            'owns': <Object?>[],
            'public': <Object?>[],
            'allows': <Object?>[],
            'extra/~': true,
          },
        ],
      });
      expect(result.status, 'invalid_policy');
      expect(result.diagnostics.single.code, 'POLICY_SCHEMA_INVALID');
      expect(result.diagnostics.single.rulePointer, '/nodes/0/extra~1~0');
    },
  );
  test(
    'normalizes the whole plan before evaluating ownership overlaps',
    () async {
      final result = await loadPolicy({
        'version': 1,
        'projects': <Object?>[],
        'scope': ['./'],
        'exclude': <Object?>[],
        'nodes': [
          {
            'id': 'a',
            'responsibility': 'A',
            'owns': ['src/'],
            'public': <Object?>[],
            'allows': <Object?>[],
          },
          {
            'id': 'b',
            'responsibility': 'B',
            'owns': ['src/'],
            'public': <Object?>[],
            'allows': <Object?>[],
          },
          {
            'id': 'c',
            'responsibility': 'C',
            'owns': ['../escape'],
            'public': <Object?>[],
            'allows': <Object?>[],
          },
        ],
      });
      expect(result.status, 'invalid_policy');
      expect(result.diagnostics.single.code, 'POLICY_PATH_INVALID');
      expect(result.diagnostics.single.rulePointer, '/nodes/2/owns/0');
    },
  );
  test('normalized path sets are ordered by Unicode code point', () async {
    final result = await loadPolicy({
      'version': 1,
      'projects': <Object?>[],
      'scope': ['src/'],
      'exclude': <Object?>[],
      'nodes': [
        {
          'id': 'app',
          'responsibility': 'App',
          'owns': ['src/'],
          'public': ['src/😀', 'src/\ue000'],
          'allows': <Object?>[],
        },
      ],
    });
    expect(
      ((result.plan ?? fail('Expected a loaded Plan.')).node('app') ??
          fail('Expected a declared node.'))['public'],
      ['src/\ue000', 'src/😀'],
    );
  });
  test('malformed bytes retain their real hash and return invalid_policy', () async {
    final root = await Directory.systemTemp.createTemp('archway-bad-policy-');
    addTearDown(() => root.delete(recursive: true));
    await File('${root.path}/architecture.yaml').writeAsString('[');
    final result = await loadPlan(RepositorySelection(root.path));
    expect(result.status, 'invalid_policy');
    expect(result.plan, isNull);
    expect(
      result.policyHash,
      'sha256:245843abef9e72e7efac30138a994bf6301e7e1d7d7042a33d42e863d2638811',
    );
    expect(result.diagnostics.single.code, 'POLICY_PARSE_ERROR');
  });

  test('missing policy is a read error with no invented hash', () async {
    final root = await Directory.systemTemp.createTemp(
      'archway-missing-policy-',
    );
    addTearDown(() => root.delete(recursive: true));
    final result = await loadPlan(RepositorySelection(root.path));
    expect(result.status, 'error');
    expect(result.policyHash, isNull);
    expect(result.diagnostics.single.code, 'POLICY_READ_FAILED');
  });

  test(
    'empty policy still requires the closed typed versioned root shape',
    () async {
      final root = await Directory.systemTemp.createTemp('archway-shape-');
      addTearDown(() => root.delete(recursive: true));
      await File('${root.path}/architecture.yaml')
          .writeAsString('projects: []\nscope: []\nexclude: []\nnodes: []\n');
      final result = await loadPlan(RepositorySelection(root.path));
      expect(result.status, 'invalid_policy');
      expect(result.diagnostics.single.code, 'POLICY_SCHEMA_INVALID');
      expect(result.diagnostics.single.rulePointer, '/version');
    },
  );

  test(
    'scope-only empty plan validates without inspecting future source files',
    () async {
      final root = await Directory.systemTemp.createTemp('archway-not-yet-');
      addTearDown(() => root.delete(recursive: true));
      await File('${root.path}/architecture.yaml').writeAsString(
        'version: 1\nprojects: []\nscope: [src/]\nexclude: []\nnodes: []\n',
      );
      final result = await loadPlan(RepositorySelection(root.path));
      expect(
        result.status,
        'ok',
        reason: result.diagnostics
            .map((d) => '${d.code}:${d.message}:${d.rulePointer}')
            .join(';'),
      );
      expect((result.plan ?? fail('Expected a loaded Plan.')).nodeCount, 0);
      expect(result.diagnostics.single.code, 'EMPTY_PLAN');
    },
  );
}

Future<PlanLoad> loadPolicy(Map<String, Object?> policy) async {
  final root = await Directory.systemTemp.createTemp('archway-policy-');
  addTearDown(() => root.delete(recursive: true));
  await File('${root.path}/architecture.yaml')
      .writeAsString(jsonEncode(policy));
  return loadPlan(RepositorySelection(root.path));
}

class _ControlledReadFile implements File {
  @override
  final String path;
  final Future<Uint8List> Function() read;

  _ControlledReadFile(this.path, this.read);

  @override
  Future<Uint8List> readAsBytes() => read();

  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// Observe requests, not harmless client construction, without opening a socket.
class _RecordingHttpClient implements HttpClient {
  _RecordingHttpClient(this.requests);

  final List<Uri> requests;

  @override
  Future<HttpClientRequest> getUrl(Uri url) => openUrl('GET', url);

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) {
    requests.add(url);
    return Future.error(StateError('Unexpected contract request: $url'));
  }

  @override
  // This networkless recorder owns no connection or socket to release.
  // ignore: no-empty-block
  void close({bool force = false}) {}

  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
