import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:silueta/core/error/failures.dart';
import 'package:silueta/core/usecase/usecase.dart';
import 'package:silueta/features/catalogo/domain/entities/prenda.dart';
import 'package:silueta/features/catalogo/domain/repositories/catalogo_repository.dart';
import 'package:silueta/features/modelo/domain/entities/modelo.dart';

class SugerirTallaParams extends Equatable {
  const SugerirTallaParams({
    required this.prenda,
    required this.modelo,
  });

  final Prenda prenda;
  final Modelo modelo;

  @override
  List<Object?> get props => [prenda, modelo];
}

class SugerirTalla implements UseCase<String, SugerirTallaParams> {
  const SugerirTalla(this._repository);

  final CatalogoRepository _repository;

  @override
  Future<Either<Failure, String>> call(SugerirTallaParams params) {
    return _repository.sugerirTalla(
      prenda: params.prenda,
      modelo: params.modelo,
    );
  }
}
