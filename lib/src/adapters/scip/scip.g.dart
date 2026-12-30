// This is a generated file - do not edit.
//
// Generated from scip.proto.

// @dart = 3.3

// ignore_for_file: annotate_overrides, camel_case_types, comment_references
// ignore_for_file: constant_identifier_names
// ignore_for_file: curly_braces_in_flow_control_structures
// ignore_for_file: deprecated_member_use_from_same_package, library_prefixes
// ignore_for_file: non_constant_identifier_names, prefer_relative_imports

import 'dart:core' as $core;

import 'package:protobuf/protobuf.dart' as $pb;

export 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;

class Index extends $pb.GeneratedMessage {
  factory Index({
    Metadata? metadata,
    $core.Iterable<Document>? documents,
  }) {
    final result = Index._();
    if (metadata != null) result.metadata = metadata;
    if (documents != null) result.documents.addAll(documents);
    return result;
  }

  Index._();

  factory Index.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Index()..mergeFromBuffer(data, registry);
  factory Index.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Index()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Index',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'scip'),
      createEmptyInstance: Index.$_createMessage)
    ..aOM<Metadata>(1, _omitFieldNames ? '' : 'metadata',
        subBuilder: Metadata.$_createMessage)
    ..pPM<Document>(2, _omitFieldNames ? '' : 'documents',
        subBuilder: Document.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Index clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Index copyWith(void Function(Index) updates) =>
      super.copyWith((message) => updates(message as Index)) as Index;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Index() / Index.new instead')
  static Index create() => Index._();
  static $pb.GeneratedMessage $_createMessage() => Index._();
  @$core.override
  Index createEmptyInstance() => Index._();
  @$core.pragma('dart2js:noInline')
  static Index getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Index>(Index.$_createMessage);
  static Index? _defaultInstance;

  @$pb.TagNumber(1)
  Metadata get metadata => $_getN(0);
  @$pb.TagNumber(1)
  set metadata(Metadata value) => $_setField(1, value);
  @$pb.TagNumber(1)
  $core.bool hasMetadata() => $_has(0);
  @$pb.TagNumber(1)
  void clearMetadata() => $_clearField(1);
  @$pb.TagNumber(1)
  Metadata ensureMetadata() => $_ensure(0);

  @$pb.TagNumber(2)
  $pb.PbList<Document> get documents => $_getList(1);
}

class Metadata extends $pb.GeneratedMessage {
  factory Metadata({
    $core.String? projectRoot,
    $core.int? textDocumentEncoding,
  }) {
    final result = Metadata._();
    if (projectRoot != null) result.projectRoot = projectRoot;
    if (textDocumentEncoding != null)
      result.textDocumentEncoding = textDocumentEncoding;
    return result;
  }

  Metadata._();

  factory Metadata.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Metadata()..mergeFromBuffer(data, registry);
  factory Metadata.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Metadata()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Metadata',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'scip'),
      createEmptyInstance: Metadata.$_createMessage)
    ..aOS(3, _omitFieldNames ? '' : 'projectRoot')
    ..aI(4, _omitFieldNames ? '' : 'textDocumentEncoding')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Metadata clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Metadata copyWith(void Function(Metadata) updates) =>
      super.copyWith((message) => updates(message as Metadata)) as Metadata;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Metadata() / Metadata.new instead')
  static Metadata create() => Metadata._();
  static $pb.GeneratedMessage $_createMessage() => Metadata._();
  @$core.override
  Metadata createEmptyInstance() => Metadata._();
  @$core.pragma('dart2js:noInline')
  static Metadata getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Metadata>(Metadata.$_createMessage);
  static Metadata? _defaultInstance;

  @$pb.TagNumber(3)
  $core.String get projectRoot => $_getSZ(0);
  @$pb.TagNumber(3)
  set projectRoot($core.String value) => $_setString(0, value);
  @$pb.TagNumber(3)
  $core.bool hasProjectRoot() => $_has(0);
  @$pb.TagNumber(3)
  void clearProjectRoot() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.int get textDocumentEncoding => $_getIZ(1);
  @$pb.TagNumber(4)
  set textDocumentEncoding($core.int value) => $_setSignedInt32(1, value);
  @$pb.TagNumber(4)
  $core.bool hasTextDocumentEncoding() => $_has(1);
  @$pb.TagNumber(4)
  void clearTextDocumentEncoding() => $_clearField(4);
}

