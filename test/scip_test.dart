import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archway/src/adapters/scip/scip.dart';
import 'package:archway/src/adapters/scip/scip.g.dart';
import 'package:archway/src/core/assessment/project_evidence.dart';
import 'package:test/test.dart';

const _root = 'file:///private/tmp/archway-scip-lab/ts';
const _file = 'ui/main.ts';
const _target = 'core/value.ts';
final _cell = SourceCell(_file, 'demo');
final _sources = {
  for (final entry in {
    _file: 'import {run} from "../core/value"; run();\n',
    _target: 'export function run(){}\n',
  }.entries)
    entry.key: (
      file: entry.key,
      uri: '$_root/${entry.key}',
      bytes: utf8.encode(entry.value),
    ),
};

Site _site(
  int start,
  int end, {
  DirectTarget? resolved,
  String specifier = 'x',
}) => (
  range: (start: start, end: end),
  specifier: specifier,
  relation: DependencyRelation('import', participatesInGraph: true),
  typeOnly: false,
  resolved: resolved,
  indexedTarget: null,
  allowCandidate: true,
);

ScipIndex _decode(
  Uint8List bytes, {
  Map<String, ScipSource>? sources,
  Iterable<SourceCell>? cells,
  ({int records, int bytes}) limits = (records: 100, bytes: 4096),
}) => ScipIndex.decode(
  bytes,
  root: _root,
  sources: sources ?? _sources,
  cells: cells ?? [_cell, SourceCell(_target, 'demo')],
  maxRecords: limits.records,
  maxBytes: limits.bytes,
);

Occurrence _definition(String symbol) =>
    Occurrence(symbol: symbol, symbolRoles: 1, range: [0, 0, 0]);

Uint8List _index(
  List<Occurrence> uses, {
  int encoding = 1,
  String path = _file,
  List<Occurrence>? definitions,
}) => Index(
  metadata: Metadata(projectRoot: _root),
  documents: [
    Document(relativePath: path, positionEncoding: encoding, occurrences: uses),
    Document(
      relativePath: _target,
      occurrences: definitions ?? [_definition('module/')],
    ),
  ],
).writeToBuffer();

// Unmodified scip-typescript 0.6.2 output for the two files above.
final _stock = File('test/fixtures/scip/index.scip').readAsBytesSync();
final _unicode = {
  ..._sources,
  _file: (
    file: _file,
    uri: '$_root/$_file',
    bytes: utf8.encode('a\r\n😀"x""x"'),
  ),
};

void _stockFact() {
  test(
    'stock module yields exact physical fact and original literal extent',
    () {
      final index = _decode(_stock);
      final result = index.join(_cell, [
        _site(18, 33, specifier: '../core/value'),
      ]);
      expect(result.coverage, WorkCoverage.complete);
      final fact = result.facts.single;
      expect(
        (
          fact.source,
          fact.contextId,
          fact.specifier,
          fact.branch,
          fact.typeOnly,
          fact.kind.label,
          fact.kind.participatesInGraph,
        ),
        (_file, 'demo', '../core/value', null, false, 'import', true),
      );
      expect(fact.span, (
        startLine: 1,
        startColumn: 19,
        endLine: 1,
        endColumn: 34,
      ));
      expect(
        (fact.target as DirectLocalTarget).canonicalFileUri,
        '$_root/$_target',
      );
    },
  );
}

void _typedAndConflicting() {
  test('typed ASCII range permits unspecified encoding', () {
    final index = _decode(
      _index([
        Occurrence(
          symbol: 'module/',
          singleLineRange: SingleLineRange(
            startCharacter: 18,
            endCharacter: 33,
          ),
        ),
      ], encoding: 0),
    );
    expect(index.join(_cell, [_site(18, 33)]).facts, hasLength(1));
  });
  test('conflicting confirmed target never replaces a local candidate', () {
    final index = _decode(_stock);
    expect(
      index.join(_cell, [
        _site(
          18,
          33,
          resolved: const DirectLocalTarget(
            canonicalFileUri: '$_root/$_file',
            path: _file,
            viaPath: null,
          ),
        ),
      ]).gaps,
      hasLength(1),
    );
  });
}

void _adjacentLiterals() {
  for (final (encoding, column) in [(1, 4), (2, 2), (3, 1)]) {
    _adjacent(encoding, column);
  }
}

