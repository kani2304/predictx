import 'dart:io';
import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/defect_entity.dart';
import '../../domain/repositories/defect_repository.dart';
import '../datasources/defect_firestore_datasource.dart';
import '../../presentation/providers/defect_provider.dart';

class DefectRepositoryImpl implements DefectRepository {
  final DefectFirestoreDatasource _ds;
  final DefectDetectionNotifier _notifier;

  const DefectRepositoryImpl(this._ds, this._notifier);

  @override
  Future<Either<Failure, DefectReport>> analyse(
      File image, String machineId) async {
    try {
      _notifier.setImage(image);
      await _notifier.analyse(machineId);
      final result = _notifier.state.result;
      if (result == null) {
        return Left(ServerFailure(
            _notifier.state.error ?? 'Analysis failed'));
      }
      return Right(result);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<DefectReport>>> getHistory(
      String machineId) async {
    try {
      final list = await _ds.getHistory(machineId);
      return Right(list);
    } catch (_) {
      return Left(UnknownFailure());
    }
  }

  @override
  Stream<List<DefectReport>> watchHistory(String machineId) =>
      _ds.watchHistory(machineId);
}
