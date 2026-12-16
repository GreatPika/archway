import 'dart:convert';
import 'dart:io';

import 'explorer_template.g.dart';

final _localePattern = RegExp(
  r'^[A-Za-z]{2,3}(?:-[A-Za-z]{4})?(?:-(?:[A-Za-z]{2}|[0-9]{3}))?$',
);
final _placeholderPattern = RegExp(explorerPlaceholderPattern);
final _bracePattern = RegExp(r'[{}]');

Map<String, Object?> readExplorerDictionary(String root, String path) {
  final nativePath = '$root/$path';
  if (FileSystemEntity.typeSync(nativePath) != FileSystemEntityType.file) {
    throw FileSystemException(
      'Explorer dictionary is not a regular file',
      nativePath,
    );
  }
  final Object? dictionary = jsonDecode(
    utf8.decode(File(nativePath).readAsBytesSync()),
  );
  if (dictionary is! Map<String, Object?>) {
    throw const FormatException('Explorer dictionary must be an object.');
  }
  _validateDictionary(dictionary);
  return dictionary;
}

void _validateDictionary(Map<String, Object?> dictionary) {
  for (final field in dictionary.keys) {
    if (!const {'version', 'locale', 'entries'}.contains(field)) {
      throw FormatException('Unknown Explorer dictionary field: $field.');
    }
  }
  final version = dictionary['version'];
  if (version is! int || version != 1) {
    throw const FormatException('Explorer dictionary version must be 1.');
  }
  final locale = dictionary['locale'];
  if (locale is! String || !_localePattern.hasMatch(locale)) {
    throw const FormatException(
      'Explorer dictionary locale must be a language with an optional script and region.',
    );
  }
  final entries = dictionary['entries'];
  if (entries is! Map<String, Object?>) {
    throw const FormatException(
      'Explorer dictionary entries must be an object.',
    );
  }
  for (final entry in entries.entries) {
    _validateEntry(entry.key, entry.value);
  }
}

void _validateEntry(String key, Object? value) {
  final signature = explorerEntrySignatures[key];
  if (signature == null) {
    throw FormatException('Unknown Explorer dictionary key: $key.');
  }
  final (isPlural, placeholderNames) = signature;
  if (!isPlural) {
    _validateTemplate(key, value, placeholderNames);
    return;
  }
  if (value is! Map<String, Object?> || !value.containsKey('other')) {
    throw FormatException(
      'Explorer dictionary entry $key requires plural forms with other.',
    );
  }
  for (final form in value.entries) {
    if (!explorerPluralCategories.contains(form.key)) {
      throw FormatException(
        'Unknown plural form for Explorer dictionary entry $key.${form.key}.',
      );
    }
    _validateTemplate('$key.${form.key}', form.value, placeholderNames);
  }
}

void _validateTemplate(
  String key,
  Object? value,
  Set<String> placeholderNames,
) {
  if (value is! String ||
      value.trim().isEmpty ||
      _bracePattern.hasMatch(value.replaceAll(_placeholderPattern, ''))) {
    throw FormatException(
      'Explorer dictionary entry $key requires a nonblank template with valid placeholders.',
    );
  }
  final usedPlaceholders = _placeholderPattern
      .allMatches(value)
      .map((match) => match[1])
      .toSet();
  if (usedPlaceholders.length != placeholderNames.length ||
      !usedPlaceholders.containsAll(placeholderNames)) {
    throw FormatException(
      'Explorer dictionary entry $key requires placeholders: ${placeholderNames.join(', ')}.',
    );
  }
}