void _adjacent(int encoding, int column) {
  test(
    'encoding $encoding distinguishes adjacent identical operands after CRLF',
    () {
      final bytes = _index([
        Occurrence(symbol: 'module/', range: [1, column, column + 3]),
        Occurrence(symbol: 'missing/', range: [1, column + 3, 1, column + 6]),
      ], encoding: encoding);
      final index = _decode(bytes, sources: _unicode);
      expect(index.candidates[_file]?.keys, [(start: 7, end: 10)]);
      final result = index.join(_cell, [_site(7, 10), _site(10, 13)]);
      expect(result.coverage, WorkCoverage.partial);
      expect(result.facts.single.span, (
        startLine: 2,
        startColumn: 3,
        endLine: 2,
        endColumn: 6,
      ));
      expect(result.gaps.keys.single, (
        startLine: 2,
        startColumn: 6,
        endLine: 2,
        endColumn: 9,
      ));
    },
  );
}

void _symbolScope() {
  test(
    'local ids do not leak and duplicate module definitions stay ambiguous',
    () {
      final index = _decode(
        _index(
          [
            _definition('module/'),
            _definition('local 1'),
            Occurrence(symbol: 'local 1', range: [0, 0, 3]),
            Occurrence(symbol: 'module/', range: [0, 3, 6]),
          ],
          definitions: [_definition('module/'), _definition('local 1')],
        ),
      );
      expect(index.candidates[_file], {(start: 3, end: 6): null});
      final result = index.join(_cell, [_site(0, 3), _site(3, 6)]);
      expect(result.gaps, hasLength(2));
      expect(result.facts, isEmpty);
    },
  );
}

void _configuration() {
  test(
    'shared configuration requires lookup and conflicting answers stay gaps',
    () {
      final index = _decode(
        _stock,
        cells: [_cell, SourceCell(_file, 'other'), SourceCell(_target, 'demo')],
      );
      expect(index.join(_cell, [_site(18, 33)]).gaps, hasLength(1));
      expect(
        index.join(_cell, [
          _site(
            18,
            33,
            resolved: index.candidates[_file]?.values.firstWhere(
              (target) => target?.path == _target,
            ),
          ),
        ]).facts,
        hasLength(1),
      );
    },
  );
}

void _coverage() {
  test(
    'missing document stays incomplete alongside a complete empty document',
    () {
      final index = _decode(
        Index(
          metadata: Metadata(projectRoot: _root),
          documents: [Document(relativePath: _target)],
        ).writeToBuffer(),
      );
      expect(index.join(_cell, []).coverage, WorkCoverage.partial);
      final result = index.join(_cell, [
        _site(
          18,
          33,
          resolved: const DirectLocalTarget(
            canonicalFileUri: '$_root/$_target',
            path: _target,
            viaPath: null,
          ),
        ),
      ]);
      expect(result.gaps.keys, [
        (startLine: 1, startColumn: 19, endLine: 1, endColumn: 34),
      ]);
      expect(result.facts, hasLength(1));
      expect(
        index.join(SourceCell(_target, 'demo'), []).coverage,
        WorkCoverage.complete,
      );
    },
  );
}

void _invalidLocations() {
  for (final (encoding, column) in [(0, 4), (1, 2), (2, 1), (3, 9), (4, 0)]) {
    test('reject invalid encoding or split position $encoding:$column', () {
      expect(
        () => _decode(
          _index([
            Occurrence(range: [1, column, column + 1]),
          ], encoding: encoding),
          sources: _unicode,
        ),
        throwsFormatException,
      );
    });
  }
  test('reject split site', () {
    final index = _decode(_index([]), sources: _unicode);
    expect(() => index.join(_cell, [_site(4, 7)]), throwsFormatException);
  });
  test('reject foreign cell', () {
    final index = _decode(_index([]), sources: _unicode);
    expect(
      () => index.join(SourceCell(_file, 'foreign'), []),
      throwsFormatException,
    );
  });
}

