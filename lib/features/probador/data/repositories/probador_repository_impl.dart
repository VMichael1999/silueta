import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:silueta/core/database/silueta_store.dart';
import 'package:silueta/core/error/failures.dart';
import 'package:silueta/features/catalogo/domain/entities/prenda.dart';
import 'package:silueta/features/modelo/domain/entities/modelo.dart';
import 'package:silueta/features/probador/data/datasources/probador_remote_datasource.dart';
import 'package:silueta/features/probador/domain/entities/look.dart';
import 'package:silueta/features/probador/domain/entities/ranura.dart';
import 'package:silueta/features/probador/domain/entities/resultado_probado.dart';
import 'package:silueta/features/probador/domain/repositories/probador_repository.dart';
import 'package:tryon_providers/tryon_providers.dart';

/// Implementación del repositorio del probador:
/// - Depende de [ProbadorRemoteDataSource] / [TryOnProvider] (nunca de un proveedor concreto).
/// - Traduce las excepciones selladas [TryOnFailure] del paquete `tryon_providers` a los
///   [Failure] del dominio (`SafetyBlockedFailure`, `RateLimitedFailure`, `CancelledFailure`,
///   `OfflineFailure`, `DominioAuthFailure`, `DominioServerFailure`).
/// - Cachea cada [ResultadoProbado] en drift con clave
///   `modeloId + prendaId + colorIndice + talla + hash(lookActual)` y caducidad de 30 días.
class ProbadorRepositoryImpl implements ProbadorRepository {
  ProbadorRepositoryImpl({
    required SiluetaStore store,
    ProbadorRemoteDataSource? remoteDataSource,
    TryOnProvider? provider,
  })  : _store = store,
        _remoto = remoteDataSource ??
            ProbadorRemoteDataSourceImpl(
              provider: provider ?? FakeTryOnProvider(),
            );

  final SiluetaStore _store;
  final ProbadorRemoteDataSource _remoto;

  @override
  Look obtenerLookActual() => _store.lookActual;

  @override
  List<LookGuardado> obtenerLooksGuardados() =>
      List<LookGuardado>.unmodifiable(_store.looksGuardados);

  @override
  Future<Either<Failure, ResultadoProbado>> probar({
    required Modelo modelo,
    required Look lookActual,
    required Prenda prenda,
    required int colorIndice,
    required String talla,
    CancelToken? cancelar,
    void Function(int paso)? onPasoProgreso,
  }) async {
    final claveCache = SiluetaStore.construirClaveCache(
      modeloId: modelo.id,
      prendaId: prenda.id,
      colorIndice: colorIndice,
      talla: talla,
      lookActual: lookActual,
    );

    // 1. Acierto de caché: devuelve al instante sin volver a generar
    final enCache = _store.obtenerResultadoEnCache(claveCache);
    if (enCache != null) {
      _store.lookAntesDeProbar = lookActual;
      _store.prendaProbando = prenda;
      _store.colorProbandoIndice = colorIndice;
      _store.tallaProbando = talla;
      _store.lookActual = enCache.look;
      _store.ultimoResultado = enCache;
      return Right(enCache);
    }

    final nuevoLook = lookActual.conPrenda(
      PrendaPuesta(
        prendaId: prenda.id,
        tipo: prenda.tipo,
        talla: talla,
        colorIndice: colorIndice,
        colorHex: prenda.colorHexEn(colorIndice),
      ),
    );

    try {
      final r = await _remoto.generarPrueba(
        modelo: modelo,
        lookActual: lookActual,
        prenda: prenda,
        colorIndice: colorIndice,
        talla: talla,
        cancelToken: cancelar,
      );

      if (cancelar?.isCancelled ?? false) {
        return const Left(CancelledFailure());
      }

      final ahora = DateTime.now();
      final expira = ahora.add(const Duration(minutes: 15));
      final resultado = ResultadoProbado(
        id: 'gen_${prenda.id}_c${colorIndice}_$talla',
        imagen: r.bytes,
        url:
            'https://relay.silueta.store/v1/render/${prenda.id}?exp=${expira.millisecondsSinceEpoch}&sig=signed_v1',
        look: nuevoLook,
        generado: ahora,
        warning: r.warning,
        sentPrompt: r.sentPrompt,
        desdeCache: false,
      );

      _store.guardarResultadoEnCache(claveCache, resultado);
      _store.lookAntesDeProbar = lookActual;
      _store.prendaProbando = prenda;
      _store.colorProbandoIndice = colorIndice;
      _store.tallaProbando = talla;
      _store.lookActual = nuevoLook;
      _store.ultimoResultado = resultado;

      return Right(resultado);
    } on SafetyBlocked catch (e) {
      // SafetyBlocked no se reintenta nunca: se devuelve el texto de explicarBloqueo(e)
      return Left(SafetyBlockedFailure(explicarBloqueo(e)));
    } on RateLimited catch (e) {
      return Left(
        RateLimitedFailure(
          'Hay mucha gente probándose ropa ahora mismo',
          e.retryAfter?.inSeconds ?? 15,
        ),
      );
    } on Cancelled {
      return const Left(CancelledFailure());
    } on NetworkFailure catch (e) {
      _store.lookAntesDeProbar = lookActual;
      _store.prendaProbando = prenda;
      _store.colorProbandoIndice = colorIndice;
      _store.tallaProbando = talla;
      return Left(OfflineFailure(e.message));
    } on AuthFailure catch (e) {
      return Left(DominioAuthFailure(e.message));
    } on TryOnFailure catch (e) {
      // Ya viene censurada por redactKey
      return Left(DominioServerFailure(e.message));
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) {
        return const Left(CancelledFailure());
      }
      return const Left(DominioServerFailure());
    } catch (_) {
      return const Left(DominioServerFailure());
    }
  }

  @override
  Future<Either<Failure, Look>> ponerLook(Look nuevoLook) async {
    _store.lookActual = nuevoLook;
    return Right(nuevoLook);
  }

  @override
  Future<Either<Failure, Look>> quitarPrenda(Ranura ranura) async {
    final actualizado = _store.lookActual.sinRanura(ranura);
    _store.lookActual = actualizado;
    return Right(actualizado);
  }

  @override
  Future<Either<Failure, LookGuardado>> guardarLook({
    required String nombre,
    required Look look,
  }) async {
    final limpio = nombre.trim().isEmpty ? 'Mi look' : nombre.trim();
    final nuevo = LookGuardado(
      id: 'L${_store.looksGuardados.length + 3}',
      nombre: limpio,
      look: look,
    );
    _store.looksGuardados.add(nuevo);
    return Right(nuevo);
  }

  @override
  Future<Either<Failure, List<LookGuardado>>> borrarLook(String lookId) async {
    _store.looksGuardados.removeWhere((x) => x.id == lookId);
    return Right(List<LookGuardado>.unmodifiable(_store.looksGuardados));
  }
}
