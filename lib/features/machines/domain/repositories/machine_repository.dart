import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/machine_entity.dart';

abstract class MachineRepository {
  Stream<List<MachineEntity>> watchAll();
  Stream<MachineEntity?> watchById(String id);
  Future<Either<Failure, MachineEntity?>> getById(String id);
  Future<Either<Failure, String>> create(MachineEntity machine);
  Future<Either<Failure, void>> update(String id, Map<String, dynamic> fields);
  Future<Either<Failure, void>> updateStatus(String id, MachineStatus status);
  Future<Either<Failure, void>> delete(String id);
  Future<Either<Failure, MachineEntity?>> getByQrCode(String qrCode);
  Future<Either<Failure, Map<String, int>>> getStatusCounts();
}
