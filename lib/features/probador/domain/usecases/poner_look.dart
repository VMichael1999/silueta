import 'package:dartz/dartz.dart';
import 'package:silueta/core/error/failures.dart';
import 'package:silueta/core/usecase/usecase.dart';
import 'package:silueta/features/probador/domain/entities/look.dart';
import 'package:silueta/features/probador/domain/repositories/probador_repository.dart';

class PonerLook implements UseCase<Look, Look> {
  const PonerLook(this._repository);

  final ProbadorRepository _repository;

  @override
  Future<Either<Failure, Look>> call(Look nuevoLook) {
    return _repository.ponerLook(nuevoLook);
  }
}
