import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/api_service.dart';
import '../data/local_database.dart';
import '../data/contacts_repository.dart';
import '../domain/contact.dart';

final repositoryProvider = Provider<ContactsRepository>((ref) => ContactsRepository(ApiService(), LocalDatabase()));
final contactsProvider = StateNotifierProvider<ContactsController, AsyncValue<List<Contact>>>((ref) => ContactsController(ref.read(repositoryProvider)));

class ContactsController extends StateNotifier<AsyncValue<List<Contact>>> {
  ContactsController(this.repo) : super(const AsyncValue.loading());
  final ContactsRepository repo;
  bool loadingMore = false;
  String _query = '';
  Future<void> load() async {
    state = const AsyncValue.loading();
    try { state = AsyncValue.data(await repo.loadFirstPage()); await repo.syncPending(); }
    catch (e, st) { state = AsyncValue.error(e, st); }
  }
  Future<void> refresh() async { try { state = AsyncValue.data(await repo.loadFirstPage()); } catch (e, st) { state = AsyncValue.error(e, st); } }
  Future<void> nextPage() async {
    if (loadingMore || _query.isNotEmpty) return;
    loadingMore = true;
    try { state = AsyncValue.data(await repo.loadNextPage()); } catch (_) {} finally { loadingMore = false; }
  }
  Future<void> search(String q) async { _query = q; try { state = AsyncValue.data(await repo.search(q)); } catch (e, st) { state = AsyncValue.error(e, st); } }
  Future<void> save(Contact c, {bool editing = false}) async {
    if (editing) { await repo.update(c); } else { await repo.create(c); }
    state = AsyncValue.data(await repo.db.all());
    await repo.syncPending();
  }
  Future<void> remove(Contact c) async { await repo.delete(c); state = AsyncValue.data(await repo.db.all()); await repo.syncPending(); }
}
