import 'dart:async';

import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:silueta/core/error/failures.dart';
import 'package:silueta/features/catalogo/domain/entities/prenda.dart';
import 'package:silueta/features/modelo/domain/entities/modelo.dart';
import 'package:silueta/features/probador/domain/entities/look.dart';
import 'package:silueta/features/probador/domain/entities/resultado_probado.dart';
import 'package:silueta/features/probador/domain/usecases/probar_prenda.dart';

/// Los 4 pasos reales de generación con sus nombres exactos visibles al usuario (Sección 7).
const List<String> pasosGeneracionProbador = [
  'Leyendo tu modelo',
  'Ajustando la prenda a tu silueta',
  'Resolviendo la caída y las sombras',
  'Afinando el color',
];

abstract class ProbarPrendaEvent extends Equatable {
  const ProbarPrendaEvent();

  @override
  List<Object?> get props => const [];
}

class IniciarPruebaEvent extends ProbarPrendaEvent {
  const IniciarPruebaEvent({
    required this.modelo,
    required this.lookActual,
    required this.prenda,
    required this.colorIndice,
    required this.talla,
  });

  final Modelo modelo;
  final Look lookActual;
  final Prenda prenda;
  final int colorIndice;
  final String talla;

  @override
  List<Object?> get props => [
        modelo,
        lookActual,
        prenda,
        colorIndice,
        talla,
      ];
}

class CancelarPruebaEvent extends ProbarPrendaEvent {
  const CancelarPruebaEvent();
}

class ReintentarPruebaEvent extends ProbarPrendaEvent {
  const ReintentarPruebaEvent();
}

abstract class ProbarPrendaState extends Equatable {
  const ProbarPrendaState();

  @override
  List<Object?> get props => const [];
}

class ProbarPrendaInicial extends ProbarPrendaState {
  const ProbarPrendaInicial();
}

class ProbarPrendaEnProgreso extends ProbarPrendaState {
  const ProbarPrendaEnProgreso({
    required this.pasoIndice,
    required this.nombrePaso,
    required this.progreso,
    required this.prenda,
    required this.lookAntes,
  });

  final int pasoIndice;
  final String nombrePaso;
  final double progreso;
  final Prenda prenda;
  final Look lookAntes;

  @override
  List<Object?> get props => [
        pasoIndice,
        nombrePaso,
        progreso,
        prenda,
        lookAntes,
      ];
}

class ProbarPrendaExito extends ProbarPrendaState {
  const ProbarPrendaExito({
    required this.resultado,
    required this.prenda,
    required this.lookAntes,
    required this.colorIndice,
    required this.talla,
  });

  final ResultadoProbado resultado;
  final Prenda prenda;
  final Look lookAntes;
  final int colorIndice;
  final String talla;

  bool get desdeCache => resultado.desdeCache;

  @override
  List<Object?> get props => [
        resultado,
        prenda,
        lookAntes,
        colorIndice,
        talla,
      ];
}

class ProbarPrendaBloqueoSeguridad extends ProbarPrendaState {
  const ProbarPrendaBloqueoSeguridad({
    required this.mensaje,
    required this.lookSinCambios,
  });

  final String mensaje;
  final Look lookSinCambios;

  @override
  List<Object?> get props => [mensaje, lookSinCambios];
}

class ProbarPrendaLimiteUso extends ProbarPrendaState {
  const ProbarPrendaLimiteUso({
    required this.mensaje,
    required this.reintentarEnSegundos,
    required this.lookSinCambios,
  });

  final String mensaje;
  final int reintentarEnSegundos;
  final Look lookSinCambios;

  @override
  List<Object?> get props => [mensaje, reintentarEnSegundos, lookSinCambios];
}

class ProbarPrendaErrorServidor extends ProbarPrendaState {
  const ProbarPrendaErrorServidor({
    required this.mensaje,
    required this.lookSinCambios,
  });

  final String mensaje;
  final Look lookSinCambios;

  @override
  List<Object?> get props => [mensaje, lookSinCambios];
}

class ProbarPrendaSinConexion extends ProbarPrendaState {
  const ProbarPrendaSinConexion({
    required this.mensaje,
    required this.lookDibujadoRespaldo,
    required this.prenda,
  });

  final String mensaje;
  final Look lookDibujadoRespaldo;
  final Prenda prenda;

  @override
  List<Object?> get props => [mensaje, lookDibujadoRespaldo, prenda];
}

class ProbarPrendaCancelado extends ProbarPrendaState {
  const ProbarPrendaCancelado({
    required this.lookSinCambios,
  });

  final Look lookSinCambios;

  @override
  List<Object?> get props => [lookSinCambios];
}

