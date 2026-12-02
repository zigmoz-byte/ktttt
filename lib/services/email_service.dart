import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';
import 'package:shared_preferences/shared_preferences.dart';

class EmailService {
  static Future<void> saveSettings(String smtpEmail, String smtpPassword, String recipients) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('smtp_email', smtpEmail);
    await prefs.setString('smtp_password', smtpPassword);
    await prefs.setString('recipients', recipients);
  }

  static Future<Map<String, String>> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'smtp_email': prefs.getString('smtp_email') ?? '',
      'smtp_password': prefs.getString('smtp_password') ?? '',
      'recipients': prefs.getString('recipients') ?? '',
    };
  }

  static Future<bool> sendReminder(String subject, String body) async {
    final settings = await loadSettings();
    final from = settings['smtp_email']!;
    final password = settings['smtp_password']!;
    final recipients = settings['recipients']!.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    if (from.isEmpty || password.isEmpty || recipients.isEmpty) return false;

    final smtpServer = gmail(from, password);
    final message = Message()
      ..from = Address(from, 'Ubezpieczenia Komis')
      ..recipients.addAll(recipients)
      ..subject = subject
      ..text = body;

    try {
      await send(message, smtpServer);
      return true;
    } catch (e) {
      return false;
    }
  }
}
