import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/machine_entity.dart';
import 'machine_model.dart';

class MachineFirestoreDatasource {
  final FirebaseFirestore _db;
  static const _col = 'machines';

  const MachineFirestoreDatasource(this._db);

  // ── Stream all machines ────────────────────────────────────────
  Stream<List<MachineEntity>> watchAll() => _db
      .collection(_col)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((snap) =>
          snap.docs.map((d) => MachineModel.fromFirestore(d).toEntity()).toList());

  // ── Get single machine ─────────────────────────────────────────
  Future<MachineEntity?> getById(String id) async {
    final doc = await _db.collection(_col).doc(id).get();
    if (!doc.exists) return null;
    return MachineModel.fromFirestore(doc).toEntity();
  }

  // ── Stream single machine ──────────────────────────────────────
  Stream<MachineEntity?> watchById(String id) => _db
      .collection(_col)
      .doc(id)
      .snapshots()
      .map((doc) => doc.exists ? MachineModel.fromFirestore(doc).toEntity() : null);

  // ── Create ─────────────────────────────────────────────────────
  Future<String> create(MachineEntity machine) async {
    final model = MachineModel(
      id: '',
      name: machine.name,
      type: machine.type,
      location: machine.location,
      installationDate: machine.installationDate,
      status: machine.status,
      qrCode: machine.qrCode,
      description: machine.description,
      createdAt: DateTime.now(),
    );
    final ref = await _db.collection(_col).add(model.toFirestore());
    // Save generated ID as QR if none provided
    await ref.update({'qrCode': machine.qrCode ?? ref.id});
    return ref.id;
  }

  // ── Update ─────────────────────────────────────────────────────
  Future<void> update(String id, Map<String, dynamic> fields) =>
      _db.collection(_col).doc(id).update(fields);

  // ── Update status ──────────────────────────────────────────────
  Future<void> updateStatus(String id, MachineStatus status) =>
      _db.collection(_col).doc(id).update({'status': status.name});

  // ── Delete ─────────────────────────────────────────────────────
  Future<void> delete(String id) => _db.collection(_col).doc(id).delete();

  // ── Get by QR code ─────────────────────────────────────────────
  Future<MachineEntity?> getByQrCode(String qrCode) async {
    final snap = await _db
        .collection(_col)
        .where('qrCode', isEqualTo: qrCode)
        .limit(1)
        .get();
    if (snap.docs.isEmpty) return null;
    return MachineModel.fromFirestore(snap.docs.first).toEntity();
  }

  // ── Fleet summary counts ───────────────────────────────────────
  Future<Map<String, int>> getStatusCounts() async {
    final snap = await _db.collection(_col).get();
    final counts = <String, int>{'total': snap.docs.length, 'healthy': 0, 'warning': 0, 'critical': 0, 'offline': 0};
    for (final doc in snap.docs) {
      final status = (doc.data()['status'] as String?) ?? 'healthy';
      counts[status] = (counts[status] ?? 0) + 1;
    }
    return counts;
  }
}
