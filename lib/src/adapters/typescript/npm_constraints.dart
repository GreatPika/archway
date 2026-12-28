import 'package:pub_semver/pub_semver.dart';

const _wildcards = {'x', 'X', '*'};
const _maxVersionComponent = 9007199254740991;

RegExpMatch? _matchComparator(String term) => RegExp(
  r'^(\^|~|>=|<=|>|<|=)?v?(0|[1-9][0-9]*|[xX*])(?:\.(0|[1-9][0-9]*|[xX*]))?(?:\.(0|[1-9][0-9]*|[xX*]))?(-[0-9A-Za-z-]+(?:\.[0-9A-Za-z-]+)*)?(\+[0-9A-Za-z-]+(?:\.[0-9A-Za-z-]+)*)?$',
).firstMatch(term);

// npm compares numeric prerelease identifiers through ECMAScript numbers.
// Outside their exact integer domain, retain uncertainty instead of using
// Dart's different integer ordering for either installed or demanded versions.
bool _validPrerelease(String? suffix) =>
    suffix == null ||
    !suffix.replaceFirst('-', '').split('.').any((part) {
      if (!RegExp(r'^[0-9]+$').hasMatch(part)) return false;
      final numeric = int.tryParse(part);
      return (part.length > 1 && part.startsWith('0')) ||
          numeric == null ||
          numeric > _maxVersionComponent;
    });

/// npm's numeric fields use ECMAScript safe integers and strict SemVer spelling.
bool npmVersionIsValid(String text) => _parseVersion(text) != null;

Version _boundedVersion(
  int major,
  int minor,
  int patch, {
  bool firstPrerelease = false,
}) {
  if ([major, minor, patch].any((part) => part > _maxVersionComponent)) {
    throw const FormatException('Generated comparator exceeds npm bounds.');
  }
  return Version(major, minor, patch, pre: firstPrerelease ? '0' : null);
}

Version? _parseVersion(String text) {
  try {
    final match = _matchComparator(text);
    if (match == null ||
        match[1] != null ||
        text.startsWith('v') ||
        match[4] == null ||
        [match[2], match[3], match[4]].any(_wildcards.contains) ||
        !_validPrerelease(match[5])) {
      return null;
    }
    final version = Version.parse(text);
    return [
          version.major,
          version.minor,
          version.patch,
        ].every((part) => part <= _maxVersionComponent)
        ? version
        : null;
  } on FormatException {
    return null;
  }
}

enum NpmVersionMatch { satisfied, unsatisfied, unsupported }

/// npm ranges use partial versions and x-ranges absent from Dart's grammar.
/// Unsupported evidence stays distinct from a proved mismatch so every consumer
/// can retain uncertainty instead of certifying a match or a violation.
NpmVersionMatch matchNpmVersion(String version, String constraint) {
  try {
    if (!npmVersionIsValid(version)) return NpmVersionMatch.unsupported;
    final selected = Version.parse(version.split('+').first);
    // Validate every branch before accepting any match; invalid alternatives
    // cannot hide behind a successful earlier comparator or disjunction.
    final ranges = [
      for (final range in constraint.split('||'))
        _range(selected, range.trim()),
    ];
    return ranges.any((matches) => matches)
        ? NpmVersionMatch.satisfied
        : NpmVersionMatch.unsatisfied;
  } on FormatException {
    return NpmVersionMatch.unsupported;
  }
}

