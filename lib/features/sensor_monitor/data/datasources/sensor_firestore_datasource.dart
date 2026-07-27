import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/sensor_reading.dart';

class SensorFirestoreDatasource {
  final FirebaseFirestore _db;
  static const _col = 'sensor_readings';

  const SensorFirestoreDatasource(this._db);

  // ── Latest reading for a machine (real-time) ──────────────────────
  Stream<SensorReading?> watchLatest(String machineId) => _db
      .collection(_col)
      .where('machineId', isEqualTo: machineId)
      .orderBy('timestamp', descending: true)
      .limit(1)
      .snapshots()
      .map((snap) {
        if (snap.docs.isEmpty) return null;
        return _fromDoc(snap.docs.first);
      });

  // ── Last N readings for history charts ────────────────────────────
  Stream<List<SensorReading>> watchHistory(
      String machineId, {int limit = 30}) =>
      _db
          .collection(_col)
          .where('machineId', isEqualTo: machineId)
          .orderBy('timestamp', descending: true)
          .limit(limit)
          .snapshots()
          .map((snap) =>
              snap.docs.map(_fromDoc).toList().reversed.toList());

  // ── Fetch single-shot history for a time range ────────────────────
  Future<List<SensorReading>> fetchRange(
    String machineId, {
    required DateTime from,
    required DateTime to,
  }) async {
    final snap = await _db
        .collection(_col)
        .where('machineId', isEqualTo: machineId)
        .where('timestamp',
            isGreaterThanOrEqualTo: Timestamp.fromDate(from))
        .where('timestamp', isLessThanOrEqualTo: Timestamp.fromDate(to))
        .orderBy('timestamp')
        .get();
    return snap.docs.map(_fromDoc).toList();
  }

  // ── Write a manual reading (testing / simulation) ─────────────────
  Future<void> write(SensorReading reading) => _db.collection(_col).add({
        'machineId':      reading.machineId,
        'timestamp':      FieldValue.serverTimestamp(),
        'temperature':    reading.temperature,
        'vibration':      reading.vibration,
        'rpm':            reading.rpm,
        'operatingHours': reading.operatingHours,
        'source':         reading.source ?? 'manual',
      });

  SensorReading _fromDoc(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return SensorReading(
      id:             doc.id,
      machineId:      d['machineId'] ?? '',
      timestamp:      (d['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      temperature:    (d['temperature'] as num?)?.toDouble() ?? 0.0,
      vibration:      (d['vibration'] as num?)?.toDouble() ?? 0.0,
      rpm:            (d['rpm'] as num?)?.toDouble() ?? 0.0,
      operatingHours: (d['operatingHours'] as num?)?.toDouble() ?? 0.0,
      source:         d['source'] ?? 'mqtt',
    );
  }
}
