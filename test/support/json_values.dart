Map<String, Object?> jsonObject(Object? value) => value as Map<String, Object?>;

List<Map<String, Object?>> jsonObjects(Object? value) =>
    (value as List<Object?>).cast<Map<String, Object?>>();
