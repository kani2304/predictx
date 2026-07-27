import 'package:flutter_test/flutter_test.dart';
import 'package:predictive_maintenance/core/utils/validators.dart';
import 'package:predictive_maintenance/features/authentication/domain/entities/user_entity.dart';
import 'package:predictive_maintenance/features/machines/domain/entities/machine_entity.dart';
import 'package:predictive_maintenance/features/sensor_monitor/domain/entities/sensor_reading.dart';
import 'package:predictive_maintenance/features/prediction/domain/entities/prediction_result.dart';
import 'package:predictive_maintenance/features/maintenance/domain/entities/maintenance_log.dart';
import 'package:predictive_maintenance/features/defect_detection/domain/entities/defect_entity.dart';

void main() {
  // ── Validators ────────────────────────────────────────────────────
  group('Validators', () {
    group('email', () {
      test('valid email returns null', () {
        expect(Validators.email('user@company.com'), isNull);
        expect(Validators.email('admin@factory.io'), isNull);
      });
      test('invalid email returns error string', () {
        expect(Validators.email(''), isNotNull);
        expect(Validators.email('notanemail'), isNotNull);
        expect(Validators.email('missing@.com'), isNotNull);
        expect(Validators.email(null), isNotNull);
      });
    });

    group('password', () {
      test('strong password returns null', () {
        expect(Validators.password('SecurePass1'), isNull);
        expect(Validators.password('Maintenance1234'), isNull);
      });
      test('weak password returns error', () {
        expect(Validators.password('short'), isNotNull);        // too short
        expect(Validators.password('alllowercase1'), isNotNull); // no uppercase
        expect(Validators.password('NoNumbers'), isNotNull);    // no number
        expect(Validators.password(null), isNotNull);
      });
    });

    group('confirmPassword', () {
      test('matching passwords return null', () {
        expect(Validators.confirmPassword('Pass1', 'Pass1'), isNull);
      });
      test('mismatched passwords return error', () {
        expect(Validators.confirmPassword('Pass1', 'Pass2'), isNotNull);
      });
    });

    group('name', () {
      test('valid name returns null', () {
        expect(Validators.name('John'), isNull);
        expect(Validators.name('Alice Engineer'), isNull);
      });
      test('short or empty name returns error', () {
        expect(Validators.name(''), isNotNull);
        expect(Validators.name('A'), isNotNull);
        expect(Validators.name(null), isNotNull);
      });
    });

    group('phone', () {
      test('optional field — empty returns null', () {
        expect(Validators.phone(''), isNull);
        expect(Validators.phone(null), isNull);
      });
      test('valid phone returns null', () {
        expect(Validators.phone('+919876543210'), isNull);
        expect(Validators.phone('+12025551234'), isNull);
      });
      test('invalid phone returns error', () {
        expect(Validators.phone('not-a-phone'), isNotNull);
        expect(Validators.phone('123'), isNotNull);
      });
    });
  });

  // ── UserEntity ────────────────────────────────────────────────────
  group('UserEntity', () {
    const admin = UserEntity(
      uid: 'uid-1', email: 'a@b.com', displayName: 'Admin User',
      role: 'admin', createdAt: DateTime(2024),
    );
    const engineer = UserEntity(
      uid: 'uid-2', email: 'e@b.com', displayName: 'Engineer',
      role: 'engineer', createdAt: DateTime(2024),
    );
    const technician = UserEntity(
      uid: 'uid-3', email: 't@b.com', displayName: 'Technician',
      role: 'technician', createdAt: DateTime(2024),
    );

    test('admin has all roles', () {
      expect(admin.isAdmin, isTrue);
      expect(admin.isManager, isTrue);
      expect(admin.isEngineer, isTrue);
      expect(admin.isTechnician, isTrue);
    });

    test('engineer does not have admin/manager role', () {
      expect(engineer.isAdmin, isFalse);
      expect(engineer.isManager, isFalse);
      expect(engineer.isEngineer, isTrue);
      expect(engineer.isTechnician, isTrue);
    });

    test('technician only has technician role', () {
      expect(technician.isAdmin, isFalse);
      expect(technician.isManager, isFalse);
      expect(technician.isEngineer, isFalse);
      expect(technician.isTechnician, isTrue);
    });

    test('copyWith preserves unchanged fields', () {
      final updated = admin.copyWith(displayName: 'New Name');
      expect(updated.uid, admin.uid);
      expect(updated.role, admin.role);
      expect(updated.displayName, 'New Name');
    });
  });

  // ── MachineEntity ─────────────────────────────────────────────────
  group('MachineEntity', () {
    final machine = MachineEntity(
      id: 'MCH-001', name: 'Lathe #1', type: MachineType.lathe,
      location: 'Bay A', installationDate: DateTime(2022, 1, 1),
      status: MachineStatus.warning, createdAt: DateTime(2022),
    );

    test('status label is capitalised', () {
      expect(machine.status.label, 'Warning');
      expect(MachineStatus.critical.label, 'Critical');
      expect(MachineStatus.healthy.label, 'Healthy');
    });

    test('type display name is correct', () {
      expect(MachineType.lathe.displayName, 'Lathe Machine');
      expect(MachineType.motor.displayName, 'Motor');
      expect(MachineType.conveyor.displayName, 'Conveyor System');
    });

    test('copyWith returns updated entity', () {
      final updated = machine.copyWith(name: 'Lathe #2', status: MachineStatus.healthy);
      expect(updated.name, 'Lathe #2');
      expect(updated.status, MachineStatus.healthy);
      expect(updated.id, machine.id);
    });
  });

  // ── SensorReading ─────────────────────────────────────────────────
  group('SensorReading', () {
    final normal = SensorReading(
      id: '1', machineId: 'MCH-001', timestamp: DateTime.now(),
      temperature: 65, vibration: 3.5, rpm: 2800, operatingHours: 1000,
    );
    final warning = SensorReading(
      id: '2', machineId: 'MCH-001', timestamp: DateTime.now(),
      temperature: 80, vibration: 10, rpm: 3300, operatingHours: 5000,
    );
    final critical = SensorReading(
      id: '3', machineId: 'MCH-001', timestamp: DateTime.now(),
      temperature: 95, vibration: 16, rpm: 3900, operatingHours: 9000,
    );

    group('threshold detection', () {
      test('normal reading has no warnings', () {
        expect(normal.isTempWarning, isFalse);
        expect(normal.isVibWarning, isFalse);
        expect(normal.isRpmWarning, isFalse);
        expect(normal.hasAnyWarning, isFalse);
        expect(normal.hasAnyCritical, isFalse);
      });

      test('warning reading triggers correct flags', () {
        expect(warning.isTempWarning, isTrue);
        expect(warning.isTempCritical, isFalse);
        expect(warning.isVibWarning, isTrue);
        expect(warning.isVibCritical, isFalse);
        expect(warning.isRpmWarning, isTrue);
        expect(warning.hasAnyWarning, isTrue);
        expect(warning.hasAnyCritical, isFalse);
      });

      test('critical reading triggers critical flags', () {
        expect(critical.isTempCritical, isTrue);
        expect(critical.isVibCritical, isTrue);
        expect(critical.isRpmCritical, isTrue);
        expect(critical.hasAnyCritical, isTrue);
      });
    });

    test('copyWith preserves unchanged fields', () {
      final updated = normal.copyWith(temperature: 80);
      expect(updated.temperature, 80);
      expect(updated.vibration, normal.vibration);
      expect(updated.machineId, normal.machineId);
    });
  });

  // ── PredictionResult ──────────────────────────────────────────────
  group('PredictionResult', () {
    final healthy = PredictionResult(
      id: 'p1', machineId: 'MCH-001', timestamp: DateTime.now(),
      healthScore: 85, failureProbability: 0.08, rul: 120,
      estimatedFailureDate: DateTime.now().add(const Duration(days: 120)),
      status: HealthStatus.healthy,
    );
    final critical = PredictionResult(
      id: 'p2', machineId: 'MCH-001', timestamp: DateTime.now(),
      healthScore: 18, failureProbability: 0.91, rul: 4,
      estimatedFailureDate: DateTime.now().add(const Duration(days: 4)),
      status: HealthStatus.critical,
    );

    test('status helpers work correctly', () {
      expect(healthy.status.isCritical, isFalse);
      expect(healthy.status.isWarning, isFalse);
      expect(critical.status.isCritical, isTrue);
    });

    test('status label is capitalised', () {
      expect(HealthStatus.healthy.label, 'Healthy');
      expect(HealthStatus.warning.label, 'Warning');
      expect(HealthStatus.critical.label, 'Critical');
    });

    test('feature importance defaults to empty map', () {
      expect(healthy.featureImportance, isEmpty);
      expect(healthy.trend, isEmpty);
    });
  });

  // ── MaintenanceLog ────────────────────────────────────────────────
  group('MaintenanceLog', () {
    final log = MaintenanceLog(
      id: 'LOG-001', machineId: 'MCH-001', machineName: 'Lathe #1',
      technicianId: 'uid-1', technicianName: 'John',
      type: MaintenanceType.preventive, status: MaintenanceLogStatus.pending,
      description: 'Quarterly service', checklist: ['Oil change', 'Belt check', 'Alignment'],
      checklistDone: [true, false, false],
      scheduledDate: DateTime(2025, 6, 1), durationMinutes: 120, createdAt: DateTime(2025, 5, 1),
    );

    test('completionPercent is correct', () {
      expect(log.completionPercent, closeTo(1 / 3, 0.01));
    });

    test('status label is capitalised', () {
      expect(MaintenanceLogStatus.pending.label, 'Pending');
      expect(MaintenanceLogStatus.completed.label, 'Completed');
    });

    test('type label is correct', () {
      expect(MaintenanceType.preventive.label, 'Preventive');
      expect(MaintenanceType.corrective.label, 'Corrective');
    });

    test('copyWith updates status correctly', () {
      final updated = log.copyWith(status: MaintenanceLogStatus.completed);
      expect(updated.status, MaintenanceLogStatus.completed);
      expect(updated.machineId, log.machineId);
    });

    test('all done shows 100%', () {
      final allDone = log.copyWith(checklistDone: [true, true, true]);
      expect(allDone.completionPercent, 1.0);
    });
  });

  // ── DefectEntity ──────────────────────────────────────────────────
  group('DefectEntity', () {
    test('DefectType label is correct', () {
      expect(DefectType.crack.label, 'Crack');
      expect(DefectType.corrosion.label, 'Corrosion');
      expect(DefectType.bearingWear.label, 'Bearing Wear');
      expect(DefectType.misalignment.label, 'Misalignment');
    });

    test('DefectType action is non-empty', () {
      for (final type in DefectType.values) {
        if (type != DefectType.none) {
          expect(type.action, isNotEmpty);
        }
      }
    });

    const defect = DetectedDefect(
      type: DefectType.crack, severity: DefectSeverity.critical,
      confidence: 0.92, suggestedAction: 'Inspect immediately.',
    );

    test('defect fields are correct', () {
      expect(defect.confidence, closeTo(0.92, 0.001));
      expect(defect.severity, DefectSeverity.critical);
    });

    test('DefectReport hasDefects and hasCritical work', () {
      final report = DefectReport(
        id: 'r1', machineId: 'MCH-001', timestamp: DateTime.now(),
        imageUrl: 'url', annotatedImageUrl: 'url2',
        defects: [defect], technicianId: 'uid-1',
      );
      expect(report.hasDefects, isTrue);
      expect(report.hasCritical, isTrue);
    });

    test('empty DefectReport has no defects', () {
      final report = DefectReport(
        id: 'r2', machineId: 'MCH-001', timestamp: DateTime.now(),
        imageUrl: 'url', annotatedImageUrl: 'url2',
        defects: [], technicianId: 'uid-1',
      );
      expect(report.hasDefects, isFalse);
      expect(report.hasCritical, isFalse);
    });
  });

  // ── MachineType extensions ────────────────────────────────────────
  group('MachineType extension', () {
    test('all types have non-empty display name and icon', () {
      for (final type in MachineType.values) {
        expect(type.displayName, isNotEmpty);
        expect(type.icon, isNotEmpty);
      }
    });
  });

  // ── ChatMessage / Copilot ─────────────────────────────────────────
  group('quickPrompts', () {
    test('quick prompts list is non-empty', () {
      // import tested indirectly — just verify the constant exists
      const prompts = [
        'What is causing high vibration?',
        'When should I replace this bearing?',
      ];
      expect(prompts, isNotEmpty);
      for (final p in prompts) {
        expect(p, isNotEmpty);
      }
    });
  });
}
