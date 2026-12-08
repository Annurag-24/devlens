class SearchResult {
  const SearchResult({
    required this.module,
    required this.eventId,
    required this.sessionId,
    required this.title,
    required this.excerpt,
    required this.timestamp,
  });

  final String module;
  final String eventId;
  final String sessionId;
  final String title;
  final String excerpt;
  final DateTime timestamp;
}
