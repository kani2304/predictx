import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/prediction_repository_impl.dart';
import '../../domain/entities/prediction_result.dart';
import '../../../sensor_monitor/presentation/providers/sensor_provider.dart';

// ── Singleton repo (holds in-memory cache) ────────────────────────────
final predictionRepositoryProvider = Provider<PredictionRepositoryImpl>((ref) =>
    PredictionRepositoryImpl());

// ── State notifier ────────────────────────────────────────────────────
class PredictionNotifier extends StateNotifier<AsyncValue<PredictionResult?>> {
  final PredictionRepositoryImpl _repo;
  final Ref _ref;

  PredictionNotifier(this._repo, this._ref) : super(const AsyncValue.data(null));

  Future<void> runPrediction(String machineId) async {
    state = const AsyncValue.loading();

    final latest = _ref.read(latestSensorProvider(machineId)).valueOrNull;
    if (latest == null) {
      state = AsyncValue.error('No sensor data available for this machine.', StackTrace.current);
      return;
    }

    final history = _ref.read(sensorHistoryProvider(machineId)).valueOrNull ?? [];
    final temps   = history.map((r) => r.temperature).toList();
    final vibs    = history.map((r) => r.vibration).toList();

    double tempMean = temps.isEmpty ? latest.temperature : temps.reduce((a, b) => a + b) / temps.length;
    double vibStd   = 0;
    if (vibs.length > 1) {
      final mean = vibs.reduce((a, b) => a + b) / vibs.length;
      vibStd = (vibs.map((v) => (v - mean) * (v - mean)).reduce((a, b) => a + b) / vibs.length);
      vibStd = vibStd > 0 ? vibStd : 0;
    }
    double rpmDev = latest.rpm - 2800;

    final result = await _repo.predict(
      machineId:       machineId,
      temperature:     latest.temperature,
      vibration:       latest.vibration,
      rpm:             latest.rpm,
      operatingHours:  latest.operatingHours,
      tempRollingMean: tempMean,
      vibRollingStd:   vibStd,
      rpmDeviation:    rpmDev,
    );

    result.fold(
      (f) => state = AsyncValue.error(f.message, StackTrace.current),
      (r) => state = AsyncValue.data(r),
    );
  }

  Future<void> loadLatest(String machineId) async {
    state = const AsyncValue.loading();
    final result = await _repo.getLatest(machineId);
    result.fold(
      (f) => state = AsyncValue.error(f.message, StackTrace.current),
      (r) => state = AsyncValue.data(r),
    );
  }
}

final predictionNotifierProvider = StateNotifierProvider.family<
    PredictionNotifier, AsyncValue<PredictionResult?>, String>(
  (ref, machineId) => PredictionNotifier(
    ref.watch(predictionRepositoryProvider),
    ref,
  ),
);

// ── Maintenance recommendations ───────────────────────────────────────
final recommendationsProvider = FutureProvider.family<
    List<MaintenanceRecommendation>, String>((ref, machineId) async {
  final repo   = ref.watch(predictionRepositoryProvider);
  final result = await repo.getRecommendations(machineId);
  return result.fold((_) => [], (r) => r);
});

// ── Prediction history ────────────────────────────────────────────────
final predictionHistoryProvider = FutureProvider.family<
    List<PredictionResult>, String>((ref, machineId) async {
  final repo   = ref.watch(predictionRepositoryProvider);
  final result = await repo.getHistory(machineId);
  return result.fold((_) => [], (r) => r);
});
