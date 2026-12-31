import 'dart:convert';
import 'dart:typed_data';

import '../../core/assessment/project_evidence.dart';

typedef _Point = ({int byte, int utf16, int scalar, int line});

// Sparse checkpoints bound lookups on long lines without a map per character.
// Offsets refer to the original bytes including any BOM.
final class Coordinates {
  final Uint8List _bytes;
  final _points = <_Point>[];
  final _lines = <int>[];

  int get checkpointCount => _points.length;

  Coordinates(this._bytes, int remainingCheckpoints) {
    utf8.decode(_bytes);
    var byte = _bomLength(_bytes), scalar = 0, units = 0;
    var lineStart = true;
    while (byte <= _bytes.length) {
      if (lineStart || byte - _points.last.byte >= 128) {
        if (_points.length >= remainingCheckpoints) {
          throw const FormatException('SCIP lines');
        }
        if (lineStart) _lines.add(byte);
        _points.add((
          byte: byte,
          scalar: scalar,
          utf16: units,
          line: _lines.length - 1,
        ));
      }
      if (byte == _bytes.length) break;
      final lead = _bytes[byte];
      final width = _width(lead);
      byte += width;
      scalar++;
      units += width == 4 ? 2 : 1;
      lineStart = _break(_bytes, byte - width);
      if (_crlf(_bytes, byte, lead)) byte++;
      if (lineStart) units = scalar = 0;
    }
  }

  _Point _floor(bool Function(_Point) fits) {
    var low = 0, high = _points.length;
    while (low + 1 < high) {
      final mid = (low + high) ~/ 2;
      if (fits(_points[mid])) {
        low = mid;
      } else {
        high = mid;
      }
    }
    return _points[low];
  }

  _Point _position(int line, int column, int encoding) {
    if (line < 0 || line >= _lines.length || column < 0) {
      throw const FormatException('SCIP bounds');
    }
    int offset(_Point point) => _column(point, encoding, _lines[line]);
    final p = _floor(
      (point) =>
          point.line < line || point.line == line && offset(point) <= column,
    );
    if (encoding == 0 && p.scalar != offset(p)) {
      throw const FormatException("SCIP ambiguous position");
    }
    return _advance(_bytes, p, column - offset(p), encoding);
  }

  int byte(int line, int column, int encoding) =>
      _position(line, column, encoding).byte;

  (int, int) _display(int byte) {
    final checkpoint = _floor((point) => point.byte <= byte);
    if (byte < checkpoint.byte) throw const FormatException('SCIP bounds');
    final point = _advance(_bytes, checkpoint, byte - checkpoint.byte, 1);
    return (point.line + 1, point.utf16 + 1);
  }

  DirectSpan span(int start, int end) {
    if (start >= end) throw const FormatException('Empty operand');
    final (line, column) = _display(start);
    final (last, exclusive) = _display(end);
    return (
      startLine: line,
      startColumn: column,
      endLine: last,
      endColumn: exclusive,
    );
  }
}

bool _crlf(Uint8List bytes, int byte, int lead) =>
    lead == 13 && byte < bytes.length && bytes[byte] == 10;

int _width(int lead) => switch (lead) {
  < 128 => 1,
  < 224 => 2,
  < 240 => 3,
  _ => 4,
};

int _column(_Point point, int encoding, int start) => switch (encoding) {
  0 || 1 => point.byte - start,
  2 => point.utf16,
  3 => point.scalar,
  _ => throw const FormatException('SCIP encoding'),
};

_Point _advance(Uint8List bytes, _Point p, int remaining, int encoding) {
  var byte = p.byte, units = p.utf16, scalar = p.scalar;

  while (remaining > 0 && byte < bytes.length && !_break(bytes, byte)) {
    final width = _width(bytes[byte]);
    final size = width == 4 ? 2 : 1;
    remaining -= switch (encoding) {
      2 => size,
      3 => 1,
      _ => width,
    };
    byte += width;
    units += size;
    scalar++;
  }
  if (remaining != 0 || (encoding == 0 && scalar - p.scalar != byte - p.byte)) {
    throw const FormatException('SCIP character boundary');
  }
  return (byte: byte, utf16: units, scalar: scalar, line: p.line);
}

int _bomLength(Uint8List bytes) =>
    bytes.length >= 3 && bytes[0] == 239 && bytes[1] == 187 && bytes[2] == 191
    ? 3
    : 0;

bool _break(Uint8List bytes, int i) =>
    const {10, 13}.contains(bytes[i]) ||
    (bytes[i] == 226 &&
        bytes[i + 1] == 128 &&
        const {168, 169}.contains(bytes[i + 2]));
