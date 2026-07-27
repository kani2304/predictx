import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/prediction_result.dart';

/// Reads cached prediction results from Firestore (written by the backend).
/// The Flutter app never writes predictions directly — that's the FastAPI job.
class PredictionCacheDatasource {
  final FirebaseFirestore _db;
  static const _col = 'predictions';

  const PredictionCacheDatasource(this._db);

  Future<PredictionResult?> getLatest(String machineId) async {
    final snap = await _db
        .collection(_col)
        .where('machineId', isEqualTo: machineId)
        .orderBy('timestamp', descending: true)
        .limit(1)
        .get();
    if (snap.docs.isEmpty) return null;
    return _fromDoc(snap.docs.first);
  }

  Future<List<PredictionResult>> getHistory(String machineId,
      {int limit = 20}) async {
    final snap = await _db
        .collection(_col)
        .where('machineId', isEqualTo: machineId)
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .get();
    return snap.docs.map(_fromDoc).toList();
  }

  PredictionResult _fromDoc(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    final statusStr = d['status'] as String? ?? 'healthy';
    final status = HealthStatus.values.firstWhere(
      (s) => s.name == statusStr,
      orElse: () => HealthStatus.healthy,
    );
    return PredictionResult(
      id:                   doc.id,
      machineId:            d['machineId'] as String? ?? '',
      timestamp:            (d['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      healthScore:          (d['healthScore'] as num?)?.toDouble() ?? 0,
      failureProbability:   (d['failureProbability'] as num?)?.toDouble() ?? 0,
      rul:                  (d['rul'] as num?)?.toDouble() ?? 0,
      estimatedFailureDate: DateTime.tryParse(
              d['estimatedFailureDate'] as String? ?? '') ??
          DateTime.now().add(const Duration(days: 30)),
      status: status,
      featureImportance: Map<String, double>.from(
        (d['featureImportance'] as Map<String, dynamic>? ?? {}).map(
          (k, v) => MapEntry(k, (v as num).toDouble()),
        ),
      ),
    );
  }
}
