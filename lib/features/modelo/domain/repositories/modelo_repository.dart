import 'dart:io';
import 'dart:typed_data';

import 'package:dartz/dartz.dart';
import 'package:silueta/core/error/failures.dart';
import 'package:silueta/features/modelo/domain/entities/modelo.dart';

abstract class ModeloRepository {
  Modelo obtenerModeloActual();

  Future<Either<Failure, Modelo>> crearModeloDesdeFoto({
    required bool consentimientoExplicito,
    required bool mayorDe18,
    TonoPiel? tono,
    Uint8List? fotoBytesTemporal,
    File? archivoTemporal,
    String? etiquetaModeracion,
  });

  Future<Either<Failure, Modelo>> actualizarMedidas({
    int? alturaCm,
    int? pesoKg,
    TonoPiel? tono,
    String? tallaArriba,
    String? tallaAbajo,
    String? tallaCalzado,
  });

  Future<Either<Failure, Unit>> borrarModelo();
}
