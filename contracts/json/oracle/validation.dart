String escapePointerSegment(String value) =>
    value.replaceAll('~', '~0').replaceAll('/', '~1');

void require(bool valid, String message) {
  if (!valid) throw FormatException(message);
}

bool graphRelation(Object? kind, {required bool extended}) =>
    const {'import', 'export', 'part'}.contains(kind) ||
    extended &&
        const {'require', 'dynamic_import', 'import_type'}.contains(kind);
