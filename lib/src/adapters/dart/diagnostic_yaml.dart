/// Projects fixed syntax reasons from pinned yaml 3.1.4 without source tokens.
String safeYamlSyntaxReason(String message) =>
    _fixedYamlSyntaxReasons.contains(message)
    ? message
    : 'Invalid YAML syntax.';

// yaml.dart, loader, parser and scanner produce these fixed reasons. The
// scanner's hex lengths are limited to 2/4/8 and its expected characters to
// '.', '>' and '!'; its character reader can also require more input.
// Dynamic messages such as Undefined tag contain source text and stay private.
const _fixedYamlSyntaxReasons = {
  'Only expected one document.',
  'Self-referential collections are not supported.',
  'Undefined alias.',
  'Invalid tag for sequence.',
  'Invalid tag for mapping.',
  'Duplicate mapping key.',
  'Invalid null scalar.',
  'Invalid bool scalar.',
  'Invalid int scalar.',
  'Invalid float scalar.',
  'Expected document start.',
  'Undefined tag handle.',
  'Expected node content.',
  "While parsing a block collection, expected '-'.",
  'Expected a key while parsing a block mapping.',
  "While parsing a flow sequence, expected ',' or ']'.",
  "While parsing a flow mapping, expected ',' or '}'.",
  'Duplicate %YAML directive.',
  'Incompatible YAML document. This parser only supports YAML 1.1 and 1.2.',
  'Duplicate %TAG directive.',
  'Unexpected character.',
  "Expected ':'.",
  "Expected ':'. If this is a list entry, it must start with '- '.",
  "Could not find expected ':' for simple key.",
  'Block sequence entries are not allowed here.',
  'Mapping keys are not allowed here.',
  'Mapping values are not allowed here. Did you miss a colon earlier?',
  'Tab characters are not allowed as indentation.',
  'Expected comment or line break after directive.',
  'Expected directive name.',
  'Unexpected character in directive name.',
  'Expected version number.',
  'Expected whitespace.',
  'Expected alphanumeric character.',
  '0 may not be used as an indentation indicator.',
  'Expected comment or line break.',
  'Unexpected document indicator.',
  'Unexpected end of file.',
  'Unknown escape character.',
  'Expected 2-digit hexidecimal number.',
  'Expected 4-digit hexidecimal number.',
  'Expected 8-digit hexidecimal number.',
  'Invalid Unicode character escape code.',
  'Expected a space but found a tab.',
  'Expected newline.',
  'expected ".".',
  'expected ">".',
  'expected "!".',
  'expected more input.',
};
