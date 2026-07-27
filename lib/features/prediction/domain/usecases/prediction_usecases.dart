import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/prediction_result.dart';
import '../repositories/prediction_repository.dart';

class RunPredictionUseCase {
  final PredictionRepository _repo;
  const RunPredictionUseCase(this._repo);

  Future<Either<Failure, PredictionResult>> call({
    required String machineId,
    required double temperature,
    required double vibration,
    required double rpm,
    required double operatingHours,
    required double tempRollingMean,
    required double vibRollingStd,
    required double rpmDeviation,
  }) =>
      _repo.predict(
        machineId: machineId,
        temperature: temperature,
        vibration: vibration,
        rpm: rpm,
        operatingHours: operatingHours,
        tempRollingMean: tempRollingMean,
        vibRollingStd: vibRollingStd,
        rpmDeviation: rpmDeviation,
      );
}

class GetLatestPredictionUseCase {
  final PredictionRepository _repo;
  const GetLatestPredictionUseCase(this._repo);
  Future<Either<Failure, PredictionResult?>> call(String machineId) =>
      _repo.getLatest(machineId);
}

class GetPredictionHistoryUseCase {
  final PredictionRepository _repo;
  const GetPredictionHistoryUseCase(this._repo);
  Future<Either<Failure, List<PredictionResult>>> call(String machineId) =>
      _repo.getHistory(machineId);
}

class GetRecommendationsUseCase {
  final PredictionRepository _repo;
  const GetRecommendationsUseCase(this._repo);
  Future<Either<Failure, List<MaintenanceRecommendation>>> call(
          String machineId) =>
      _repo.getRecommendations(machineId);
}
