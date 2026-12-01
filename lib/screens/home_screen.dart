import 'package:flutter/material.dart';
import '../models/insurance.dart';
import '../services/database_service.dart';
import '../services/email_service.dart';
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
    _checkAndSendEmails();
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

  Future<void> _checkAndSendEmails() async {
    final soon = _expiringSoon();
    if (soon.isEmpty) return;
    final body = soon.map((i) => '''
Polisa: ${i.policyNumber}
Nr rej.: ${i.registration}
VIN: ${i.vin}
Marka/model: ${i.brandModel}
Posiadacz: ${i.owner}
Firma: ${i.company}
Koniec: ${i.endDate} (${_daysLabel(i.endDate)})
---''').join('\n');
    await EmailService.sendReminder('Kończące się ubezpieczenia komisowe', 'Dzień dobry,\n\nPoniższe polisy krótkoterminowe kończą się w najbliższych dniach:\n\n$body\nProszę o sprawdzenie i ewentualne przedłużenie.\n\nPozdrawiam\nAplikacja Przypomnienia Polis');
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
                  ...soon.map((i) => Text('${i.registration} • ${i.brandModel} — ${_daysLabel(i.endDate)}')),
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
                      trailing: IconButton(icon: const Icon(Icons.delete), onPressed: () async { await DatabaseService.delete(items[i].id!); _load(); }),
                      onTap: () async {
                        await Navigator.push(context, MaterialPageRoute(builder: (_) => AddScreen(existing: items[i])));
                        _load();
                      },
                    ),
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(onPressed: () async { await Navigator.push(context, MaterialPageRoute(builder: (_) => const AddScreen())); _load(); }, child: const Icon(Icons.add)),
    );
  }
}
