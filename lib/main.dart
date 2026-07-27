import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app.dart';
import 'firebase_options.dart';
import 'services/push_notification_service.dart';
import 'core/services/sensor_alert_service.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
}

Future<void> main() async {
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.dumpErrorToConsole(details);
  };

  await runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();

    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Color(0xFF0B0F19),
      systemNavigationBarIconBrightness: Brightness.light,
    ));
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);

    debugPrint('=== STEP 1: Firebase init ===');
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    debugPrint('=== STEP 2: Firebase OK ===');

    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
    debugPrint('=== STEP 3: Background handler set ===');

    await FirebaseMessaging.instance.requestPermission(
      alert: true, badge: true, sound: true,
    );
    debugPrint('=== STEP 4: Notification permission done ===');

    await PushNotificationService.initialize();
    debugPrint('=== STEP 5: PushNotificationService OK ===');

    await PushNotificationService.subscribeToAlerts();
    debugPrint('=== STEP 6: subscribeToAlerts OK ===');

    await SensorAlertService.init();
    debugPrint('=== STEP 7: SensorAlertService OK ===');

    debugPrint('=== STEP 8: runApp ===');
    runApp(const ProviderScope(child: PredictXApp()));
  }, (error, stack) {
    debugPrint('=== FATAL ERROR: $error ===');
    debugPrint('=== STACK: $stack ===');
  });
}