// Comparator conjunction and npm's prerelease exclusion are one range decision.
// ignore: cyclomatic-complexity, halstead-volume
bool _range(Version version, String range) {
  final hyphen = range.split(' - ');
  if (hyphen.length == 2) {
    range = '>=${hyphen.first} <=${hyphen.last}';
  }
  final terms = range
      .replaceAllMapped(
        RegExp(r'([~^<>=]+)\s+(?=[v0-9xX*])'),
        (match) => (match[1] ?? ''),
      )
      .split(RegExp(r'\s+'));
  final comparators = [for (final term in terms) _comparator(version, term)];
  // npm excludes prereleases unless a comparator names that same release tuple.
  final prereleaseAllowed =
      !version.isPreRelease ||
      terms.any((term) {
        final text = term.replaceFirst(RegExp(r'^[~^<>=v]+'), '');
        final candidate = RegExp(r'^(\d+)\.(\d+)\.(\d+)-').firstMatch(text);
        return candidate != null &&
            int.parse(candidate[1] ?? '') == version.major &&
            int.parse(candidate[2] ?? '') == version.minor &&
            int.parse(candidate[3] ?? '') == version.patch;
      });
  return prereleaseAllowed && comparators.every((matches) => matches);
}

// The operator and partial-version precision determine one interval together.
// Keeping that truth table in one place avoids divergent npm range semantics.
// ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code, maintainability-index
bool _comparator(Version version, String term) {
  final match = _matchComparator(term);
  if (match == null) throw const FormatException('Unsupported npm comparator.');
  final op = match[1] ?? '';
  final numbers = [match[2], match[3], match[4]];
  final precision = numbers
      .takeWhile((part) => part != null && !_wildcards.contains(part))
      .length;
  // Numeric fields after a wildcard differ across npm semver versions. Lock
  // schema 3 identifies no implementation; these demands remain unresolved.
  if (numbers
      .skip(precision)
      .any((part) => part != null && !_wildcards.contains(part))) {
    throw const FormatException('Unsupported numeric field after a wildcard.');
  }
  if (numbers[2] == null && (match[5] != null || match[6] != null)) {
    throw const FormatException('Partial version has a suffix.');
  }
  if (!_validPrerelease(match[5])) {
    throw const FormatException('Invalid numeric prerelease identifier.');
  }
  final numeric = [
    for (final part in numbers.take(precision)) int.parse(part ?? ''),
  ];
  if (numeric.any((part) => part > _maxVersionComponent)) {
    throw const FormatException('Numeric component exceeds npm bounds.');
  }
  if (precision == 0) return op != '<' && op != '>';
  final major = numeric[0];
  final minor = precision > 1 ? numeric[1] : 0;
  final patch = precision > 2 ? numeric[2] : 0;
  final suffix = precision == 3 ? match[5] ?? '' : '';
  Version.parse('$major.$minor.$patch$suffix${match[6] ?? ''}');
  final lower = Version.parse('$major.$minor.$patch$suffix');
  if (op == '^') {
    final cap = major > 0 || precision == 1
        ? _boundedVersion(major + 1, 0, 0, firstPrerelease: true)
        : minor > 0 || precision == 2
        ? _boundedVersion(0, minor + 1, 0, firstPrerelease: true)
        : _boundedVersion(0, 0, patch + 1, firstPrerelease: true);
    return version >= lower && version < cap;
  }
  if (op == '~' || (precision < 3 && {'', '=', '>', '<='}.contains(op))) {
    final upper = precision == 1
        ? _boundedVersion(major + 1, 0, 0, firstPrerelease: op != '>')
        : _boundedVersion(major, minor + 1, 0, firstPrerelease: op != '>');
    return switch (op) {
      '>' => version >= upper,
      '<=' => version < upper,
      _ => version >= lower && version < upper,
    };
  }
  return switch (op) {
    '>=' => version >= lower,
    '>' => version > lower,
    '<=' => version <= lower,
    '<' =>
      version <
          (precision < 3
              ? _boundedVersion(major, minor, patch, firstPrerelease: true)
              : lower),
    '' || '=' => version == lower,
    _ => false,
  };
}

String npmRegistryConstraint(String constraint) {
  if (!constraint.startsWith('npm:')) return constraint;
  final alias = constraint.replaceFirst('npm:', '');
  final separator = alias.indexOf('@', alias.startsWith('@') ? 1 : 0);
  // The separator is an ASCII @ located in this same UTF-16 string.
  // ignore: avoid-substring
  return separator < 0 ? '*' : alias.substring(separator + 1);
}
