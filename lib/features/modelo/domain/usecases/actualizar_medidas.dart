import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:silueta/core/error/failures.dart';
import 'package:silueta/core/usecase/usecase.dart';
import 'package:silueta/features/modelo/domain/entities/modelo.dart';
import 'package:silueta/features/modelo/domain/repositories/modelo_repository.dart';

class ActualizarMedidasParams extends Equatable {
  const ActualizarMedidasParams({
    this.alturaCm,
    this.pesoKg,
    this.tono,
    this.tallaArriba,
    this.tallaAbajo,
    this.tallaCalzado,
  });

  final int? alturaCm;
  final int? pesoKg;
  final TonoPiel? tono;
  final String? tallaArriba;
  final String? tallaAbajo;
  final String? tallaCalzado;

  @override
  List<Object?> get props => [
        alturaCm,
        pesoKg,
        tono,
        tallaArriba,
        tallaAbajo,
        tallaCalzado,
      ];
}

class ActualizarMedidas implements UseCase<Modelo, ActualizarMedidasParams> {
  const ActualizarMedidas(this._repository);

  final ModeloRepository _repository;

  @override
  Future<Either<Failure, Modelo>> call(ActualizarMedidasParams params) {
    return _repository.actualizarMedidas(
      alturaCm: params.alturaCm,
      pesoKg: params.pesoKg,
      tono: params.tono,
      tallaArriba: params.tallaArriba,
      tallaAbajo: params.tallaAbajo,
      tallaCalzado: params.tallaCalzado,
    );
  }
}
