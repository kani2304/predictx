import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/datasources/machine_firestore_datasource.dart';
import '../../data/repositories/machine_repository_impl.dart';
import '../../domain/entities/machine_entity.dart';
import '../../domain/repositories/machine_repository.dart';
import '../../domain/usecases/machine_usecases.dart';

// ── Infrastructure ────────────────────────────────────────────────────
final machineDatasourceProvider = Provider((ref) =>
    MachineFirestoreDatasource(FirebaseFirestore.instance));

final machineRepositoryProvider = Provider<MachineRepository>((ref) =>
    MachineRepositoryImpl(ref.watch(machineDatasourceProvider)));

// ── Use cases ─────────────────────────────────────────────────────────
final watchAllMachinesUseCaseProvider =
    Provider((ref) => WatchAllMachinesUseCase(ref.watch(machineRepositoryProvider)));

final createMachineUseCaseProvider =
    Provider((ref) => CreateMachineUseCase(ref.watch(machineRepositoryProvider)));

final updateMachineUseCaseProvider =
    Provider((ref) => UpdateMachineUseCase(ref.watch(machineRepositoryProvider)));

final deleteMachineUseCaseProvider =
    Provider((ref) => DeleteMachineUseCase(ref.watch(machineRepositoryProvider)));

final getMachineByQrUseCaseProvider =
    Provider((ref) => GetMachineByQrUseCase(ref.watch(machineRepositoryProvider)));

final getStatusCountsUseCaseProvider =
    Provider((ref) => GetStatusCountsUseCase(ref.watch(machineRepositoryProvider)));

// ── State streams ─────────────────────────────────────────────────────
final machinesStreamProvider = StreamProvider<List<MachineEntity>>((ref) {
  return ref.watch(watchAllMachinesUseCaseProvider).call();
});

final machineByIdProvider = StreamProvider.family<MachineEntity?, String>((ref, id) {
  return ref.watch(machineRepositoryProvider).watchById(id);
});

// ── Status counts ─────────────────────────────────────────────────────
final machineStatusCountsProvider = FutureProvider<Map<String, int>>((ref) async {
  // Derives from stream so it's always fresh
  final machines = await ref.watch(machinesStreamProvider.future);
  final counts = <String, int>{'total': machines.length, 'healthy': 0, 'warning': 0, 'critical': 0, 'offline': 0};
  for (final m in machines) {
    counts[m.status.name] = (counts[m.status.name] ?? 0) + 1;
  }
  return counts;
});

// ── Filter provider ───────────────────────────────────────────────────
final machineFilterProvider = StateProvider<MachineStatus?>((ref) => null);

final filteredMachinesProvider = Provider<AsyncValue<List<MachineEntity>>>((ref) {
  final all    = ref.watch(machinesStreamProvider);
  final filter = ref.watch(machineFilterProvider);
  return all.whenData((list) =>
      filter == null ? list : list.where((m) => m.status == filter).toList());
});

// ── Machine CRUD notifier ─────────────────────────────────────────────
class MachineNotifier extends StateNotifier<AsyncValue<void>> {
  final Ref _ref;
  MachineNotifier(this._ref) : super(const AsyncValue.data(null));

  Future<void> create(
    MachineEntity machine, {
    required void Function(String id) onSuccess,
    required void Function(String msg) onError,
  }) async {
    state = const AsyncValue.loading();
    final result = await _ref.read(createMachineUseCaseProvider).call(machine);
    result.fold(
      (f) { state = const AsyncValue.data(null); onError(f.message); },
      (id) { state = const AsyncValue.data(null); onSuccess(id); },
    );
  }

  Future<void> update(
    String id,
    Map<String, dynamic> fields, {
    required void Function() onSuccess,
    required void Function(String) onError,
  }) async {
    state = const AsyncValue.loading();
    final result = await _ref.read(updateMachineUseCaseProvider).call(id, fields);
    result.fold(
      (f) { state = const AsyncValue.data(null); onError(f.message); },
      (_) { state = const AsyncValue.data(null); onSuccess(); },
    );
  }

  Future<void> delete(
    String id, {
    required void Function() onSuccess,
    required void Function(String) onError,
  }) async {
    state = const AsyncValue.loading();
    final result = await _ref.read(deleteMachineUseCaseProvider).call(id);
    result.fold(
      (f) { state = const AsyncValue.data(null); onError(f.message); },
      (_) { state = const AsyncValue.data(null); onSuccess(); },
    );
  }
}

final machineNotifierProvider =
    StateNotifierProvider<MachineNotifier, AsyncValue<void>>(MachineNotifier.new);
