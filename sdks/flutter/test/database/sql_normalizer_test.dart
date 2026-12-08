import 'package:devlens_flutter/src/database/sql_normalizer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SqlNormalizer.normalize', () {
    test('replaces string literals', () {
      expect(
        SqlNormalizer.normalize("SELECT * FROM users WHERE name = 'alice'"),
        "SELECT * FROM users WHERE name = ?",
      );
    });

    test('replaces numeric literals', () {
      expect(
        SqlNormalizer.normalize('SELECT * FROM orders WHERE id = 123'),
        'SELECT * FROM orders WHERE id = ?',
      );
    });

    test('replaces multiple literals', () {
      final result = SqlNormalizer.normalize(
        "SELECT * FROM users WHERE id = 1 AND name = 'bob'",
      );
      expect(result, contains('?'));
      expect(result, isNot(contains("'bob'")));
      expect(result, isNot(contains(' 1 ')));
    });

    test('preserves SQL structure', () {
      final result = SqlNormalizer.normalize('SELECT id, name FROM users ORDER BY created_at');
      expect(result, contains('SELECT'));
      expect(result, contains('FROM users'));
      expect(result, contains('ORDER BY'));
    });

    test('handles empty SQL', () {
      expect(SqlNormalizer.normalize(''), '');
    });

    test('preserves column names untouched', () {
      final result = SqlNormalizer.normalize('SELECT user_id FROM sessions');
      expect(result, contains('user_id'));
      expect(result, contains('sessions'));
    });

    test('handles INSERT statement', () {
      final result = SqlNormalizer.normalize("INSERT INTO users (name) VALUES ('carol')");
      expect(result, isNot(contains("'carol'")));
      expect(result, contains('INSERT INTO users'));
    });

    test('handles UPDATE statement', () {
      final result = SqlNormalizer.normalize("UPDATE orders SET status = 'shipped' WHERE id = 42");
      expect(result, isNot(contains("'shipped'")));
      expect(result, contains('UPDATE orders'));
    });

    test('handles DELETE statement', () {
      final result = SqlNormalizer.normalize('DELETE FROM audit_logs WHERE id = 99');
      expect(result, contains('DELETE FROM audit_logs'));
    });

    test('handles PRAGMA', () {
      final result = SqlNormalizer.normalize('PRAGMA table_info(users)');
      expect(result, contains('PRAGMA'));
    });

    test('handles decimal literals', () {
      final result = SqlNormalizer.normalize('SELECT * FROM products WHERE price > 9.99');
      expect(result, isNot(contains('9.99')));
    });
  });

  group('SqlNormalizer.extractTableNames', () {
    test('extracts FROM table', () {
      final tables = SqlNormalizer.extractTableNames('SELECT * FROM users WHERE id = 1');
      expect(tables, contains('users'));
    });

    test('extracts JOIN tables', () {
      final tables = SqlNormalizer.extractTableNames(
          'SELECT * FROM orders LEFT JOIN users ON orders.user_id = users.id');
      expect(tables, containsAll(['orders', 'users']));
    });

    test('extracts INSERT INTO table', () {
      final tables = SqlNormalizer.extractTableNames("INSERT INTO products (name) VALUES ('a')");
      expect(tables, contains('products'));
    });

    test('extracts UPDATE table', () {
      final tables = SqlNormalizer.extractTableNames('UPDATE sessions SET status = ? WHERE id = ?');
      expect(tables, contains('sessions'));
    });

    test('empty SQL returns empty list', () {
      expect(SqlNormalizer.extractTableNames(''), isEmpty);
    });
  });

  group('SqlNormalizer.inferOperation', () {
    test('SELECT', () => expect(SqlNormalizer.inferOperation('SELECT * FROM t'), 'select'));
    test('INSERT', () => expect(SqlNormalizer.inferOperation('INSERT INTO t VALUES (?)'), 'insert'));
    test('UPDATE', () => expect(SqlNormalizer.inferOperation('UPDATE t SET x = ?'), 'update'));
    test('DELETE', () => expect(SqlNormalizer.inferOperation('DELETE FROM t'), 'delete'));
    test('CREATE TABLE', () => expect(SqlNormalizer.inferOperation('CREATE TABLE t (id INTEGER)'), 'createTable'));
    test('DROP TABLE', () => expect(SqlNormalizer.inferOperation('DROP TABLE t'), 'dropTable'));
    test('PRAGMA', () => expect(SqlNormalizer.inferOperation('PRAGMA table_info(t)'), 'pragma'));
    test('unknown defaults to other', () => expect(SqlNormalizer.inferOperation('VACUUM'), 'other'));
  });
}
