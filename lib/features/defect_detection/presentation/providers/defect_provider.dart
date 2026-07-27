import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/storage/secure_storage.dart';
import '../../../../core/network/dio_client.dart';
import '../../../authentication/presentation/providers/auth_provider.dart';
import '../../domain/entities/defect_entity.dart';

// ── State ─────────────────────────────────────────────────────────────
class DefectDetectionState {
  final File? capturedImage;
  final bool isAnalysing;
  final DefectReport? result;
  final String? error;

  const DefectDetectionState({
    this.capturedImage,
    this.isAnalysing = false,
    this.result,
    this.error,
  });

  DefectDetectionState copyWith({
    File? capturedImage,
    bool? isAnalysing,
    DefectReport? result,
    String? error,
  }) =>
      DefectDetectionState(
        capturedImage: capturedImage ?? this.capturedImage,
        isAnalysing:   isAnalysing   ?? this.isAnalysing,
        result:        result        ?? this.result,
        error:         error,
      );
}

// ── Notifier ──────────────────────────────────────────────────────────
class DefectDetectionNotifier extends StateNotifier<DefectDetectionState> {
  final Ref _ref;
  DefectDetectionNotifier(this._ref) : super(const DefectDetectionState());

  void setImage(File image) {
    state = state.copyWith(capturedImage: image, result: null, error: null);
  }

  void reset() {
    state = const DefectDetectionState();
  }

  Future<void> analyse(String machineId) async {
    final image = state.capturedImage;
    if (image == null) return;

    state = state.copyWith(isAnalysing: true, error: null);

    try {
      final storage = SecureStorageService();
      final token   = await storage.getAccessToken();
      final dio     = DioClient(storage).dio;

      final formData = FormData.fromMap({
        'machineId': machineId,
        'file': await MultipartFile.fromFile(
          image.path,
          filename: 'defect_scan.jpg',
        ),
      });

      final resp = await dio.post(
        ApiEndpoints.detect,
        data: formData,
        options: Options(
          headers: {'Authorization': 'Bearer $token'},
          contentType: 'multipart/form-data',
        ),
      );

      final data = resp.data as Map<String, dynamic>;
      final defects = (data['detections'] as List)
          .map((d) => _parseDefect(d as Map<String, dynamic>))
          .toList();

      final report = DefectReport(
        id:                 data['reportId'] as String? ?? '',
        machineId:          machineId,
        timestamp:          DateTime.now(),
        imageUrl:           data['imageUrl'] as String? ?? '',
        annotatedImageUrl:  data['annotatedImageUrl'] as String? ?? '',
        defects:            defects,
        technicianId:       _ref.read(currentUserProvider)?.uid ?? '',
      );

      // Also save to Firestore
      _saveReportToFirestore(report);

      state = state.copyWith(isAnalysing: false, result: report);
    } catch (e) {
      state = state.copyWith(isAnalysing: false, error: e.toString());
    }
  }

  void _saveReportToFirestore(DefectReport report) {
    FirebaseFirestore.instance.collection('defect_reports').add({
      'machineId':          report.machineId,
      'timestamp':          FieldValue.serverTimestamp(),
      'imageUrl':           report.imageUrl,
      'annotatedImageUrl':  report.annotatedImageUrl,
      'technicianId':       report.technicianId,
      'hasDefects':         report.hasDefects,
      'hasCritical':        report.hasCritical,
      'defects': report.defects.map((d) => {
        'type':            d.type.name,
        'severity':        d.severity.name,
        'confidence':      d.confidence,
        'suggestedAction': d.suggestedAction,
      }).toList(),
    });
  }

  DetectedDefect _parseDefect(Map<String, dynamic> d) {
    final typeStr = d['type'] as String? ?? 'none';
    final type = DefectType.values.firstWhere(
      (t) => t.name == typeStr,
      orElse: () => DefectType.none,
    );
    final sevStr = d['severity'] as String? ?? 'low';
    final severity = DefectSeverity.values.firstWhere(
      (s) => s.name == sevStr,
      orElse: () => DefectSeverity.low,
    );
    return DetectedDefect(
      type:            type,
      severity:        severity,
      confidence:      (d['confidence'] as num?)?.toDouble() ?? 0,
      suggestedAction: d['suggestedAction'] as String? ?? type.action,
      boundingBox:     List<double>.from(
          (d['boundingBox'] as List?)?.map((v) => (v as num).toDouble()) ?? []),
    );
  }
}

final defectDetectionProvider =
    StateNotifierProvider<DefectDetectionNotifier, DefectDetectionState>(
        DefectDetectionNotifier.new);

// ── Report history per machine ────────────────────────────────────────
final defectReportsProvider =
    StreamProvider.family<List<DefectReport>, String>((ref, machineId) {
  return FirebaseFirestore.instance
      .collection('defect_reports')
      .where('machineId', isEqualTo: machineId)
      .orderBy('timestamp', descending: true)
      .limit(20)
      .snapshots()
      .map((snap) => snap.docs.map((doc) {
            final d = doc.data();
            return DefectReport(
              id:                doc.id,
              machineId:         d['machineId'] as String? ?? '',
              timestamp:         (d['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
              imageUrl:          d['imageUrl'] as String? ?? '',
              annotatedImageUrl: d['annotatedImageUrl'] as String? ?? '',
              defects:           [],
              technicianId:      d['technicianId'] as String? ?? '',
            );
          }).toList());
});
