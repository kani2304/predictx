import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/defect_entity.dart';

class DefectFirestoreDatasource {
  final FirebaseFirestore _db;
  static const _col = 'defect_reports';

  const DefectFirestoreDatasource(this._db);

  Stream<List<DefectReport>> watchHistory(String machineId) => _db
      .collection(_col)
      .where('machineId', isEqualTo: machineId)
      .orderBy('timestamp', descending: true)
      .limit(20)
      .snapshots()
      .map((snap) => snap.docs.map(_fromDoc).toList());

  Future<List<DefectReport>> getHistory(String machineId,
      {int limit = 20}) async {
    final snap = await _db
        .collection(_col)
        .where('machineId', isEqualTo: machineId)
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .get();
    return snap.docs.map(_fromDoc).toList();
  }

  DefectReport _fromDoc(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    final rawDefects = d['defects'] as List<dynamic>? ?? [];
    final defects = rawDefects.map((rd) {
      final dm = rd as Map<String, dynamic>;
      final typeStr = dm['type'] as String? ?? 'none';
      final type = DefectType.values.firstWhere(
        (t) => t.name == typeStr,
        orElse: () => DefectType.none,
      );
      final sevStr = dm['severity'] as String? ?? 'low';
      final severity = DefectSeverity.values.firstWhere(
        (s) => s.name == sevStr,
        orElse: () => DefectSeverity.low,
      );
      return DetectedDefect(
        type:            type,
        severity:        severity,
        confidence:      (dm['confidence'] as num?)?.toDouble() ?? 0,
        suggestedAction: dm['suggestedAction'] as String? ?? type.action,
      );
    }).toList();

    return DefectReport(
      id:                doc.id,
      machineId:         d['machineId']         as String? ?? '',
      timestamp:         (d['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      imageUrl:          d['imageUrl']           as String? ?? '',
      annotatedImageUrl: d['annotatedImageUrl']  as String? ?? '',
      defects:           defects,
      technicianId:      d['technicianId']       as String? ?? '',
    );
  }
}
