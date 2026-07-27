import 'package:equatable/equatable.dart';

enum HealthStatus { healthy, warning, critical }

extension HealthStatusExt on HealthStatus {
  String get label => name[0].toUpperCase() + name.substring(1);
  bool get isCritical => this == HealthStatus.critical;
  bool get isWarning  => this == HealthStatus.warning;
}

class PredictionResult extends Equatable {
  final String id;
  final String machineId;
  final DateTime timestamp;

  /// 0–100 (100 = perfect health)
  final double healthScore;

  /// 0.0–1.0
  final double failureProbability;

  /// Remaining Useful Life in days
  final double rul;

  final DateTime estimatedFailureDate;
  final HealthStatus status;

  /// Key features that drove this prediction
  final Map<String, double> featureImportance;

  /// 30-day trend points for chart [day offset → health score]
  final List<TrendPoint> trend;

  const PredictionResult({
    required this.id,
    required this.machineId,
    required this.timestamp,
    required this.healthScore,
    required this.failureProbability,
    required this.rul,
    required this.estimatedFailureDate,
    required this.status,
    this.featureImportance = const {},
    this.trend = const [],
  });

  @override
  List<Object?> get props => [id, machineId, timestamp, healthScore];
}

class TrendPoint extends Equatable {
  final DateTime date;
  final double healthScore;
  const TrendPoint({required this.date, required this.healthScore});

  @override
  List<Object?> get props => [date, healthScore];
}

class MaintenanceRecommendation extends Equatable {
  final String id;
  final String machineId;
  final String issue;
  final String component;
  final String priority;         // HIGH | MEDIUM | LOW
  final int    estimatedDays;    // days until action needed
  final List<String> actions;
  final String estimatedDuration; // "2 hours"
  final double estimatedCost;

  const MaintenanceRecommendation({
    required this.id,
    required this.machineId,
    required this.issue,
    required this.component,
    required this.priority,
    required this.estimatedDays,
    required this.actions,
    required this.estimatedDuration,
    required this.estimatedCost,
  });

  @override
  List<Object?> get props => [id, machineId, issue];
}
