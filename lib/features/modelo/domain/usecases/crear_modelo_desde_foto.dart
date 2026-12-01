import 'dart:io';
import 'dart:typed_data';

import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:silueta/core/error/failures.dart';
import 'package:silueta/core/usecase/usecase.dart';
import 'package:silueta/features/modelo/domain/entities/modelo.dart';
import 'package:silueta/features/modelo/domain/repositories/modelo_repository.dart';

class CrearModeloDesdeFotoParams extends Equatable {
  const CrearModeloDesdeFotoParams({
    required this.consentimientoExplicito,
    required this.mayorDe18,
    this.tono,
    this.fotoBytesTemporal,
    this.archivoTemporal,
    this.etiquetaModeracion,
  });

  final bool consentimientoExplicito;
  final bool mayorDe18;
  final TonoPiel? tono;
  final Uint8List? fotoBytesTemporal;
  final File? archivoTemporal;
  final String? etiquetaModeracion;

  @override
  List<Object?> get props => [
        consentimientoExplicito,
        mayorDe18,
        tono,
        etiquetaModeracion,
      ];
}

class CrearModeloDesdeFoto
    implements UseCase<Modelo, CrearModeloDesdeFotoParams> {
  const CrearModeloDesdeFoto(this._repository);

  final ModeloRepository _repository;

  @override
  Future<Either<Failure, Modelo>> call(CrearModeloDesdeFotoParams params) {
    return _repository.crearModeloDesdeFoto(
      consentimientoExplicito: params.consentimientoExplicito,
      mayorDe18: params.mayorDe18,
      tono: params.tono,
      fotoBytesTemporal: params.fotoBytesTemporal,
      archivoTemporal: params.archivoTemporal,
      etiquetaModeracion: params.etiquetaModeracion,
    );
  }
}
