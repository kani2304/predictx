import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../machines/domain/entities/machine_entity.dart';
import '../../../sensor_monitor/domain/entities/sensor_reading.dart';
import '../../domain/entities/ar_scan_result.dart';

// ── AR overlay mode provider ──────────────────────────────────────────
final arOverlayModeProvider =
    StateProvider<ArOverlayMode>((ref) => ArOverlayMode.sensors);

// ── AR scan result provider ───────────────────────────────────────────
final arScanResultProvider =
    StateProvider<ArScanResult?>((ref) => null);

// ── QR scan loading state ─────────────────────────────────────────────
final arLoadingProvider = StateProvider<bool>((ref) => false);
final arErrorProvider   = StateProvider<String?>((ref) => null);

// ── Resolve QR code to machine + sensors ─────────────────────────────
final arMachineResolverProvider =
    Provider<ArMachineResolver>((ref) => ArMachineResolver(ref));

class ArMachineResolver {
  final Ref _ref;
  ArMachineResolver(this._ref);

  Future<void> resolveQrCode(String qrCode) async {
    _ref.read(arLoadingProvider.notifier).state = true;
    _ref.read(arErrorProvider.notifier).state   = null;
    _ref.read(arScanResultProvider.notifier).state = null;

    try {
      // QR format: "predictx:machine:{machineId}" OR just "{machineId}"
      // Sanitize: remove newlines, trim, replace invalid Firestore chars
      String rawId = qrCode.startsWith('predictx:machine:')
          ? qrCode.replaceFirst('predictx:machine:', '')
          : qrCode;
      // Clean up multiline QR codes (e.g. TYPE:xxx\nSN:xxx\nend)
      // Extract SN if present, otherwise use first line only
      final lines = rawId.split(RegExp(r'[\n\r]+'));
      String machineId;
      final snLine = lines.firstWhere(
        (l) => l.trim().startsWith('SN:'),
        orElse: () => '',
      );
      if (snLine.isNotEmpty) {
        machineId = snLine.trim().replaceFirst('SN:', '').trim();
      } else {
        machineId = lines.first.trim();
      }
      // Replace any remaining invalid Firestore path characters
      machineId = machineId.replaceAll('/', '_').replaceAll('//', '_');

      // Fetch machine from Firestore
      final doc = await FirebaseFirestore.instance
          .collection('machines')
          .doc(machineId)
          .get();

      if (!doc.exists) {
        _ref.read(arErrorProvider.notifier).state =
            'Machine not found. QR code: $qrCode';
        return;
      }

      final data = doc.data()!;
      final machine = _parseMachine(doc.id, data);

      // Fetch latest sensor reading
      final sensorSnap = await FirebaseFirestore.instance
          .collection('sensor_readings')
          .where('machineId', isEqualTo: machineId)
          .orderBy('timestamp', descending: true)
          .limit(1)
          .get();

      SensorReading? latestReading;
      if (sensorSnap.docs.isNotEmpty) {
        latestReading = _parseSensor(sensorSnap.docs.first);
      }

      _ref.read(arScanResultProvider.notifier).state = ArScanResult(
        machineId: machineId,
        machine:   machine,
        latestReading: latestReading,
        scannedAt: DateTime.now(),
        qrCode: qrCode,
      );
    } catch (e) {
      _ref.read(arErrorProvider.notifier).state =
          'Failed to load machine data: $e';
    } finally {
      _ref.read(arLoadingProvider.notifier).state = false;
    }
  }

  // ── Stream live sensor updates for a machine ──────────────────────
  Stream<SensorReading?> liveSensorStream(String machineId) {
    return FirebaseFirestore.instance
        .collection('sensor_readings')
        .where('machineId', isEqualTo: machineId)
        .orderBy('timestamp', descending: true)
        .limit(1)
        .snapshots()
        .map((snap) =>
            snap.docs.isNotEmpty ? _parseSensor(snap.docs.first) : null);
  }

  MachineEntity _parseMachine(String id, Map<String, dynamic> d) {
    MachineType type = MachineType.motor;
    try {
      type = MachineType.values.firstWhere(
          (t) => t.name == (d['type'] ?? 'motor'));
    } catch (_) {}

    MachineStatus status = MachineStatus.healthy;
    try {
      status = MachineStatus.values.firstWhere(
          (s) => s.name == (d['status'] ?? 'healthy'));
    } catch (_) {}

    return MachineEntity(
      id:               id,
      name:             d['name'] ?? 'Unknown Machine',
      type:             type,
      location:         d['location'] ?? '',
      installationDate: (d['installationDate'] as Timestamp?)?.toDate() ??
          DateTime.now(),
      status:           status,
      qrCode:           d['qrCode'],
      description:      d['description'],
      createdAt:        (d['createdAt'] as Timestamp?)?.toDate() ??
          DateTime.now(),
    );
  }

  SensorReading _parseSensor(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return SensorReading(
      id:             doc.id,
      machineId:      d['machineId'] ?? '',
      timestamp:      (d['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      temperature:    (d['temperature'] as num?)?.toDouble() ?? 0,
      vibration:      (d['vibration'] as num?)?.toDouble() ?? 0,
      rpm:            (d['rpm'] as num?)?.toDouble() ?? 0,
      operatingHours: (d['operatingHours'] as num?)?.toDouble() ?? 0,
      source:         d['source'] ?? 'firestore',
    );
  }
}

// ── Live sensor stream provider ───────────────────────────────────────
final arLiveSensorProvider =
    StreamProvider.family<SensorReading?, String>((ref, machineId) {
  final resolver = ref.read(arMachineResolverProvider);
  return resolver.liveSensorStream(machineId);
});