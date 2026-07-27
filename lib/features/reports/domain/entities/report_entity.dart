import 'package:equatable/equatable.dart';

enum ReportType {
  health,
  sensorHistory,
  prediction,
  defect,
  maintenance,
  fullAudit,
}

extension ReportTypeExt on ReportType {
  String get label => switch (this) {
        ReportType.health        => 'Health Report',
        ReportType.sensorHistory => 'Sensor History',
        ReportType.prediction    => 'Prediction Report',
        ReportType.defect        => 'Defect Report',
        ReportType.maintenance   => 'Maintenance Summary',
        ReportType.fullAudit     => 'Full Audit Report',
      };
}

class GeneratedReport extends Equatable {
  final String id;
  final ReportType type;
  final String? machineId;
  final DateTime generatedAt;
  final String filePath;
  final String fileName;
  final int fileSizeBytes;

  const GeneratedReport({
    required this.id,
    required this.type,
    required this.machineId,
    required this.generatedAt,
    required this.filePath,
    required this.fileName,
    required this.fileSizeBytes,
  });

  String get fileSizeLabel {
    if (fileSizeBytes < 1024) return '$fileSizeBytes B';
    if (fileSizeBytes < 1024 * 1024) {
      return '${(fileSizeBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(fileSizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  @override
  List<Object?> get props => [id, type, machineId, generatedAt];
}
