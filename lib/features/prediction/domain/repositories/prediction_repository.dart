import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/prediction_result.dart';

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
