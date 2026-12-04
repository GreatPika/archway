String escapePointerSegment(String value) =>
    value.replaceAll('~', '~0').replaceAll('/', '~1');

void require(bool valid, String message) {
  if (!valid) throw FormatException(message);
}
