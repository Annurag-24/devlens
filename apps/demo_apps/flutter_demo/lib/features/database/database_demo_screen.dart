import 'package:devlens_flutter/devlens_flutter.dart';
import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;

class DatabaseDemoScreen extends StatefulWidget {
  const DatabaseDemoScreen({super.key});

  @override
  State<DatabaseDemoScreen> createState() => _DatabaseDemoScreenState();
}

class _DatabaseDemoScreenState extends State<DatabaseDemoScreen> {
  final _results = <_TestResult>[];
  bool _running = false;
  SqfliteDatabaseAdapter? _db;

  @override
  void dispose() {
    _db?.close();
    super.dispose();
  }

  Future<void> _openDb() async {
    if (_db != null) return;
    final dbPath = p.join(await getDatabasesPath(), 'demo_devlens.db');
    final raw = await openDatabase(
      dbPath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE users (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            email TEXT NOT NULL,
            created_at INTEGER NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE orders (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            user_id INTEGER NOT NULL,
            product TEXT NOT NULL,
            amount REAL NOT NULL,
            status TEXT NOT NULL DEFAULT 'pending',
            FOREIGN KEY (user_id) REFERENCES users(id)
          )
        ''');
      },
    );
    _db = await DevLensDatabase.wrapSqflite(
      database: raw,
      name: 'demo_db',
      databaseId: 'demo-db-01',
    );
  }

  Future<void> _runAll() async {
    setState(() {
      _results.clear();
      _running = true;
    });

    await _runTest('Open & wrap database', _testOpenDb);
    await _runTest('INSERT users (3 rows)', _testInsertUsers);
    await _runTest('SELECT all users', _testSelectUsers);
    await _runTest('SELECT with WHERE', _testSelectWithWhere);
    await _runTest('UPDATE user record', _testUpdateUser);
    await _runTest('INSERT orders (batch)', _testInsertOrders);
    await _runTest('SELECT with JOIN', _testSelectJoin);
    await _runTest('Correlated checkout flow', _testCorrelatedCheckout);
    await _runTest('DELETE old records', _testDelete);
    await _runTest('Intentional error (bad SQL)', _testErrorQuery);

    setState(() => _running = false);
  }

  Future<void> _runTest(String name, Future<void> Function() fn) async {
    try {
      await fn();
      _addResult(name, true, 'OK');
    } catch (e) {
      _addResult(name, false, e.toString());
    }
  }

  void _addResult(String name, bool success, String detail) {
    setState(() => _results.add(_TestResult(name: name, success: success, detail: detail)));
  }

  Future<void> _testOpenDb() async {
    await _openDb();
  }

  Future<void> _testInsertUsers() async {
    final db = _db!;
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.insert('users', {'name': 'Alice', 'email': 'alice@example.com', 'created_at': now});
    await db.insert('users', {'name': 'Bob', 'email': 'bob@example.com', 'created_at': now});
    await db.insert('users', {'name': 'Carol', 'email': 'carol@example.com', 'created_at': now});
  }

  Future<void> _testSelectUsers() async {
    final rows = await _db!.query('users');
    if (rows.isEmpty) throw Exception('Expected rows, got none');
  }

  Future<void> _testSelectWithWhere() async {
    final rows = await _db!.query(
      'users',
      where: 'name = ?',
      whereArgs: ['Alice'],
    );
    if (rows.isEmpty) throw Exception('Alice not found');
  }

  Future<void> _testUpdateUser() async {
    await _db!.update(
      'users',
      {'email': 'alice2@example.com'},
      where: 'name = ?',
      whereArgs: ['Alice'],
    );
  }

  Future<void> _testInsertOrders() async {
    final db = _db!;
    final users = await db.rawQuery('SELECT id FROM users LIMIT 2');
    for (final user in users) {
      await db.insert('orders', {
        'user_id': user['id'],
        'product': 'Widget ${user['id']}',
        'amount': 9.99,
        'status': 'pending',
      });
    }
  }

  Future<void> _testSelectJoin() async {
    await _db!.rawQuery('''
      SELECT users.name, orders.product, orders.amount
      FROM orders
      JOIN users ON orders.user_id = users.id
      ORDER BY orders.id DESC
    ''');
  }

  Future<void> _testCorrelatedCheckout() async {
    // All queries in this block share correlationId = 'checkout-flow'
    await DevLens.withCorrelationAsync('checkout-flow', () async {
      final db = _db!;
      final users = await db.rawQuery('SELECT id FROM users WHERE name = ?', ['Bob']);
      if (users.isEmpty) return;
      final userId = users.first['id'] as int;

      await db.insert('orders', {
        'user_id': userId,
        'product': 'Premium Plan',
        'amount': 49.99,
        'status': 'paid',
      });

      await db.update(
        'orders',
        {'status': 'confirmed'},
        where: 'user_id = ? AND status = ?',
        whereArgs: [userId, 'paid'],
      );
    });
  }

  Future<void> _testDelete() async {
    await _db!.delete('orders', where: "status = 'pending'");
  }

  Future<void> _testErrorQuery() async {
    try {
      await _db!.rawQuery('SELECT * FROM nonexistent_table_xyz');
    } catch (_) {
      // Expected — the error is captured by the adapter and rethrown
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Database Demo')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: ElevatedButton.icon(
              onPressed: _running ? null : _runAll,
              icon: _running
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.play_arrow),
              label: Text(_running ? 'Running…' : 'Run All Tests'),
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _results.length,
              itemBuilder: (context, i) {
                final r = _results[i];
                return ListTile(
                  dense: true,
                  leading: Icon(
                    r.success ? Icons.check_circle : Icons.error,
                    color: r.success ? Colors.green : Colors.red,
                    size: 18,
                  ),
                  title: Text(r.name, style: const TextStyle(fontSize: 13)),
                  subtitle: Text(r.detail, style: const TextStyle(fontSize: 11)),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _TestResult {
  const _TestResult({
    required this.name,
    required this.success,
    required this.detail,
  });

  final String name;
  final bool success;
  final String detail;
}
