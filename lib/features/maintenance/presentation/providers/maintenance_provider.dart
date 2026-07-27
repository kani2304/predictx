import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/maintenance_log.dart';

// ── Firestore datasource ──────────────────────────────────────────────
class MaintenanceDatasource {
  final FirebaseFirestore _db;
  static const _col = 'maintenance_logs';
  const MaintenanceDatasource(this._db);

  Stream<List<MaintenanceLog>> watchAll({String? machineId}) {
    Query<Map<String, dynamic>> q = _db.collection(_col)
        .orderBy('scheduledDate', descending: true)
        .limit(50);
    if (machineId != null) q = q.where('machineId', isEqualTo: machineId);
    return q.snapshots().map((s) => s.docs.map(_fromDoc).toList());
  }

  Stream<List<MaintenanceLog>> watchUpcoming() => _db
      .collection(_col)
      .where('status', whereIn: ['pending', 'inProgress'])
      .orderBy('scheduledDate')
      .limit(20)
      .snapshots()
      .map((s) => s.docs.map(_fromDoc).toList());

  Future<String> create(MaintenanceLog log) async {
    final ref = _db.collection(_col).doc();
    await ref.set(_toMap(log));
    return ref.id;
  }

  Future<void> update(String id, Map<String, dynamic> fields) =>
      _db.collection(_col).doc(id).update(fields);

  Future<void> toggleChecklistItem(
      String id, int index, bool value, List<bool> current) async {
    final updated = List<bool>.from(current)..[index] = value;
    final allDone = updated.every((v) => v);
    await _db.collection(_col).doc(id).update({
      'checklistDone': updated,
      if (allDone) 'status': 'completed',
      if (allDone) 'completedDate': FieldValue.serverTimestamp(),
    });
  }

  Future<void> delete(String id) => _db.collection(_col).doc(id).delete();

  MaintenanceLog _fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data()!;
    return MaintenanceLog(
      id:              doc.id,
      machineId:       d['machineId']      as String? ?? '',
      machineName:     d['machineName']    as String? ?? '',
      technicianId:    d['technicianId']   as String? ?? '',
      technicianName:  d['technicianName'] as String? ?? '',
      type:            _parseType(d['type'] as String?),
      status:          _parseStatus(d['status'] as String?),
      description:     d['description']   as String? ?? '',
      checklist:       List<String>.from(d['checklist'] as List? ?? []),
      checklistDone:   List<bool>.from(d['checklistDone'] as List? ?? []),
      scheduledDate:   (d['scheduledDate']  as Timestamp?)?.toDate() ?? DateTime.now(),
      completedDate:   (d['completedDate']  as Timestamp?)?.toDate(),
      durationMinutes: (d['durationMinutes'] as num?)?.toInt() ?? 0,
      cost:            (d['cost'] as num?)?.toDouble() ?? 0,
      notes:           d['notes'] as String?,
      createdAt:       (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> _toMap(MaintenanceLog log) => {
    'machineId':       log.machineId,
    'machineName':     log.machineName,
    'technicianId':    log.technicianId,
    'technicianName':  log.technicianName,
    'type':            log.type.name,
    'status':          log.status.name,
    'description':     log.description,
    'checklist':       log.checklist,
    'checklistDone':   log.checklistDone,
    'scheduledDate':   Timestamp.fromDate(log.scheduledDate),
    'completedDate':   log.completedDate != null ? Timestamp.fromDate(log.completedDate!) : null,
    'durationMinutes': log.durationMinutes,
    'cost':            log.cost,
    'notes':           log.notes,
    'createdAt':       FieldValue.serverTimestamp(),
  };

  static MaintenanceType _parseType(String? v) => MaintenanceType.values
      .firstWhere((e) => e.name == v, orElse: () => MaintenanceType.preventive);

  static MaintenanceLogStatus _parseStatus(String? v) => MaintenanceLogStatus.values
      .firstWhere((e) => e.name == v, orElse: () => MaintenanceLogStatus.pending);
}

// ── Providers ─────────────────────────────────────────────────────────
final maintenanceDatasourceProvider =
    Provider((_) => MaintenanceDatasource(FirebaseFirestore.instance));

final maintenanceLogsProvider =
    StreamProvider.family<List<MaintenanceLog>, String?>((ref, machineId) =>
        ref.watch(maintenanceDatasourceProvider).watchAll(machineId: machineId));

final upcomingMaintenanceProvider =
    StreamProvider<List<MaintenanceLog>>((ref) =>
        ref.watch(maintenanceDatasourceProvider).watchUpcoming());

// ── Notifier ──────────────────────────────────────────────────────────
class MaintenanceNotifier extends StateNotifier<AsyncValue<void>> {
  final Ref _ref;
  MaintenanceNotifier(this._ref) : super(const AsyncValue.data(null));

  Future<void> create(
    MaintenanceLog log, {
    required void Function(String) onSuccess,
    required void Function(String) onError,
  }) async {
    state = const AsyncValue.loading();
    try {
      final id = await _ref.read(maintenanceDatasourceProvider).create(log);
      state = const AsyncValue.data(null);
      onSuccess(id);
    } catch (e) {
      state = const AsyncValue.data(null);
      onError(e.toString());
    }
  }

  Future<void> toggleItem(String logId, int index, bool value, List<bool> current) =>
      _ref.read(maintenanceDatasourceProvider)
          .toggleChecklistItem(logId, index, value, current);

  Future<void> updateStatus(String id, MaintenanceLogStatus status) =>
      _ref.read(maintenanceDatasourceProvider).update(id, {
        'status': status.name,
        if (status == MaintenanceLogStatus.completed)
          'completedDate': FieldValue.serverTimestamp(),
      });

  Future<void> delete(
    String id, {
    required void Function() onSuccess,
    required void Function(String) onError,
  }) async {
    try {
      await _ref.read(maintenanceDatasourceProvider).delete(id);
      onSuccess();
    } catch (e) {
      onError(e.toString());
    }
  }
}

final maintenanceNotifierProvider =
    StateNotifierProvider<MaintenanceNotifier, AsyncValue<void>>(
        MaintenanceNotifier.new);
