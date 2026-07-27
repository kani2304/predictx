import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class PushNotificationService {
  static final _local = FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  static Future<void> initialize() async {
    if (_initialized) return;

    // Android channel
    const androidChannel = AndroidNotificationChannel(
      'predictx_alerts',
      'PredictX Alerts',
      description: 'Machine health alerts and maintenance reminders',
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
    );

    await _local
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(androidChannel);

    const initSettings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      ),
    );

    await _local.initialize(initSettings,
        onDidReceiveNotificationResponse: _onTap);

    // Foreground FCM handler
    FirebaseMessaging.onMessage.listen(_handleForeground);

    // Background → foreground tap
    FirebaseMessaging.onMessageOpenedApp.listen(_handleTap);

    _initialized = true;
    debugPrint('[Push] Initialized');
  }

  static void _handleForeground(RemoteMessage msg) {
    final notification = msg.notification;
    if (notification == null) return;

    final data       = msg.data;
    final severity   = data['severity'] ?? 'info';
    final notifColor = switch (severity) {
      'critical' => const Color(0xFFFF4D4F),
      'warning'  => const Color(0xFFFFB800),
      _          => const Color(0xFF00E5FF),
    };

    _local.show(
      notification.hashCode,
      notification.title,
      notification.body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          'predictx_alerts',
          'PredictX Alerts',
          importance:           Importance.max,
          priority:             Priority.high,
          color:                notifColor,
          icon:                 '@mipmap/ic_launcher',
          channelShowBadge:     true,
          enableLights:         true,
          ledColor:             notifColor,
          ledOnMs:              1000,
          ledOffMs:             500,
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      payload: msg.data['machineId'],
    );
  }

  static void _handleTap(RemoteMessage msg) {
    // TODO: navigate to machine detail on tap
    debugPrint('[Push] Tapped: ${msg.data}');
  }

  static void _onTap(NotificationResponse resp) {
    debugPrint('[Push] Local tap payload: ${resp.payload}');
  }

  // ── Save FCM token to Firestore ───────────────────────────────────
  static Future<void> saveFcmToken(String userId) async {
    final token = await FirebaseMessaging.instance.getToken();
    if (token == null) return;
    await FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .update({'fcmToken': token, 'fcmUpdatedAt': FieldValue.serverTimestamp()});
    debugPrint('[Push] Token saved for $userId');

    // Handle token refresh
    FirebaseMessaging.instance.onTokenRefresh.listen((newToken) {
      FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .update({'fcmToken': newToken});
    });
  }

  // ── Subscribe to machine-specific topic ───────────────────────────
  static Future<void> subscribeToMachine(String machineId) async {
    if (kIsWeb) return;
    await FirebaseMessaging.instance.subscribeToTopic('machine_$machineId');
  }

  static Future<void> unsubscribeFromMachine(String machineId) async {
    if (kIsWeb) return;
    await FirebaseMessaging.instance.unsubscribeFromTopic('machine_$machineId');
  }

  static Future<void> subscribeToAlerts() async {
    if (kIsWeb) return;
    await FirebaseMessaging.instance.subscribeToTopic('all_alerts');
  }
}
