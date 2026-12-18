import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/providers.dart';
import '../domain/contact.dart';
import 'contact_form.dart';

class HomePage extends ConsumerStatefulWidget { const HomePage({super.key}); @override ConsumerState<HomePage> createState() => _HomePageState(); }
class _HomePageState extends ConsumerState<HomePage> {
  final _search = TextEditingController(); final _scroll = ScrollController(); Timer? _debounce;
  @override void initState() { super.initState(); Future.microtask(() => ref.read(contactsProvider.notifier).load()); _scroll.addListener(_onScroll); }
  void _onScroll() { if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 250) ref.read(contactsProvider.notifier).nextPage(); }
  @override void dispose() { _debounce?.cancel(); _search.dispose(); _scroll.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Contacts'), actions: [IconButton(onPressed: () => ref.read(contactsProvider.notifier).refresh(), icon: const Icon(Icons.refresh))]),
    floatingActionButton: FloatingActionButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ContactFormPage())), child: const Icon(Icons.add)),
    body: Column(children: [Padding(padding: const EdgeInsets.all(16), child: TextField(controller: _search, decoration: InputDecoration(hintText: 'Search name or email', prefixIcon: const Icon(Icons.search), suffixIcon: IconButton(icon: const Icon(Icons.clear), onPressed: () { _search.clear(); ref.read(contactsProvider.notifier).search(''); }), border: const OutlineInputBorder()), onChanged: (v) { _debounce?.cancel(); _debounce = Timer(const Duration(milliseconds: 350), () => ref.read(contactsProvider.notifier).search(v)); })),
      Expanded(child: ref.watch(contactsProvider).when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Column(mainAxisSize: MainAxisSize.min, children: [const Text('Could not load contacts'), TextButton(onPressed: () => ref.read(contactsProvider.notifier).load(), child: const Text('Retry'))])),
        data: (contacts) => contacts.isEmpty ? const Center(child: Text('No contacts found. Pull down to refresh.')) : RefreshIndicator(onRefresh: () => ref.read(contactsProvider.notifier).refresh(), child: ListView.builder(controller: _scroll, itemCount: contacts.length + 1, itemBuilder: (context, i) {
          if (i == contacts.length) return const Padding(padding: EdgeInsets.all(20), child: Center(child: Text('Scroll for more')));
          return _tile(contacts[i]);
        })),
      ))]),
  );
  Widget _tile(Contact c) => ListTile(
    leading: CircleAvatar(backgroundImage: c.image.isNotEmpty ? NetworkImage(c.image) : null, child: c.image.isEmpty ? Text(c.firstName.isNotEmpty ? c.firstName[0].toUpperCase() : '?') : null),
    title: Text(c.fullName.isEmpty ? 'Unnamed contact' : c.fullName, maxLines: 1, overflow: TextOverflow.ellipsis),
    subtitle: Text('${c.email}\n${c.phone}', maxLines: 2, overflow: TextOverflow.ellipsis), isThreeLine: true,
    trailing: PopupMenuButton<String>(onSelected: (v) async { if (v == 'edit') { await Navigator.push(context, MaterialPageRoute(builder: (_) => ContactFormPage(contact: c))); } else { final yes = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(title: const Text('Delete contact?'), content: Text('Delete ${c.fullName}?'), actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete'))])); if (yes == true) await ref.read(contactsProvider.notifier).remove(c); } }, itemBuilder: (_) => const [PopupMenuItem(value: 'edit', child: Text('Edit')), PopupMenuItem(value: 'delete', child: Text('Delete'))]),
    onTap: () => showDialog(context: context, builder: (_) => AlertDialog(title: Text(c.fullName), content: Text('Email: ${c.email}\nPhone: ${c.phone}\nSync: ${c.status.name}'), actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))])),
  );
}
