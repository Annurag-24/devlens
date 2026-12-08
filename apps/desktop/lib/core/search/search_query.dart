enum SearchScope { all, network, logs, database, custom }

class SearchQuery {
  const SearchQuery({
    required this.text,
    this.scope = SearchScope.all,
    this.sessionId,
    this.limit = 50,
  });

  final String text;
  final SearchScope scope;
  final String? sessionId;
  final int limit;

  bool get isEmpty => text.trim().isEmpty;
}
