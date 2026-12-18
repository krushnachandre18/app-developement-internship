import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:uuid/uuid.dart';
import '../domain/contact.dart';
import 'api_service.dart';
import 'local_database.dart';

class ContactsRepository {
  ContactsRepository(this.api, this.db);
  final ApiService api;
  final LocalDatabase db;
  final _uuid = const Uuid();
  int _skip = 0;
  bool _hasMore = true;

  Future<List<Contact>> loadFirstPage() async {
    try {
      final remote = await api.fetchUsers();
      await db.upsertMany(remote);
      _skip = remote.length;
      _hasMore = remote.length == 20;
    } catch (_) {
      // Local cache remains the source rendered by the UI.
    }
    return db.all();
  }

  Future<List<Contact>> loadNextPage() async {
    if (!_hasMore) return db.all();
    final remote = await api.fetchUsers(skip: _skip);
    await db.upsertMany(remote);
    _skip += remote.length;
    _hasMore = remote.length == 20;
    return db.all();
  }

  Future<List<Contact>> search(String query) async {
    if (query.trim().isEmpty) return db.all();
    try {
      final remote = await api.fetchUsers(search: query);
      await db.upsertMany(remote);
    } catch (_) {}
    return db.all(query: query);
  }

  Future<void> create(Contact c) async => db.saveWithQueue(c.copyWith(status: SyncStatus.pending), 'create');
  Future<void> update(Contact c) async => db.saveWithQueue(c.copyWith(status: SyncStatus.pending), 'update');
  Future<void> delete(Contact c) async => db.deleteWithQueue(c);

  Future<void> syncPending() async {
    final connectivity = await Connectivity().checkConnectivity();
    if (connectivity.contains(ConnectivityResult.none)) return;
    for (final item in await db.pendingQueue()) {
      final id = item['contact_id'] as String;
      final rows = await db.all();
      final matches = rows.where((c) => c.id == id);
      final op = item['operation'] as String;
      try {
        if (op == 'delete') {
          // The remote API simulates deletes; this call is still part of the sync contract.
          await api.deleteById(item['remote_id'] as int?);
        } else if (matches.isNotEmpty) {
          final c = matches.first;
          if (op == 'create') await api.create(c); else await api.update(c);
        }
        await db.markSynced(id);
      } catch (_) {
        await db.markFailed(id, item['attempts'] as int? ?? 0);
      }
    }
  }

  String newId() => _uuid.v4();
}
