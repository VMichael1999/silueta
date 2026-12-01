import 'package:dartz/dartz.dart';
import 'package:silueta/core/error/failures.dart';
import 'package:silueta/core/usecase/usecase.dart';
import 'package:silueta/features/modelo/domain/repositories/modelo_repository.dart';

class BorrarModelo implements UseCase<Unit, NoParams> {
  const BorrarModelo(this._repository);

  final ModeloRepository _repository;

  @override
  Future<Either<Failure, Unit>> call(NoParams params) {
    return _repository.borrarModelo();
  }
}
