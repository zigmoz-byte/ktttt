import 'package:workmanager/workmanager.dart';
import 'package:ubezpieczenia_app/services/email_service.dart';
import 'package:ubezpieczenia_app/services/database_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

const taskName = 'checkExpiringPolicies';

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    if (task == taskName) {
      final prefs = await SharedPreferences.getInstance();
      final lastSent = prefs.getString('last_email_date') ?? '';
      final today = DateTime.now().toIso8601String().substring(0, 10);
      if (lastSent == today) return true; // już wysłane dzisiaj

      final items = await DatabaseService.getAll();
      final now = DateTime.now();
      final todayDate = DateTime(now.year, now.month, now.day);
      final soon = items.where((i) {
        final end = DateTime.tryParse(i.endDate);
        if (end == null) return false;
        final diff = end.difference(todayDate).inDays;
        return diff >= 0 && diff <= 3;
      }).toList();

      if (soon.isNotEmpty) {
        final body = soon.map((i) => '''
Polisa: ${i.policyNumber}
Nr rej.: ${i.registration}
VIN: ${i.vin}
Marka/model: ${i.brandModel}
Posiadacz: ${i.owner}
Firma: ${i.company}
Koniec: ${i.endDate}
---''').join('\n');
        final sent = await EmailService.sendReminder('Kończące się ubezpieczenia komisowe', 'Dzień dobry,\n\nPoniższe polisy krótkoterminowe kończą się w najbliższych dniach:\n\n$body\nProszę o sprawdzenie i ewentualne przedłużenie.\n\nPozdrawiam\nAplikacja Przypomnienia Polis');
        if (sent) await prefs.setString('last_email_date', today);
      }
    }
    return true;
  });
}

class BackgroundService {
  static Future<void> init() async {
    await Workmanager().initialize(callbackDispatcher, isInDebugMode: false);
    await Workmanager().registerPeriodicTask(
      taskName,
      taskName,
      frequency: const Duration(hours: 24),
      initialDelay: _delayUntil9(),
    );
  }

  static Duration _delayUntil9() {
    final now = DateTime.now();
    var next = DateTime(now.year, now.month, now.day, 9, 0);
    if (now.isAfter(next)) next = next.add(const Duration(days: 1));
    return next.difference(now);
  }
}
