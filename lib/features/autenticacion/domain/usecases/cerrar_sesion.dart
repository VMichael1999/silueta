import 'package:dartz/dartz.dart';
import 'package:silueta/core/error/failures.dart';
import 'package:silueta/core/usecase/usecase.dart';
import 'package:silueta/features/autenticacion/domain/repositories/autenticacion_repository.dart';

class CerrarSesion implements UseCase<Unit, NoParams> {
  const CerrarSesion(this._repository);

  final AutenticacionRepository _repository;

  @override
  Future<Either<Failure, Unit>> call(NoParams params) {
    return _repository.cerrarSesion();
  }
}
