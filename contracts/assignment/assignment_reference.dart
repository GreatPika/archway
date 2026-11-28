/// Finite decision model, not a simulation or certification of a language SDK.
String assign(Map<String, Object?> file) {
  if (file['supported_source'] != true) return 'unsupported';
  if (file['discovery_complete'] != true) return 'failed';
  final candidates = {
    for (final candidate
        in (file['candidates'] as List<Object?>).cast<Map<String, Object?>>())
      (candidate['project_id'], candidate['context_id']),
  };
  return candidates.isEmpty
      ? 'missing'
      : candidates.length == 1
      ? 'assigned'
      : 'ambiguous';
}
