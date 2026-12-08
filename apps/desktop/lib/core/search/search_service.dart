import 'package:logging/logging.dart';

import '../storage/database/app_database.dart';
import 'search_query.dart';
import 'search_result.dart';

class SearchService {
  SearchService({required AppDatabase db, required Logger log})
      : _db = db,
        _log = log;

  final AppDatabase _db;
  final Logger _log;

  Future<List<SearchResult>> search(SearchQuery query) async {
    if (query.isEmpty) return [];

    final term =
        '%${query.text.replaceAll('%', '\\%').replaceAll('_', '\\_')}%';
    final results = <SearchResult>[];

    try {
      if (query.scope == SearchScope.all ||
          query.scope == SearchScope.network) {
        results.addAll(await _searchNetwork(term, query));
      }
      if (query.scope == SearchScope.all || query.scope == SearchScope.logs) {
        results.addAll(await _searchLogs(term, query));
      }
      if (query.scope == SearchScope.all ||
          query.scope == SearchScope.database) {
        results.addAll(await _searchDatabase(term, query));
      }
      if (query.scope == SearchScope.all || query.scope == SearchScope.custom) {
        results.addAll(await _searchCustomEvents(term, query));
      }
    } catch (e) {
      _log.warning('Search failed: $e');
    }

    results.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return results.take(query.limit).toList();
  }

  Future<List<SearchResult>> _searchNetwork(
      String term, SearchQuery query) async {
    final whereArgs =
        query.sessionId != null ? [query.sessionId!, term, term] : [term, term];
    final where = query.sessionId != null
        ? 'session_id = ? AND (url LIKE ? OR error_message LIKE ?)'
        : '(url LIKE ? OR error_message LIKE ?)';

    final rows = await _db.db.query(
      'network_records',
      columns: [
        'request_id',
        'session_id',
        'method',
        'url',
        'status_code',
        'request_timestamp'
      ],
      where: where,
      whereArgs: whereArgs,
      orderBy: 'request_timestamp DESC',
      limit: query.limit,
    );

    return rows
        .map((r) => SearchResult(
              module: 'network',
              eventId: r['request_id'] as String,
              sessionId: r['session_id'] as String,
              title: '${r['method']} ${r['url']}',
              excerpt: '${r['status_code'] ?? 'pending'}',
              timestamp: DateTime.fromMillisecondsSinceEpoch(
                  r['request_timestamp'] as int,
                  isUtc: true),
            ))
        .toList();
  }

  Future<List<SearchResult>> _searchLogs(String term, SearchQuery query) async {
    final whereArgs =
        query.sessionId != null ? [query.sessionId!, term] : [term];
    final where = query.sessionId != null
        ? 'session_id = ? AND message LIKE ?'
        : 'message LIKE ?';

    final rows = await _db.db.query(
      'logs',
      columns: [
        'log_id',
        'session_id',
        'level',
        'message',
        'logger_name',
        'timestamp'
      ],
      where: where,
      whereArgs: whereArgs,
      orderBy: 'timestamp DESC',
      limit: query.limit,
    );

    return rows
        .map((r) => SearchResult(
              module: 'logs',
              eventId: r['log_id'] as String,
              sessionId: r['session_id'] as String,
              title:
                  '[${(r['level'] as String).toUpperCase()}] ${r['logger_name']}',
              excerpt: r['message'] as String,
              timestamp: DateTime.fromMillisecondsSinceEpoch(
                  r['timestamp'] as int,
                  isUtc: true),
            ))
        .toList();
  }

  Future<List<SearchResult>> _searchDatabase(
      String term, SearchQuery query) async {
    final whereArgs =
        query.sessionId != null ? [query.sessionId!, term] : [term];
    final where = query.sessionId != null
        ? 'session_id = ? AND normalized_sql LIKE ?'
        : 'normalized_sql LIKE ?';

    final rows = await _db.db.query(
      'db_queries',
      columns: [
        'query_id',
        'session_id',
        'operation',
        'normalized_sql',
        'started_at'
      ],
      where: where,
      whereArgs: whereArgs,
      orderBy: 'started_at DESC',
      limit: query.limit,
    );

    return rows
        .map((r) => SearchResult(
              module: 'database',
              eventId: r['query_id'] as String,
              sessionId: r['session_id'] as String,
              title: (r['operation'] as String).toUpperCase(),
              excerpt: r['normalized_sql'] as String? ?? '',
              timestamp: DateTime.fromMillisecondsSinceEpoch(
                  r['started_at'] as int,
                  isUtc: true),
            ))
        .toList();
  }

  Future<List<SearchResult>> _searchCustomEvents(
      String term, SearchQuery query) async {
    final whereArgs =
        query.sessionId != null ? [query.sessionId!, term, term] : [term, term];
    final where = query.sessionId != null
        ? 'session_id = ? AND (event_name LIKE ? OR description LIKE ?)'
        : '(event_name LIKE ? OR description LIKE ?)';

    final rows = await _db.db.query(
      'custom_events',
      columns: [
        'event_id',
        'session_id',
        'event_name',
        'event_type',
        'category',
        'timestamp'
      ],
      where: where,
      whereArgs: whereArgs,
      orderBy: 'timestamp DESC',
      limit: query.limit,
    );

    return rows
        .map((r) => SearchResult(
              module: 'custom',
              eventId: r['event_id'] as String,
              sessionId: r['session_id'] as String,
              title: r['event_name'] as String,
              excerpt: r['category'] as String? ?? r['event_type'] as String,
              timestamp: DateTime.fromMillisecondsSinceEpoch(
                  r['timestamp'] as int,
                  isUtc: true),
            ))
        .toList();
  }
}
