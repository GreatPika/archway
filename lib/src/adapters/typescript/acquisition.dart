import 'package:path/path.dart' as p;

import '../../core/assessment/project_evidence.dart';
import 'targets.dart';

const _noncanonical = DependencyFinding(
  'NONCANONICAL_DEPENDENCY_URI',
  'Expected a canonical dependency URI.',
  '/structure/strict_modules',
);
const _script = DependencyFinding(
  'MODULE_IDENTITY_MISSING',
  'Expected an independent module.',
  '/structure/strict_modules',
);
final _relations = {
  for (final label in [
    'import',
    'export',
    'import_type',
    'dynamic_import',
    'require',
    'reference',
  ])
    label: DependencyRelation(label, participatesInGraph: true),
};

/// Validate native slots and complete all fallible attribution before each pair
/// reaches the existing recorder. A later failure retains the committed prefix.
// The ordered cell loop and its failure/finally brackets jointly retain the
// committed prefix and all observations. Five independent phase inputs are
// explicit rather than introducing a second configuration object.
// ignore: cyclomatic-complexity, halstead-volume, number-of-parameters, source-lines-of-code, maintainability-index
Future<void> collectTypeScriptFacts(
  ProjectEvidence evidence,
  Map<String, Object?> result,
  Map<String, String> sources,
  bool Function() cancelled, {
  required bool builtinSelectionComplete,
}) async {
  if (result.length != 3 ||
      result['cells'] is! List<Object?> ||
      result['positions'] is! List<Object?> ||
      result['refusals'] is! List<Object?>) {
    throw const FormatException('Invalid TypeScript acquisition result.');
  }
  final cells = evidence.cells.toList();
  final descriptors = {
    for (final context in evidence.admission)
      context.contextId: context.descriptor,
  };
  final native = result['cells'] as List<Object?>;
  final positions = result['positions'] as List<Object?>;
  if (native.length != cells.length) {
    throw const FormatException('Missing TypeScript cells.');
  }
  final targets = TypeScriptTargets(
    evidence,
    cancelled,
    builtinSelectionComplete:
        builtinSelectionComplete &&
        (result['refusals'] as List<Object?>).isEmpty,
  );
  var offset = 0;
  try {
    for (var i = 0; i < cells.length; i++) {
      if (cancelled()) return;
      final cell = cells[i];
      final recorder = CellRecorder(evidence, cell);
      try {
        final raw = _cellIdentity(native[i], cell, (
          config: descriptors[cell.contextId]?['config'],
          offset: offset,
          available: positions.length - offset,
        ));
        final text = sources['/project/${cell.file}'];
        if (text == null) {
          throw const FormatException('Missing TypeScript source.');
        }
        final count = raw['count']! as int;
        final collector = _CellCollector(recorder, targets, text, (
          values: positions,
          offset: offset,
          count: count,
        ));
        await collector.collect(raw);
        if (cancelled()) return;
        offset += count;
        collector.gaps(raw['gaps']! as List<Object?>);
        if ((result['refusals'] as List<Object?>).isNotEmpty) {
          collector.unknown(
            'TYPESCRIPT_INPUT_UNAVAILABLE',
            'TypeScript compiler input was refused.',
          );
        }
      } on Object {
        recorder.failure(
          EvidenceDiagnostic(
            'TYPESCRIPT_ANALYSIS_FAILED',
            'TypeScript acquisition could not validate the next fact.',
            path: cell.file,
          ),
        );
        rethrow;
      }
    }
    if (offset != positions.length) {
      throw const FormatException('Unattributed TypeScript positions.');
    }
  } finally {
    evidence.observations.addAll(targets.inputs.observations);
  }
}

// This closed cell receipt binds one issued identity to its contiguous slots.
// ignore: cyclomatic-complexity
Map<String, Object?> _cellIdentity(
  Object? raw,
  SourceCell cell,
  ({Object? config, int offset, int available}) expected,
) {
  if (raw is! Map<String, Object?> ||
      raw.length != 9 ||
      raw['context'] != cell.contextId ||
      raw['config'] != '/project/${expected.config}' ||
      raw['source'] != '/project/${cell.file}' ||
      raw['first'] != expected.offset ||
      raw['count'] is! int ||
      (raw['count']! as int) < 0 ||
      (raw['count']! as int) > expected.available ||
      raw['module'] is! bool ||
      raw['declaration'] is! bool ||
      raw['ambient'] is! bool ||
      raw['gaps'] is! List<Object?>) {
    throw const FormatException('Invalid TypeScript cell identity.');
  }
  return raw;
}

