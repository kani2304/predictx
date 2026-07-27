import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/report_entity.dart';
import '../repositories/reports_repository.dart';

class GeneratePdfReportUseCase {
  final ReportsRepository _repo;
  const GeneratePdfReportUseCase(this._repo);
  Future<Either<Failure, GeneratedReport>> call({
    required ReportType type, String? machineId,
  }) => _repo.generatePdf(type: type, machineId: machineId);
}

class ExportCsvReportUseCase {
  final ReportsRepository _repo;
  const ExportCsvReportUseCase(this._repo);
  Future<Either<Failure, GeneratedReport>> call({
    required ReportType type, String? machineId,
  }) => _repo.exportCsv(type: type, machineId: machineId);
}
