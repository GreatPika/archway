import 'package:archway/src/core/assessment/membership.dart';
import 'package:archway/src/core/assessment/placement.dart';
import 'package:archway/src/core/plan/policy_definition.dart';
import 'package:archway/src/core/plan/project_format.dart';
import 'package:archway/src/adapters/dart/project_format.dart';
import 'package:archway/src/core/plan/repository_path.dart';
import 'package:test/test.dart';
import 'package:unorm_dart/unorm_dart.dart' as unicode;

// Original-name admission, portable rendering and original-case coverage are
// one finite placement proof. Keep its public-boundary controls with the
// existing runtime inverse cases rather than splitting fixture transactions.
// ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code, maintainability-index
void main() {
  final context = _placementContext(format: dartProjectFormat);
  late Map<String, Set<String>> inverseClasses;

  setUpAll(() {
    inverseClasses = _runtimeInverseClasses();
  });

  test('scoped placement binds both components across repeated names', () {
    final alphabet = _scopedAlphabet();
    final placement = _placementContext(
      format: _placementFormat(alphabet),
      template: 'pre{package.name}/copy/{package.name}post',
    );
    const path = 'lib/pre@org/my-lib/copy/@org/my-libpost/file.dart';
    final pending = _pending(placement, alphabet);
    expect(pending.possible(path, null).single.name, '@org/my-lib');
    expect(
      placement.query.possible(const Ownership(path, 'owned', 'a'), 'lib/'),
      [placement.selected],
    );
    for (final other in ['@alt/my-lib', '@org/lib', 'my-lib']) {
      final conflict = path.replaceFirst('copy/@org/my-lib', 'copy/$other');
      expect(pending.possible(conflict, null), isEmpty);
    }
  });

  test('folded paths distinguish a literal suffix from a scope', () {
    final alphabet = _scopedAlphabet();
    final format = _placementFormat(alphabet);
    final index = PendingFilePlacementIndex(format);
    final plain = _placementContext(
      format: format,
      template: 'pre{package.name}@Org/leaf',
    );
    final scoped = _placementContext(
      format: format,
      template: 'preUI{package.name}',
    );
    index.add(plain.declarations.single);
    index.add(scoped.declarations.single);
    final predicate = ForbiddenPathPredicate(
      exact: 'lib/preui@org/leaf/file.dart',
    );
    final matches = index.possible('lib/', predicate, lowercase: true);
    expect(matches.map((match) => match.row).toSet(), {
      plain.selected,
      scoped.selected,
    });
  });

  test('partial scope constrains the same package in a special path', () {
    final alphabet = _scopedAlphabet();
    final context = _placementContext(
      format: _placementFormat(alphabet),
      template: '{package.name}',
      special: 'pre{package.name}.dart',
    );
    final index = _pending(context, alphabet);
    const path = 'lib/@org/ui/pre@org/ui.dart';
    final target = ForbiddenPathPredicate(exact: path);
    expect(
      index.possible('lib/@org/', null, name: '@org/ui').single.address,
      path,
    );
    expect(index.possible('lib/@alt/', null, name: '@org/ui'), isEmpty);
    expect(
      index.possible('lib/@org/', ForbiddenPathPredicate(filenamePrefix: 'ui')),
      isNotEmpty,
    );
    expect(
      index
          .possible('lib/', target, lowercase: true)
          .map((p) => p.address.toLowerCase())
          .toSet(),
      {path},
    );
    expect(
      index
          .possible('lib/@Org/', target, lowercase: true)
          .map((p) => p.address)
          .toSet(),
      {'lib/@Org/uI/pre@Org/uI.dart', 'lib/@Org/ui/pre@Org/ui.dart'},
    );
    expect(
      index.possible(
        'lib/',
        ForbiddenPathPredicate(exact: 'lib/@org/ui/pre@bad/ui.dart'),
        lowercase: true,
      ),
      isEmpty,
    );
    expect(
      index.possible(
        'lib/',
        ForbiddenPathPredicate(prefix: 'lib/', immediatePrefix: '@org-'),
      ),
      isNotEmpty,
    );
  });

  test('alternate alphabet rules out excluded exact original names', () {
    // This fixture admits only b/B starters and continuations. The lexical
    // endpoint requires a, so unavailable native evidence cannot make it real.
    final alphabet = NativeNameAlphabet(
      starters: ['b', 'B'],
      continuations: ['b', 'B'],
    );
    final named = _placementContext(
      template: '{package.name}',
      format: _placementFormat(alphabet),
    );
    final pending = PendingFilePlacementIndex(_placementFormat(alphabet));
    for (final declaration in named.declarations) {
      pending.add(declaration);
    }
    expect(
      pending.possible(
        'lib/',
        ForbiddenPathPredicate(exact: 'lib/a/file.dart'),
      ),
      isEmpty,
    );
  });

  test(
    'alternate original witnesses preserve portable stems and case coverage',
    () {
      final alphabet = NativeNameAlphabet(
        starters: ['n', 'N'],
        continuations: ['n', 'N'],
      );
      final reserved = _placementContext(
        template: './',
        special: 'CO{package.name}.dart',
        format: _placementFormat(alphabet),
      );
      final pending = _pending(reserved, alphabet);
      final free = pending
          .possible('lib/', ForbiddenPathPredicate(filenamePrefix: 'CON'))
          .toList();
      expect(free, isNotEmpty);
      for (final possibility in free) {
        // The fixture admits n/N only. A witness may extend CON, but may not
        // invent a native name, use Dart's a/_ padding or claim physical evidence.
        expect(possibility.address, matches(r'^lib/CO[Nn]+\.dart$'));
        expect(possibility.name, isNull);
        expect(
          normalizeRepositoryPath(possibility.address, file: true),
          possibility.address,
        );
      }
      expect(
        pending.possible('lib/', ForbiddenPathPredicate(exact: 'lib/CON.dart')),
        isEmpty,
      );
      final m = NativeNameAlphabet(
        starters: ['m', 'M'],
        continuations: ['m', 'M'],
      );
      final device = _placementContext(
        template: './',
        special: 'CO{package.name}1.dart',
        format: _placementFormat(m),
      );
      expect(
        _pending(
          device,
          m,
        ).possible('lib/', ForbiddenPathPredicate(exact: 'lib/COM1.dart')),
        isEmpty,
      );

      final j = NativeNameAlphabet(
        starters: ['j', 'J'],
        continuations: ['j', 'J'],
      );
      final nfc = _placementContext(
        template: '{package.name}\u030c',
        format: _placementFormat(j),
      );
      final upper = _pending(nfc, j)
          .possible(
            'lib/',
            ForbiddenPathPredicate(exact: 'lib/j\u030c/file.dart'),
            lowercase: true,
          )
          .toList();
      expect(upper, hasLength(1));
      expect(upper.single.name, 'J');
      expect(upper.single.address, 'lib/J\u030c/');
      final lower = _pending(nfc, j)
          .possible(
            'lib/',
            ForbiddenPathPredicate(exact: 'lib/\u01f0/file.dart'),
            lowercase: true,
          )
          .toList();
      expect(lower, hasLength(1));
      expect(lower.single.name, 'j');
      expect(lower.single.address, 'lib/\u01f0/');

      final source = _placementContext(
        template: './',
        special: 'file.d{package.name}',
        format: _placementFormat(alphabet),
      );
      expect(_pending(source, alphabet).possible('lib/', null), isEmpty);
      final dartSource = _placementContext(
        template: './',
        special: 'file.d{package.name}',
        format: dartProjectFormat,
      );
      final candidates = _pending(
        dartSource,
        dartProjectFormat.nativeNames,
      ).possible('lib/', null).toList();
      expect(candidates, hasLength(1));
      expect(candidates.single.name, 'art');
      expect(candidates.single.address, 'lib/file.dart');

      final named = _placementContext(
        template: '{package.name}',
        format: _placementFormat(alphabet),
      );
      final families = _pending(named, alphabet)
          .possible(
            'lib/',
            ForbiddenPathPredicate(exact: 'lib/nnn/file.dart'),
            lowercase: true,
          )
          .toList();
      expect(families, hasLength(2));
      expect(families.map((family) => family.caseName?.last).toSet(), {
        'n',
        'N',
      });
      for (final family in families) {
        final last = family.caseName?.last;
        final originals = [
          for (final prefix in ['nn', 'nN', 'Nn', 'NN']) 'lib/$prefix$last/',
        ];
        expect(
          named.query.caseFamilyCovered(
            family,
            'lib/',
            '${family.address}file.dart',
            originals,
          ),
          isTrue,
        );
        expect(
          named.query.caseFamilyCovered(
            family,
            'lib/',
            '${family.address}file.dart',
            originals.take(3),
          ),
          isFalse,
        );
      }
    },
  );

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
  List<RenderedFilePlacement> declarations,
});

