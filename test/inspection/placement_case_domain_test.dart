import 'package:archway/src/inspection/placement.dart';
import 'package:archway/src/inspection/project_evidence.dart';
import 'package:archway/src/plan/policy_definition.dart';
import 'package:test/test.dart';
import 'package:unorm_dart/unorm_dart.dart' as unicode;

void main() {
  final context = _placementContext();
  late Map<String, Set<String>> inverseClasses;

  setUpAll(() {
    inverseClasses = _runtimeInverseClasses();
  });

  test('folded endpoints cover every runtime scalar inverse and require each original', () {
    // The runtime supplies the expected classes. Do not repeat the production
    // exception table here: a changed SDK mapping must change this test's oracle.
    expect(inverseClasses, isNotEmpty);
    for (final entry in inverseClasses.entries) {
      _expectExactCoverage(context, entry.key, entry.value);
    }
  });

  test(
    'folded endpoints omit NFC-invalid lowercase originals before coverage',
    () {
      const folded = 'j\u030c';
      final originals = {
        for (final original in inverseClasses['j']!)
          if (unicode.nfc('$original\u030c') == '$original\u030c')
            '$original\u030c',
      };
      expect(originals, {'J\u030c'});
      expect(unicode.nfc(folded), '\u01f0');
      _expectExactCoverage(context, folded, originals);
    },
  );

  test('folded endpoints retain both NFC originals before a combining dot', () {
    const folded = 'i\u0307';
    final originals = {
      for (final original in inverseClasses['i']!)
        if (unicode.nfc('$original\u0307') == '$original\u0307')
          '$original\u0307',
    };
    expect(originals, {'i\u0307', '\u0130\u0307'});
    expect(unicode.nfc('I\u0307'), '\u0130');
    _expectExactCoverage(context, folded, originals);
  });

  test('folded endpoints keep adjoining normalization blocks independent', () {
    const folded = 'j\u030ci\u0307';
    final originals = {
      for (final first in inverseClasses['j']!)
        for (final second in inverseClasses['i']!)
          if (unicode.nfc('$first\u030c$second\u0307') ==
              '$first\u030c$second\u0307')
            '$first\u030c$second\u0307',
    };
    expect(originals, {'J\u030ci\u0307', 'J\u030c\u0130\u0307'});
    _expectExactCoverage(context, folded, originals);
  });
}

// Scan only in tests. Keeping nontrivial inverse classes makes the behavioral
// checks small while detecting a new inverse anywhere in the scalar space.
Map<String, Set<String>> _runtimeInverseClasses() {
  final result = <String, Set<String>>{};
  for (var scalar = 0; scalar <= 0x10ffff; scalar++) {
    if (scalar >= 0xd800 && scalar <= 0xdfff) continue;
    final original = String.fromCharCode(scalar);
    final folded = original.toLowerCase();
    if (folded == original || unicode.nfc(original) != original) continue;
    expect(
      folded.runes,
      hasLength(1),
      reason:
          'SDK lowercase expansion requires a coverage update: '
          '${_codePoints(original)} -> ${_codePoints(folded)}',
    );
    result
        .putIfAbsent(folded, () => {if (unicode.nfc(folded) == folded) folded})
        .add(original);
  }
  return result;
}

typedef _PlacementContext = ({
  FilePlacementQuery query,
  FilePlacementRule selected,
});

_PlacementContext _placementContext() {
  final project = PlanProject('p', 'dart', ['./'], 0);
  final binding = PackageDependencyBinding('./', '/bindings/0', {});
  final owner = PlanNode('a', 'A', ['lib/'], [], [], [], 0);
  final route = StructuralRoute('/routes/files', 'gap/', 'parent');
  final selected = FilePlacementRule(
    '/placements/0/a',
    owner,
    route,
    'lib/',
    null,
  );
  final group = FilePlacementGroup('/placements/0', binding, [selected]);
  final profile = PackageDiscoveryProfile(
    '/profiles/p',
    project,
    [binding],
    ['./'],
    [],
    {'lib/': '/roots/0'},
    membership: PackageMembershipSelection(
      '/membership',
      sourceRoots: ['lib/'],
      placements: [group],
    ),
  );
  final placements = joinFilePlacements([
    profile,
  ], PackageMembershipEvidence([], []));
  return (
    query: FilePlacementQuery(group, placements.declarations),
    selected: selected,
  );
}

void _expectExactCoverage(
  _PlacementContext context,
  String folded,
  Set<String> originals,
) {
  final endpoint = 'lib/gap/$folded.dart';
  final paths = {for (final original in originals) 'lib/gap/$original.dart'};
  expect(
    context.query.foldedEndpointCovered(
      context.selected,
      'lib/',
      'lib/gap/',
      endpoint,
      paths,
    ),
    isTrue,
    reason:
        'All admitted originals are covered for ${_codePoints(folded)}: '
        '${originals.map(_codePoints).join(', ')}',
  );
  for (final missing in paths) {
    expect(
      context.query.foldedEndpointCovered(
        context.selected,
        'lib/',
        'lib/gap/',
        endpoint,
        paths.where((path) => path != missing),
      ),
      isFalse,
      reason:
          'An original remains uncovered for ${_codePoints(folded)}: '
          '${_codePoints(missing)}',
    );
  }
}

String _codePoints(String value) => value.runes
    .map(
      (scalar) => 'U+${scalar.toRadixString(16).toUpperCase().padLeft(4, '0')}',
    )
    .join(' ');
