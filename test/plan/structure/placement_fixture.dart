import 'package:archway/src/plan/project_format.dart';

import 'dart:convert';
import 'dart:io';

import 'package:archway/src/plan/policy_definition.dart';
import 'package:archway/src/plan/policy_loader.dart';
import 'package:test/test.dart';

typedef PolicyFields = Map<String, Object?>;

const _placementPointer =
    '/structure/discovery/workspace/membership/placements/0';
const firstRowPointer = '$_placementPointer/rows/0';
const secondRowPointer = '$_placementPointer/rows/1';
const firstLeafExceptionPointer = '$_placementPointer/leaf_exceptions/0';

Future<PlacementFixture> createPlacementFixture(int version) async {
  final root = await Directory.systemTemp.createTemp('archway-placement-plan-');
  addTearDown(() => root.delete(recursive: true));
  return PlacementFixture(root, version);
}

final class PlacementFixture {
  PlacementFixture(this.root, this._version);

  final Directory root;
  final int _version;
  final coordinateFormat = <String, Object?>{
    'format': {
      'first': ['a-z'],
      'rest': ['a-z', '0-9'],
      'segments': {
        'separator': '_',
        'first': ['a-z'],
        'rest': ['a-z', '0-9'],
      },
    },
    'forbidden': ['reserved'],
  };
  final shapes = <String, PolicyFields>{
    'full': {
      'required': ['area'],
      'optional': ['slot'],
      'absent': <String>[],
    },
    'entry': {
      'required': <String>[],
      'optional': <String>[],
      'absent': ['area', 'slot'],
    },
  };
  late final route = <String, Object?>{
    'template': 'src/{area}/{slot}/',
    'match': 'parent',
    'coordinates': {'area': coordinateFormat, 'slot': coordinateFormat},
    'shapes': shapes,
    'allowed_tuples': [
      {'area': 'a_b'},
      {'area': 'a_b', 'slot': 'core'},
      <String, String>{},
    ],
  };
  late final routes = <String, PolicyFields>{'area': route};
  final rows = <PolicyFields>[
    {
      'occupied': true,
      'owner': 'app',
      'route': 'area',
      'shape': 'full',
      'coordinates': {'area': 'a_b'},
    },
  ];
  PolicyFields get row => rows.first;
  late final placement = <String, Object?>{'root': 'pkg/', 'rows': rows};
  late final placements = <PolicyFields>[placement];
  final bindings = ['pkg/'];
  late final profile = <String, Object?>{
    'project': 'app',
    'bindings': bindings,
    'scope': ['./'],
    'exclude': <String>[],
    'source_roots': ['src/'],
    'name_format': {
      'first': ['a-z'],
      'rest': ['a-z', '_'],
    },
    'membership': {'placements': placements},
  };
  late final discovery = <String, PolicyFields>{'workspace': profile};
  final ownerRoutes = ['area'];
  late final nodes = <PolicyFields>[
    {
      'id': 'app',
      'responsibility': 'App',
      'owns': ['pkg/'],
      'allows': <String>[],
      'public': <String>[],
      'routes': ownerRoutes,
      'contracts': ['missing-proof.md'],
    },
  ];
  final packages = <Map<String, String>>[
    {'project': 'app', 'root': 'pkg/'},
  ];

  RepositorySelection get selection => RepositorySelection(root.path);

  Future<void> writePolicy() async {
    final policy = <String, Object?>{
      'version': _version,
      'projects': [
        {
          'id': 'app',
          'adapter': 'dart',
          'package_roots': ['./'],
        },
      ],
      'scope': ['./'],
      'exclude': <String>[],
      'nodes': nodes,
      if (_version == 2) 'subsystems': <Object?>[],
      'external_dependencies': {'packages': packages},
      'structure': {'routes': routes, 'discovery': discovery},
    };
    await File('${root.path}/architecture.yaml')
        .writeAsString(jsonEncode(policy));
  }

  Future<PlanLoad> admit({required ProjectFormat format}) async {
    await writePolicy();
    final attempts = <String>[];
    final native = NativeFileFactory();
    final loaded = await IOOverrides.runZoned(
      () => loadPlan(selection, format: format),
      createFile: (path) => path.endsWith('/missing-proof.md')
          ? _ContractProbeFile(() => attempts.add(path))
          : native.createFile(path),
    );
    if (loaded.status == 'invalid_policy') expect(attempts, isEmpty);
    return loaded;
  }
}

Future<PlacementFixture> createLeafRouteFixture(int version) async {
  final fixture = await createPlacementFixture(version);
  fixture.route
    ..remove('allowed_tuples')
    ..['leaf'] = 'slot';
  fixture.row.remove('occupied');
  return fixture;
}

Future<PlacementFixture> createSharedClaimFixture(int version) async {
  final fixture = await createLeafRouteFixture(version);
  fixture.nodes.single['owns'] = ['pkg/one/'];
  fixture.nodes.add({
    'id': 'peer',
    'responsibility': 'Peer',
    'owns': ['pkg/two/'],
    'allows': <String>[],
    'public': <String>[],
    'routes': ['area'],
  });
  fixture.rows
    ..[0] = rowWithLeaf(fixture.row, 'core')
    ..add({...rowWithLeaf(fixture.row, 'peer'), 'owner': 'peer'});
  return fixture;
}

PolicyFields rowWithLeaf(PolicyFields row, String slot) => {
  ...row,
  'coordinates': {'area': 'a_b', 'slot': slot},
};

final class NativeFileFactory extends IOOverrides {}

final class _ContractProbeFile implements File {
  final void Function() _probe;
  _ContractProbeFile(this._probe);

  @override
  Future<bool> exists() async {
    _probe();
    return false;
  }

  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
