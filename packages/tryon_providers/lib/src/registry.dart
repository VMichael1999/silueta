import 'package:dio/dio.dart';

import 'provider.dart';
import 'providers/custom_relay_provider.dart';
import 'providers/gemini_provider.dart';
import 'providers/openai_provider.dart';
import 'providers/seedream_provider.dart';
import 'providers/xai_provider.dart';

/// Registro de proveedores. Una sola entrada para toda la app.
class TryOnRegistry {
  TryOnRegistry({Dio? dio})
      : _providers = {
          for (final p in <TryOnProvider>[
            OpenAiProvider(dio: dio),
            GeminiProvider(dio: dio),
            SeedreamProvider(dio: dio),
            XaiProvider(dio: dio),
            CustomRelayProvider(dio: dio),
          ])
            p.id: p
        };

  final Map<String, TryOnProvider> _providers;

  List<TryOnProvider> get all => _providers.values.toList(growable: false);

  TryOnProvider byId(String id) {
    final p = _providers[id];
    if (p == null) throw ArgumentError('Proveedor desconocido: $id');
    return p;
  }

  /// Registra uno propio o reemplaza el de un id existente.
  void register(TryOnProvider provider) => _providers[provider.id] = provider;
}
