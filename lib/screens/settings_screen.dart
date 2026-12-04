import 'package:flutter/material.dart';
import '../services/email_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final email = TextEditingController();
  final password = TextEditingController();
  final recipients = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final s = await EmailService.loadSettings();
    email.text = s['smtp_email'] ?? '';
    password.text = s['smtp_password'] ?? '';
    recipients.text = s['recipients'] ?? '';
    setState(() {});
  }

  Future<void> _save() async {
    await EmailService.saveSettings(email.text, password.text, recipients.text);
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Zapisano')));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Ustawienia email')),
    body: Padding(
      padding: const EdgeInsets.all(16),
      child: ListView(children: [
        const Text('Dane do wysyłania maili (Gmail):', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        TextField(controller: email, decoration: const InputDecoration(labelText: 'Email Gmail')),
        TextField(controller: password, decoration: const InputDecoration(labelText: 'Hasło aplikacji'), obscureText: true),
        const SizedBox(height: 16),
        const Text('Odbiorcy (oddziel przecinkiem):'),
        TextField(controller: recipients, decoration: const InputDecoration(labelText: 'np. jan@firma.pl, anna@firma.pl')),
        const SizedBox(height: 20),
        ElevatedButton(onPressed: _save, child: const Text('Zapisz')),
        const SizedBox(height: 16),
        const Text('Uwaga: użyj hasła aplikacji z Gmail (nie zwykłego hasła).', style: TextStyle(fontSize: 12, color: Colors.grey)),
      ]),
    ),
  );
}
