import 'package:equatable/equatable.dart';

class SensorReading extends Equatable {
  final String id;
  final String machineId;
  final DateTime timestamp;
  final double temperature;   // °C
  final double vibration;     // mm/s
  final double rpm;
  final double operatingHours;
  final String? source;       // 'mqtt' | 'manual' | 'simulated'

  const SensorReading({
    required this.id,
    required this.machineId,
    required this.timestamp,
    required this.temperature,
    required this.vibration,
    required this.rpm,
    required this.operatingHours,
    this.source = 'mqtt',
  });

  // ── Derived health thresholds ─────────────────────────────────────
  bool get isTempWarning  => temperature > 75;
  bool get isTempCritical => temperature > 90;
  bool get isVibWarning   => vibration > 8;
  bool get isVibCritical  => vibration > 14;
  bool get isRpmWarning   => rpm > 3200;
  bool get isRpmCritical  => rpm > 3800;

  bool get hasAnyWarning =>
      isTempWarning || isVibWarning || isRpmWarning;
  bool get hasAnyCritical =>
      isTempCritical || isVibCritical || isRpmCritical;

  SensorReading copyWith({
    double? temperature,
    double? vibration,
    double? rpm,
    double? operatingHours,
  }) =>
      SensorReading(
        id: id,
        machineId: machineId,
        timestamp: timestamp,
        temperature: temperature ?? this.temperature,
        vibration: vibration ?? this.vibration,
        rpm: rpm ?? this.rpm,
        operatingHours: operatingHours ?? this.operatingHours,
        source: source,
      );

  @override
  List<Object?> get props =>
      [id, machineId, timestamp, temperature, vibration, rpm];
}

// ── Sensor history point for charts ───────────────────────────────────
class SensorChartPoint {
  final DateTime time;
  final double value;
  const SensorChartPoint({required this.time, required this.value});
}