void _identity() {
  for (final (name, bytes) in [
    (
      'foreign root',
      Index(metadata: Metadata(projectRoot: 'file:///elsewhere'))
          .writeToBuffer(),
    ),
    ('escape', _index([], path: '../main.ts')),
    ('duplicate', _index([], path: _target)),
    (
      'oversize length',
      Uint8List.fromList([..._stock, 18, 255, 255, 255, 255, 7]),
    ),
  ]) {
    test(
      'reject $name',
      () => expect(() => _decode(bytes), throwsFormatException),
    );
  }
  test('reject two routes to one physical document', () {
    expect(
      () => _decode(
        _stock,
        sources: {
          ..._sources,
          _target: (
            file: _target,
            uri: '$_root/$_file',
            bytes: _sources.values.last.bytes,
          ),
        },
      ),
      throwsFormatException,
    );
  });
}

void _limits() {
  test('refuse byte overflow', () {
    expect(
      () => _decode(_stock, limits: (records: 100, bytes: _stock.length - 1)),
      throwsA(
        isA<FormatException>().having(
          (e) => e.message,
          'reason',
          contains('bytes'),
        ),
      ),
    );
  });
  test('reject aggregate record overflow before malformed tail', () {
    expect(
      () => _decode(
        Uint8List.fromList([..._stock, 18, 255]),
        limits: (records: 3, bytes: 4096),
      ),
      throwsA(
        isA<FormatException>().having(
          (e) => e.message,
          'reason',
          contains('records'),
        ),
      ),
    );
  });
}

void main() {
  _drivePaths();
  _sharedModule();
  _outsideScope();
  _physicalBounds();
  _sourcePositions();
  _wireStrings();
  _stockFact();
  _typedAndConflicting();
  _adjacentLiterals();
  _symbolScope();
  _configuration();
  _coverage();
  _invalidLocations();
  _identity();
  _limits();
}

void _physicalBounds() {
  test('an index-relative name cannot attest a foreign physical file', () {
    final outside = (
      file: _file,
      uri: 'file:///elsewhere/main.ts',
      bytes: _sources.values.first.bytes,
    );
    expect(
      () => _decode(_stock, sources: {..._sources, _file: outside}),
      throwsFormatException,
    );
  });
  test('reject a column inside CRLF even on a long line', () {
    final source = (
      file: _file,
      uri: '$_root/$_file',
      bytes: utf8.encode('${"a" * 127}\r\n'),
    );
    expect(
      () => _decode(
        _index([
          Occurrence(range: [0, 128, 128]),
        ]),
        sources: {..._sources, _file: source},
      ),
      throwsFormatException,
    );
  });
  test('a malformed document field cannot disappear from coverage', () {
    expect(
      () => _decode(Uint8List.fromList([..._stock, 16, 0])),
      throwsFormatException,
    );
  });
}

void _wireStrings() {
  test('a leading BOM cannot rename an indexed document', () {
    expect(
      () => _decode(_index([], path: '\uFEFF$_file')),
      throwsFormatException,
    );
  });
  test('invalid UTF-8 cannot merge distinct symbols', () {
    final bytes = _index(
      [
        Occurrence(symbol: 'x/', range: [0, 0, 3]),
      ],
      definitions: [_definition('y/')],
    );
    bytes[bytes.lastIndexOf(120)] = 255;
    bytes[bytes.lastIndexOf(121)] = 254;
    expect(() => _decode(bytes), throwsFormatException);
  });
}

void _sourcePositions() {
  for (final (separator, line) in [
    ('\ufeff', 0),
    ('\u2028', 1),
    ('\u2029', 1),
  ]) {
    test(
      'stock coordinates after U+${separator.codeUnitAt(0).toRadixString(16)}',
      () {
        final bytes = _index([
          Occurrence(symbol: 'module/', range: [line, 0, 3]),
        ], encoding: 2);
        final source = (
          file: _file,
          uri: '$_root/$_file',
          bytes: utf8.encode('$separator"x"'),
        );
        final index = _decode(bytes, sources: {..._sources, _file: source});
        expect(index.candidates[_file]?.keys, [(start: 3, end: 6)]);
        expect(index.join(_cell, [_site(3, 6)]).facts.single.span, (
          startLine: line + 1,
          startColumn: 1,
          endLine: line + 1,
          endColumn: 4,
        ));
      },
    );
  }
}

