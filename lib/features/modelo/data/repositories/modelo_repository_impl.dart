import 'dart:io';
import 'dart:typed_data';

import 'package:dartz/dartz.dart';
import 'package:silueta/core/database/silueta_store.dart';
import 'package:silueta/core/error/failures.dart';
import 'package:silueta/core/privacy/privacidad_guard.dart';
import 'package:silueta/features/modelo/domain/entities/modelo.dart';
import 'package:silueta/features/modelo/domain/repositories/modelo_repository.dart';

class ModeloRepositoryImpl implements ModeloRepository {
  ModeloRepositoryImpl(this._store, this._privacidadGuard);

  final SiluetaStore _store;
  final PrivacidadGuard _privacidadGuard;

  @override
  Modelo obtenerModeloActual() => _store.modeloActual;

  @override
  Future<Either<Failure, Modelo>> crearModeloDesdeFoto({
    required bool consentimientoExplicito,
    required bool mayorDe18,
    TonoPiel? tono,
    Uint8List? fotoBytesTemporal,
    File? archivoTemporal,
    String? etiquetaModeracion,
  }) async {
    // Requisito 5: Puerta de edad (>= 18 años)
    if (!mayorDe18) {
      return const Left(
        ValidationFailure(
          'La creación de modelo está bloqueada para menores de 18 años.',
        ),
      );
    }
    // Requisito 1: Consentimiento explícito antes de procesar la fotografía
    if (!consentimientoExplicito) {
      return const Left(
        ValidationFailure(
          'Debes otorgar consentimiento explícito para procesar tu fotografía.',
        ),
      );
    }

    _privacidadGuard.registrarConsentimiento(
      consentimiento: consentimientoExplicito,
      mayorDe18: mayorDe18,
    );

    // Requisito 2 y 4: Moderación previa + procesar y descartar fotografía original en el acto
    final check = await _privacidadGuard.procesarYDescartarFoto(
      bytesEnMemoria: fotoBytesTemporal,
      archivoTemporal: archivoTemporal,
      etiquetaModeracion: etiquetaModeracion,
    );
    if (check.bloqueado) {
      return Left(SafetyBlockedFailure(check.motivo ?? 'Bloqueado por moderación'));
    }

    final nuevoId = 'mod_${DateTime.now().millisecondsSinceEpoch}';
    final nuevo = _store.modeloActual.copyWith(
      id: nuevoId,
      listo: true,
      tono: tono ?? _store.modeloActual.tono,
    );
    _store.modeloActual = nuevo;
    // Al rehacer el modelo caduca el caché previo de pruebas (Sección 7)
    _store.invalidarCacheTryOn();
    await _store.guardarIdModeloSeguro(nuevoId);
    return Right(nuevo);
  }

  @override
  Future<Either<Failure, Modelo>> actualizarMedidas({
    int? alturaCm,
    int? pesoKg,
    TonoPiel? tono,
    String? tallaArriba,
    String? tallaAbajo,
    String? tallaCalzado,
  }) async {
    final actual = _store.modeloActual;
    final alt = alturaCm ?? actual.alturaCm;
    final peso = pesoKg ?? actual.pesoKg;

    // Deriva tallas sugeridas automáticamente si cambian peso o altura
    String arriba = tallaArriba ?? actual.tallaArriba;
    String abajo = tallaAbajo ?? actual.tallaAbajo;
    if (tallaArriba == null && (alturaCm != null || pesoKg != null)) {
      if (peso < 62) {
        arriba = 'S';
      } else if (peso <= 76) {
        arriba = 'M';
      } else if (peso <= 84) {
        arriba = 'L';
      } else {
        arriba = 'XL';
      }
    }
    if (tallaAbajo == null && (alturaCm != null || pesoKg != null)) {
      if (peso < 62) {
        abajo = '30';
      } else if (peso <= 76) {
        abajo = '32';
      } else {
        abajo = '34';
      }
    }

    final actualizado = actual.copyWith(
      alturaCm: alt,
      pesoKg: peso,
      tono: tono ?? actual.tono,
      tallaArriba: arriba,
      tallaAbajo: abajo,
      tallaCalzado: tallaCalzado ?? actual.tallaCalzado,
    );
    _store.modeloActual = actualizado;
    return Right(actualizado);
  }

  @override
  Future<Either<Failure, Unit>> borrarModelo() async {
    await _store.borrarModeloYTodoLoGenerado();
    _privacidadGuard.registrarConsentimiento(
      consentimiento: false,
      mayorDe18: false,
    );
    return const Right(unit);
  }
}
