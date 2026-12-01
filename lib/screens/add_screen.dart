import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/insurance.dart';
import '../services/database_service.dart';
import '../services/ocr_service.dart';

class AddScreen extends StatefulWidget {
  const AddScreen({super.key});
  @override
  State<AddScreen> createState() => _AddScreenState();
}

class _AddScreenState extends State<AddScreen> {
  final _form = GlobalKey<FormState>();
  final reg = TextEditingController(), vin = TextEditingController(), end = TextEditingController(), pol = TextEditingController(), brand = TextEditingController(), comp = TextEditingController();

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.camera);
    if (image == null) return;
    final text = await OcrService.recognizeText(image.path);
    _parseAndFill(text);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Dane z OCR wstawione. Sprawdź i popraw.')));
    }
  }

  void _parseAndFill(String text) {
    final lines = text.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty).toList();
    final full = text.toUpperCase();

    // Nr rejestracyjny (wzorce typu WA 12345, KR 1A2B3, etc.)
    final regMatch = RegExp(r'\b([A-Z]{1,3}\s?[0-9A-Z]{4,7})\b').firstMatch(full);
    if (regMatch != null) reg.text = regMatch.group(1)!.replaceAll(' ', '');

    // VIN (17 znaków alfanumerycznych)
    final vinMatch = RegExp(r'\b([A-HJ-NPR-Z0-9]{17})\b').firstMatch(full);
    if (vinMatch != null) vin.text = vinMatch.group(1)!;

    // Data (YYYY-MM-DD lub DD.MM.YYYY lub DD-MM-YYYY)
    final dateMatch = RegExp(r'\b(\d{4}-\d{2}-\d{2}|\d{2}[.\-]\d{2}[.\-]\d{4})\b').firstMatch(text);
    if (dateMatch != null) end.text = dateMatch.group(1)!;

    // Nr polisy (dłuższy numer)
    final polMatch = RegExp(r'\b(\d{6,})\b').firstMatch(text);
    if (polMatch != null) pol.text = polMatch.group(1)!;

    // Firma (częste nazwy)
    final companies = ['PZU', 'WARTA', 'ALLIANZ', 'ERGO', 'HESTIA', 'UNIQA', 'LINK4', 'AXA', 'GENERALI'];
    for (final c in companies) {
      if (full.contains(c)) { comp.text = c; break; }
    }

    // Marka (proste)
    final brands = ['VOLKSWAGEN', 'VW', 'AUDI', 'BMW', 'MERCEDES', 'OPEL', 'FORD', 'TOYOTA', 'SKODA', 'RENAULT', 'PEUGEOT', 'CITROEN', 'HYUNDAI', 'KIA'];
    for (final b in brands) {
      if (full.contains(b)) { brand.text = b; break; }
    }

    setState(() {});
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    await DatabaseService.insert(Insurance(registration: reg.text, vin: vin.text, endDate: end.text, policyNumber: pol.text, brandModel: brand.text, company: comp.text));
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Dodaj')),
    body: Padding(padding: const EdgeInsets.all(16), child: Form(key: _form, child: ListView(children: [
      ElevatedButton.icon(onPressed: _pickImage, icon: const Icon(Icons.camera_alt), label: const Text('Zrób zdjęcie polisy')),
      const SizedBox(height: 16),
      TextFormField(controller: reg, decoration: const InputDecoration(labelText: 'Nr rejestracyjny'), validator: (v) => v!.isEmpty ? 'Wymagane' : null),
      TextFormField(controller: vin, decoration: const InputDecoration(labelText: 'VIN')),
      TextFormField(controller: end, decoration: const InputDecoration(labelText: 'Data końca YYYY-MM-DD')),
      TextFormField(controller: pol, decoration: const InputDecoration(labelText: 'Nr polisy')),
      TextFormField(controller: brand, decoration: const InputDecoration(labelText: 'Marka / model')),
      TextFormField(controller: comp, decoration: const InputDecoration(labelText: 'Firma')),
      const SizedBox(height: 20),
      ElevatedButton(onPressed: _save, child: const Text('Zapisz')),
    ]))),
  );
}
