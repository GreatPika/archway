/// The outcome of one supplier's origin proof, before location rules apply.
/// Missing evidence is unresolved, distinct from an inapplicable proof source.
class OriginProof<T extends Object, C> {
  final T? value;
  final bool notApplicable;
  final List<C> causes;

  const OriginProof.proven(T this.value)
    : notApplicable = false,
      causes = const [];

  const OriginProof.notApplicable([this.causes = const []])
    : value = null,
      notApplicable = true;

  OriginProof.unresolved(Iterable<C> causes, String Function(C) key)
    : value = null,
      notApplicable = false,
      causes = normalizeOriginCauses(causes, key);
}

/// Retain the first cause for each supplier key, then order by those keys.
List<C> normalizeOriginCauses<C>(Iterable<C> causes, String Function(C) key) {
  final unique = <String, C>{};
  for (final cause in causes) {
    unique.putIfAbsent(key(cause), () => cause);
  }
  return List.unmodifiable(
    (unique.keys.toList()..sort()).map((key) => unique[key]!),
  );
}