class Document extends $pb.GeneratedMessage {
  factory Document({
    $core.String? relativePath,
    $core.Iterable<Occurrence>? occurrences,
    $core.int? positionEncoding,
  }) {
    final result = Document._();
    if (relativePath != null) result.relativePath = relativePath;
    if (occurrences != null) result.occurrences.addAll(occurrences);
    if (positionEncoding != null) result.positionEncoding = positionEncoding;
    return result;
  }

  Document._();

  factory Document.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Document()..mergeFromBuffer(data, registry);
  factory Document.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Document()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Document',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'scip'),
      createEmptyInstance: Document.$_createMessage)
    ..aOS(1, _omitFieldNames ? '' : 'relativePath')
    ..pPM<Occurrence>(2, _omitFieldNames ? '' : 'occurrences',
        subBuilder: Occurrence.$_createMessage)
    ..aI(6, _omitFieldNames ? '' : 'positionEncoding')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Document clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Document copyWith(void Function(Document) updates) =>
      super.copyWith((message) => updates(message as Document)) as Document;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Document() / Document.new instead')
  static Document create() => Document._();
  static $pb.GeneratedMessage $_createMessage() => Document._();
  @$core.override
  Document createEmptyInstance() => Document._();
  @$core.pragma('dart2js:noInline')
  static Document getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Document>(Document.$_createMessage);
  static Document? _defaultInstance;

  @$pb.TagNumber(1)
  $core.String get relativePath => $_getSZ(0);
  @$pb.TagNumber(1)
  set relativePath($core.String value) => $_setString(0, value);
  @$pb.TagNumber(1)
  $core.bool hasRelativePath() => $_has(0);
  @$pb.TagNumber(1)
  void clearRelativePath() => $_clearField(1);

  @$pb.TagNumber(2)
  $pb.PbList<Occurrence> get occurrences => $_getList(1);

  @$pb.TagNumber(6)
  $core.int get positionEncoding => $_getIZ(2);
  @$pb.TagNumber(6)
  set positionEncoding($core.int value) => $_setSignedInt32(2, value);
  @$pb.TagNumber(6)
  $core.bool hasPositionEncoding() => $_has(2);
  @$pb.TagNumber(6)
  void clearPositionEncoding() => $_clearField(6);
}

class Occurrence extends $pb.GeneratedMessage {
  factory Occurrence({
    $core.Iterable<$core.int>? range,
    $core.String? symbol,
    $core.int? symbolRoles,
    SingleLineRange? singleLineRange,
    MultiLineRange? multiLineRange,
  }) {
    final result = Occurrence._();
    if (range != null) result.range.addAll(range);
    if (symbol != null) result.symbol = symbol;
    if (symbolRoles != null) result.symbolRoles = symbolRoles;
    if (singleLineRange != null) result.singleLineRange = singleLineRange;
    if (multiLineRange != null) result.multiLineRange = multiLineRange;
    return result;
  }

  Occurrence._();

