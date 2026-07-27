import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/digital_twin_view_model.dart';
import '../../machines/presentation/providers/machine_provider.dart';
import '../../sensor_monitor/presentation/providers/sensor_provider.dart';
import '../../prediction/presentation/providers/prediction_provider.dart';

/// Combines machine metadata, latest sensor reading, and latest prediction
/// into a single stream for the Digital Twin screen.
final digitalTwinProvider =
    Provider.family<DigitalTwinViewModel?, String>((ref, machineId) {
  final machine    = ref.watch(machineByIdProvider(machineId)).valueOrNull;
  final sensor     = ref.watch(latestSensorProvider(machineId)).valueOrNull;
  final prediction = ref.watch(predictionNotifierProvider(machineId)).valueOrNull;
  final history    = ref.watch(sensorHistoryProvider(machineId)).valueOrNull ?? [];

  if (machine == null) return null;

  return DigitalTwinViewModel(
    machine:           machine,
    latestReading:     sensor,
    latestPrediction:  prediction,
    sensorHistory:     history,
  );
});
