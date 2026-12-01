import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'model.dart';

/// Thin wrapper over one SQLite file. No caching, no streams: the list screen
/// reloads after every write, which is enough for a few dozen reminders.
class ReminderDb {
  ReminderDb._(this._db);

  final Database _db;

  static const _table = 'reminders';

  static const _create = '''
CREATE TABLE $_table(
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  title TEXT NOT NULL,
  note TEXT,
  hour INTEGER NOT NULL,
  minute INTEGER NOT NULL,
  repeat_rule TEXT NOT NULL DEFAULT 'once',
  repeat_arg TEXT,
  sound TEXT,
  vibrate INTEGER NOT NULL DEFAULT 1,
  snooze_minutes INTEGER NOT NULL DEFAULT 10,
  enabled INTEGER NOT NULL DEFAULT 1,
  created_at INTEGER NOT NULL DEFAULT 0
)''';

  /// Opens the database. Tests pass [factory] (sqflite_common_ffi) and the
  /// in-memory path; the app passes nothing.
  static Future<ReminderDb> open({DatabaseFactory? factory, String? path}) async {
    final f = factory ?? databaseFactory;
    final file = path ?? p.join(await f.getDatabasesPath(), 'peal.db');
    final db = await f.openDatabase(
      file,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, _) => db.execute(_create),
      ),
    );
    return ReminderDb._(db);
  }

  Future<void> close() => _db.close();

  /// Every reminder, earliest time of day first.
  Future<List<Reminder>> all() async {
    final rows = await _db.query(_table, orderBy: 'hour, minute, created_at');
    return rows.map(Reminder.fromMap).toList();
  }

  Future<List<Reminder>> enabled() async {
    final rows = await _db.query(
      _table,
      where: 'enabled = 1',
      orderBy: 'hour, minute, created_at',
    );
    return rows.map(Reminder.fromMap).toList();
  }

  Future<Reminder?> byId(int id) async {
    final rows = await _db.query(_table, where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : Reminder.fromMap(rows.first);
  }

  /// Inserts and returns the row with its new id filled in.
  Future<Reminder> insert(Reminder reminder) async {
    final values = reminder.toMap()..remove('id');
    if (reminder.createdAt == 0) {
      values['created_at'] = DateTime.now().millisecondsSinceEpoch;
    }
    final id = await _db.insert(_table, values);
    return reminder.copyWith(
      id: id,
      createdAt: values['created_at'] as int,
    );
  }

  /// Returns how many rows changed, so a caller can tell a stale id from a hit.
  Future<int> update(Reminder reminder) {
    final id = reminder.id;
    if (id == null) {
      throw ArgumentError('update needs a reminder that came from the db');
    }
    return _db.update(_table, reminder.toMap(), where: 'id = ?', whereArgs: [id]);
  }

  Future<int> setEnabled(int id, bool enabled) => _db.update(
        _table,
        {'enabled': enabled ? 1 : 0},
        where: 'id = ?',
        whereArgs: [id],
      );

  Future<int> delete(int id) =>
      _db.delete(_table, where: 'id = ?', whereArgs: [id]);
}