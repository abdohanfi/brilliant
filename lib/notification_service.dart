import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();

  static Future<void> init() async {
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings();
    const settings = InitializationSettings(android: android, iOS: ios);
    await _plugin.initialize(settings);

    final androidImpl = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await androidImpl?.requestNotificationsPermission();
  }

  static Future<void> showPaymentDue(String playerName, String cycleId) async {
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'payment_due',
        'Payment reminders',
        channelDescription: 'Reminders when a player reaches renewal/payment due status',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );

    final id = cycleId.hashCode & 0x7fffffff;
    await _plugin.show(
      id,
      'Payment due',
      '$playerName completed the current 8-session cycle. Renewal payment is due.',
      details,
    );
  }
}
