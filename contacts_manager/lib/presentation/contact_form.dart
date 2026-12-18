import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/providers.dart';
import '../domain/contact.dart';

class ContactFormPage extends ConsumerStatefulWidget {
  const ContactFormPage({super.key, this.contact});
  final Contact? contact;
  @override ConsumerState<ContactFormPage> createState() => _ContactFormPageState();
}
class _ContactFormPageState extends ConsumerState<ContactFormPage> {
  final _form = GlobalKey<FormState>();
  late final _first = TextEditingController(text: widget.contact?.firstName ?? '');
  late final _last = TextEditingController(text: widget.contact?.lastName ?? '');
  late final _email = TextEditingController(text: widget.contact?.email ?? '');
  late final _phone = TextEditingController(text: widget.contact?.phone ?? '');
  bool _saving = false;
  @override void dispose() { _first.dispose(); _last.dispose(); _email.dispose(); _phone.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.contact == null ? 'Add contact' : 'Edit contact')),
    body: Form(key: _form, child: ListView(padding: const EdgeInsets.all(20), children: [
      _field(_first, 'First name', required: true), _field(_last, 'Last name'),
      _field(_email, 'Email', required: true, email: true), _field(_phone, 'Phone', required: true, phone: true),
      const SizedBox(height: 24), FilledButton(onPressed: _saving ? null : _save, child: Text(_saving ? 'Saving...' : 'Save contact')),
    ])),
  );
  Widget _field(TextEditingController c, String label, {bool required = false, bool email = false, bool phone = false}) => Padding(
    padding: const EdgeInsets.only(bottom: 14), child: TextFormField(controller: c, decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
      validator: (v) { final s = v?.trim() ?? ''; if (required && s.isEmpty) return '$label is required'; if (email && !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(s)) return 'Enter a valid email'; if (phone && s.replaceAll(RegExp(r'[^0-9]'), '').length < 7) return 'Enter a valid phone number'; return null; }),
  );
  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    final old = widget.contact;
    final c = Contact(id: old?.id ?? ref.read(repositoryProvider).newId(), remoteId: old?.remoteId,
      firstName: _first.text.trim(), lastName: _last.text.trim(), email: _email.text.trim(), phone: _phone.text.trim(), image: old?.image ?? '', status: SyncStatus.pending);
    await ref.read(contactsProvider.notifier).save(c, editing: old != null);
    if (mounted) Navigator.pop(context);
  }
}
