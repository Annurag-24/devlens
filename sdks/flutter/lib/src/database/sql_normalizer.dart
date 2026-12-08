/// Best-effort SQL normalization using regex substitution.
///
/// Limitations: This is NOT a full SQL parser. Complex SQL with nested
/// subqueries, multiline literals, or non-standard dialects may not be
/// normalized correctly. The original query is never modified or executed.
class SqlNormalizer {
  // Matches single-quoted string literals (handles escaped quotes '').
  static final _stringLiteral = RegExp(r"'(?:[^']|'')*'");
  // Matches numeric literals (integers and decimals) in value positions.
  static final _numericLiteral = RegExp(r'(?<=[=<>,(]\s*)\b\d+(?:\.\d+)?\b');
  // Matches NULL literals in value positions.
  static final _nullLiteral = RegExp(r'(?<=[=<>(,]\s*)\bNULL\b', caseSensitive: false);

  static final _fromClause = RegExp(r'\bFROM\s+(\w+)', caseSensitive: false);
  static final _joinClause = RegExp(r'\bJOIN\s+(\w+)', caseSensitive: false);
  static final _intoClause = RegExp(r'\bINTO\s+(\w+)', caseSensitive: false);
  static final _updateClause = RegExp(r'\bUPDATE\s+(\w+)', caseSensitive: false);

  /// Returns the SQL with string and numeric literals replaced by `?`.
  static String normalize(String sql) {
    if (sql.isEmpty) return sql;
    var result = sql.replaceAll(_stringLiteral, '?');
    result = result.replaceAll(_numericLiteral, '?');
    result = result.replaceAll(_nullLiteral, '?');
    return result.trim();
  }

  /// Best-effort extraction of referenced table names from a SQL statement.
  /// Returns an empty list when extraction is unreliable.
  static List<String> extractTableNames(String sql) {
    if (sql.isEmpty) return const [];
    final tables = <String>{};

    for (final match in _fromClause.allMatches(sql)) {
      final t = match.group(1);
      if (t != null) tables.add(t.toLowerCase());
    }
    for (final match in _joinClause.allMatches(sql)) {
      final t = match.group(1);
      if (t != null) tables.add(t.toLowerCase());
    }
    for (final match in _intoClause.allMatches(sql)) {
      final t = match.group(1);
      if (t != null) tables.add(t.toLowerCase());
    }
    for (final match in _updateClause.allMatches(sql)) {
      final t = match.group(1);
      if (t != null) tables.add(t.toLowerCase());
    }

    return tables.toList();
  }

  /// Infer the query operation from the leading SQL keyword.
  static String inferOperation(String sql) {
    final trimmed = sql.trimLeft().toLowerCase();
    if (trimmed.startsWith('select')) return 'select';
    if (trimmed.startsWith('insert')) return 'insert';
    if (trimmed.startsWith('update')) return 'update';
    if (trimmed.startsWith('delete')) return 'delete';
    if (trimmed.startsWith('create table')) return 'createTable';
    if (trimmed.startsWith('drop table')) return 'dropTable';
    if (trimmed.startsWith('pragma')) return 'pragma';
    return 'other';
  }
}
