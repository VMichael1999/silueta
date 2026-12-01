import 'package:flutter/material.dart';

/// Tokens cromáticos exactos del `:root` de `silueta-prototipo.html`.
/// Regla innegociable: el cobalto (`ac`, `ac2`, `acs`, `acl`) está reservado
/// exclusivamente al probador, la generación, la guía de cámara y los avisos de IA.
/// El comercio (tienda, ficha, bolsa, pago) es monocromo: hueso sobre negro.
abstract final class SiluetaColores {
  static const Color bg = Color(0xFF0B0B0C);
  static const Color bgSplash = Color(0xFF08080A);
  static const Color bgCamara = Color(0xFF0A0A0B);

  static const Color surf = Color(0xFF141416);
  static const Color surf2 = Color(0xFF1C1C20);
  static const Color surf3 = Color(0xFF26262C);

  static const Color ink = Color(0xFFEDE7DF);
  static const Color ink2 = Color(0xFF9A958E);
  static const Color ink3 = Color(0xFF5E5A55);

  static const Color line = Color(0xFF26262A);
  static const Color line2 = Color(0xFF1E1E22);

  /// Cobalto reservado al probador y lo generado.
  static const Color ac = Color(0xFF4B5BFF);
  static const Color ac2 = Color(0xFF8A94FF);
  static const Color acs = Color(0xFF15184A);
  static const Color acl = Color(0xFF2A3080);

  static const Color ok = Color(0xFF3FBF86);
  static const Color mal = Color(0xFFE0604F);
  static const Color ambar = Color(0xFFD9A441);

  // Cuatro tonos de piel del maniquí
  static const Color pielClaro = Color(0xFFE8C9A8);
  static const Color pielMedio = Color(0xFFC89A6E);
  static const Color pielOliva = Color(0xFFA87A4E);
  static const Color pielOscuro = Color(0xFF6E4A2E);

  // Ropa interior neutra del maniquí base
  static const Color baseInterior = Color(0xFF9FA2A8);

  static Color desdeHex(String hex) {
    final limpio = hex.replaceAll('#', '').trim();
    if (limpio.length == 6) {
      return Color(int.parse('FF$limpio', radix: 16));
    }
    if (limpio.length == 8) {
      return Color(int.parse(limpio, radix: 16));
    }
    return ink;
  }
}
