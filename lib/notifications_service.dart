import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationsService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static final StreamController<String> _noteIdStreamController = StreamController<String>.broadcast();
  static Stream<String> get noteIdStream => _noteIdStreamController.stream;

  static Future<void> init() async {
    if (kIsWeb) return; // No local notifications on Web

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: android);

    // Configuramos el onSelectNotification
    await _plugin.initialize(initSettings, onDidReceiveNotificationResponse: (NotificationResponse response) {
      if (response.payload != null) {
        _noteIdStreamController.add(response.payload!);
      }
    });

    final androidImpl = _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await androidImpl?.requestNotificationsPermission();
  }

  static Future<void> showTest() async {
    if (kIsWeb) return;
    const android = AndroidNotificationDetails(
      'test_channel',
      'Test Channel',
      importance: Importance.max,
      priority: Priority.high,
    );
    const details = NotificationDetails(android: android);
    // Enviamos un noteId de prueba
    await _plugin.show(1, 'Hola 👋', 'Esto es una notificación local', details, payload: 'test_note_id');
  }

  // Para mostrar una notificación real con un noteId
  static Future<void> showProximityNotification(String title, String body, String noteId) async {
    if (kIsWeb) return;
    const android = AndroidNotificationDetails(
      'proximity_channel',
      'Proximity Alerts',
      importance: Importance.max,
      priority: Priority.high,
    );
    const details = NotificationDetails(android: android);
    await _plugin.show(0, title, body, details, payload: noteId);
  }

  static void dispose() {
    _noteIdStreamController.close();
  }
}