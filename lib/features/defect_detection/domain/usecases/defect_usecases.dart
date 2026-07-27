import 'dart:io';
import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/defect_entity.dart';
import '../repositories/defect_repository.dart';

class AnalyseDefectsUseCase {
  final DefectRepository _repo;
  const AnalyseDefectsUseCase(this._repo);

  Future<Either<Failure, DefectReport>> call(File image, String machineId) =>
      _repo.analyse(image, machineId);
}

class GetDefectHistoryUseCase {
  final DefectRepository _repo;
  const GetDefectHistoryUseCase(this._repo);

  Future<Either<Failure, List<DefectReport>>> call(String machineId) =>
      _repo.getHistory(machineId);
}

class WatchDefectHistoryUseCase {
  final DefectRepository _repo;
  const WatchDefectHistoryUseCase(this._repo);

  Stream<List<DefectReport>> call(String machineId) =>
      _repo.watchHistory(machineId);
}
