import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;

class NotificationService {
  static final _n = FlutterLocalNotificationsPlugin();

  static Future<void> init() async {
    tz.initializeTimeZones();
    const android = AndroidInitializationSettings('@android:drawable/sym_def_app_icon');
    await _n.initialize(const InitializationSettings(android: android));

    // Utwórz kanał powiadomień
    const channel = AndroidNotificationChannel(
      'ch',
      'Ubezpieczenia',
      importance: Importance.high,
    );
    await _n.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);

    // Poproś o uprawnienie do dokładnych alarmów (Android 12+)
    await _n.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestExactAlarmsPermission();
  }

  static Future<void> scheduleForPolicy({
    required int id,
    required String policyNumber,
    required String registration,
    required String endDate,
  }) async {
    final end = DateTime.tryParse(endDate);
    if (end == null) return;

    final messages = [
      (3, 'kończy się za 3 dni'),
      (2, 'kończy się za 2 dni'),
      (0, 'kończy się dziś, ubezpiecz pojazd'),
    ];

    for (final (daysBefore, text) in messages) {
      final when = end.subtract(Duration(days: daysBefore));
      final scheduled = DateTime(when.year, when.month, when.day, 9, 0);
      if (scheduled.isBefore(DateTime.now())) continue;

      await _n.zonedSchedule(
        id * 10 + daysBefore,
        'Ubezpieczenie',
        'Polisa nr $policyNumber / Nr rej $registration $text',
        tz.TZDateTime.from(scheduled, tz.local),
        const NotificationDetails(android: AndroidNotificationDetails('ch', 'Ubezpieczenia', importance: Importance.high, priority: Priority.high)),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      );
    }
  }

  static Future<void> cancelForPolicy(int id) async {
    await _n.cancel(id * 10 + 3);
    await _n.cancel(id * 10 + 2);
    await _n.cancel(id * 10);
  }
}
