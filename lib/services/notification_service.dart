import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  static final _n = FlutterLocalNotificationsPlugin();
  static Future<void> init() async {
    const android = AndroidInitializationSettings('@android:drawable/sym_def_app_icon');
    await _n.initialize(const InitializationSettings(android: android));
  }
  static Future<void> show(String title, String body) async {
    const d = AndroidNotificationDetails('ch', 'Ubezpieczenia', importance: Importance.high);
    await _n.show(0, title, body, const NotificationDetails(android: d));
  }
}
