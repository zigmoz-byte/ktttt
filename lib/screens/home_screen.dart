import 'package:flutter/material.dart';
import '../models/insurance.dart';
import '../services/database_service.dart';
import 'add_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Insurance> items = [];
  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    final data = await DatabaseService.getAll();
    setState(() => items = data);
  }

  List<Insurance> _expiringSoon() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return items.where((i) {
      final end = DateTime.tryParse(i.endDate);
      if (end == null) return false;
      final diff = end.difference(today).inDays;
      return diff >= 0 && diff <= 3;
    }).toList();
  }

  String _daysLabel(String endDate) {
    final end = DateTime.tryParse(endDate);
    if (end == null) return '';
    final diff = end.difference(DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day)).inDays;
    if (diff == 0) return 'dziś';
    if (diff == 1) return 'jutro';
    return 'za $diff dni';
  }

  Future<void> _confirmDelete(Insurance item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Usunąć polisę?'),
        content: Text('${item.registration} • ${item.brandModel}'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Anuluj')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Usuń')),
        ],
      ),
    );
    if (ok == true) {
      await DatabaseService.delete(item.id!);
      _load();
    }
  }

  void _openPolicy(Insurance item) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => AddScreen(existing: item)));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final soon = _expiringSoon();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Przypomnienia Polis'),
        actions: [
          IconButton(icon: const Icon(Icons.settings), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()))),
        ],
      ),
      body: Column(
        children: [
          if (soon.isNotEmpty)
            Container(
              width: double.infinity,
              color: Colors.orange.shade100,
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Kończące się:', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  ...soon.map((i) => InkWell(
                    onTap: () => _openPolicy(i),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text('${i.registration} • ${i.brandModel} — ${_daysLabel(i.endDate)}', style: const TextStyle(decoration: TextDecoration.underline)),
                    ),
                  )),
                ],
              ),
            ),
          Expanded(
            child: items.isEmpty
                ? const Center(child: Text('Brak ubezpieczeń'))
                : ListView.builder(
                    itemCount: items.length,
                    itemBuilder: (_, i) => ListTile(
                      title: Text(items[i].registration),
                      subtitle: Text('${items[i].brandModel} • do ${items[i].endDate}'),
                      trailing: IconButton(icon: const Icon(Icons.delete), onPressed: () => _confirmDelete(items[i])),
                      onTap: () => _openPolicy(items[i]),
                    ),
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(onPressed: () async { await Navigator.push(context, MaterialPageRoute(builder: (_) => const AddScreen())); _load(); }, child: const Icon(Icons.add)),
    );
  }
}
