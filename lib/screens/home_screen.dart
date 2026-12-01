import 'package:flutter/material.dart';
import '../models/insurance.dart';
import '../services/database_service.dart';
import 'add_screen.dart';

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
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Ubezpieczenia komis')),
    body: items.isEmpty ? const Center(child: Text('Brak ubezpieczeń')) : ListView.builder(
      itemCount: items.length,
      itemBuilder: (_, i) => ListTile(
        title: Text(items[i].registration),
        subtitle: Text('${items[i].brandModel} • do ${items[i].endDate}'),
        trailing: IconButton(icon: const Icon(Icons.delete), onPressed: () async { await DatabaseService.delete(items[i].id!); _load(); }),
      ),
    ),
    floatingActionButton: FloatingActionButton(onPressed: () async { await Navigator.push(context, MaterialPageRoute(builder: (_) => const AddScreen())); _load(); }, child: const Icon(Icons.add)),
  );
}
