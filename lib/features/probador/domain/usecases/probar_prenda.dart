import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';
import 'package:silueta/core/error/failures.dart';
import 'package:silueta/core/usecase/usecase.dart';
import 'package:silueta/features/catalogo/domain/entities/prenda.dart';
import 'package:silueta/features/modelo/domain/entities/modelo.dart';
import 'package:silueta/features/probador/domain/entities/look.dart';
import 'package:silueta/features/probador/domain/entities/resultado_probado.dart';
import 'package:silueta/features/probador/domain/repositories/probador_repository.dart';

class ProbarPrendaParams extends Equatable {
  const ProbarPrendaParams({
    required this.modelo,
    required this.lookActual,
    required this.prenda,
    required this.colorIndice,
    required this.talla,
    this.cancelar,
    this.onPasoProgreso,
  });

  final Modelo modelo;
  final Look lookActual;
  final Prenda prenda;
  final int colorIndice;
  final String talla;
  final CancelToken? cancelar;
  final void Function(int paso)? onPasoProgreso;

  @override
  List<Object?> get props => [
        modelo,
        lookActual,
        prenda,
        colorIndice,
        talla,
      ];
}

class ProbarPrenda implements UseCase<ResultadoProbado, ProbarPrendaParams> {
  const ProbarPrenda(this._repository);

  final ProbadorRepository _repository;

  @override
  Future<Either<Failure, ResultadoProbado>> call(ProbarPrendaParams params) {
    return _repository.probar(
      modelo: params.modelo,
      lookActual: params.lookActual,
      prenda: params.prenda,
      colorIndice: params.colorIndice,
      talla: params.talla,
      cancelar: params.cancelar,
      onPasoProgreso: params.onPasoProgreso,
    );
  }
}
