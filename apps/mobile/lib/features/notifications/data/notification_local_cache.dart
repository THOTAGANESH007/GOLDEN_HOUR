import 'package:sqflite/sqflite.dart';

import 'notification_inbox_models.dart';

abstract class NotificationLocalCache {
  Future<void> upsertAll(List<InAppNotificationItem> items);
  Future<List<InAppNotificationItem>> readCached({bool unreadOnly = false});
  Future<void> markRead(String notificationId);
  Future<void> markAllRead();
}

class SqfliteNotificationLocalCache implements NotificationLocalCache {
  static const _tableName = 'in_app_notifications';
  Database? _db;

  Future<Database?> _getDatabase() async {
    if (_db != null) return _db;
    try {
      final dbPath = await getDatabasesPath();
      final fullPath = '$dbPath/golden_hour_notifications.db';
      _db = await openDatabase(
        fullPath,
        version: 1,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE $_tableName (
              id TEXT PRIMARY KEY,
              user_id TEXT NOT NULL,
              type TEXT NOT NULL,
              title TEXT NOT NULL,
              body TEXT NOT NULL,
              data_json TEXT NOT NULL,
              is_read INTEGER NOT NULL DEFAULT 0,
              created_at TEXT NOT NULL
            )
          ''');
        },
      );
      return _db;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> upsertAll(List<InAppNotificationItem> items) async {
    final db = await _getDatabase();
    if (db == null || items.isEmpty) return;
    final batch = db.batch();
    for (final item in items) {
      batch.insert(
        _tableName,
        item.toSqliteRow(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  @override
  Future<List<InAppNotificationItem>> readCached({
    bool unreadOnly = false,
  }) async {
    final db = await _getDatabase();
    if (db == null) return const [];
    final rows = await db.query(
      _tableName,
      where: unreadOnly ? 'is_read = ?' : null,
      whereArgs: unreadOnly ? [0] : null,
      orderBy: 'created_at DESC',
    );
    return rows.map(InAppNotificationItem.fromSqliteRow).toList();
  }

  @override
  Future<void> markRead(String notificationId) async {
    final db = await _getDatabase();
    if (db == null) return;
    await db.update(
      _tableName,
      {'is_read': 1},
      where: 'id = ?',
      whereArgs: [notificationId],
    );
  }

  @override
  Future<void> markAllRead() async {
    final db = await _getDatabase();
    if (db == null) return;
    await db.update(_tableName, {'is_read': 1});
  }
}
