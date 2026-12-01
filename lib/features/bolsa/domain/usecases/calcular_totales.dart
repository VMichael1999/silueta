import 'package:dartz/dartz.dart';
import 'package:silueta/core/error/failures.dart';
import 'package:silueta/core/usecase/usecase.dart';
import 'package:silueta/features/bolsa/domain/entities/linea_bolsa.dart';
import 'package:silueta/features/bolsa/domain/repositories/bolsa_repository.dart';

class CalcularTotales implements UseCase<TotalesBolsa, String> {
  const CalcularTotales(this._repository);

  final BolsaRepository _repository;

  @override
  Future<Either<Failure, TotalesBolsa>> call(String tipoEnvio) {
    return _repository.calcularTotales(tipoEnvio: tipoEnvio);
  }
}
