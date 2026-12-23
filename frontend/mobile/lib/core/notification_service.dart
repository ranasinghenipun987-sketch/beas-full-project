import 'package:firebase_messaging/firebase_messaging.dart';
import 'api_client.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Background payloads are handled by the OS notification tray. Keep this
  // callback free of UI work; initialize Firebase in main.dart first.
}

class NotificationService {
  NotificationService(this.api);
  final ApiClient api;

  Future<void> initialize() async {
    final messaging = FirebaseMessaging.instance;
    await messaging.requestPermission(alert: true, badge: true, sound: true);
    final token = await messaging.getToken();
    if (token != null) await api.post('/devices', {'token': token, 'platform': 'android'});
    FirebaseMessaging.instance.onTokenRefresh.listen((newToken) {
      api.post('/devices', {'token': newToken, 'platform': 'android'});
    });
  }
}
