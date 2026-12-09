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

    // Sprawdź czy to PZU
    final isPzu = upper.contains('PZU');

    if (isPzu) {
      _parsePzu(lines, upper);
    } else {
      _parseGeneric(lines, upper);
    }

    setState(() {});
  }

  void _parsePzu(List<String> lines, String upper) {
    // VIN
    final vinMatch = RegExp(r'\b([A-HJ-NPR-Z0-9]{17})\b').firstMatch(upper);
    if (vinMatch != null) vin.text = vinMatch.group(1)!;

    // Numer rejestracyjny - szukaj linii z "Numer rejestracyjny" i bierz wartość
    for (int i = 0; i < lines.length; i++) {
      final l = lines[i].toUpperCase();
      if (l.contains('NUMER REJESTRACYJNY') || l.contains('REGISTRATION NUMBER')) {
        // Wartość może być w tej samej linii lub następnej
        final sameLine = RegExp(r'([A-Z]{2,3}[0-9]{2,4}[A-Z]{1,3})').firstMatch(lines[i].toUpperCase());
        if (sameLine != null && sameLine.group(1)!.length >= 5) {
          reg.text = sameLine.group(1)!;
          break;
        }
        if (i + 1 < lines.length) {
          final next = RegExp(r'([A-Z]{2,3}[0-9]{2,4}[A-Z]{1,3})').firstMatch(lines[i + 1].toUpperCase());
          if (next != null) {
            reg.text = next.group(1)!;
            break;
          }
        }
      }
    }

    // Data końca - szukaj "Okres ubezpieczenia" i bierz datę końcową
    for (int i = 0; i < lines.length; i++) {
      final l = lines[i].toUpperCase();
      if (l.contains('OKRES UBEZPIECZENIA') || l.contains('INSURANCE PERIOD')) {
        for (int j = i; j < lines.length && j < i + 2; j++) {
          final m = RegExp(r'(\d{2})\.(\d{2})\.(\d{4})\s*[–-]\s*(\d{2})\.(\d{2})\.(\d{4})').firstMatch(lines[j]);
          if (m != null) {
            end.text = '${m.group(6)}-${m.group(5)}-${m.group(4)}';
            break;
          }
        }
        if (end.text.isNotEmpty) break;
      }
    }

    // Numer polisy
    for (int i = 0; i < lines.length; i++) {
      final l = lines[i].toUpperCase();
      if (l.contains('NUMER POLISY') || l.contains('POLICY NUMBER')) {
        final m = RegExp(r'(\d{8,15})').firstMatch(lines[i]);
        if (m != null) {
          pol.text = m.group(1)!;
          break;
        }
        if (i + 1 < lines.length) {
          final m2 = RegExp(r'(\d{8,15})').firstMatch(lines[i + 1]);
          if (m2 != null) {
            pol.text = m2.group(1)!;
            break;
          }
        }
      }
    }

    // Marka / model - szukaj "Marka / model" i bierz następną linię (pomijaj angielskie etykiety)
    for (int i = 0; i < lines.length; i++) {
      final l = lines[i].toUpperCase();
      if (l.contains('MARKA') && l.contains('MODEL')) {
        for (int j = i + 1; j < lines.length && j < i + 3; j++) {
          final next = lines[j].trim();
          final nextUp = next.toUpperCase();
          if (next.length > 2 && next.length < 45 &&
              !nextUp.contains('MAKE') && !nextUp.contains('MODEL') && !nextUp.contains('TYPE') &&
              !nextUp.contains('CAR ')) {
            brand.text = next;
            break;
          }
        }
        if (brand.text.isNotEmpty) break;
      }
    }

    // Posiadacz - szukaj "Posiadacz pojazdu" i bierz następną linię
    for (int i = 0; i < lines.length; i++) {
      final l = lines[i].toUpperCase();
      if (l.contains('POSIADACZ POJAZDU') || l.contains("VEHICLE'S OWNER") || l.contains('VEHICLE S OWNER')) {
        for (int j = i + 1; j < lines.length && j < i + 3; j++) {
          final c = lines[j].trim();
          final cUp = c.toUpperCase();
          if (c.length > 4 && c.length < 45 &&
              !cUp.contains('OWNER') && !cUp.contains('VEHICLE') &&
              !c.contains('78-') && !RegExp(r'\d{5}').hasMatch(c)) {
            owner.text = c;
            break;
          }
        }
        if (owner.text.isNotEmpty) break;
      }
    }

    // Firma
    comp.text = 'PZU';
  }

  void _parseGeneric(List<String> lines, String upper) {
    // VIN
    final vinMatch = RegExp(r'\b([A-HJ-NPR-Z0-9]{17})\b').firstMatch(upper);
    if (vinMatch != null) vin.text = vinMatch.group(1)!;

    // Numer rejestracyjny
    final regPatterns = [
      RegExp(r'(?:NR\s*REJ\.?|NUMER\s*REJESTRACYJNY|REGISTRATION\s*(?:NO|NUMBER))[:\s.]*([A-Z]{1,3}[0-9]{1,5}[A-Z]{0,3})', caseSensitive: false),
      RegExp(r'\b([A-Z]{2,3}\d{3,5}[A-Z]{0,2})\b'),
    ];
    for (final p in regPatterns) {
      final m = p.firstMatch(upper);
      if (m != null) {
        final c = m.group(1)!;
        if (c.length >= 5 && c.length <= 8) {
          reg.text = c;
          break;
        }
      }
    }

    // Data
    var m = RegExp(r'(\d{4}-\d{2}-\d{2})\s*[-–]\s*(\d{4}-\d{2}-\d{2})').firstMatch(upper);
    if (m != null) end.text = m.group(2)!;
    if (end.text.isEmpty) {
      m = RegExp(r'(\d{2})\.(\d{2})\.(\d{4})\s*[-–]\s*(\d{2})\.(\d{2})\.(\d{4})').firstMatch(upper);
      if (m != null) end.text = '${m.group(6)}-${m.group(5)}-${m.group(4)}';
    }

    // Firma
    final companies = ['UNIQA', 'HDI', 'WARTA', 'ALLIANZ', 'ERGO', 'HESTIA', 'LINK4', 'AXA', 'GENERALI', 'UNEXT', 'COMPENSA'];
    for (final c in companies) {
      if (upper.contains(c)) { comp.text = c; break; }
    }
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
