import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/datasources/sensor_firestore_datasource.dart';
import '../../domain/entities/sensor_reading.dart';
import '../../../../services/mqtt_service.dart';

// ── Infrastructure ────────────────────────────────────────────────────
final sensorDatasourceProvider = Provider(
    (_) => SensorFirestoreDatasource(FirebaseFirestore.instance));

// ── MQTT service (singleton) ──────────────────────────────────────────
final mqttServiceProvider = ChangeNotifierProvider<MqttService>((ref) {
  final ds = ref.watch(sensorDatasourceProvider);
  final svc = MqttService(ds);
  // Auto-connect on first access
  svc.connect();
  ref.onDispose(svc.dispose);
  return svc;
});

// ── Latest reading stream per machine ─────────────────────────────────
final latestSensorProvider =
    StreamProvider.family<SensorReading?, String>((ref, machineId) {
  return ref
      .watch(sensorDatasourceProvider)
      .watchLatest(machineId);
});

// ── History stream per machine ────────────────────────────────────────
final sensorHistoryProvider =
    StreamProvider.family<List<SensorReading>, String>((ref, machineId) {
  return ref
      .watch(sensorDatasourceProvider)
      .watchHistory(machineId, limit: 50);
});

// ── Simulated reading notifier (for demo/testing without real ESP32) ──
class SimulatedSensorNotifier
    extends StateNotifier<AsyncValue<SensorReading?>> {
  final SensorFirestoreDatasource _ds;
  final String machineId;

  SimulatedSensorNotifier(this._ds, this.machineId)
      : super(const AsyncValue.data(null));

  Future<void> pushSimulated() async {
    final now   = DateTime.now();
    final base  = SensorReading(
      id:             '',
      machineId:      machineId,
      timestamp:      now,
      temperature:    65 + (now.second % 20).toDouble(),
      vibration:      4 + (now.millisecond % 8).toDouble() / 10,
      rpm:            2800 + (now.second * 3 % 400).toDouble(),
      operatingHours: 1250 + now.minute / 60,
      source:         'simulated',
    );
    state = AsyncValue.data(base);
    await _ds.write(base);
  }
}

final simulatedSensorProvider = StateNotifierProvider.family<
    SimulatedSensorNotifier,
    AsyncValue<SensorReading?>,
    String>((ref, machineId) {
  return SimulatedSensorNotifier(
      ref.watch(sensorDatasourceProvider), machineId);
});

// ── Chart data derived from history ───────────────────────────────────
final tempChartDataProvider =
    Provider.family<List<SensorChartPoint>, String>((ref, machineId) {
  final history =
      ref.watch(sensorHistoryProvider(machineId)).valueOrNull ?? [];
  return history
      .map((r) => SensorChartPoint(time: r.timestamp, value: r.temperature))
      .toList();
});

final vibChartDataProvider =
    Provider.family<List<SensorChartPoint>, String>((ref, machineId) {
  final history =
      ref.watch(sensorHistoryProvider(machineId)).valueOrNull ?? [];
  return history
      .map((r) => SensorChartPoint(time: r.timestamp, value: r.vibration))
      .toList();
});

final rpmChartDataProvider =
    Provider.family<List<SensorChartPoint>, String>((ref, machineId) {
  final history =
      ref.watch(sensorHistoryProvider(machineId)).valueOrNull ?? [];
  return history
      .map((r) => SensorChartPoint(time: r.timestamp, value: r.rpm))
      .toList();
});
