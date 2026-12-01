import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:silueta/core/error/failures.dart';
import 'package:silueta/core/usecase/usecase.dart';
import 'package:silueta/features/bolsa/domain/entities/pedido.dart';
import 'package:silueta/features/bolsa/domain/repositories/bolsa_repository.dart';

class CrearPedidoParams extends Equatable {
  const CrearPedidoParams({
    required this.direccion,
    required this.envioNombre,
    this.tipoEnvioId = 'std',
  });

  final String direccion;
  final String envioNombre;
  final String tipoEnvioId;

  @override
  List<Object?> get props => [direccion, envioNombre, tipoEnvioId];
}

class CrearPedido implements UseCase<Pedido, CrearPedidoParams> {
  const CrearPedido(this._repository);

  final BolsaRepository _repository;

  @override
  Future<Either<Failure, Pedido>> call(CrearPedidoParams params) {
    return _repository.crearPedido(
      direccion: params.direccion,
      envioNombre: params.envioNombre,
      tipoEnvioId: params.tipoEnvioId,
    );
  }
}
