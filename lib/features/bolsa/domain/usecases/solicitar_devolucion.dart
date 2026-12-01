import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:silueta/core/error/failures.dart';
import 'package:silueta/core/usecase/usecase.dart';
import 'package:silueta/features/bolsa/domain/repositories/bolsa_repository.dart';

class SolicitarDevolucionParams extends Equatable {
  const SolicitarDevolucionParams({
    required this.pedidoId,
    required this.motivo,
  });

  final String pedidoId;
  final String motivo;

  @override
  List<Object?> get props => [pedidoId, motivo];
}

class SolicitarDevolucion implements UseCase<String, SolicitarDevolucionParams> {
  const SolicitarDevolucion(this._repository);

  final BolsaRepository _repository;

  @override
  Future<Either<Failure, String>> call(SolicitarDevolucionParams params) {
    return _repository.solicitarDevolucion(
      pedidoId: params.pedidoId,
      motivo: params.motivo,
    );
  }
}
