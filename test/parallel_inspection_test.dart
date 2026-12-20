import 'dart:async';
import 'dart:io';

import 'package:archway/src/adapters/dart/dart_adapter.dart';
import 'package:archway/src/core/plan/policy_definition.dart';
import 'package:archway/src/inspection/inspection.dart';
import 'package:test/test.dart';

import 'support/dart_fixture.dart';

void main() {
  test(
    'overlapping discovery preserves local evidence and incomplete coverage',
    () async {
      final root = await dartFixture(
        main: "import '../core/private.dart';\nimport 'missing.dart';",
      );
      await File('${root.path}/analysis_options.yaml').writeAsString('{}');
      final selection = RepositorySelection(root.path);
      final sequential = await Inspection(adapter: dartAdapterBinding)
          .check(selection);
      final concurrent = await Zone.root.run(
        () => Inspection(adapter: dartAdapterBinding).check(selection),
      );
      expect(sequential.status, 'incomplete');
      expect(sequential.payload['violations'], isNotEmpty);
      expect(concurrent.status, sequential.status);
      expect(concurrent.payload, sequential.payload);
    },
  );
}
