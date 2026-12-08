import 'package:devlens_protocol/devlens_protocol.dart';
import 'package:test/test.dart';

void main() {
  group('DatabaseSchemaEvent', () {
    final table = DatabaseTableSchema(
      name: 'users',
      columns: const [
        DatabaseColumnSchema(
          name: 'id',
          declaredType: 'INTEGER',
          isNullable: false,
          isPrimaryKey: true,
        ),
        DatabaseColumnSchema(
          name: 'email',
          declaredType: 'TEXT',
          isNullable: false,
          isPrimaryKey: false,
          defaultValue: null,
        ),
      ],
      indexes: const [
        DatabaseIndexSchema(
          name: 'idx_users_email',
          isUnique: true,
          columns: ['email'],
        ),
      ],
    );

    final event = DatabaseSchemaEvent(
      eventId: 'evt-1',
      sessionId: 'sess-1',
      databaseId: 'db-1',
      capturedAt: DateTime.utc(2024, 1, 1),
      schemaVersion: 5,
      tables: [table],
      sdkVersion: '0.1.0',
      sequence: 1,
      correlationId: null,
    );

    test('round-trip serialization', () {
      final json = event.toJson();
      final decoded = DatabaseSchemaEvent.fromJson(json);

      expect(decoded.eventId, event.eventId);
      expect(decoded.databaseId, event.databaseId);
      expect(decoded.schemaVersion, 5);
      expect(decoded.tables, hasLength(1));

      final t = decoded.tables.first;
      expect(t.name, 'users');
      expect(t.columns, hasLength(2));
      expect(t.columns.first.isPrimaryKey, isTrue);
      expect(t.indexes.first.isUnique, isTrue);
      expect(t.indexes.first.columns, ['email']);
    });

    test('empty tables list', () {
      final e = DatabaseSchemaEvent(
        eventId: 'e',
        sessionId: 's',
        databaseId: 'd',
        capturedAt: DateTime.utc(2024),
        tables: const [],
        sdkVersion: '0.1.0',
        sequence: 0,
      );
      final decoded = DatabaseSchemaEvent.fromJson(e.toJson());
      expect(decoded.tables, isEmpty);
      expect(decoded.schemaVersion, isNull);
    });

    test('column default value preserved', () {
      const col = DatabaseColumnSchema(
        name: 'status',
        declaredType: 'TEXT',
        isNullable: false,
        isPrimaryKey: false,
        defaultValue: 'pending',
      );
      final decoded = DatabaseColumnSchema.fromJson(col.toJson());
      expect(decoded.defaultValue, 'pending');
    });

    test('null optional fields omitted', () {
      final json = event.toJson();
      expect(json.containsKey('correlationId'), isFalse);
    });
  });
}