/// One cell owns its line index and contiguous native positions until commit.
class _CellCollector {
  final CellRecorder recorder;
  final TypeScriptTargets targets;
  final String text;
  final List<int> lines;
  final ({List<Object?> values, int offset, int count}) positions;
  _CellCollector(this.recorder, this.targets, this.text, this.positions)
    : lines = _lineStarts(text);
  bool get strict => targets.evidence.request.option == 'strict_modules';

  // Cancellation brackets every fallible target proof before joint publication.
  // ignore: cyclomatic-complexity, halstead-volume
  Future<void> collect(Map<String, Object?> raw) async {
    recorder.begin();
    if (strict &&
        raw['module'] == false &&
        raw['declaration'] == false &&
        raw['ambient'] == false) {
      recorder.cell.finding = _script;
    }
    var previous = -1;
    for (var slot = 0; slot < positions.count; slot++) {
      if (targets.cancelled()) {
        recorder.incomplete();
        return;
      }
      final site = _position(
        positions.values[positions.offset + slot],
        text,
        lines,
        previous,
      );
      previous = site['start']! as int;
      if (site['candidate'] == true && site['binding'] == 'local') continue;
      final target = await targets.resolve(recorder.cell.file, site);
      if (targets.cancelled()) {
        recorder.incomplete();
        return;
      }
      final fact = _fact(site, target);
      if (target is DirectUnresolvedTarget) {
        unknown(
          'TYPESCRIPT_DEPENDENCY_UNRESOLVED',
          'TypeScript dependency selection or origin could not be proved.',
          range: directRangeWire(recorder.cell.file, fact.span),
        );
      }
      // All fallible attribution finishes before the joint fact/locus append.
      recorder.record(fact, previous);
    }
  }

  DirectDependencyFact _fact(Map<String, Object?> site, DirectTarget target) {
    final end = site['end']! as int;
    final endLine = _lineAt(lines, end);
    return DirectDependencyFact(
      contextId: recorder.cell.contextId,
      source: recorder.cell.file,
      span: (
        startLine: (site['line']! as int) + 1,
        startColumn: (site['character']! as int) + 1,
        endLine: endLine + 1,
        endColumn: end - lines[endLine] + 1,
      ),
      kind:
          _relations[site['kind']] ??
          (throw const FormatException('Unknown relation.')),
      specifier: site['specifier'] as String? ?? site['spelling']! as String,
      typeOnly: site['type_only']! as bool,
      branch: null,
      target: target,
      finding: strict && _noncanonicalSite(site, target) ? _noncanonical : null,
    );
  }

  void unknown(String code, String message, {Map<String, Object?>? range}) {
    recorder.incomplete();
    recorder.unknown(
      EvidenceDiagnostic(code, message, path: recorder.cell.file, range: range),
    );
  }

  // A syntax diagnostic has one closed shape and source-bounded UTF-16 range.
  // ignore: cyclomatic-complexity
  void gaps(List<Object?> values) {
    for (final gap in values) {
      if (gap is! Map<String, Object?> ||
          gap.length != 4 ||
          gap['kind'] != 'syntax' ||
          gap['code'] is! int ||
          gap['start'] is! int ||
          gap['end'] is! int ||
          (gap['start']! as int) < 0 ||
          (gap['end']! as int) < (gap['start']! as int) ||
          (gap['end']! as int) > text.length) {
        throw const FormatException('Invalid TypeScript syntax gap.');
      }
      unknown(
        'TYPESCRIPT_SYNTAX_UNAVAILABLE',
        'TypeScript source has syntax damage.',
      );
    }
  }
}

Map<String, Object?> _position(
  Object? value,
  String text,
  List<int> lines,
  int previous,
) {
  final raw = _positionShape(value);
  _positionRange(raw, text, lines, previous);
  _positionResolution(raw);
  return raw;
}

