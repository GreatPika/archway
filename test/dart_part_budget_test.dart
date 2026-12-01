// Real analyzer contexts, native path identities and budget observations share this witness.
// ignore_for_file: number-of-external-imports
import 'dart:io';

import 'package:analyzer/dart/analysis/analysis_context_collection.dart';
import 'package:analyzer/file_system/file_system.dart' as afs;
import 'package:analyzer/src/dart/analysis/driver_based_analysis_context.dart';
import 'package:archway/src/inspection/dart_parts.dart';
import 'package:archway/src/inspection/dart_resources.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import 'dart_inspection_test.dart' show dartFixture;
import 'support/dart_part_budget_fixture.dart';

// Keep opt-in candidate-count admission, direct-load deduplication, and cumulative allowance witnesses together.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index
void main() {
  for (final limit in [2, 3]) {
    test(
      limit == 2
          ? 'three authored candidates exceed limit two before source observation'
          : 'three authored candidates load exactly at limit three before reachable exhaustion',
      () async {
        final root = await dartFixture(
          main: "library budgeted; part '../core/member.dart';\n",
        );
        await File(p.join(root.path, 'lib', 'core', 'member.dart'))
            .writeAsString('part of budgeted; class Member {}');
        final authored = {
          p.join(root.path, 'lib', 'app', 'main.dart'),
          p.join(root.path, 'lib', 'core', 'private.dart'),
          p.join(root.path, 'lib', 'core', 'member.dart'),
        };
        final authoredUris = authored
            .map((path) => File(path).uri.toString())
            .toSet();
        final resources = DartResources('fixture');
        final preparation = resources.captureReadAttempts(
          () => AnalysisContextCollection(
            includedPaths: [root.path],
            resourceProvider: resources,
            sdkPath: File(Platform.resolvedExecutable).parent.parent.path,
          ),
        );
        final collection = preparation.value;
        final context =
            collection.contexts.single as DriverBasedAnalysisContext;
        final beforeKnown = context.driver.knownFiles
            .map((file) => file.path)
            .toSet();
        final beforeObservations = resources.observations.length;
        expect(preparation.paths.where(authored.contains), isEmpty);
        expect(beforeKnown.intersection(authored), isEmpty);
        expect(
          resources.observations.where(
            (item) =>
                item.kind == 'file' &&
                item.role == 'source' &&
                authoredUris.contains(item.observed),
          ),
          isEmpty,
        );

        final capture = resources.captureReadAttempts(
          () => DartParts(collection, resources, candidateLimitOverride: limit),
        );
        expect(
          capture.value.exhaustionCause,
          'Part-owner discovery candidate budget exhausted ($limit context-path candidates).',
        );
        if (limit == 2) {
          expect(capture.paths.where(authored.contains), isEmpty);
          final newlyKnown = context.driver.knownFiles
              .map((file) => file.path)
              .toSet()
              .difference(beforeKnown);
          expect(newlyKnown.intersection(authored), isEmpty);
          expect(
            resources.observations
                .skip(beforeObservations)
                .where(
                  (item) =>
                      item.kind == 'file' &&
                      item.role == 'source' &&
                      authoredUris.contains(item.observed),
                ),
            isEmpty,
          );
        } else {
          // These are authored identities, not a claim about the SDK closure size.
          expect(
            capture.paths
                .where(
                  (path) =>
                      p.isWithin(root.path, path) && path.endsWith('.dart'),
                )
                .toSet(),
            authored,
          );
        }
      },
    );
  }

  test(
    'analyzed candidates exhaust before seed preloads',
    () async {
      final root = await dartFixture();
      final mass = await Directory('${root.path}/lib/mass').create();
      for (var i = 0; i <= 100000; i++) {
        File('${mass.path}/c${i.toString().padLeft(6, '0')}.dart').createSync();
      }
      final resources = DartResources('fixture');
      final collection = AnalysisContextCollection(
        includedPaths: [root.path],
        resourceProvider: resources,
        sdkPath: File(Platform.resolvedExecutable).parent.parent.path,
      );
      final context = collection.contexts.single as DriverBasedAnalysisContext;
      final beforeKnown = context.driver.knownFiles.map((f) => f.path).toSet();
      final capture = resources.captureReadAttempts(
        () => DartParts(collection, resources),
      );
      final index = capture.value;
      final analyzedReads = capture.paths
          .where((path) => path.startsWith('${mass.path}/'))
          .toSet();
      final analyzedKnown = context.driver.knownFiles
          .map((f) => f.path)
          .where(
            (path) =>
                path.startsWith('${mass.path}/') && !beforeKnown.contains(path),
          )
          .toSet();
      expect(analyzedReads.length, 0);
      expect(analyzedKnown.length, lessThanOrEqualTo(100000));
      expect(
        index.exhaustionCause,
        'Part-owner discovery candidate budget exhausted (100000 context-path candidates).',
      );
    },
    skip: Platform.environment['ARCHWAY_PART_BUDGET'] == '1'
        ? false
        : 'opt-in 100001-file boundary case',
    timeout: const Timeout(Duration(minutes: 3)),
  );

  test(
    'selected unreferenced package candidates stop before direct load beyond the allowance',
    () async {
      final root = await dartFixture();
      final external = await createExternalBudgetPackage(100001);
      addTearDown(() => external.delete(recursive: true));
      final lib = Directory('${external.path}/lib');
      await selectBudgetPackage(root, external);
      final resources = DartResources('fixture');
      final collection = AnalysisContextCollection(
        includedPaths: [root.path],
        resourceProvider: resources,
        sdkPath: File(Platform.resolvedExecutable).parent.parent.path,
      );
      final context = collection.contexts.single as DriverBasedAnalysisContext;
      final beforeKnown = context.driver.knownFiles.map((f) => f.path).toSet();
      final capture = resources.captureReadAttempts(
        () => DartParts(collection, resources),
      );
      final index = capture.value;
      final packageReads = capture.paths
          .where((path) => path.startsWith('${lib.path}/'))
          .toSet();
      final packageKnown = context.driver.knownFiles
          .map((f) => f.path)
          .where(
            (path) =>
                path.startsWith('${lib.path}/') && !beforeKnown.contains(path),
          )
          .toSet();
      expect(packageReads.length, lessThanOrEqualTo(100000));
      expect(packageKnown.length, lessThanOrEqualTo(100000));
      expect(index.exhaustionCause, contains('candidate budget exhausted'));
      expect(index.hasUniqueOwner('${lib.path}/c100000.dart'), false);
    },
    skip: Platform.environment['ARCHWAY_PART_BUDGET'] == '1'
        ? false
        : 'opt-in 100001-file boundary case',
    timeout: const Timeout(Duration(minutes: 3)),
  );

  test(
    'all 100000 inventory seeds load before later reachable work',
    () async {
      final root = await dartFixture();
      final mass = await Directory('${root.path}/lib/mass').create();
      for (var i = 0; i < 99998; i++) {
        File('${mass.path}/c${i.toString().padLeft(6, '0')}.dart').createSync();
      }
      final resources = DartResources('fixture');
      final collection = AnalysisContextCollection(
        includedPaths: [root.path],
        resourceProvider: resources,
        sdkPath: File(Platform.resolvedExecutable).parent.parent.path,
      );
      final capture = resources.captureReadAttempts(
        () => DartParts(collection, resources),
      );
      final index = capture.value;
      expect(
        capture.paths
            .where((path) => path.startsWith('${mass.path}/'))
            .toSet()
            .length,
        99998,
      );
      expect(index.exhaustionCause, contains('candidate budget exhausted'));
    },
    skip: Platform.environment['ARCHWAY_PART_BUDGET'] == '1'
        ? false
        : 'opt-in 100000-file boundary case',
    timeout: const Timeout(Duration(minutes: 3)),
  );

  test(
    'overlapping analyzed and package paths keep a compatible named owner',
    () async {
      final root = await dartFixture(
        main: "library budgeted; part '../core/member.dart';\n",
      );
      await File('${root.path}/lib/core/member.dart')
          .writeAsString('part of budgeted; class Member {}');
      final mass = await Directory('${root.path}/lib/mass').create();
      for (var i = 0; i < 50001; i++) {
        File('${mass.path}/c${i.toString().padLeft(6, '0')}.dart').createSync();
      }
      final resources = DartResources('fixture');
      final collection = AnalysisContextCollection(
        includedPaths: [root.path],
        resourceProvider: resources,
        sdkPath: File(Platform.resolvedExecutable).parent.parent.path,
      );
      final capture = resources.captureReadAttempts(
        () => DartParts(collection, resources),
      );
      final index = capture.value;
      expect(index.exhaustionCause, isNull);
      expect(
        capture.paths
            .where((path) => path.startsWith('${mass.path}/'))
            .toSet()
            .length,
        50001,
      );
      expect(index.hasUniqueOwner('${root.path}/lib/core/member.dart'), true);
    },
    skip: Platform.environment['ARCHWAY_PART_BUDGET'] == '1'
        ? false
        : 'opt-in 50001-file overlap case',
    timeout: const Timeout(Duration(minutes: 3)),
  );

  test(
    'distinct contexts spend one cumulative allowance and stop later contexts',
    () async {
      final roots = <Directory>[];
      for (var i = 0; i < 3; i++) {
        roots.add(await dartFixture());
      }
      final external = await createExternalBudgetPackage(50000);
      addTearDown(() => external.delete(recursive: true));
      for (final root in roots) {
        await selectBudgetPackage(root, external);
      }
      final resources = DartResources('fixture');
      final collection = AnalysisContextCollection(
        includedPaths: roots.map((root) => root.path).toList(),
        resourceProvider: resources,
        sdkPath: File(Platform.resolvedExecutable).parent.parent.path,
      );
      final missingFolder = resources.getFolder(
        '${roots.first.path}/missing-budget-folder',
      );
      expect(
        () => missingFolder.getChildren(),
        throwsA(isA<afs.FileSystemException>()),
      );
      final recordedFailure = resources.failures.single;
      final contexts = collection.contexts
          .cast<DriverBasedAnalysisContext>()
          .toList();
      expect(contexts, hasLength(3));
      final lastContext = contexts.last;
      final beforeLastKnown = lastContext.driver.knownFiles
          .map((f) => f.path)
          .toSet();
      final capture = resources.captureReadAttempts(
        () => DartParts(collection, resources),
      );
      final index = capture.value;
      expect(index.exhaustionCause, contains('candidate budget exhausted'));
      expect(resources.failures, contains(recordedFailure));
      final lastReads = capture.paths.where(
        (path) => path.startsWith('${roots.last.path}/'),
      );
      expect(lastReads, isEmpty);
      final lastKnown = lastContext.driver.knownFiles
          .map((f) => f.path)
          .toSet();
      expect(lastKnown.difference(beforeLastKnown), isEmpty);
    },
    skip: Platform.environment['ARCHWAY_PART_BUDGET'] == '1'
        ? false
        : 'opt-in multi-context boundary case',
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
