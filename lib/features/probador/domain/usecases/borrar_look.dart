import 'package:dartz/dartz.dart';
import 'package:silueta/core/error/failures.dart';
import 'package:silueta/core/usecase/usecase.dart';
import 'package:silueta/features/probador/domain/entities/look.dart';
import 'package:silueta/features/probador/domain/repositories/probador_repository.dart';

class BorrarLook implements UseCase<List<LookGuardado>, String> {
  const BorrarLook(this._repository);

  final ProbadorRepository _repository;

  @override
  Future<Either<Failure, List<LookGuardado>>> call(String lookId) {
    return _repository.borrarLook(lookId);
  }
}
