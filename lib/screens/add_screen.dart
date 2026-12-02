import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/insurance.dart';
import '../services/database_service.dart';
import '../services/ocr_service.dart';
import '../services/notification_service.dart';

class AddScreen extends StatefulWidget {
  final Insurance? existing;
  const AddScreen({super.key, this.existing});
  @override
  State<AddScreen> createState() => _AddScreenState();
}

class _AddScreenState extends State<AddScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController reg, vin, end, pol, brand, comp, owner;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    reg = TextEditingController(text: e?.registration ?? '');
    vin = TextEditingController(text: e?.vin ?? '');
    end = TextEditingController(text: e?.endDate ?? '');
    pol = TextEditingController(text: e?.policyNumber ?? '');
    brand = TextEditingController(text: e?.brandModel ?? '');
    comp = TextEditingController(text: e?.company ?? '');
    owner = TextEditingController(text: e?.owner ?? '');
  }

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

    for (int i = 0; i < lines.length; i++) {
      final line = lines[i].toUpperCase();
      if (line.contains('NR REJ') || line.contains('REGISTRATION')) {
        for (int j = i; j < lines.length && j < i + 3; j++) {
          final m = RegExp(r'\b([A-Z]{2,3}[0-9A-Z]{4,6})\b').firstMatch(lines[j].toUpperCase());
          if (m != null && !lines[j].toUpperCase().contains('MARKA')) {
            reg.text = m.group(1)!;
            break;
          }
        }
        if (reg.text.isNotEmpty) break;
      }
    }
    if (reg.text.isEmpty) {
      final m = RegExp(r'\b([A-Z]{2,3}[0-9A-Z]{4,6})\b').firstMatch(upper);
      if (m != null) reg.text = m.group(1)!;
    }

    final vinMatch = RegExp(r'\b([A-HJ-NPR-Z0-9]{17})\b').firstMatch(upper);
    if (vinMatch != null) vin.text = vinMatch.group(1)!;

    final rangeMatch = RegExp(r'(?:OD\s*)?(\d{4}-\d{2}-\d{2})\s*(?:DO|-)\s*(\d{4}-\d{2}-\d{2})', caseSensitive: false).firstMatch(text);
    if (rangeMatch != null) {
      end.text = rangeMatch.group(2)!;
    } else {
      final dates = RegExp(r'\b(\d{4}-\d{2}-\d{2})\b').allMatches(text).map((m) => m.group(1)!).toList();
      if (dates.length >= 2) end.text = dates.last;
      else if (dates.isNotEmpty) end.text = dates.first;
    }

    for (int i = 0; i < lines.length; i++) {
      final line = lines[i].toUpperCase();
      if (line.contains('NR/NO') || line.contains('NR POLISY') || line.contains('NUMER POLISY') || line.contains('POLICY')) {
        final m = RegExp(r'(\d{8,})').firstMatch(lines[i]);
        if (m != null) { pol.text = m.group(1)!; break; }
        if (i + 1 < lines.length) {
          final m2 = RegExp(r'(\d{8,})').firstMatch(lines[i + 1]);
          if (m2 != null) { pol.text = m2.group(1)!; break; }
        }
      }
    }

    for (int i = 0; i < lines.length; i++) {
      final line = lines[i].toUpperCase();
      if (line.contains('MARKA') || line.contains('MAKE') || line.contains('MODEL')) {
        for (int j = i; j < lines.length && j < i + 3; j++) {
          final candidate = lines[j].trim();
          if (candidate.length > 3 && candidate.length < 40 && !candidate.toUpperCase().contains('NR REJ') && !candidate.toUpperCase().contains('VIN')) {
            final brands = ['AUDI', 'BMW', 'MERCEDES', 'VOLKSWAGEN', 'VW', 'OPEL', 'FORD', 'TOYOTA', 'SKODA', 'RENAULT', 'PEUGEOT', 'CITROEN', 'HYUNDAI', 'KIA'];
            for (final b in brands) {
              if (candidate.toUpperCase().contains(b)) {
                brand.text = candidate;
                break;
              }
            }
            if (brand.text.isNotEmpty) break;
          }
        }
        if (brand.text.isNotEmpty) break;
      }
    }
    if (brand.text.isEmpty) {
      final brands = ['AUDI', 'BMW', 'MERCEDES', 'VOLKSWAGEN', 'VW', 'OPEL', 'FORD', 'TOYOTA', 'SKODA', 'RENAULT', 'PEUGEOT', 'CITROEN', 'HYUNDAI', 'KIA'];
      for (final b in brands) {
        if (upper.contains(b)) { brand.text = b; break; }
      }
    }

    for (int i = 0; i < lines.length; i++) {
      final line = lines[i].toUpperCase();
      if (line.contains('UBEZPIECZONY') || line.contains('POLICYHOLDER') || line.contains('POSIADACZ')) {
        if (i + 1 < lines.length) {
          final candidate = lines[i + 1].trim();
          if (candidate.length > 3 && candidate.length < 50 && !candidate.contains('78-') && !candidate.contains('UL.')) {
            owner.text = candidate;
            break;
          }
        }
      }
    }
    if (owner.text.isEmpty) {
      for (final line in lines) {
        if (RegExp(r'^[A-ZĄĆĘŁŃÓŚŹŻ][A-ZĄĆĘŁŃÓŚŹŻ\s]{5,30}$').hasMatch(line) && !line.contains('AUDI') && !line.contains('OC ') && line.split(' ').length >= 2) {
          owner.text = line;
          break;
        }
      }
    }

    final companies = ['HDI', 'PZU', 'WARTA', 'ALLIANZ', 'ERGO', 'HESTIA', 'UNIQA', 'LINK4', 'AXA', 'GENERALI'];
    for (final c in companies) {
      if (upper.contains(c)) { comp.text = c; break; }
    }

    setState(() {});
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;

    // Sprawdź czy istnieje już polisa z tym VIN (tylko przy dodawaniu nowej)
    if (widget.existing == null && vin.text.isNotEmpty) {
      final all = await DatabaseService.getAll();
      final existing = all.where((i) => i.vin.toUpperCase() == vin.text.toUpperCase()).toList();
      if (existing.isNotEmpty) {
        final ok = await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
            title: const Text('Znaleziono starą polisę'),
            content: Text('Jest już polisa z VIN ${vin.text} (${existing.first.registration}). Usunąć ją?'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Zostaw')),
              TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Usuń starą')),
            ],
          ),
        );
        if (ok == true) {
          for (final e in existing) {
            await DatabaseService.delete(e.id!);
            await NotificationService.cancelForPolicy(e.id!);
          }
        }
      }
    }

    final item = Insurance(
      id: widget.existing?.id,
      registration: reg.text,
      vin: vin.text,
      endDate: end.text,
      policyNumber: pol.text,
      brandModel: brand.text,
      company: comp.text,
      owner: owner.text,
    );
    if (widget.existing == null) {
      await DatabaseService.insert(item);
      final newId = await DatabaseService.getLastId();
      if (newId != null) await NotificationService.scheduleForPolicy(id: newId, policyNumber: item.policyNumber, registration: item.registration, endDate: item.endDate);
    } else {
      await DatabaseService.update(item);
      await NotificationService.cancelForPolicy(item.id!);
      await NotificationService.scheduleForPolicy(id: item.id!, policyNumber: item.policyNumber, registration: item.registration, endDate: item.endDate);
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.existing == null ? 'Dodaj' : 'Edytuj')),
    body: Padding(padding: const EdgeInsets.all(16), child: Form(key: _form, child: ListView(children: [
      ElevatedButton.icon(onPressed: _pickImage, icon: const Icon(Icons.camera_alt), label: const Text('Zrób zdjęcie polisy')),
      const SizedBox(height: 16),
      TextFormField(controller: reg, decoration: const InputDecoration(labelText: 'Nr rejestracyjny'), validator: (v) => v!.isEmpty ? 'Wymagane' : null),
      TextFormField(controller: vin, decoration: const InputDecoration(labelText: 'VIN')),
      TextFormField(controller: end, decoration: const InputDecoration(labelText: 'Data końca YYYY-MM-DD')),
      TextFormField(controller: pol, decoration: const InputDecoration(labelText: 'Nr polisy')),
      TextFormField(controller: brand, decoration: const InputDecoration(labelText: 'Marka / model')),
      TextFormField(controller: owner, decoration: const InputDecoration(labelText: 'Posiadacz')),
      TextFormField(controller: comp, decoration: const InputDecoration(labelText: 'Firma')),
      const SizedBox(height: 20),
      ElevatedButton(onPressed: _save, child: const Text('Zapisz')),
    ]))),
  );
}
