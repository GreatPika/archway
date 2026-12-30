import 'dart:convert';
import 'dart:typed_data';

import 'package:protobuf/protobuf.dart';

import 'scip.g.dart';

Index readIndex(Uint8List bytes, int maxBytes, int maxRecords) {
  if (bytes.length > maxBytes) throw const FormatException('SCIP bytes');
  _Budget(bytes, maxRecords).check(Index.getDefault().info_, bytes.length);
  try {
    return Index.fromBuffer(bytes);
  } on InvalidProtocolBufferException catch (error, stack) {
    Error.throwWithStackTrace(FormatException(error.toString()), stack);
  }
}

// Charge each wire field before decoding, including unknown field storage.
// Only projected messages recurse. Packed coordinates have a separate bound.
final class _Budget {
  final Uint8List bytes;
  int remaining;
  int offset = 0;
  final _nested = <FieldInfo<Object?>, BuilderInfo>{};

  _Budget(this.bytes, this.remaining);

  int _unsigned(int end) {
    var value = 0;
    for (var shift = 0; shift <= 28 && offset < end; shift += 7) {
      final byte = bytes[offset++];
      value |= (byte & 127) << shift;
      if (byte < 128 && value <= 0x7fffffff) return value;
    }
    throw const FormatException('SCIP integer');
  }

  (int, FieldInfo<Object?>?) _tag(BuilderInfo kind, int end, int seen) {
    if (--remaining < 0) throw const FormatException('SCIP records');
    final tag = _unsigned(end);
    final field = tag >> 3;
    if (field == 0 ||
        (kind == Index.getDefault().info_ && seen == 0 && tag != 10)) {
      throw const FormatException('SCIP header');
    }
    final info = kind.fieldInfo[field];
    if (info != null) _validate(info, tag & 7, seen);
    return (tag & 7, info);
  }

  void check(BuilderInfo kind, int end) {
    var seen = 0;
    var positions = 0;
    while (offset < end) {
      final (wire, info) = _tag(kind, end, seen);
      final packed = info?.type == PbFieldType.K3;
      if (info != null) seen |= 1 << info.tagNumber;
      if (wire == 0) {
        _unsigned(end);
        if (packed) positions++;
      } else if (wire == 2) {
        final length = _unsigned(end);
        final limit = offset + length;
        if (limit > end) throw const FormatException('SCIP length');
        if (packed) {
          positions = _packed(limit, positions);
        } else {
          _payload(info, limit);
        }
      } else {
        throw const FormatException('SCIP wire type');
      }
      if (positions > 4) throw const FormatException('SCIP range');
    }
  }

  int _packed(int limit, int positions) {
    while (offset < limit && positions <= 4) {
      _unsigned(limit);
      positions++;
    }
    return positions;
  }

  void _payload(FieldInfo<Object?>? info, int limit) {
    // protobuf tolerates bad UTF-8 and drops leading BOMs. Neither is safe
    // for exact path and symbol identity.
    if (info?.type == PbFieldType.OS) {
      if (limit - offset >= 3 &&
          bytes[offset] == 239 &&
          bytes[offset + 1] == 187 &&
          bytes[offset + 2] == 191) {
        throw const FormatException('Lossy SCIP string');
      }
      const Utf8Decoder().convert(bytes, offset, limit);
    }
    final create = info?.subBuilder;
    if (info == null || create == null) {
      offset = limit;
    } else {
      check(_nested.putIfAbsent(info, () => create().info_), limit);
    }
  }
}

void _validate(FieldInfo<Object?> info, int wire, int seen) {
  if (!info.isRepeated && (seen & (1 << info.tagNumber)) != 0) {
    throw const FormatException('Duplicate SCIP field');
  }
  if (info.type == PbFieldType.K3) return;
  final expected = info.type == PbFieldType.O3 ? 0 : 2;
  if (wire != expected) throw const FormatException('SCIP wire type');
}
