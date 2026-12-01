import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:silueta/core/error/failures.dart';
import 'package:silueta/core/usecase/usecase.dart';
import 'package:silueta/features/bolsa/domain/entities/linea_bolsa.dart';
import 'package:silueta/features/bolsa/domain/repositories/bolsa_repository.dart';

class AgregarALaBolsaParams extends Equatable {
  const AgregarALaBolsaParams({
    required this.prendaId,
    required this.talla,
    required this.colorIndice,
  });

  final String prendaId;
  final String talla;
  final int colorIndice;

  @override
  List<Object?> get props => [prendaId, talla, colorIndice];
}

class AgregarALaBolsa implements UseCase<List<LineaBolsa>, AgregarALaBolsaParams> {
  const AgregarALaBolsa(this._repository);

  final BolsaRepository _repository;

  @override
  Future<Either<Failure, List<LineaBolsa>>> call(AgregarALaBolsaParams params) {
    return _repository.agregarALaBolsa(
      prendaId: params.prendaId,
      talla: params.talla,
      colorIndice: params.colorIndice,
    );
  }
}
