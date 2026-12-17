/// A normalized literal selector admitted from the closed policy shape.
typedef DirectSelector = ({String kind, String value, String? entry});

class DirectDependencyRule {
  final String id;
  final String pointer;
  final List<DirectSelector> sources;
  final List<DirectSelector> targets;
  final Set<String> exceptions;

  DirectDependencyRule(
    this.id,
    this.pointer,
    Iterable<DirectSelector> sources,
    Iterable<DirectSelector> targets,
    Iterable<String> exceptions,
  ) : sources = List.unmodifiable(sources),
      targets = List.unmodifiable(targets),
      exceptions = Set.unmodifiable(exceptions);
}

typedef DirectMatches = ({List<DirectDependencyRule> rules, bool needsEntry});

/// One immutable generation indexes targets; each visit examines matched buckets.
// Local and named queries share ordinals, source exceptions and the same frozen target generation.
// Splitting the index owner would duplicate admission and ordering state.
// ignore: weighted-methods-per-class
class DirectDependencyRules {
  final Map<String, List<int>> _files;
  final List<_DirectoryBucket> _directories;
  final Map<String, List<int>> _modules;
  final Map<String, List<int>> _keys;
  final Map<String, Map<String, List<int>>> _entries;
  final List<DirectDependencyRule> _rules;

  // One admission traversal assigns stable ordinals and freezes all target-kind buckets together.
  // Keeping publication here prevents a partly mutable indexed generation from escaping.
  // ignore: halstead-volume, source-lines-of-code
  factory DirectDependencyRules(Iterable<DirectDependencyRule> input) {
    final rules = List<DirectDependencyRule>.unmodifiable(input);
    final files = <String, List<int>>{};
    final directories = <_DirectoryBucket>[];
    final modules = <String, List<int>>{};
    final keys = <String, List<int>>{};
    final entries = <String, Map<String, List<int>>>{};
    for (final (ordinal, rule) in rules.indexed) {
      for (final target in rule.targets) {
        if (target.kind == 'path' && target.value.endsWith('/')) {
          _indexDirectory(directories, target.value, ordinal);
          continue;
        }
        final bucket = switch (target.kind) {
          'module' => modules,
          'path' => files,
          _ =>
            target.entry == null
                ? keys
                : entries.putIfAbsent(target.value, () => {}),
        };
        bucket.putIfAbsent(target.entry ?? target.value, () => []).add(ordinal);
      }
    }
    Map<String, List<int>> freeze(Map<String, List<int>> buckets) =>
        Map.unmodifiable(
          buckets.map(
            (key, value) => MapEntry(key, List<int>.unmodifiable(value)),
          ),
        );
    return DirectDependencyRules._(
      rules,
      freeze(files),
      List.unmodifiable([
        for (final bucket in directories)
          (
            children: Map<String, int>.unmodifiable(bucket.children),
            rules: List<int>.unmodifiable(bucket.rules),
          ),
      ]),
      freeze(modules),
      freeze(keys),
      Map.unmodifiable(
        entries.map((key, value) => MapEntry(key, freeze(value))),
      ),
    );
  }

  DirectDependencyRules._(
    this._rules,
    this._files,
    this._directories,
    this._modules,
    this._keys,
    this._entries,
  );

  bool get isEmpty => _rules.isEmpty;
  Iterable<String> get entryFileKeys => _entries.keys;

  DirectMatches local(
    String source,
    String target,
    String? Function(String) owner,
    bool Function(String, String) inSubsystem,
  ) {
    if (isEmpty) return (rules: const [], needsEntry: false);
    final candidates = <int>{...?_files[target]};
    if (_modules.isNotEmpty) {
      candidates.addAll(_modules[owner(target)] ?? const []);
    }
    candidates.addAll(_directoryCandidates(target));
    return (
      rules: _applicable(candidates, source, owner, inSubsystem),
      needsEntry: false,
    );
  }

  Iterable<int> _directoryCandidates(String target) sync* {
    if (_directories.isEmpty) return;
    yield* _directories.first.rules;
    var node = 0;
    final components = target.split('/');
    for (var index = 0; index < components.length - 1; index++) {
      final child = _directories[node].children[components[index]];
      if (child == null) return;
      node = child;
      yield* _directories[node].rules;
    }
  }

  DirectMatches named(
    String source,
    ({String key, String? entry}) target,
    String? Function(String) owner,
    bool Function(String, String) inSubsystem,
  ) {
    if (isEmpty) return (rules: const [], needsEntry: false);
    final known = <int>{...?_keys[target.key]};
    final entries = _entries[target.key];
    if (target.entry != null) known.addAll(entries?[target.entry] ?? const []);
    final matched = _applicable(known, source, owner, inSubsystem);
    var needsEntry = false;
    if (target.entry == null && entries != null) {
      final pending = <int>{for (final ordinals in entries.values) ...ordinals}
        ..removeAll(known);
      needsEntry = _applicable(pending, source, owner, inSubsystem).isNotEmpty;
    }
    return (rules: matched, needsEntry: needsEntry);
  }

  List<DirectDependencyRule> _applicable(
    Set<int> candidates,
    String source,
    String? Function(String) owner,
    bool Function(String, String) inSubsystem,
  ) {
    final result = <DirectDependencyRule>[];
    final ordered = candidates.toList()..sort();
    String? sourceOwner;
    var classified = false;
    for (final ordinal in ordered) {
      final rule = _rules[ordinal];
      if (rule.exceptions.contains(source)) continue;
      for (final selector in rule.sources) {
        if (selector.kind != 'path' && !classified) {
          sourceOwner = owner(source);
          classified = true;
        }
        final matches = _directSourceMatches(
          selector,
          source,
          sourceOwner,
          inSubsystem,
        );
        if (matches) {
          result.add(rule);
          break;
        }
      }
    }
    return result;
  }
}

bool _directSourceMatches(
  DirectSelector selector,
  String source,
  String? sourceOwner,
  bool Function(String, String) inSubsystem,
) => switch (selector.kind) {
  'path' =>
    selector.value == './' ||
        (selector.value.endsWith('/')
            ? source.startsWith(selector.value)
            : source == selector.value),
  'module' => sourceOwner == selector.value,
  _ => sourceOwner != null && inSubsystem(sourceOwner, selector.value),
};

typedef _DirectoryBucket = ({Map<String, int> children, List<int> rules});

void _indexDirectory(List<_DirectoryBucket> nodes, String path, int ordinal) {
  if (nodes.isEmpty) nodes.add((children: {}, rules: []));
  var node = 0;
  if (path != './') {
    for (final component in path.split('/')) {
      if (component.isEmpty) continue;
      final child = nodes[node].children[component];
      if (child != null) {
        node = child;
      } else {
        final next = nodes.length;
        nodes[node].children[component] = next;
        nodes.add((children: {}, rules: []));
        node = next;
      }
    }
  }
  nodes[node].rules.add(ordinal);
}
