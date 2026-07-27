import 'package:equatable/equatable.dart';

enum MaintenanceType {
  preventive,
  corrective,
  predictive,
  inspection,
  lubrication,
  replacement,
}

enum MaintenanceLogStatus {
  pending,
  inProgress,
  completed,
  deferred,
}

extension MaintenanceTypeExt on MaintenanceType {
  String get label => switch (this) {
        MaintenanceType.preventive   => 'Preventive',
        MaintenanceType.corrective   => 'Corrective',
        MaintenanceType.predictive   => 'Predictive',
        MaintenanceType.inspection   => 'Inspection',
        MaintenanceType.lubrication  => 'Lubrication',
        MaintenanceType.replacement  => 'Replacement',
      };
}

extension MaintenanceLogStatusExt on MaintenanceLogStatus {
  String get label => name[0].toUpperCase() + name.substring(1);
}

class MaintenanceLog extends Equatable {
  final String id;
  final String machineId;
  final String machineName;
  final String technicianId;
  final String technicianName;
  final MaintenanceType type;
  final MaintenanceLogStatus status;
  final String description;
  final List<String> checklist;
  final List<bool> checklistDone;
  final DateTime scheduledDate;
  final DateTime? completedDate;
  final int durationMinutes;
  final double cost;
  final String? notes;
  final DateTime createdAt;

  const MaintenanceLog({
    required this.id,
    required this.machineId,
    required this.machineName,
    required this.technicianId,
    required this.technicianName,
    required this.type,
    required this.status,
    required this.description,
    required this.checklist,
    required this.checklistDone,
    required this.scheduledDate,
    this.completedDate,
    required this.durationMinutes,
    this.cost = 0,
    this.notes,
    required this.createdAt,
  });

  double get completionPercent {
    if (checklist.isEmpty) return 0;
    final done = checklistDone.where((v) => v).length;
    return done / checklist.length;
  }

  MaintenanceLog copyWith({
    MaintenanceLogStatus? status,
    List<bool>? checklistDone,
    DateTime? completedDate,
    String? notes,
    int? durationMinutes,
  }) =>
      MaintenanceLog(
        id:              id,
        machineId:       machineId,
        machineName:     machineName,
        technicianId:    technicianId,
        technicianName:  technicianName,
        type:            type,
        status:          status          ?? this.status,
        description:     description,
        checklist:       checklist,
        checklistDone:   checklistDone   ?? this.checklistDone,
        scheduledDate:   scheduledDate,
        completedDate:   completedDate   ?? this.completedDate,
        durationMinutes: durationMinutes ?? this.durationMinutes,
        cost:            cost,
        notes:           notes           ?? this.notes,
        createdAt:       createdAt,
      );

  @override
  List<Object?> get props => [id, machineId, type, status];
}
