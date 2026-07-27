import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/maintenance_log.dart';
import '../repositories/maintenance_repository.dart';

class WatchMaintenanceLogsUseCase {
  final MaintenanceRepository _repo;
  const WatchMaintenanceLogsUseCase(this._repo);
  Stream<List<MaintenanceLog>> call({String? machineId}) =>
      _repo.watchAll(machineId: machineId);
}

class WatchUpcomingMaintenanceUseCase {
  final MaintenanceRepository _repo;
  const WatchUpcomingMaintenanceUseCase(this._repo);
  Stream<List<MaintenanceLog>> call() => _repo.watchUpcoming();
}

class CreateMaintenanceLogUseCase {
  final MaintenanceRepository _repo;
  const CreateMaintenanceLogUseCase(this._repo);
  Future<Either<Failure, String>> call(MaintenanceLog log) =>
      _repo.create(log);
}

class UpdateMaintenanceLogUseCase {
  final MaintenanceRepository _repo;
  const UpdateMaintenanceLogUseCase(this._repo);
  Future<Either<Failure, void>> call(String id, Map<String, dynamic> fields) =>
      _repo.update(id, fields);
}

class ToggleChecklistItemUseCase {
  final MaintenanceRepository _repo;
  const ToggleChecklistItemUseCase(this._repo);
  Future<Either<Failure, void>> call(
          String id, int index, bool value, List<bool> current) =>
      _repo.toggleChecklistItem(id, index, value, current);
}

class DeleteMaintenanceLogUseCase {
  final MaintenanceRepository _repo;
  const DeleteMaintenanceLogUseCase(this._repo);
  Future<Either<Failure, void>> call(String id) => _repo.delete(id);
}
