import 'dart:math' as math;
import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/prediction_result.dart';

// ── Repository interface ──────────────────────────────────────────────
abstract class PredictionRepository {
  Future<Either<Failure, PredictionResult>> predict({
    required String machineId,
    required double temperature,
    required double vibration,
    required double rpm,
    required double operatingHours,
    required double tempRollingMean,
    required double vibRollingStd,
    required double rpmDeviation,
  });

  Future<Either<Failure, PredictionResult?>> getLatest(String machineId);
  Future<Either<Failure, List<PredictionResult>>> getHistory(String machineId);
  Future<Either<Failure, List<MaintenanceRecommendation>>> getRecommendations(String machineId);
}

// ── Local Rule-Based Prediction Engine ───────────────────────────────
class PredictionRepositoryImpl implements PredictionRepository {
  // Cache latest results per machine
  final Map<String, PredictionResult> _cache = {};
  final Map<String, List<PredictionResult>> _history = {};

  PredictionRepositoryImpl();

  @override
  Future<Either<Failure, PredictionResult>> predict({
    required String machineId,
    required double temperature,
    required double vibration,
    required double rpm,
    required double operatingHours,
    required double tempRollingMean,
    required double vibRollingStd,
    required double rpmDeviation,
  }) async {
    try {
      // ── Rule-based scoring (mimics XGBoost logic) ──────────────────
      double failureScore = 0.0;

      // Temperature rules (normal: 60–85°C)
      if (temperature > 95)       failureScore += 0.35;
      else if (temperature > 85)  failureScore += 0.20;
      else if (temperature > 75)  failureScore += 0.08;
      else if (temperature < 40)  failureScore += 0.05;

      // Vibration rules (normal: < 4 mm/s)
      if (vibration > 8.0)        failureScore += 0.30;
      else if (vibration > 6.0)   failureScore += 0.18;
      else if (vibration > 4.0)   failureScore += 0.08;

      // RPM deviation rules
      final absRpmDev = rpmDeviation.abs();
      if (absRpmDev > 500)        failureScore += 0.20;
      else if (absRpmDev > 300)   failureScore += 0.12;
      else if (absRpmDev > 150)   failureScore += 0.05;

      // Operating hours (wear factor)
      if (operatingHours > 8000)  failureScore += 0.15;
      else if (operatingHours > 5000) failureScore += 0.08;
      else if (operatingHours > 2000) failureScore += 0.03;

      // Rolling trend penalties
      if (vibRollingStd > 1.5)    failureScore += 0.10;
      if ((tempRollingMean - temperature).abs() > 10) failureScore += 0.08;

      // Clamp to [0, 1]
      final failureProbability = failureScore.clamp(0.0, 1.0);
      final healthScore = ((1.0 - failureProbability) * 100).clamp(0.0, 100.0);

      // RUL estimate: inverse of failure probability mapped to hours
      final rul = failureProbability < 0.1
          ? 720.0
          : (720.0 * (1.0 - failureProbability)).clamp(10.0, 720.0);

      // Determine status
      final HealthStatus status;
      if (failureProbability >= 0.7)      status = HealthStatus.critical;
      else if (failureProbability >= 0.30) status = HealthStatus.warning;
      else                                 status = HealthStatus.healthy;

      // Build trend (last 7 days simulated from history + current)
      final pastResults = _history[machineId] ?? [];
      final trend = <TrendPoint>[];
      for (int i = math.min(6, pastResults.length - 1); i >= 0; i--) {
        trend.add(TrendPoint(
          date: pastResults[pastResults.length - 1 - i].timestamp,
          healthScore: pastResults[pastResults.length - 1 - i].healthScore,
        ));
      }
      trend.add(TrendPoint(date: DateTime.now(), healthScore: healthScore));

      final result = PredictionResult(
        id: '${machineId}_${DateTime.now().millisecondsSinceEpoch}',
        machineId: machineId,
        timestamp: DateTime.now(),
        healthScore: healthScore,
        failureProbability: failureProbability,
        rul: rul,
        estimatedFailureDate: DateTime.now().add(Duration(hours: rul.toInt())),
        status: status,
        featureImportance: {
          'temperature': 0.28,
          'vibration':   0.32,
          'rpm':         0.18,
          'operatingHours': 0.12,
          'tempRollingMean': 0.05,
          'vibRollingStd':   0.05,
        },
        trend: trend,
      );

      // Cache it
      _cache[machineId] = result;
      _history.putIfAbsent(machineId, () => []).add(result);
      // Keep only last 20
      if ((_history[machineId]?.length ?? 0) > 20) {
        _history[machineId]!.removeAt(0);
      }

      return Right(result);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, PredictionResult?>> getLatest(String machineId) async {
    return Right(_cache[machineId]);
  }

  @override
  Future<Either<Failure, List<PredictionResult>>> getHistory(String machineId) async {
    return Right(List.from(_history[machineId] ?? []));
  }

  @override
  Future<Either<Failure, List<MaintenanceRecommendation>>> getRecommendations(
      String machineId) async {
    final latest = _cache[machineId];
    if (latest == null) return const Right([]);

    final recs = <MaintenanceRecommendation>[];
    final fp = latest.failureProbability;

    if (latest.status == HealthStatus.critical || fp >= 0.7) {
      recs.add(MaintenanceRecommendation(
        id: '${machineId}_rec_1',
        machineId: machineId,
        issue: 'Critical failure risk detected',
        component: 'Motor / Bearing Assembly',
        priority: 'HIGH',
        estimatedDays: 1,
        actions: ['Shut down immediately', 'Inspect bearing assembly', 'Replace worn components'],
        estimatedDuration: '4–6 hours',
        estimatedCost: 1200.0,
      ));
    }
    if (latest.healthScore < 70) {
      recs.add(MaintenanceRecommendation(
        id: '${machineId}_rec_2',
        machineId: machineId,
        issue: 'Elevated temperature trend',
        component: 'Cooling System',
        priority: fp >= 0.45 ? 'HIGH' : 'MEDIUM',
        estimatedDays: fp >= 0.45 ? 3 : 14,
        actions: ['Check coolant levels', 'Clean heat exchanger', 'Inspect fan operation'],
        estimatedDuration: '2 hours',
        estimatedCost: 300.0,
      ));
    }
    if (fp >= 0.25) {
      recs.add(MaintenanceRecommendation(
        id: '${machineId}_rec_3',
        machineId: machineId,
        issue: 'Vibration levels above threshold',
        component: 'Shaft / Alignment',
        priority: 'MEDIUM',
        estimatedDays: 7,
        actions: ['Check shaft alignment', 'Inspect mounting bolts', 'Balance rotating parts'],
        estimatedDuration: '3 hours',
        estimatedCost: 500.0,
      ));
    }

    return Right(recs);
  }
}