  factory Occurrence.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Occurrence()..mergeFromBuffer(data, registry);
  factory Occurrence.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      Occurrence()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'Occurrence',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'scip'),
      createEmptyInstance: Occurrence.$_createMessage)
    ..p<$core.int>(1, _omitFieldNames ? '' : 'range', $pb.PbFieldType.K3)
    ..aOS(2, _omitFieldNames ? '' : 'symbol')
    ..aI(3, _omitFieldNames ? '' : 'symbolRoles')
    ..aOM<SingleLineRange>(8, _omitFieldNames ? '' : 'singleLineRange',
        subBuilder: SingleLineRange.$_createMessage)
    ..aOM<MultiLineRange>(9, _omitFieldNames ? '' : 'multiLineRange',
        subBuilder: MultiLineRange.$_createMessage)
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Occurrence clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  Occurrence copyWith(void Function(Occurrence) updates) =>
      super.copyWith((message) => updates(message as Occurrence)) as Occurrence;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use Occurrence() / Occurrence.new instead')
  static Occurrence create() => Occurrence._();
  static $pb.GeneratedMessage $_createMessage() => Occurrence._();
  @$core.override
  Occurrence createEmptyInstance() => Occurrence._();
  @$core.pragma('dart2js:noInline')
  static Occurrence getDefault() => _defaultInstance ??=
      $pb.GeneratedMessage.$_defaultFor<Occurrence>(Occurrence.$_createMessage);
  static Occurrence? _defaultInstance;

  @$pb.TagNumber(1)
  $pb.PbList<$core.int> get range => $_getList(0);

  @$pb.TagNumber(2)
  $core.String get symbol => $_getSZ(1);
  @$pb.TagNumber(2)
  set symbol($core.String value) => $_setString(1, value);
  @$pb.TagNumber(2)
  $core.bool hasSymbol() => $_has(1);
  @$pb.TagNumber(2)
  void clearSymbol() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.int get symbolRoles => $_getIZ(2);
  @$pb.TagNumber(3)
  set symbolRoles($core.int value) => $_setSignedInt32(2, value);
  @$pb.TagNumber(3)
  $core.bool hasSymbolRoles() => $_has(2);
  @$pb.TagNumber(3)
  void clearSymbolRoles() => $_clearField(3);

  @$pb.TagNumber(8)
  SingleLineRange get singleLineRange => $_getN(3);
  @$pb.TagNumber(8)
  set singleLineRange(SingleLineRange value) => $_setField(8, value);
  @$pb.TagNumber(8)
  $core.bool hasSingleLineRange() => $_has(3);
  @$pb.TagNumber(8)
  void clearSingleLineRange() => $_clearField(8);
  @$pb.TagNumber(8)
  SingleLineRange ensureSingleLineRange() => $_ensure(3);

  @$pb.TagNumber(9)
  MultiLineRange get multiLineRange => $_getN(4);
  @$pb.TagNumber(9)
  set multiLineRange(MultiLineRange value) => $_setField(9, value);
  @$pb.TagNumber(9)
  $core.bool hasMultiLineRange() => $_has(4);
  @$pb.TagNumber(9)
  void clearMultiLineRange() => $_clearField(9);
  @$pb.TagNumber(9)
  MultiLineRange ensureMultiLineRange() => $_ensure(4);
}

class SingleLineRange extends $pb.GeneratedMessage {
  factory SingleLineRange({
    $core.int? line,
    $core.int? startCharacter,
    $core.int? endCharacter,
  }) {
    final result = SingleLineRange._();
    if (line != null) result.line = line;
    if (startCharacter != null) result.startCharacter = startCharacter;
    if (endCharacter != null) result.endCharacter = endCharacter;
    return result;
  }

  SingleLineRange._();

  factory SingleLineRange.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SingleLineRange()..mergeFromBuffer(data, registry);
  factory SingleLineRange.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      SingleLineRange()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'SingleLineRange',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'scip'),
      createEmptyInstance: SingleLineRange.$_createMessage)
    ..aI(1, _omitFieldNames ? '' : 'line')
    ..aI(2, _omitFieldNames ? '' : 'startCharacter')
    ..aI(3, _omitFieldNames ? '' : 'endCharacter')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SingleLineRange clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  SingleLineRange copyWith(void Function(SingleLineRange) updates) =>
      super.copyWith((message) => updates(message as SingleLineRange))
          as SingleLineRange;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use SingleLineRange() / SingleLineRange.new instead')
  static SingleLineRange create() => SingleLineRange._();
  static $pb.GeneratedMessage $_createMessage() => SingleLineRange._();
  @$core.override
  SingleLineRange createEmptyInstance() => SingleLineRange._();
  @$core.pragma('dart2js:noInline')
  static SingleLineRange getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<SingleLineRange>(
          SingleLineRange.$_createMessage);
  static SingleLineRange? _defaultInstance;

  @$pb.TagNumber(1)
  $core.int get line => $_getIZ(0);
  @$pb.TagNumber(1)
  set line($core.int value) => $_setSignedInt32(0, value);
  @$pb.TagNumber(1)
  $core.bool hasLine() => $_has(0);
  @$pb.TagNumber(1)
  void clearLine() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.int get startCharacter => $_getIZ(1);
  @$pb.TagNumber(2)
  set startCharacter($core.int value) => $_setSignedInt32(1, value);
  @$pb.TagNumber(2)
  $core.bool hasStartCharacter() => $_has(1);
  @$pb.TagNumber(2)
  void clearStartCharacter() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.int get endCharacter => $_getIZ(2);
  @$pb.TagNumber(3)
  set endCharacter($core.int value) => $_setSignedInt32(2, value);
  @$pb.TagNumber(3)
  $core.bool hasEndCharacter() => $_has(2);
  @$pb.TagNumber(3)
  void clearEndCharacter() => $_clearField(3);
}

