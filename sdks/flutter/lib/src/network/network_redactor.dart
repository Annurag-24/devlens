abstract final class NetworkRedactor {
  static const String redactedValue = '[REDACTED]';

  static Map<String, String> redactHeaders(
    Map<String, String> headers,
    List<String> redactedKeys,
  ) {
    return {
      for (final entry in headers.entries)
        entry.key: redactedKeys.any((k) => k.toLowerCase() == entry.key.toLowerCase())
            ? redactedValue
            : entry.value,
    };
  }

  static Map<String, String> redactQueryParams(
    Map<String, String> params,
    List<String> redactedKeys,
  ) {
    return {
      for (final entry in params.entries)
        entry.key: redactedKeys.any((k) => k.toLowerCase() == entry.key.toLowerCase())
            ? redactedValue
            : entry.value,
    };
  }

  /// Returns (truncatedBody, wasTruncated).
  static (String?, bool) truncateBody(String? body, int maxBytes) {
    if (body == null) return (null, false);
    if (body.length <= maxBytes) return (body, false);
    return (body.substring(0, maxBytes), true);
  }

  /// Returns true if body contains >10% non-printable characters.
  static bool isBinaryBody(String? body) {
    if (body == null || body.isEmpty) return false;
    final nonPrintable = body.codeUnits.where((c) => c < 32 && c != 9 && c != 10 && c != 13).length;
    return nonPrintable / body.length > 0.1;
  }
}
