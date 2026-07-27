import '../../../machines/domain/entities/machine_entity.dart';
import '../../../sensor_monitor/domain/entities/sensor_reading.dart';
import '../../../prediction/domain/entities/prediction_result.dart';

/// Combined view-model aggregating machine, sensor, and prediction data
/// for the Digital Twin screen.
class DigitalTwinViewModel {
  final MachineEntity machine;
  final SensorReading? latestReading;
  final PredictionResult? latestPrediction;
  final List<SensorReading> sensorHistory;

  const DigitalTwinViewModel({
    required this.machine,
    this.latestReading,
    this.latestPrediction,
    this.sensorHistory = const [],
  });

  double get overallHealthScore {
    if (latestPrediction != null) return latestPrediction!.healthScore;
    if (latestReading == null) return 100;
    double score = 100;
    if (latestReading!.isTempCritical) score -= 30;
    else if (latestReading!.isTempWarning) score -= 15;
    if (latestReading!.isVibCritical) score -= 25;
    else if (latestReading!.isVibWarning) score -= 12;
    if (latestReading!.isRpmCritical) score -= 20;
    else if (latestReading!.isRpmWarning) score -= 10;
    return score.clamp(0, 100);
  }

  MachineStatus get derivedStatus {
    final score = overallHealthScore;
    if (score < 30) return MachineStatus.critical;
    if (score < 60) return MachineStatus.warning;
    return MachineStatus.healthy;
  }

  bool get hasAlerts =>
      (latestReading?.hasAnyWarning ?? false) ||
      (latestPrediction?.status.isCritical ?? false) ||
      (latestPrediction?.status.isWarning ?? false);
}
