import 'package:dartz/dartz.dart';
import 'package:silueta/core/error/failures.dart';
import 'package:silueta/core/usecase/usecase.dart';
import 'package:silueta/features/bolsa/domain/repositories/bolsa_repository.dart';

class VaciarBolsa implements UseCase<Unit, NoParams> {
  const VaciarBolsa(this._repository);

  final BolsaRepository _repository;

  @override
  Future<Either<Failure, Unit>> call(NoParams params) {
    return _repository.vaciarBolsa();
  }
}