void _outsideScope() {
  test('extra stock documents cannot expand the admitted inventory', () {
    final stock = Index.fromBuffer(_stock);
    stock.documents.add(
      Document(
        relativePath: 'test/demo.ts',
        occurrences: [_definition('test/')],
      ),
    );
    final index = _decode(stock.writeToBuffer());
    expect(index.candidates.keys, unorderedEquals([_file, _target]));
    expect(index.join(_cell, [_site(18, 33)]).facts, hasLength(1));
  });
  test('an unobserved definition cannot make a collision look unique', () {
    final stock = _duplicateModule('test/demo.ts');
    final index = _decode(stock.writeToBuffer());
    expect(index.join(_cell, [_site(18, 33)]).gaps, hasLength(1));
  });
}

void _sharedModule() {
  const other = 'block/value.ts';
  final second = SourceCell(_file, 'block');

  final sources = {..._sources, other: _source(other)};
  final cells = [
    _cell,
    second,
    SourceCell(_target, 'demo'),
    SourceCell(other, 'block'),
  ];
  final bytes = _duplicateModule(other).writeToBuffer();
  for (final (cell, file, wrong) in [
    (_cell, _target, other),
    (second, other, _target),
  ]) {
    test(
      'shared module requires independent confirmation in ${cell.contextId}',
      () {
        final index = _decode(bytes, sources: sources, cells: cells);
        _checkTargets(index, cell, file, wrong);
        final conflict = _decode(
          bytes,
          sources: sources,
          cells: [...cells, SourceCell(wrong, cell.contextId)],
        );
        expect(conflict.join(cell, [_confirmed(file)]).gaps, hasLength(1));
      },
    );
  }
}

Site _confirmed(String file) => _site(
  18,
  33,
  resolved: DirectLocalTarget(
    canonicalFileUri: '$_root/$file',
    path: file,
    viaPath: null,
  ),
);

Index _duplicateModule(String other) {
  final stock = Index.fromBuffer(
    _index([
      Occurrence(symbol: 'module/', range: [0, 18, 33]),
    ]),
  );
  stock.documents.add(
    Document(relativePath: other, occurrences: [_definition('module/')]),
  );
  return stock;
}

void _checkTargets(
  ScipIndex index,
  SourceCell cell,
  String file,
  String wrong,
) {
  final result = index.join(cell, [_confirmed(file)]);
  expect(result.coverage, WorkCoverage.complete);
  expect((result.facts.single.target as DirectLocalTarget).path, file);
  expect(index.join(cell, [_confirmed(wrong)]).gaps, hasLength(1));
  expect(index.join(cell, [_site(18, 33)]).gaps, hasLength(1));
}

ScipSource _source(String file) =>
    (file: file, uri: '$_root/$file', bytes: utf8.encode('block'));

const _driveRoot = 'file:///D:/repo';
ScipIndex _driveIndex(String path) {
  const root = _driveRoot;
  final stock = Index.fromBuffer(_stock);
  stock.metadata.projectRoot = root;
  for (final doc in stock.documents) {
    doc.relativePath = doc.relativePath == _file ? path : r'core\value.ts';
  }
  return ScipIndex.decode(
    stock.writeToBuffer(),
    root: root,
    sources: {
      for (final source in _sources.values)
        source.file: (
          file: source.file,
          uri: '$root/${source.file}',
          bytes: source.bytes,
        ),
    },
    cells: [_cell, SourceCell(_target, 'demo')],
  );
}

void _drivePaths() {
  test('native Windows documents join on admitted repository paths', () {
    final index = _driveIndex(r'ui\main.ts');
    expect(index.references.keys, unorderedEquals([_file, _target]));
    final fact = index
        .join(_cell, [_site(18, 33, specifier: '../core/value')])
        .facts
        .single;
    final target = fact.target as DirectLocalTarget;
    expect(
      (fact.source, target.path, target.canonicalFileUri),
      (_file, _target, '$_driveRoot/$_target'),
    );
  });
  test('native separators cannot bypass document identity checks', () {
    for (final path in [
      _target,
      r'..\a.ts',
      r'ui/..\a.ts',
      r'\a.ts',
      r'C:\a.ts',
      r'ui\\a.ts',
      r'ui\.\a.ts',
    ]) {
      expect(() => _driveIndex(path), throwsFormatException, reason: path);
    }
    expect(
      () => _decode(_index([], path: r'ui\main.ts')),
      throwsFormatException,
    );
  });
}
