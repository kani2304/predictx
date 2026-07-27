import 'package:equatable/equatable.dart';

enum DefectType { crack, corrosion, leakage, bearingWear, misalignment, beltDamage, none }
enum DefectSeverity { low, medium, high, critical }

extension DefectTypeExt on DefectType {
  String get label => switch (this) {
    DefectType.crack        => 'Crack',
    DefectType.corrosion    => 'Corrosion',
    DefectType.leakage      => 'Leakage',
    DefectType.bearingWear  => 'Bearing Wear',
    DefectType.misalignment => 'Misalignment',
    DefectType.beltDamage   => 'Belt Damage',
    DefectType.none         => 'None',
  };
  String get action => switch (this) {
    DefectType.crack        => 'Inspect for structural integrity. Apply epoxy or replace part if severe.',
    DefectType.corrosion    => 'Clean affected area. Apply anti-corrosion coating. Replace if deep.',
    DefectType.leakage      => 'Identify leak source. Replace seals or gaskets immediately.',
    DefectType.bearingWear  => 'Lubricate bearing. Schedule replacement within 14 days.',
    DefectType.misalignment => 'Realign shaft/coupling. Check mounting bolts and re-calibrate.',
    DefectType.beltDamage   => 'Replace belt immediately. Check pulley alignment.',
    DefectType.none         => 'No action required.',
  };
}

class DetectedDefect extends Equatable {
  final DefectType type;
  final DefectSeverity severity;
  final double confidence;  // 0.0–1.0
  final String suggestedAction;
  final List<double> boundingBox; // [x, y, w, h] normalised

  const DetectedDefect({
    required this.type,
    required this.severity,
    required this.confidence,
    required this.suggestedAction,
    this.boundingBox = const [],
  });

  @override
  List<Object?> get props => [type, severity, confidence];
}

class DefectReport extends Equatable {
  final String id;
  final String machineId;
  final DateTime timestamp;
  final String imageUrl;
  final String annotatedImageUrl;
  final List<DetectedDefect> defects;
  final String technicianId;

  const DefectReport({
    required this.id,
    required this.machineId,
    required this.timestamp,
    required this.imageUrl,
    required this.annotatedImageUrl,
    required this.defects,
    required this.technicianId,
  });

  bool get hasDefects => defects.isNotEmpty;
  bool get hasCritical => defects.any((d) => d.severity == DefectSeverity.critical);

  @override
  List<Object?> get props => [id, machineId, timestamp];
}
