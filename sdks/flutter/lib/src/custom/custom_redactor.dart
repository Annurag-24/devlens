class CustomRedactor {
  static const _sensitiveKeys = {
    'password', 'token', 'secret', 'key', 'auth', 'credential',
    'api_key', 'apikey', 'private', 'ssn', 'card', 'cvv', 'pin',
  };

  Map<String, Object?> redactAttributes(Map<String, Object?> attributes) {
    if (attributes.isEmpty) return attributes;
    return {
      for (final entry in attributes.entries)
        entry.key: _isSensitiveKey(entry.key) ? '[REDACTED]' : entry.value,
    };
  }

  String? redactString(String? value) {
    if (value == null) return null;
    return value.length > 1000 ? '${value.substring(0, 1000)}[TRUNCATED]' : value;
  }

  bool _isSensitiveKey(String key) {
    final lower = key.toLowerCase();
    return _sensitiveKeys.any((s) => lower.contains(s));
  }
}
