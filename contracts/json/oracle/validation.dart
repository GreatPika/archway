String escapePointerSegment(String value) =>
    value.replaceAll('~', '~0').replaceAll('/', '~1');

void require(bool valid, String message) {
  if (!valid) throw FormatException(message);
}

bool graphRelation(Object? kind) =>
    const {'import', 'export', 'part'}.contains(kind) ||
    const {'require', 'dynamic_import', 'import_type'}.contains(kind);
