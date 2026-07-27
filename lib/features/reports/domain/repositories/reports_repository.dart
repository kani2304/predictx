import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/report_entity.dart';

abstract class ReportsRepository {
  Future<Either<Failure, GeneratedReport>> generatePdf({
    required ReportType type,
    String? machineId,
  });

  Future<Either<Failure, GeneratedReport>> exportCsv({
    required ReportType type,
    String? machineId,
  });

  Future<Either<Failure, List<GeneratedReport>>> getHistory();
}