// Required fields and their primitive types are checked as one closed record.
// ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code
Map<String, Object?> _positionShape(Object? raw) {
  const fields = {
    'kind',
    'type_only',
    'specifier',
    'spelling',
    'branch',
    'start',
    'end',
    'line',
    'character',
    'reference',
    'candidate',
    'gap',
    'mode',
    'target',
    'original_path',
    'aliases',
    'binding',
  };
  if (raw is! Map<String, Object?> ||
      raw.keys.any((key) => !fields.contains(key)) ||
      !const [
        'kind',
        'type_only',
        'specifier',
        'spelling',
        'branch',
        'start',
        'end',
        'line',
        'character',
        'candidate',
      ].every(raw.containsKey) ||
      !_relations.containsKey(raw['kind']) ||
      raw['type_only'] is! bool ||
      raw['candidate'] is! bool ||
      (raw['specifier'] != null && raw['specifier'] is! String) ||
      raw['spelling'] is! String ||
      raw['branch'] != null ||
      raw['start'] is! int ||
      raw['end'] is! int ||
      raw['line'] is! int ||
      raw['character'] is! int) {
    throw const FormatException('Invalid TypeScript position.');
  }
  return raw;
}

void _positionRange(
  Map<String, Object?> raw,
  String text,
  List<int> lines,
  int previous,
) {
  final start = raw['start']! as int, end = raw['end']! as int;
  final spelling = raw['spelling']! as String;
  final line = _lineAt(lines, start);
  if (start < 0 ||
      start < previous ||
      end < start ||
      end > text.length ||
      end - start != spelling.length ||
      !text.startsWith(spelling, start) ||
      raw['line'] != line ||
      raw['character'] != start - lines[line]) {
    throw const FormatException('TypeScript source range mismatch.');
  }
}

// Optional native metadata has closed vocabularies and coherent combinations.
// Keeping its guards together prevents accepting one facet of a malformed fact.
// ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code, maintainability-index
void _positionResolution(Map<String, Object?> raw) {
  for (final key in const [
    'reference',
    'gap',
    'mode',
    'target',
    'original_path',
    'binding',
  ]) {
    if (raw[key] != null && raw[key] is! String) {
      throw const FormatException('Invalid TypeScript resolution field.');
    }
  }
  if ((raw['mode'] != null &&
          !const {
            'import',
            'require',
            'default',
            'path',
            'lib',
          }.contains(raw['mode'])) ||
      (raw['reference'] != null &&
          !const {'path', 'types', 'lib'}.contains(raw['reference'])) ||
      (raw['kind'] == 'reference') != (raw['reference'] != null)) {
    throw const FormatException('Invalid TypeScript resolution semantics.');
  }
  if (raw['aliases'] != null &&
      (raw['aliases'] is! List<Object?> ||
          (raw['aliases']! as List<Object?>).any((a) => a is! String))) {
    throw const FormatException('Invalid TypeScript aliases.');
  }
  if ((raw['gap'] != null &&
          !const {
            'missing_operand',
            'syntax',
            'computed_operand',
            'uncertain_binding',
            'unsupported_language',
            'unsupported_resolution',
            'unresolved',
            'unresolved_reference',
            'ambient_module',
          }.contains(raw['gap'])) ||
      (raw['binding'] != null &&
          !const {'local', 'global', 'uncertain'}.contains(raw['binding'])) ||
      (raw['candidate'] == true) != (raw['binding'] != null) ||
      (raw['candidate'] == true && raw['kind'] != 'require') ||
      (raw['target'] != null) != (raw['original_path'] != null) ||
      (raw['target'] != null &&
          (raw['target'] == '' ||
              raw['original_path'] == '' ||
              raw['gap'] != null))) {
    throw const FormatException('Incoherent TypeScript selection metadata.');
  }
}

List<int> _lineStarts(String text) {
  final result = <int>[0];
  for (var i = 0; i < text.length; i++) {
    final unit = text.codeUnitAt(i);
    if (unit == 13 && i + 1 < text.length && text.codeUnitAt(i + 1) == 10) i++;
    if (unit == 13 || unit == 10 || unit == 0x2028 || unit == 0x2029) {
      result.add(i + 1);
    }
  }
  return result;
}

int _lineAt(List<int> lines, int offset) {
  var low = 0, high = lines.length;
  while (low < high) {
    final middle = (low + high) ~/ 2;
    if (lines[middle] <= offset) {
      low = middle + 1;
    } else {
      high = middle;
    }
  }
  return low - 1;
}

bool _noncanonicalSite(Map<String, Object?> site, DirectTarget target) {
  final specifier = site['specifier'];
  if (specifier is! String) return false;
  if (target case DirectNamedTarget(dependencyKey: final key)
      when key.startsWith('node:')) {
    return !specifier.startsWith('node:');
  }
  if (!specifier.startsWith('./') && !specifier.startsWith('../')) return false;
  final normalized = p.posix.normalize(specifier);
  return specifier !=
      (normalized.startsWith('../') || normalized == '..'
          ? normalized
          : './$normalized');
}
