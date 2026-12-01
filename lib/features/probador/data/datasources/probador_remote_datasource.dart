import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:silueta/core/assets/silueta_assets.dart';
import 'package:silueta/features/catalogo/domain/entities/prenda.dart';
import 'package:silueta/features/modelo/domain/entities/modelo.dart';
import 'package:silueta/features/probador/domain/entities/look.dart';
import 'package:silueta/features/probador/domain/entities/ranura.dart';
import 'package:tryon_providers/tryon_providers.dart';

/// PNG transparente 1×1 válido para pruebas y respaldo determinista sin red.
final Uint8List kSampleTryOnPngBytes = Uint8List.fromList(const <int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
  0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
  0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
  0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
  0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
  0x42, 0x60, 0x82,
]);

/// Proveedor simulado (`FakeTryOnProvider`) que implementa `TryOnProvider` de `tryon_providers`.
/// Se registra en `TryOnRegistry` con `registry.register(...)` para que la app corra de punta
/// a punta en desarrollo y pruebas sin gastar cuota de red.
class FakeTryOnProvider extends TryOnProvider {
  FakeTryOnProvider({
    super.dio,
    this.latenciaSimulada = const Duration(milliseconds: 520),
    this.falloSimulado,
    this.advertenciaSimulada,
  });

  final Duration latenciaSimulada;
  final TryOnFailure? falloSimulado;
  final String? advertenciaSimulada;
  int llamadas = 0;

  @override
  String get id => 'fake';

  @override
  String get label => 'Proveedor simulado (Silueta)';

  @override
  String get defaultBase => 'https://relay.silueta.store/v1';

  @override
  List<String> get models => const ['silueta-fake-v1'];

  @override
  Future<TryOnResult> generate(
    TryOnJob job, {
    CancelToken? cancelToken,
  }) async {
    llamadas++;
    if (cancelToken?.isCancelled ?? false) {
      throw const Cancelled();
    }

    if (latenciaSimulada > Duration.zero) {
      const pasos = 4;
      final cuarto = Duration(
         microseconds: latenciaSimulada.inMicroseconds ~/ pasos,
      );
      for (var i = 0; i < pasos; i++) {
        await Future<void>.delayed(cuarto);
        if (cancelToken?.isCancelled ?? false) {
          throw const Cancelled();
        }
      }
    }

    if (falloSimulado != null) {
      throw falloSimulado!;
    }

    final blocked = detectSafetyBlock(
      message: job.prompt,
      apiKey: job.settings.apiKey,
    );
    if (blocked != null) {
      throw blocked;
    }

    final bytes = job.images.length >= 2 && job.images[1].bytes.isNotEmpty
        ? job.images[1].bytes
        : kSampleTryOnPngBytes;

    return TryOnResult(
      bytes: bytes,
      mimeType: 'image/webp',
      warning: advertenciaSimulada,
      sentPrompt: job.prompt,
    );
  }

  @override
  Future<String> testConnection(
    TryOnJob probe, {
    CancelToken? cancelToken,
  }) async {
    if (cancelToken?.isCancelled ?? false) {
      throw const Cancelled();
    }
    return 'Conectado. ${probe.resolvedModel} está disponible en modo simulado.';
  }
}

/// Contrato del datasource remoto del probador virtual.
abstract class ProbadorRemoteDataSource {
  /// Construye el encargo (`TryOnJob`) con el prompt oficial, las dos imágenes de referencia
  /// y `Ratio.portrait23`, e invoca `TryOnProvider.generate(job, cancelToken: cancelToken)`.
  Future<TryOnResult> generarPrueba({
    required Modelo modelo,
    required Look lookActual,
    required Prenda prenda,
    required int colorIndice,
    required String talla,
    CancelToken? cancelToken,
  });

  /// Construye el texto exacto del prompt que se envía al modelo.
  String construirPrompt({
    required Modelo modelo,
    required Look lookResultante,
    required Prenda prenda,
    required int colorIndice,
  });
}

