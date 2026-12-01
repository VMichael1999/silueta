import 'package:dartz/dartz.dart';
import 'package:silueta/core/error/failures.dart';
import 'package:silueta/core/usecase/usecase.dart';
import 'package:silueta/features/probador/domain/entities/look.dart';
import 'package:silueta/features/probador/domain/entities/ranura.dart';
import 'package:silueta/features/probador/domain/repositories/probador_repository.dart';

class QuitarPrenda implements UseCase<Look, Ranura> {
  const QuitarPrenda(this._repository);

  final ProbadorRepository _repository;

  @override
  Future<Either<Failure, Look>> call(Ranura ranura) {
    return _repository.quitarPrenda(ranura);
  }
}
