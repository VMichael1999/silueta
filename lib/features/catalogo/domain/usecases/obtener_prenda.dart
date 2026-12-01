import 'package:dartz/dartz.dart';
import 'package:silueta/core/error/failures.dart';
import 'package:silueta/core/usecase/usecase.dart';
import 'package:silueta/features/catalogo/domain/entities/prenda.dart';
import 'package:silueta/features/catalogo/domain/repositories/catalogo_repository.dart';

class ObtenerPrenda implements UseCase<Prenda, String> {
  const ObtenerPrenda(this._repository);

  final CatalogoRepository _repository;

  @override
  Future<Either<Failure, Prenda>> call(String prendaId) {
    return _repository.obtenerPrenda(prendaId);
  }
}