class MultiLineRange extends $pb.GeneratedMessage {
  factory MultiLineRange({
    $core.int? startLine,
    $core.int? startCharacter,
    $core.int? endLine,
    $core.int? endCharacter,
  }) {
    final result = MultiLineRange._();
    if (startLine != null) result.startLine = startLine;
    if (startCharacter != null) result.startCharacter = startCharacter;
    if (endLine != null) result.endLine = endLine;
    if (endCharacter != null) result.endCharacter = endCharacter;
    return result;
  }

  MultiLineRange._();

  factory MultiLineRange.fromBuffer($core.List<$core.int> data,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MultiLineRange()..mergeFromBuffer(data, registry);
  factory MultiLineRange.fromJson($core.String json,
          [$pb.ExtensionRegistry registry = $pb.ExtensionRegistry.EMPTY]) =>
      MultiLineRange()..mergeFromJson(json, registry);

  static final $pb.BuilderInfo _i = $pb.BuilderInfo(
      _omitMessageNames ? '' : 'MultiLineRange',
      package: const $pb.PackageName(_omitMessageNames ? '' : 'scip'),
      createEmptyInstance: MultiLineRange.$_createMessage)
    ..aI(1, _omitFieldNames ? '' : 'startLine')
    ..aI(2, _omitFieldNames ? '' : 'startCharacter')
    ..aI(3, _omitFieldNames ? '' : 'endLine')
    ..aI(4, _omitFieldNames ? '' : 'endCharacter')
    ..hasRequiredFields = false;

  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MultiLineRange clone() => deepCopy();
  @$core.Deprecated('See https://github.com/google/protobuf.dart/issues/998.')
  MultiLineRange copyWith(void Function(MultiLineRange) updates) =>
      super.copyWith((message) => updates(message as MultiLineRange))
          as MultiLineRange;

  @$core.override
  $pb.BuilderInfo get info_ => _i;

  @$core.pragma('dart2js:noInline')
  @$core.Deprecated('Use MultiLineRange() / MultiLineRange.new instead')
  static MultiLineRange create() => MultiLineRange._();
  static $pb.GeneratedMessage $_createMessage() => MultiLineRange._();
  @$core.override
  MultiLineRange createEmptyInstance() => MultiLineRange._();
  @$core.pragma('dart2js:noInline')
  static MultiLineRange getDefault() =>
      _defaultInstance ??= $pb.GeneratedMessage.$_defaultFor<MultiLineRange>(
          MultiLineRange.$_createMessage);
  static MultiLineRange? _defaultInstance;

  @$pb.TagNumber(1)
  $core.int get startLine => $_getIZ(0);
  @$pb.TagNumber(1)
  set startLine($core.int value) => $_setSignedInt32(0, value);
  @$pb.TagNumber(1)
  $core.bool hasStartLine() => $_has(0);
  @$pb.TagNumber(1)
  void clearStartLine() => $_clearField(1);

  @$pb.TagNumber(2)
  $core.int get startCharacter => $_getIZ(1);
  @$pb.TagNumber(2)
  set startCharacter($core.int value) => $_setSignedInt32(1, value);
  @$pb.TagNumber(2)
  $core.bool hasStartCharacter() => $_has(1);
  @$pb.TagNumber(2)
  void clearStartCharacter() => $_clearField(2);

  @$pb.TagNumber(3)
  $core.int get endLine => $_getIZ(2);
  @$pb.TagNumber(3)
  set endLine($core.int value) => $_setSignedInt32(2, value);
  @$pb.TagNumber(3)
  $core.bool hasEndLine() => $_has(2);
  @$pb.TagNumber(3)
  void clearEndLine() => $_clearField(3);

  @$pb.TagNumber(4)
  $core.int get endCharacter => $_getIZ(3);
  @$pb.TagNumber(4)
  set endCharacter($core.int value) => $_setSignedInt32(3, value);
  @$pb.TagNumber(4)
  $core.bool hasEndCharacter() => $_has(3);
  @$pb.TagNumber(4)
  void clearEndCharacter() => $_clearField(4);
}

const $core.bool _omitFieldNames =
    $core.bool.fromEnvironment('protobuf.omit_field_names');
const $core.bool _omitMessageNames =
    $core.bool.fromEnvironment('protobuf.omit_message_names');
