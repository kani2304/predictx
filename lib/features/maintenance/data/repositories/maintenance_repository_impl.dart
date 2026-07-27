import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/maintenance_log.dart';
import '../../domain/repositories/maintenance_repository.dart';
import '../../../maintenance/presentation/providers/maintenance_provider.dart';

class MaintenanceRepositoryImpl implements MaintenanceRepository {
  final MaintenanceDatasource _ds;
  const MaintenanceRepositoryImpl(this._ds);

  @override
  Stream<List<MaintenanceLog>> watchAll({String? machineId}) =>
      _ds.watchAll(machineId: machineId);

  @override
  Stream<List<MaintenanceLog>> watchUpcoming() => _ds.watchUpcoming();

  @override
  Future<Either<Failure, String>> create(MaintenanceLog log) async {
    try {
      final id = await _ds.create(log);
      return Right(id);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> update(
      String id, Map<String, dynamic> fields) async {
    try {
      await _ds.update(id, fields);
      return const Right(null);
    } catch (_) {
      return Left(UnknownFailure());
    }
  }

  @override
  Future<Either<Failure, void>> toggleChecklistItem(
      String id, int index, bool value, List<bool> current) async {
    try {
      await _ds.toggleChecklistItem(id, index, value, current);
      return const Right(null);
    } catch (_) {
      return Left(UnknownFailure());
    }
  }

  @override
  Future<Either<Failure, void>> updateStatus(
      String id, MaintenanceLogStatus status) async {
    try {
      await _ds.update(id, {'status': status.name});
      return const Right(null);
    } catch (_) {
      return Left(UnknownFailure());
    }
  }

  @override
  Future<Either<Failure, void>> delete(String id) async {
    try {
      await _ds.delete(id);
      return const Right(null);
    } catch (_) {
      return Left(UnknownFailure());
    }
  }
}