/// BLoC de generación de prueba de prenda (`ProbarPrendaBloc` en Sección 7 y 10).
class ProbarPrendaBloc extends Bloc<ProbarPrendaEvent, ProbarPrendaState> {
  ProbarPrendaBloc({
    required ProbarPrenda probarPrenda,
    this.duracionPaso = const Duration(milliseconds: 450),
  })  : _probarPrenda = probarPrenda,
        super(const ProbarPrendaInicial()) {
    on<IniciarPruebaEvent>(_onIniciarPrueba);
    on<CancelarPruebaEvent>(_onCancelarPrueba);
    on<ReintentarPruebaEvent>(_onReintentarPrueba);
  }

  final ProbarPrenda _probarPrenda;
  final Duration duracionPaso;

  CancelToken? _cancelToken;
  IniciarPruebaEvent? _ultimaSolicitud;
  Look? _ultimoLookAntes;

  Future<void> _onIniciarPrueba(
    IniciarPruebaEvent event,
    Emitter<ProbarPrendaState> emit,
  ) async {
    _cancelToken?.cancel('Nueva solicitud iniciada');
    final token = CancelToken();
    _cancelToken = token;
    _ultimaSolicitud = event;
    _ultimoLookAntes = event.lookActual;

    var completado = false;
    final llamadaFuture = _probarPrenda(
      ProbarPrendaParams(
        modelo: event.modelo,
        lookActual: event.lookActual,
        prenda: event.prenda,
        colorIndice: event.colorIndice,
        talla: event.talla,
        cancelar: token,
      ),
    ).whenComplete(() {
      completado = true;
    });

    // Damos un micro-turno para detectar si la llamada resolvió de inmediato (ej. caché en drift).
    await Future<void>.delayed(Duration.zero);

    if (!completado) {
      for (var i = 0; i < pasosGeneracionProbador.length; i++) {
        if (token.isCancelled || completado) break;
        emit(
          ProbarPrendaEnProgreso(
            pasoIndice: i,
            nombrePaso: pasosGeneracionProbador[i],
            progreso: (i + 1) / pasosGeneracionProbador.length,
            prenda: event.prenda,
            lookAntes: event.lookActual,
          ),
        );
        if (duracionPaso > Duration.zero) {
          await Future.any<void>([
            llamadaFuture.then((_) {}),
            Future<void>.delayed(duracionPaso),
          ]);
        }
      }
    }

    if (token.isCancelled) {
      emit(ProbarPrendaCancelado(lookSinCambios: event.lookActual));
      return;
    }

    final resultadoEither = await llamadaFuture;
    if (token.isCancelled) {
      emit(ProbarPrendaCancelado(lookSinCambios: event.lookActual));
      return;
    }

    resultadoEither.fold(
      (failure) {
        if (failure is CancelledFailure) {
          emit(ProbarPrendaCancelado(lookSinCambios: event.lookActual));
        } else if (failure is SafetyBlockedFailure) {
          emit(
            ProbarPrendaBloqueoSeguridad(
              mensaje: failure.mensaje,
              lookSinCambios: event.lookActual,
            ),
          );
        } else if (failure is RateLimitedFailure) {
          emit(
            ProbarPrendaLimiteUso(
              mensaje: failure.mensaje,
              reintentarEnSegundos: failure.reintentarEnSegundos,
              lookSinCambios: event.lookActual,
            ),
          );
        } else if (failure is OfflineFailure) {
          final lookRespaldo = event.lookActual.conPrenda(
            PrendaPuesta(
              prendaId: event.prenda.id,
              tipo: event.prenda.tipo,
              talla: event.talla,
              colorIndice: event.colorIndice,
              colorHex: event.prenda.colorHexEn(event.colorIndice),
            ),
          );
          emit(
            ProbarPrendaSinConexion(
              mensaje: failure.mensaje,
              lookDibujadoRespaldo: lookRespaldo,
              prenda: event.prenda,
            ),
          );
        } else {
          emit(
            ProbarPrendaErrorServidor(
              mensaje: failure.mensaje,
              lookSinCambios: event.lookActual,
            ),
          );
        }
      },
      (resultado) {
        emit(
          ProbarPrendaExito(
            resultado: resultado,
            prenda: event.prenda,
            lookAntes: event.lookActual,
            colorIndice: event.colorIndice,
            talla: event.talla,
          ),
        );
      },
    );
  }

  void _onCancelarPrueba(
    CancelarPruebaEvent event,
    Emitter<ProbarPrendaState> emit,
  ) {
    _cancelToken?.cancel('Cancelado por el usuario');
    emit(
      ProbarPrendaCancelado(
        lookSinCambios: _ultimoLookAntes ?? Look.inicialDemo,
      ),
    );
  }

  Future<void> _onReintentarPrueba(
    ReintentarPruebaEvent event,
    Emitter<ProbarPrendaState> emit,
  ) async {
    final ultima = _ultimaSolicitud;
    if (ultima != null) {
      await _onIniciarPrueba(ultima, emit);
    }
  }

  @override
  Future<void> close() {
    _cancelToken?.cancel();
    return super.close();
  }
}
