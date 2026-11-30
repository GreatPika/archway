// Shape-only projections over each caller's independently decoded config.
// Return the original objects; acquisition and admission policy stay at callers.
Map<Object?, Object?>? packageConfigMap(Object? value) =>
    value is Map<Object?, Object?> ? value : null;

Map<Object?, Object?>? version2PackageConfigMap(Object? value) {
  final config = packageConfigMap(value);
  return config != null && config['configVersion'] == 2 ? config : null;
}

List<Object?>? packageConfigEntries(Map<Object?, Object?> config) {
  final entries = config['packages'];
  return entries is List<Object?> ? entries : null;
}
