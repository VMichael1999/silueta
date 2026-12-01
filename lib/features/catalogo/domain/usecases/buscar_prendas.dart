import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:silueta/core/error/failures.dart';
import 'package:silueta/core/usecase/usecase.dart';
import 'package:silueta/features/catalogo/domain/entities/prenda.dart';
import 'package:silueta/features/catalogo/domain/repositories/catalogo_repository.dart';

class BuscarPrendasParams extends Equatable {
  const BuscarPrendasParams({
    required this.consulta,
    this.familia = 'todo',
  });

  final String consulta;
  final String familia;

  @override
  List<Object?> get props => [consulta, familia];
}

class BuscarPrendas implements UseCase<List<Prenda>, BuscarPrendasParams> {
  const BuscarPrendas(this._repository);

  final CatalogoRepository _repository;

  @override
  Future<Either<Failure, List<Prenda>>> call(BuscarPrendasParams params) {
    return _repository.buscarPrendas(
      consulta: params.consulta,
      familia: params.familia,
    );
  }
}
