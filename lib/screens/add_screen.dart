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

    // VIN - 17 znaków
    final vinMatch = RegExp(r'\b([A-HJ-NPR-Z0-9]{17})\b').firstMatch(upper);
    if (vinMatch != null) vin.text = vinMatch.group(1)!;

    // Numer rejestracyjny - szukaj przy etykietach i typowych wzorcach
    String? foundReg;
    final regLabelPatterns = [
      RegExp(r'(?:NR\s*REJ\.?|NUMER\s*REJESTRACYJNY|REGISTRATION\s*(?:NO|NUMBER))[:\s.]*([A-Z]{1,3}[0-9]{1,5}[A-Z]{0,3})', caseSensitive: false),
      RegExp(r'\b([A-Z]{2,3}\d{3,5}[A-Z]{0,2})\b'),
      RegExp(r'\b([A-Z]{2,3}[0-9]{2}[A-Z]{1,3})\b'),
    ];
    for (final p in regLabelPatterns) {
      final m = p.firstMatch(upper);
      if (m != null) {
        final c = m.group(1)!;
        if (c.length >= 5 && c.length <= 8 && !c.contains('VIN') && !c.contains('POLISY')) {
          foundReg = c;
          break;
        }
      }
    }
    // Dodatkowo szukaj w liniach blisko etykiet
    if (foundReg == null) {
      for (int i = 0; i < lines.length; i++) {
        final l = lines[i].toUpperCase();
        if (l.contains('NR REJ') || l.contains('REJESTRACYJNY') || l.contains('REGISTRATION')) {
          for (int j = i; j < lines.length && j < i + 2; j++) {
            final m = RegExp(r'\b([A-Z]{2,3}[0-9A-Z]{3,6})\b').firstMatch(lines[j].toUpperCase());
            if (m != null && m.group(1)!.length >= 5) {
              foundReg = m.group(1)!;
              break;
            }
          }
          if (foundReg != null) break;
        }
      }
    }
    if (foundReg != null) reg.text = foundReg;

    // Data końca
    String? endDate;
    // YYYY-MM-DD - YYYY-MM-DD
    var m = RegExp(r'(\d{4}-\d{2}-\d{2})\s*[-–]\s*(\d{4}-\d{2}-\d{2})').firstMatch(text);
    if (m != null) endDate = m.group(2);
    // DD.MM.YYYY - DD.MM.YYYY
    if (endDate == null) {
      m = RegExp(r'(\d{2})\.(\d{2})\.(\d{4})\s*[-–]\s*(\d{2})\.(\d{2})\.(\d{4})').firstMatch(text);
      if (m != null) endDate = '${m.group(6)}-${m.group(5)}-${m.group(4)}';
    }
    // DD.MM.YYYY – DD.MM.YYYY (z en-dash)
    if (endDate == null) {
      m = RegExp(r'(\d{2})\.(\d{2})\.(\d{4})\s*[–-]\s*(\d{2})\.(\d{2})\.(\d{4})').firstMatch(text);
      if (m != null) endDate = '${m.group(6)}-${m.group(5)}-${m.group(4)}';
    }
    if (endDate != null) end.text = endDate;

    // Numer polisy
    final polPatterns = [
      RegExp(r'(?:NUMER\s*POLISY|NR/?NO\.?|POLICY\s*NUMBER)[:\s]*([A-Z0-9-]{6,20})', caseSensitive: false),
      RegExp(r'\b(\d{4}-\d{6,12})\b'),
      RegExp(r'\b(\d{9,15})\b'),
    ];
    for (final p in polPatterns) {
      final mm = p.firstMatch(text);
      if (mm != null) {
        final c = mm.group(1)!;
        if (c.length >= 8 && !c.contains(vin.text)) {
          pol.text = c;
          break;
        }
      }
    }

    // Marka / model - szukaj przy etykietach
    String? foundBrand;
    final brandLabelPatterns = [
      RegExp(r'(?:MARKA\s*(?:I|/)\s*MODEL|MAKE[,/\s]*MODEL|MARKA\s*/\s*MAKE|MARKA,\s*MODEL)[:\s]*([A-Z][A-Z0-9\s\-/]{2,40})', caseSensitive: false),
    ];
    for (final p in brandLabelPatterns) {
      final mm = p.firstMatch(text);
      if (mm != null) {
        foundBrand = mm.group(1)!.trim();
        break;
      }
    }
    // Szukaj w liniach po etykiecie
    if (foundBrand == null) {
      for (int i = 0; i < lines.length; i++) {
        final l = lines[i].toUpperCase();
        if (l.contains('MARKA') && (l.contains('MODEL') || l.contains('MAKE'))) {
          if (i + 1 < lines.length) {
            final next = lines[i + 1].trim();
            if (next.length > 2 && next.length < 40 && !next.toUpperCase().contains('VIN')) {
              foundBrand = next;
              break;
            }
          }
        }
      }
    }
    // Fallback - znane marki
    if (foundBrand == null || foundBrand.isEmpty) {
      final brands = ['AUDI', 'BMW', 'MERCEDES', 'VOLKSWAGEN', 'VW', 'OPEL', 'FORD', 'TOYOTA', 'SKODA', 'RENAULT', 'PEUGEOT', 'CITROEN', 'HYUNDAI', 'KIA', 'FIAT', 'SEAT', 'NISSAN', 'IVECO'];
      for (final b in brands) {
        if (upper.contains(b)) { foundBrand = b; break; }
      }
    }
    if (foundBrand != null && foundBrand.isNotEmpty) brand.text = foundBrand;

    // Posiadacz / właściciel
    for (int i = 0; i < lines.length; i++) {
      final l = lines[i].toUpperCase();
      if (l.contains('WŁAŚCICIEL') || l.contains('UBEZPIECZONY') || l.contains('POSIADACZ') || l.contains('OWNER') || l.contains('POLICYHOLDER')) {
        for (int j = i + 1; j < lines.length && j < i + 3; j++) {
          final c = lines[j].trim();
          if (c.length > 4 && c.length < 45 &&
              !c.contains('78-') && !c.toUpperCase().contains('UL.') &&
              !c.toUpperCase().contains('ADRES') && !RegExp(r'\d{5}').hasMatch(c) &&
              !c.toUpperCase().contains('VIN') && !c.toUpperCase().contains('MARKA')) {
            owner.text = c;
            break;
          }
        }
        if (owner.text.isNotEmpty) break;
      }
    }

    // Firma
    final companies = ['UNIQA', 'HDI', 'PZU', 'WARTA', 'ALLIANZ', 'ERGO', 'HESTIA', 'LINK4', 'AXA', 'GENERALI', 'UNEXT', 'COMPENSA'];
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
