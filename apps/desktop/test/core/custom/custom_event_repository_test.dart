import 'package:devlens_desktop/core/custom/custom_event_repository.dart';
import 'package:devlens_desktop/core/storage/database/app_database.dart';
import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logging/logging.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('CustomEventRepository', () {
    late AppDatabase db;
    late CustomEventRepository repo;

    setUp(() async {
      db = await AppDatabase.openForTesting();
      repo = CustomEventRepository(db: db, log: Logger('test'));
    });

    tearDown(() async {
      await db.db.close();
    });

    test('inserts a track event and retrieves it', () async {
      final event = CustomEvent(
        eventId: 'e1',
        eventName: 'checkout_started',
        eventType: 'track',
        category: 'commerce',
        timestamp: _fixedTs,
      );

      await repo.insertEvent(event, 'sess-1');
      final records = await repo.getEvents(sessionId: 'sess-1');

      expect(records.length, 1);
      expect(records.first.eventName, 'checkout_started');
      expect(records.first.eventType, 'track');
      expect(records.first.category, 'commerce');
    });

    test('filters by eventType', () async {
      await repo.insertEvent(
        CustomEvent(
            eventId: 'e1',
            eventName: 'track_evt',
            eventType: 'track',
            timestamp: _fixedTs),
        'sess-1',
      );
      await repo.insertEvent(
        CustomEvent(
            eventId: 'e2',
            eventName: 'breadcrumb_evt',
            eventType: 'breadcrumb',
            timestamp: _fixedTs),
        'sess-1',
      );

      final tracks =
          await repo.getEvents(sessionId: 'sess-1', eventType: 'track');
      expect(tracks.length, 1);
      expect(tracks.first.eventType, 'track');
    });

    test('duplicate event_id is ignored (UNIQUE constraint)', () async {
      final event = CustomEvent(
        eventId: 'e-dup',
        eventName: 'evt',
        eventType: 'track',
        timestamp: _fixedTs,
      );
      await repo.insertEvent(event, 'sess-1');
      await repo.insertEvent(event, 'sess-1');

      final records = await repo.getEvents(sessionId: 'sess-1');
      expect(records.length, 1);
    });

    test('deleteBySession removes only that session', () async {
      await repo.insertEvent(
        CustomEvent(
            eventId: 'e1',
            eventName: 'evt1',
            eventType: 'track',
            timestamp: _fixedTs),
        'sess-A',
      );
      await repo.insertEvent(
        CustomEvent(
            eventId: 'e2',
            eventName: 'evt2',
            eventType: 'track',
            timestamp: _fixedTs),
        'sess-B',
      );

      await repo.deleteBySession('sess-A');
      final remaining = await repo.getEvents(sessionId: 'sess-A');
      expect(remaining, isEmpty);

      final sessB = await repo.getEvents(sessionId: 'sess-B');
      expect(sessB.length, 1);
    });
  });
}

final _fixedTs = DateTime.utc(2024, 1, 15, 10, 30);
