import 'package:dartz/dartz.dart';
import 'package:silueta/core/error/failures.dart';
import 'package:silueta/core/usecase/usecase.dart';
import 'package:silueta/features/bolsa/domain/entities/pedido.dart';
import 'package:silueta/features/bolsa/domain/repositories/bolsa_repository.dart';

class SeguirPedido implements UseCase<Pedido, String> {
  const SeguirPedido(this._repository);

  final BolsaRepository _repository;

  @override
  Future<Either<Failure, Pedido>> call(String pedidoId) {
    return _repository.seguirPedido(pedidoId);
  }
}
