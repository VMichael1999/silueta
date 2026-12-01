import 'package:dartz/dartz.dart';
import 'package:silueta/core/error/failures.dart';
import 'package:silueta/core/usecase/usecase.dart';
import 'package:silueta/features/bolsa/domain/entities/pedido.dart';
import 'package:silueta/features/bolsa/domain/repositories/bolsa_repository.dart';

class ObtenerPedidos implements UseCase<List<Pedido>, NoParams> {
  const ObtenerPedidos(this._repository);

  final BolsaRepository _repository;

  @override
  Future<Either<Failure, List<Pedido>>> call(NoParams params) {
    return _repository.obtenerPedidos();
  }
}
