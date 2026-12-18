import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'presentation/home_page.dart';

void main() { WidgetsFlutterBinding.ensureInitialized(); runApp(const ProviderScope(child: ContactsApp())); }
class ContactsApp extends StatelessWidget { const ContactsApp({super.key});
  @override Widget build(BuildContext context) => MaterialApp(title: 'Contacts Manager', debugShowCheckedModeBanner: false,
    theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF3457D5)), useMaterial3: true), home: const HomePage());
}
