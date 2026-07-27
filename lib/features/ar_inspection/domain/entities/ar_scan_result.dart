import '../../../machines/domain/entities/machine_entity.dart';
import '../../../sensor_monitor/domain/entities/sensor_reading.dart';

class ArScanResult {
  final String machineId;
  final MachineEntity machine;
  final SensorReading? latestReading;
  final DateTime scannedAt;
  final String? qrCode;

  const ArScanResult({
    required this.machineId,
    required this.machine,
    this.latestReading,
    required this.scannedAt,
    this.qrCode,
  });
}

enum ArOverlayMode { sensors, health, maintenance, alerts }