// One real group/profile join keeps declaration and query references from the
// same fixture; dividing construction would obscure that public-boundary setup.
// ignore: halstead-volume, source-lines-of-code
_PlacementContext _placementContext({
  required ProjectFormat format,
  String? template,
  String? special,
}) {
  final project = PlanProject('p', format, ['./'], 0);
  final binding = PackageDependencyBinding('./', '/bindings/0', {});
  final owner = PlanNode('a', 'A', ['lib/'], [], [], [], 0);
  final route = StructuralRoute(
    '/routes/files',
    'gap/',
    'parent',
    template: template == null ? null : StructuralPathTemplate.parse(template),
  );
  final selected = FilePlacementRule(
    '/placements/0/a',
    owner,
    route,
    'lib/',
    null,
    specialTemplate: special == null
        ? null
        : StructuralPathTemplate.parse(special),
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
    query: FilePlacementQuery(group, placements.declarations, format: format),
    selected: selected,
    declarations: placements.declarations,
  );
}

PendingFilePlacementIndex _pending(
  _PlacementContext context,
  NativeNameAlphabet alphabet,
) {
  final pending = PendingFilePlacementIndex(_placementFormat(alphabet));
  for (final declaration in context.declarations) {
    pending.add(declaration);
  }
  return pending;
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

ProjectFormat _placementFormat(NativeNameAlphabet alphabet) => ProjectFormat(
  specifierComparison: SpecifierComparison.uriHead,
  adapterId: 'fixture',
  adapterLabel: 'Fixture',
  sourceExtensions: {'.dart'},
  mainManifestBasename: 'fixture.meta',
  declarationSections: {'imports': true},
  nativeNames: alphabet,
  packageNamespace: 'unit',
  additionalUseNamespaces: const {},
);

NativeNameAlphabet _scopedAlphabet() {
  const letters = 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ';
  return NativeNameAlphabet(
    allowsScopes: true,
    starters: letters.split(''),
    continuations: '$letters-'.split(''),
  );
}
