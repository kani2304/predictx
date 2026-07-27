import 'package:equatable/equatable.dart';

enum MachineStatus { healthy, warning, critical, offline }

enum MachineType {
  lathe,
  milling,
  drilling,
  motor,
  pump,
  conveyor,
  compressor,
  generator;

  String get displayName {
    switch (this) {
      case MachineType.lathe:      return 'Lathe Machine';
      case MachineType.milling:    return 'Milling Machine';
      case MachineType.drilling:   return 'Drilling Machine';
      case MachineType.motor:      return 'Motor';
      case MachineType.pump:       return 'Pump';
      case MachineType.conveyor:   return 'Conveyor System';
      case MachineType.compressor: return 'Compressor';
      case MachineType.generator:  return 'Generator';
    }
  }

  String get icon {
    switch (this) {
      case MachineType.lathe:      return '⚙️';
      case MachineType.milling:    return '🔩';
      case MachineType.drilling:   return '🔧';
      case MachineType.motor:      return '⚡';
      case MachineType.pump:       return '💧';
      case MachineType.conveyor:   return '📦';
      case MachineType.compressor: return '🌀';
      case MachineType.generator:  return '🔋';
    }
  }
}

extension MachineStatusExt on MachineStatus {
  String get label => name[0].toUpperCase() + name.substring(1);
}

class MachineEntity extends Equatable {
  final String id;
  final String name;
  final MachineType type;
  final String location;
  final DateTime installationDate;
  final MachineStatus status;
  final String? qrCode;
  final String? temperatureSensorId;
  final String? vibrationSensorId;
  final String? rpmSensorId;
  final String? description;
  final String? imageUrl;
  final DateTime? lastMaintenanceDate;
  final DateTime createdAt;

  const MachineEntity({
    required this.id,
    required this.name,
    required this.type,
    required this.location,
    required this.installationDate,
    this.status = MachineStatus.healthy,
    this.qrCode,
    this.temperatureSensorId,
    this.vibrationSensorId,
    this.rpmSensorId,
    this.description,
    this.imageUrl,
    this.lastMaintenanceDate,
    required this.createdAt,
  });

  MachineEntity copyWith({
    String? name,
    MachineType? type,
    String? location,
    DateTime? installationDate,
    MachineStatus? status,
    String? qrCode,
    String? description,
    String? imageUrl,
    DateTime? lastMaintenanceDate,
  }) =>
      MachineEntity(
        id: id,
        name: name ?? this.name,
        type: type ?? this.type,
        location: location ?? this.location,
        installationDate: installationDate ?? this.installationDate,
        status: status ?? this.status,
        qrCode: qrCode ?? this.qrCode,
        temperatureSensorId: temperatureSensorId,
        vibrationSensorId: vibrationSensorId,
        rpmSensorId: rpmSensorId,
        description: description ?? this.description,
        imageUrl: imageUrl ?? this.imageUrl,
        lastMaintenanceDate: lastMaintenanceDate ?? this.lastMaintenanceDate,
        createdAt: createdAt,
      );

  @override
  List<Object?> get props => [id, name, type, location, status];
}