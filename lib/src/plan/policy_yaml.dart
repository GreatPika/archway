import 'package:yaml/yaml.dart';
// Pinned parser events preserve syntax that loadYaml intentionally discards.
// Parser events enforce syntax omitted by loadYaml in pinned yaml 3.1.4.
// ignore: implementation_imports
import 'package:yaml/src/parser.dart';
// The pinned YAML event types expose anchors and directives for rejection.
// ignore: implementation_imports
import 'package:yaml/src/event.dart';
// The pinned YAML scanner preserves exact core-tag spans for normalization.
// ignore: implementation_imports
import 'package:yaml/src/scanner.dart';
// The pinned YAML tokens expose tag handles and scalar spelling.
// ignore: implementation_imports
import 'package:yaml/src/token.dart';

// Parser-event admission enumerates the supported YAML subset before loading
// any values.
// ignore: halstead-volume, cyclomatic-complexity
Object? parsePolicyYaml(String source) {
  final text = _standardYamlTags(source);
  final parser = Parser(text);
  while (!parser.isDone) {
    final event = parser.parse();
    final forbidden = switch (event) {
      DocumentStartEvent(:final versionDirective, :final tagDirectives) =>
        tagDirectives.any((d) => d.prefix != 'tag:yaml.org,2002:') ||
            (versionDirective != null &&
                (versionDirective.major != 1 || versionDirective.minor != 2)),
      AliasEvent() => true,
      ScalarEvent(:final anchor, :final tag) =>
        anchor != null ||
            !{
              null,
              '!',
              'tag:yaml.org,2002:str',
              'tag:yaml.org,2002:int',
              'tag:yaml.org,2002:float',
              'tag:yaml.org,2002:bool',
              'tag:yaml.org,2002:null',
            }.contains(tag),
      SequenceStartEvent(:final anchor, :final tag) =>
        anchor != null || !{null, '!', 'tag:yaml.org,2002:seq'}.contains(tag),
      MappingStartEvent(:final anchor, :final tag) =>
        anchor != null || !{null, '!', 'tag:yaml.org,2002:map'}.contains(tag),
      _ => false,
    };
    if (forbidden) {
      throw const FormatException(
        'Expected YAML 1.2 without aliases, anchors or custom tags.',
      );
    }
  }
  final policy = loadYaml(text);
  _validateYamlValues(policy);
  return policy;
}

void _validateYamlValues(Object? value) {
  if (value is Map<Object?, Object?>) {
    for (final entry in value.entries) {
      if (entry.key is! String || entry.key == '<<') {
        throw const FormatException(
          'YAML keys must be strings; merge keys are unsupported.',
        );
      }
      _validateYamlValues(entry.value);
    }
  } else if (value is List<Object?>) {
    for (final item in value) {
      _validateYamlValues(item);
    }
  } else if (value is num && !value.isFinite) {
    throw const FormatException('Non-finite YAML scalars are unsupported.');
  }
}

const _yamlTagPrefix = 'tag:yaml.org,2002:';
const _coreYamlTags = {
  '${_yamlTagPrefix}str',
  '${_yamlTagPrefix}int',
  '${_yamlTagPrefix}float',
  '${_yamlTagPrefix}bool',
  '${_yamlTagPrefix}null',
  '${_yamlTagPrefix}seq',
  '${_yamlTagPrefix}map',
};
final _tagHandleSyntax = RegExp(r'^!(?:!|[A-Za-z0-9-]+!)?$');

String _resolveYamlTag(TagToken token, Map<String, String> handles) {
  final handle = token.handle;
  final String uri;
  if (handle == '') {
    uri = token.suffix;
  } else if (handle == null) {
    final raw = token.span.text;
    uri = raw == '!'
        ? '!'
        : '${handles['!']}${Uri.decodeFull(raw.replaceRange(0, 1, ''))}';
  } else {
    if (!_tagHandleSyntax.hasMatch(handle) || token.suffix.isEmpty) {
      throw const FormatException('Invalid YAML shorthand tag.');
    }
    uri = '${handles[handle]}${token.suffix}';
  }
  if (uri != '!' && !_coreYamlTags.contains(uri)) {
    throw const FormatException('Custom or undefined YAML tag.');
  }
  return uri;
}

String? _explicitFloatSpelling(ScalarToken token) {
  if (!RegExp(r'^[0-9]$').hasMatch(token.value)) return null;
  // Preserve the explicit float's type despite the loader's one-digit bug.
  final decimal = '${token.value}.0';
  return switch (token.style) {
    ScalarStyle.PLAIN => decimal,
    ScalarStyle.SINGLE_QUOTED => "'$decimal'",
    ScalarStyle.DOUBLE_QUOTED => '"$decimal"',
    _ => token.span.text.replaceFirstMapped(
      RegExp(r'^([ \t]*)[0-9]([ \t]*\r?)$', multiLine: true),
      (m) => '${m[1]}$decimal${m[2]}',
    ),
  };
}

// Work around yaml 3.1.4's lost local suffixes and undefined verbatim handle.
// Normalize resolved core tag tokens only; scalar text and comments stay intact.
// This token-order state machine owns declared handles, pending float type and
// replacement spans; reversing those spans preserves the original offsets.
// URI interpretation and scalar spelling are pure helpers above.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity
String _standardYamlTags(String text) {
  final handles = {'!': '!', '!!': _yamlTagPrefix};
  final declaredHandles = <String>{};
  final scanner = Scanner(text);
  var explicitFloat = false;
  final replacements = <(int, int, String)>[];
  for (
    var token = scanner.scan();
    token.type != TokenType.streamEnd;
    token = scanner.scan()
  ) {
    final current = token;
    if (current is ScalarToken && explicitFloat) {
      if (_explicitFloatSpelling(current) case final spelling?) {
        replacements.add((
          current.span.start.offset,
          current.span.end.offset,
          spelling,
        ));
      }
    }
    if (current is! TagToken) explicitFloat = false;
    if (current is TagDirectiveToken) {
      if (!_tagHandleSyntax.hasMatch(current.handle)) {
        throw const FormatException('Invalid YAML tag handle.');
      }
      if (!declaredHandles.add(current.handle)) {
        throw const FormatException('Duplicate YAML tag directive.');
      }
      if (current.prefix.isEmpty ||
          !_coreYamlTags.any((uri) => uri.startsWith(current.prefix))) {
        throw const FormatException('Custom YAML tag directive.');
      }
      handles[current.handle] = current.prefix;
      replacements.add((
        current.span.start.offset,
        current.span.end.offset,
        '%TAG ${current.handle} $_yamlTagPrefix',
      ));
    } else if (current is TagToken) {
      final uri = _resolveYamlTag(current, handles);
      explicitFloat = uri == '${_yamlTagPrefix}float';
      replacements.add((
        current.span.start.offset,
        current.span.end.offset,
        uri == '!'
            ? '!'
            : '!!${uri.replaceRange(0, _yamlTagPrefix.length, '')}',
      ));
    }
  }
  for (final (start, end, tag) in replacements.reversed) {
    text = text.replaceRange(start, end, tag);
  }
  return text;
}
