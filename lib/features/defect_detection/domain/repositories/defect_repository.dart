import 'dart:io';
import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/defect_entity.dart';

abstract class DefectRepository {
  Future<Either<Failure, DefectReport>> analyse(File image, String machineId);
  Future<Either<Failure, List<DefectReport>>> getHistory(String machineId);
  Stream<List<DefectReport>> watchHistory(String machineId);
}
