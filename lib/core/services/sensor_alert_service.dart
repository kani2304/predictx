import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/foundation.dart';

/// Monitors sensor readings and fires local notifications
/// when thresholds are exceeded.
class SensorAlertService {
  static final _notifications = FlutterLocalNotificationsPlugin();
  static bool _initialised = false;
  static final Set<String> _firedAlerts = {}; // deduplicate

  static Future<void> init() async {
    if (_initialised || kIsWeb) return;
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios     = DarwinInitializationSettings();
    await _notifications.initialize(
      const InitializationSettings(android: android, iOS: ios),
    );
    _initialised = true;
  }

  /// Call this with each new sensor reading to evaluate thresholds
  static Future<void> evaluate(String machineName, Map<String, dynamic> reading) async {
    if (kIsWeb || !_initialised) return;

    final temp      = (reading['temperature'] as num?)?.toDouble() ?? 0;
    final vibration = (reading['vibration'] as num?)?.toDouble() ?? 0;
    final rpm       = (reading['rpm'] as num?)?.toDouble() ?? 0;
    final machineId = reading['machineId'] as String? ?? '';

    // Critical temperature
    if (temp > 90) {
      final key = '$machineId:temp:critical';
      if (!_firedAlerts.contains(key)) {
        _firedAlerts.add(key);
        await _fire(
          id: key.hashCode.abs() % 10000,
          title: '🔴 CRITICAL: $machineName Overheating',
          body: 'Temperature ${temp.toStringAsFixed(1)}°C exceeds 90°C critical limit. Stop machine immediately.',
          channelId: 'critical_alerts',
          channelName: 'Critical Alerts',
          importance: Importance.max,
          priority: Priority.max,
          machineId: machineId,
          severity: 'critical',
          type: 'temperature',
        );
      }
    } else if (temp > 75) {
      final key = '$machineId:temp:warning';
      if (!_firedAlerts.contains(key)) {
        _firedAlerts.add(key);
        await _fire(
          id: key.hashCode.abs() % 10000,
          title: '⚠️ WARNING: $machineName Temperature High',
          body: 'Temperature ${temp.toStringAsFixed(1)}°C exceeds 75°C warning threshold.',
          channelId: 'warning_alerts',
          channelName: 'Warning Alerts',
          importance: Importance.high,
          priority: Priority.high,
          machineId: machineId,
          severity: 'warning',
          type: 'temperature',
        );
      }
    } else {
      // Clear alert when resolved
      _firedAlerts.remove('$machineId:temp:critical');
      _firedAlerts.remove('$machineId:temp:warning');
    }

    // Critical vibration
    if (vibration > 14) {
      final key = '$machineId:vib:critical';
      if (!_firedAlerts.contains(key)) {
        _firedAlerts.add(key);
        await _fire(
          id: key.hashCode.abs() % 10000,
          title: '🔴 CRITICAL: $machineName Vibration',
          body: 'Vibration ${vibration.toStringAsFixed(2)} mm/s exceeds 14 mm/s critical limit.',
          channelId: 'critical_alerts',
          channelName: 'Critical Alerts',
          importance: Importance.max,
          priority: Priority.max,
          machineId: machineId,
          severity: 'critical',
          type: 'vibration',
        );
      }
    } else if (vibration > 8) {
      final key = '$machineId:vib:warning';
      if (!_firedAlerts.contains(key)) {
        _firedAlerts.add(key);
        await _fire(
          id: key.hashCode.abs() % 10000,
          title: '⚠️ WARNING: $machineName Vibration High',
          body: 'Vibration ${vibration.toStringAsFixed(2)} mm/s exceeds 8 mm/s warning threshold.',
          channelId: 'warning_alerts',
          channelName: 'Warning Alerts',
          importance: Importance.high,
          priority: Priority.high,
          machineId: machineId,
          severity: 'warning',
          type: 'vibration',
        );
      }
    } else {
      _firedAlerts.remove('$machineId:vib:critical');
      _firedAlerts.remove('$machineId:vib:warning');
    }

    // Critical RPM
    if (rpm > 3800) {
      final key = '$machineId:rpm:critical';
      if (!_firedAlerts.contains(key)) {
        _firedAlerts.add(key);
        await _fire(
          id: key.hashCode.abs() % 10000,
          title: '🔴 CRITICAL: $machineName RPM Exceeded',
          body: 'RPM ${rpm.toStringAsFixed(0)} exceeds 3800 RPM critical limit.',
          channelId: 'critical_alerts',
          channelName: 'Critical Alerts',
          importance: Importance.max,
          priority: Priority.max,
          machineId: machineId,
          severity: 'critical',
          type: 'rpm',
        );
      }
    } else {
      _firedAlerts.remove('$machineId:rpm:critical');
    }
  }

  static Future<void> _fire({
    required int id,
    required String title,
    required String body,
    required String channelId,
    required String channelName,
    required Importance importance,
    required Priority priority,
    required String machineId,
    required String severity,
    required String type,
  }) async {
    // Fire local notification
    await _notifications.show(
      id,
      title,
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          channelName,
          importance: importance,
          priority: priority,
          enableVibration: true,
          playSound: true,
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
    );

    // Also write to Firestore alerts collection
    try {
      await FirebaseFirestore.instance.collection('alerts').add({
        'machineId':    machineId,
        'type':         type,
        'severity':     severity,
        'message':      body,
        'timestamp':    FieldValue.serverTimestamp(),
        'acknowledged': false,
      });
    } catch (_) {}
  }

  /// Maintenance overdue notification
  static Future<void> notifyMaintenanceOverdue({
    required String machineName,
    required String machineId,
    required int daysSince,
  }) async {
    if (kIsWeb || !_initialised) return;
    final key = '$machineId:maintenance:overdue';
    if (_firedAlerts.contains(key)) return;
    _firedAlerts.add(key);

    await _fire(
      id: key.hashCode.abs() % 10000,
      title: '🔧 Maintenance Overdue: $machineName',
      body: 'Last maintenance was $daysSince days ago. Scheduled maintenance is overdue.',
      channelId: 'maintenance_alerts',
      channelName: 'Maintenance Alerts',
      importance: Importance.high,
      priority: Priority.high,
      machineId: machineId,
      severity: 'warning',
      type: 'maintenance_due',
    );
  }
}
