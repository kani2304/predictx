import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/machine_entity.dart';
import '../../domain/repositories/machine_repository.dart';
import '../datasources/machine_firestore_datasource.dart';

class MachineRepositoryImpl implements MachineRepository {
  final MachineFirestoreDatasource _ds;
  const MachineRepositoryImpl(this._ds);

  @override
  Stream<List<MachineEntity>> watchAll() => _ds.watchAll();

  @override
  Stream<MachineEntity?> watchById(String id) => _ds.watchById(id);

  @override
  Future<Either<Failure, MachineEntity?>> getById(String id) async {
    try {
      return Right(await _ds.getById(id));
    } catch (_) {
      return Left(UnknownFailure());
    }
  }

  @override
  Future<Either<Failure, String>> create(MachineEntity machine) async {
    try {
      return Right(await _ds.create(machine));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> update(String id, Map<String, dynamic> fields) async {
    try {
      await _ds.update(id, fields);
      return const Right(null);
    } catch (_) {
      return Left(UnknownFailure());
    }
  }

  @override
  Future<Either<Failure, void>> updateStatus(String id, MachineStatus status) async {
    try {
      await _ds.updateStatus(id, status);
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

  @override
  Future<Either<Failure, MachineEntity?>> getByQrCode(String qrCode) async {
    try {
      return Right(await _ds.getByQrCode(qrCode));
    } catch (_) {
      return Left(UnknownFailure());
    }
  }

  @override
  Future<Either<Failure, Map<String, int>>> getStatusCounts() async {
    try {
      return Right(await _ds.getStatusCounts());
    } catch (_) {
      return Left(UnknownFailure());
    }
  }
}
