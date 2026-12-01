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
    final upper = text.toUpperCase();
    final lines = text.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty).toList();

    // Nr rejestracyjny - szukaj po etykiecie
    for (int i = 0; i < lines.length; i++) {
      final line = lines[i].toUpperCase();
      if (line.contains('NR REJ') || line.contains('REGISTRATION')) {
        final next = i + 1 < lines.length ? lines[i + 1].trim() : '';
        final match = RegExp(r'\b([A-Z]{1,3}[0-9A-Z]{4,7})\b').firstMatch(next.toUpperCase());
        if (match != null) reg.text = match.group(1)!;
        break;
      }
    }
    if (reg.text.isEmpty) {
      final m = RegExp(r'\b([A-Z]{2,3}[0-9A-Z]{4,6})\b').firstMatch(upper);
      if (m != null) reg.text = m.group(1)!;
    }

    // VIN - 17 znaków
    final vinMatch = RegExp(r'\b([A-HJ-NPR-Z0-9]{17})\b').firstMatch(upper);
    if (vinMatch != null) vin.text = vinMatch.group(1)!;

    // Data końca - szukaj zakresu dat
    final rangeMatch = RegExp(r'(\d{4}-\d{2}-\d{2})\s*-\s*(\d{4}-\d{2}-\d{2})').firstMatch(text);
    if (rangeMatch != null) {
      end.text = rangeMatch.group(2)!; // data końcowa
    } else {
      final dateMatch = RegExp(r'\b(\d{4}-\d{2}-\d{2})\b').allMatches(text);
      if (dateMatch.length >= 2) {
        end.text = dateMatch.last.group(1)!;
      } else if (dateMatch.isNotEmpty) {
        end.text = dateMatch.first.group(1)!;
      }
    }

    // Nr polisy - szukaj po "Nr/No" lub "polisy"
    for (int i = 0; i < lines.length; i++) {
      final line = lines[i].toUpperCase();
      if (line.contains('NR/NO') || line.contains('NR POLISY') || line.contains('POLICY')) {
        final match = RegExp(r'(\d{8,})').firstMatch(lines[i]);
        if (match != null) {
          pol.text = match.group(1)!;
          break;
        }
        if (i + 1 < lines.length) {
          final match2 = RegExp(r'(\d{8,})').firstMatch(lines[i + 1]);
          if (match2 != null) {
            pol.text = match2.group(1)!;
            break;
          }
        }
      }
    }

    // Marka / model
    for (int i = 0; i < lines.length; i++) {
      final line = lines[i].toUpperCase();
      if (line.contains('MARKA') || line.contains('MAKE') || line.contains('MODEL')) {
        final next = i + 1 < lines.length ? lines[i + 1].trim() : '';
        if (next.isNotEmpty && next.length < 30) {
          brand.text = next;
          break;
        }
      }
    }
    if (brand.text.isEmpty) {
      final brands = ['AUDI', 'BMW', 'MERCEDES', 'VOLKSWAGEN', 'VW', 'OPEL', 'FORD', 'TOYOTA', 'SKODA', 'RENAULT', 'PEUGEOT', 'CITROEN', 'HYUNDAI', 'KIA'];
      for (final b in brands) {
        if (upper.contains(b)) { brand.text = b; break; }
      }
    }

    // Firma
    final companies = ['HDI', 'PZU', 'WARTA', 'ALLIANZ', 'ERGO', 'HESTIA', 'UNIQA', 'LINK4', 'AXA', 'GENERALI'];
    for (final c in companies) {
      if (upper.contains(c)) { comp.text = c; break; }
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
