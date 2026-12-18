import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../domain/contact.dart';

class LocalDatabase {
  Database? _db;
  Future<Database> get database async {
    if (_db != null) return _db!;
    final path = p.join(await getDatabasesPath(), 'contacts_manager.db');
    _db = await openDatabase(path, version: 1, onCreate: (db, version) async {
      await db.execute('''CREATE TABLE contacts (
        id TEXT PRIMARY KEY, remote_id INTEGER, first_name TEXT, last_name TEXT,
        email TEXT, phone TEXT, image TEXT, status TEXT)''');
      await db.execute('''CREATE TABLE sync_queue (
        id INTEGER PRIMARY KEY AUTOINCREMENT, contact_id TEXT, remote_id INTEGER, operation TEXT,
        payload TEXT, attempts INTEGER DEFAULT 0, next_attempt INTEGER DEFAULT 0)''');
    });
    return _db!;
  }

  Future<List<Contact>> all({String query = ''}) async {
    final db = await database;
    final rows = await db.query('contacts', where: query.isEmpty ? null : '(first_name || " " || last_name) LIKE ? OR email LIKE ?',
      whereArgs: query.isEmpty ? null : ['%$query%', '%$query%'], orderBy: 'first_name COLLATE NOCASE');
    return rows.map(Contact.fromMap).toList();
  }

  Future<void> upsertMany(List<Contact> contacts) async {
    final db = await database;
    final batch = db.batch();
    for (final c in contacts) {
      batch.insert('contacts', c.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }

  Future<void> saveWithQueue(Contact c, String operation) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.insert('contacts', c.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
      // Coalesce pending changes for this contact. Create->edit remains one create.
      final pending = await txn.query('sync_queue', where: 'contact_id = ?', whereArgs: [c.id], orderBy: 'id DESC', limit: 1);
      var op = operation;
      if (pending.isNotEmpty && pending.first['operation'] == 'create' && operation == 'update') op = 'create';
      await txn.delete('sync_queue', where: 'contact_id = ?', whereArgs: [c.id]);
      await txn.insert('sync_queue', {'contact_id': c.id, 'remote_id': c.remoteId, 'operation': op, 'payload': c.toMap().toString(), 'attempts': 0, 'next_attempt': 0});
    });
  }

  Future<void> deleteWithQueue(Contact c) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('contacts', where: 'id = ?', whereArgs: [c.id]);
      final pending = await txn.query('sync_queue', where: 'contact_id = ?', whereArgs: [c.id]);
      await txn.delete('sync_queue', where: 'contact_id = ?', whereArgs: [c.id]);
      // A contact created offline and not yet synced never needs a server delete.
      if (pending.isEmpty || pending.first['operation'] != 'create') {
        await txn.insert('sync_queue', {'contact_id': c.id, 'remote_id': c.remoteId, 'operation': 'delete', 'payload': '', 'attempts': 0, 'next_attempt': 0});
      }
    });
  }

  Future<List<Map<String, Object?>>> pendingQueue() async => (await database).query('sync_queue', orderBy: 'id');
  Future<void> markSynced(String id) async {
    final db = await database;
    await db.delete('sync_queue', where: 'contact_id = ?', whereArgs: [id]);
    await db.update('contacts', {'status': SyncStatus.synced.name}, where: 'id = ?', whereArgs: [id]);
  }
  Future<void> markFailed(String id, int attempts) async {
    final delay = (1 << attempts.clamp(0, 8).toInt()) * 1000;
    await (await database).update('sync_queue', {'attempts': attempts + 1, 'next_attempt': DateTime.now().millisecondsSinceEpoch + delay}, where: 'contact_id = ?', whereArgs: [id]);
    await (await database).update('contacts', {'status': SyncStatus.failed.name}, where: 'id = ?', whereArgs: [id]);
  }
  Future<void> clear() async => (await database).delete('contacts');
}