class ProbadorRemoteDataSourceImpl implements ProbadorRemoteDataSource {
  ProbadorRemoteDataSourceImpl({
    required TryOnProvider provider,
    ProviderSettings? settings,
  })  : _provider = provider,
        _settings = settings ??
            ProviderSettings(
              providerId: provider.id,
              // La clave real jamás va en el binario: el relay del backend la inyecta.
              apiKey: const String.fromEnvironment(
                'SILUETA_RELAY_SESSION_TOKEN',
                defaultValue: '',
              ),
              proxyUrl: const String.fromEnvironment(
                'SILUETA_TRYON_RELAY_URL',
                defaultValue: 'https://relay.silueta.store/v1/tryon',
              ),
              model: provider.models.isNotEmpty ? provider.models.first : 'gpt-image-1',
            );

  final TryOnProvider _provider;
  final ProviderSettings _settings;

  @override
  String construirPrompt({
    required Modelo modelo,
    required Look lookResultante,
    required Prenda prenda,
    required int colorIndice,
  }) {
    final colorNombre = prenda.colorNombreEn(colorIndice);
    final ranuraPrenda = ranuraDe[prenda.tipo] ?? Ranura.top;

    // Lo que ya lleva puesto en las demás ranuras, en orden fijo: bottom → entero → top → outer → pies
    final resto = <String>[];
    for (final ranura in ordenCapasPintado) {
      if (ranura == ranuraPrenda) continue;
      final puesta = lookResultante.capas[ranura];
      if (puesta != null) {
        resto.add('${puesta.tipo} (${puesta.colorHex})');
      }
    }
    final restoTexto =
        resto.isEmpty ? 'ropa interior neutra de estudio' : resto.join(', ');

    return 'La misma persona de la fotografía de referencia, de cuerpo entero y de frente, '
        'vistiendo ${prenda.nombre} en color $colorNombre. '
        'Conserva el cuerpo, la postura, la proporción y el tono de piel (${modelo.tono.clave}) '
        'de la persona sin alterarlos. '
        'Mantén el resto del atuendo: $restoTexto. '
        'Fondo de estudio gris muy oscuro, luz suave de tres puntos, sin texto ni marcas de agua.';
  }

  Future<Uint8List> _cargarAssetBytes(String assetPath) async {
    try {
      final data = await rootBundle.load(assetPath);
      return data.buffer.asUint8List();
    } catch (_) {
      return kSampleTryOnPngBytes;
    }
  }

  @override
  Future<TryOnResult> generarPrueba({
    required Modelo modelo,
    required Look lookActual,
    required Prenda prenda,
    required int colorIndice,
    required String talla,
    CancelToken? cancelToken,
  }) async {
    final lookResultante = lookActual.conPrenda(
      PrendaPuesta(
        prendaId: prenda.id,
        tipo: prenda.tipo,
        talla: talla,
        colorIndice: colorIndice,
        colorHex: prenda.colorHexEn(colorIndice),
      ),
    );

    final prompt = construirPrompt(
      modelo: modelo,
      lookResultante: lookResultante,
      prenda: prenda,
      colorIndice: colorIndice,
    );

    // Referencia 1: La figura derivada del modelo del usuario
    final refModeloBytes = await _cargarAssetBytes(
      SiluetaAssets.maniqui(modelo.tono.clave, modelo.complexion.clave),
    );
    // Referencia 2: La imagen de la prenda en el color elegido
    final refPrendaBytes = await _cargarAssetBytes(
      SiluetaAssets.prendaPuesta(
        prenda.id,
        colorIndice,
        modelo.tono.clave,
        modelo.complexion.clave,
      ),
    );

    final job = TryOnJob(
      settings: _settings,
      prompt: prompt,
      ratio: Ratio.portrait23,
      images: [
        RefImage(
          bytes: refModeloBytes,
          mimeType: 'image/webp',
          name: 'modelo_${modelo.tono.clave}.webp',
        ),
        RefImage(
          bytes: refPrendaBytes,
          mimeType: 'image/webp',
          name: 'prenda_${SiluetaAssets.normalizarId(prenda.id)}_c$colorIndice.webp',
        ),
      ],
    );

    return _provider.generate(job, cancelToken: cancelToken);
  }
}
