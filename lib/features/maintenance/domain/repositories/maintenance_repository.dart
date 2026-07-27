import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/maintenance_log.dart';

abstract class MaintenanceRepository {
  Stream<List<MaintenanceLog>> watchAll({String? machineId});
  Stream<List<MaintenanceLog>> watchUpcoming();
  Future<Either<Failure, String>> create(MaintenanceLog log);
  Future<Either<Failure, void>> update(String id, Map<String, dynamic> fields);
  Future<Either<Failure, void>> toggleChecklistItem(
      String id, int index, bool value, List<bool> current);
  Future<Either<Failure, void>> updateStatus(
      String id, MaintenanceLogStatus status);
  Future<Either<Failure, void>> delete(String id);
}
