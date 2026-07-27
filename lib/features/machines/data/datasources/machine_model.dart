import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/machine_entity.dart';

class MachineModel extends MachineEntity {
  const MachineModel({
    required super.id,
    required super.name,
    required super.type,
    required super.location,
    required super.installationDate,
    super.status,
    super.qrCode,
    super.temperatureSensorId,
    super.vibrationSensorId,
    super.rpmSensorId,
    super.description,
    super.imageUrl,
    super.lastMaintenanceDate,
    required super.createdAt,
  });

  factory MachineModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return MachineModel(
      id: doc.id,
      name: d['name'] ?? '',
      type: _parseType(d['type']),
      location: d['location'] ?? '',
      installationDate:
          (d['installationDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      status: _parseStatus(d['status']),
      qrCode: d['qrCode'],
      temperatureSensorId: d['sensors']?['temperature'],
      vibrationSensorId: d['sensors']?['vibration'],
      rpmSensorId: d['sensors']?['rpm'],
      description: d['description'],
      imageUrl: d['imageUrl'],
      lastMaintenanceDate:
          (d['lastMaintenanceDate'] as Timestamp?)?.toDate(),
      createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() => {
        'name': name,
        'type': type.name,
        'location': location,
        'installationDate': Timestamp.fromDate(installationDate),
        'status': status.name,
        'qrCode': qrCode,
        'sensors': {
          'temperature': temperatureSensorId,
          'vibration': vibrationSensorId,
          'rpm': rpmSensorId,
        },
        'description': description,
        'imageUrl': imageUrl,
        'lastMaintenanceDate': lastMaintenanceDate != null
            ? Timestamp.fromDate(lastMaintenanceDate!)
            : null,
        'createdAt': FieldValue.serverTimestamp(),
      };

  static MachineType _parseType(String? val) {
    return MachineType.values.firstWhere(
      (e) => e.name == val,
      orElse: () => MachineType.motor,
    );
  }

  static MachineStatus _parseStatus(String? val) {
    return MachineStatus.values.firstWhere(
      (e) => e.name == val,
      orElse: () => MachineStatus.healthy,
    );
  }

  MachineEntity toEntity() => MachineEntity(
        id: id,
        name: name,
        type: type,
        location: location,
        installationDate: installationDate,
        status: status,
        qrCode: qrCode,
        temperatureSensorId: temperatureSensorId,
        vibrationSensorId: vibrationSensorId,
        rpmSensorId: rpmSensorId,
        description: description,
        imageUrl: imageUrl,
        lastMaintenanceDate: lastMaintenanceDate,
        createdAt: createdAt,
      );
}
