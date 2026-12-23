// Typed binding composition requires its direct owning import beside native/test boundaries.
// ignore_for_file: number-of-imports

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:archway/src/adapters/dart/dart_adapter.dart';
import 'package:archway/src/core/plan/policy_definition.dart';
import 'package:archway/src/core/plan/project_format.dart';
import 'package:archway/src/core/assessment/project_evidence.dart';
import 'package:archway/src/inspection/inspection.dart';
import 'package:archway/src/inspection/inspection_adapter_binding.dart';
import 'package:archway/src/observations/observations.dart'
    show canIsolateObservations;
import 'package:test/test.dart';

import 'support/dart_fixture.dart';

// Keep guard variants, root-zone effect callbacks and exact ordered traces
// together so empty-first and later-capable counterexamples stay explicit.
// Measured 147 source lines, volume 5457.691, nesting 5, complexity 14,
// and maintainability 0.422 reflect the complete guard/trace fixture.
// ignore: source-lines-of-code, halstead-volume, maximum-nesting-level, cyclomatic-complexity, maintainability-index
void main() {
  for (final local in [false, true]) {
    for (final capableFirst in [false, true]) {
      test(
        'empty first overall binding controls preparation local=$local capable=$capableFirst',
        () async {
          if (!local && !Zone.root.run(() => canIsolateObservations)) {
            markTestSkipped(
              'Requires detached observations on a multicore host.',
            );
            return;
          }
          final temporary = await Directory.systemTemp.createTemp(
            'archway-mixed-overlap-',
          );
          final root = await temporary.resolveSymbolicLinks();
          addTearDown(() => temporary.delete(recursive: true));
          await File('$root/architecture.yaml').writeAsString(
            jsonEncode({
              'version': 4,
              'subsystems': <Object?>[],
              'scope': <String>[],
              'exclude': <String>[],
              'nodes': <Object?>[],
              'projects': [
                {
                  'id': 'b',
                  'adapter': 'dart',
                  'package_roots': ['./'],
                },
                {
                  'id': 'a',
                  'adapter': 'fixture',
                  'package_roots': ['./'],
                },
              ],
            }),
          );
          final alternate = ProjectFormat(
            specifierComparison: SpecifierComparison.uriHead,
            adapterId: 'fixture',
            adapterLabel: 'Fixture',
            sourceExtensions: {'.unit'},
            mainManifestBasename: 'unit.meta',
            declarationSections: {'imports': true},
            nativeNames: dartAdapterBinding.format.nativeNames,
            packageNamespace: 'unit',
            additionalUseNamespaces: {'sys'},
          );
          final events = <String>[];
          final views = <List<String>>[];
          final readiness = <bool>[];
          var preparationSettled = false;
          final bindings = InspectionBindings([
            for (final format in [dartAdapterBinding.format, alternate])
              InspectionAdapterBinding(
                format: format,
                adapterVersion: 'overlap-fixture',
                repeatedEvidenceCode: 'FIXTURE_REPEAT',
                contextDescriptorRecovery:
                    'Repair the fixture context descriptor, then rerun check.',
                contextMembershipRecovery:
                    'Repair the fixture context membership, then rerun check.',
                canPrepareBeforeTraversal:
                    format.adapterId == 'dart' || capableFirst,
                open: (runtime, selectedMainRoot) {
                  events.add('open:${format.adapterId}');
                  return InspectionAdapter(
                    preparation: (
                      start: (path, project) async {
                        events.add('prepare:${project.id}');
                        await Future<void>.value();
                        preparationSettled = true;
                        events.add('settled:${project.id}');
                      },
                      discard: () async {
                        events.add('discard:${format.adapterId}');
                        return null;
                      },
                    ),
                    admit: (request) async {
                      events.add('admit:${request.project.id}');
                      views.add(List.unmodifiable(request.expectedFiles));
                      readiness.add(preparationSettled);
                      return ProjectSession(
                        ProjectEvidence(
                          request,
                          [],
                          [],
                          [],
                          discoveryComplete: true,
                        ),
                        acquire: () async =>
                            events.add('acquire:${request.project.id}'),
                        retire: () async =>
                            events.add('retire:${request.project.id}'),
                      );
                    },
                  );
                },
              ),
          ]);
          final inspection = Inspection(bindings: bindings);
          final report = local
              ? await inspection.check(RepositorySelection(root))
              : await Zone.root.run(
                  () => inspection.check(RepositorySelection(root)),
                );
          expect(report.status, 'ok');
          expect(views, [<String>[], <String>[]]);
          expect(
            readiness,
            !local && capableFirst ? [true, true] : [false, false],
          );
          expect(events, [
            'open:fixture',
            if (!local && capableFirst) ...['prepare:a', 'settled:a'],
            'admit:a',
            'open:dart',
            'admit:b',
            'acquire:a',
            'acquire:b',
            if (!local && capableFirst) 'discard:fixture',
            'retire:a',
            'retire:b',
          ]);
        },
      );
    }
  }
  test(
    'overlapping discovery preserves local evidence and incomplete coverage',
    () async {
      final root = await dartFixture(
        main: "import '../core/private.dart';\nimport 'missing.dart';",
      );
      await File('${root.path}/analysis_options.yaml').writeAsString('{}');
      final selection = RepositorySelection(root.path);
      final sequential = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(selection);
      final concurrent = await Zone.root.run(
        () =>
            Inspection(bindings: InspectionBindings([dartAdapterBinding]))
                .check(selection),
      );
      expect(sequential.status, 'incomplete');
      expect(sequential.payload['violations'], isNotEmpty);
      expect(concurrent.status, sequential.status);
      expect(concurrent.payload, sequential.payload);
    },
  );
}
