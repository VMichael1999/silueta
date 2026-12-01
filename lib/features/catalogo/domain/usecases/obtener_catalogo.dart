import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:silueta/core/error/failures.dart';
import 'package:silueta/core/usecase/usecase.dart';
import 'package:silueta/features/catalogo/domain/entities/prenda.dart';
import 'package:silueta/features/catalogo/domain/repositories/catalogo_repository.dart';

class ObtenerCatalogoParams extends Equatable {
  const ObtenerCatalogoParams({this.familia = 'todo'});

  final String familia;

  @override
  List<Object?> get props => [familia];
}

class ObtenerCatalogo implements UseCase<List<Prenda>, ObtenerCatalogoParams> {
  const ObtenerCatalogo(this._repository);

  final CatalogoRepository _repository;

  @override
  Future<Either<Failure, List<Prenda>>> call(ObtenerCatalogoParams params) {
    return _repository.obtenerCatalogo(familia: params.familia);
  }
}
