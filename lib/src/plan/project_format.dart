/// Finite, case-closed ASCII grammar for original native dependency names.
/// Captured sets cannot be changed by the caller after admission.
class NativeNameAlphabet {
  final Set<String> starters;
  final Set<String> continuations;

  NativeNameAlphabet({
    required Iterable<String> starters,
    required Iterable<String> continuations,
  }) : starters = Set.unmodifiable(starters),
       continuations = Set.unmodifiable(continuations) {
    if (this.starters.isEmpty ||
        this.continuations.isEmpty ||
        !this.starters.every(_isStarter) ||
        !this.continuations.every(_isContinuation) ||
        !this.continuations.containsAll(this.starters) ||
        !_caseClosed(this.starters) ||
        !_caseClosed(this.continuations)) {
      throw ArgumentError(
        'Expected a nonempty case-closed ASCII name alphabet.',
      );
    }
  }

  bool admits(Object? value) =>
      value is String &&
      value.isNotEmpty &&
      starters.contains(value[0]) &&
      value.split('').skip(1).every(continuations.contains);

  bool admitsContinuation(String value) =>
      value.split('').every(continuations.contains);

  static bool _isStarter(String value) {
    if (value.length != 1) return false;
    final unit = value.codeUnitAt(0);
    return unit == 95 || unit >= 65 && unit <= 90 || unit >= 97 && unit <= 122;
  }

  static bool _isContinuation(String value) =>
      _isStarter(value) ||
      value.length == 1 &&
          value.codeUnitAt(0) >= 48 &&
          value.codeUnitAt(0) <= 57;

  static bool _caseClosed(Set<String> values) => values.every(
    (value) =>
        values.contains(value.toLowerCase()) &&
        values.contains(value.toUpperCase()),
  );
}
