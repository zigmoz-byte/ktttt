import 'package:workmanager/workmanager.dart';
import 'package:ubezpieczenia_app/services/email_service.dart';
import 'package:ubezpieczenia_app/services/database_service.dart';

const taskName = 'checkExpiringPolicies';

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    if (task == taskName) {
      final items = await DatabaseService.getAll();
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final soon = items.where((i) {
        final end = DateTime.tryParse(i.endDate);
        if (end == null) return false;
        final diff = end.difference(today).inDays;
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
        await EmailService.sendReminder('Kończące się ubezpieczenia komisowe', 'Dzień dobry,\n\nPoniższe polisy krótkoterminowe kończą się w najbliższych dniach:\n\n$body\nProszę o sprawdzenie i ewentualne przedłużenie.\n\nPozdrawiam\nAplikacja Przypomnienia Polis');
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
