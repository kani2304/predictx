import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/machine_entity.dart';
import '../repositories/machine_repository.dart';

class WatchAllMachinesUseCase {
  final MachineRepository _repo;
  const WatchAllMachinesUseCase(this._repo);
  Stream<List<MachineEntity>> call() => _repo.watchAll();
}

class WatchMachineByIdUseCase {
  final MachineRepository _repo;
  const WatchMachineByIdUseCase(this._repo);
  Stream<MachineEntity?> call(String id) => _repo.watchById(id);
}

class CreateMachineUseCase {
  final MachineRepository _repo;
  const CreateMachineUseCase(this._repo);
  Future<Either<Failure, String>> call(MachineEntity machine) =>
      _repo.create(machine);
}

class UpdateMachineUseCase {
  final MachineRepository _repo;
  const UpdateMachineUseCase(this._repo);
  Future<Either<Failure, void>> call(String id, Map<String, dynamic> fields) =>
      _repo.update(id, fields);
}

class DeleteMachineUseCase {
  final MachineRepository _repo;
  const DeleteMachineUseCase(this._repo);
  Future<Either<Failure, void>> call(String id) => _repo.delete(id);
}

class GetMachineByQrUseCase {
  final MachineRepository _repo;
  const GetMachineByQrUseCase(this._repo);
  Future<Either<Failure, MachineEntity?>> call(String qr) =>
      _repo.getByQrCode(qr);
}

class GetStatusCountsUseCase {
  final MachineRepository _repo;
  const GetStatusCountsUseCase(this._repo);
  Future<Either<Failure, Map<String, int>>> call() => _repo.getStatusCounts();
}
