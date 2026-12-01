import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:silueta/core/error/failures.dart';
import 'package:silueta/core/usecase/usecase.dart';
import 'package:silueta/features/bolsa/domain/entities/linea_bolsa.dart';
import 'package:silueta/features/bolsa/domain/repositories/bolsa_repository.dart';

class CambiarCantidadParams extends Equatable {
  const CambiarCantidadParams({
    required this.indiceLinea,
    required this.delta,
  });

  final int indiceLinea;
  final int delta;

  @override
  List<Object?> get props => [indiceLinea, delta];
}

class CambiarCantidad implements UseCase<List<LineaBolsa>, CambiarCantidadParams> {
  const CambiarCantidad(this._repository);

  final BolsaRepository _repository;

  @override
  Future<Either<Failure, List<LineaBolsa>>> call(CambiarCantidadParams params) {
    return _repository.cambiarCantidad(
      indiceLinea: params.indiceLinea,
      delta: params.delta,
    );
  }
}
