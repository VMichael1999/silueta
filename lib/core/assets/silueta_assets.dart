import 'package:flutter/foundation.dart';

/// Catálogo central de assets de estudio, iconos SVG, Lottie, giro 3D y caída de prenda.
/// Tiene respaldo determinista en `CustomPainter` (`FiguraWidget`) si un asset no carga
/// o si [usarArteRealista] se desactiva en pruebas.
abstract final class SiluetaAssets {
  static final ValueNotifier<bool> usarArteRealista = ValueNotifier<bool>(true);

  static String normalizarId(String prendaId) {
    if (prendaId == 'paño') return 'pano';
    if (prendaId == '_neutro_top') return 'ceniza';
    if (prendaId == '_neutro_bottom') return 'recto';
    return prendaId;
  }

  // 1 · La figura (4 tonos × 4 complexiones)
  static String maniqui(String tono, [String complexion = 'media']) =>
      'assets/figura/maniqui_${tono}_$complexion.webp';

  static String maniqui2x(String tono, [String complexion = 'media']) =>
      'assets/figura/maniqui_${tono}_$complexion@2x.png';

  static String maniqui3x(String tono, [String complexion = 'media']) =>
      'assets/figura/maniqui_${tono}_$complexion@3x.png';

  static const String guiaPuntos = 'assets/figura/guia-puntos.png';
  static const String maniquiGlb = 'assets/figura/maniqui.glb';
  static const String hojaContacto = 'assets/figura/hoja-contacto.webp';

  // 2 · Las prendas (12 productos × 3 colores)
  static String prendaCapa(
    String prendaId,
    int colorIndice, [
    String complexion = 'media',
  ]) {
    final id = normalizarId(prendaId);
    final ci = colorIndice.clamp(0, 2);
    return 'assets/prendas/puestas/${id}_c${ci}_$complexion.webp';
  }

  static String prendaPuesta(
    String prendaId,
    int colorIndice,
    String tono, [
    String complexion = 'media',
  ]) {
    final id = normalizarId(prendaId);
    final ci = colorIndice.clamp(0, 2);
    return 'assets/prendas/puestas/${id}_c${ci}_${tono}_$complexion.webp';
  }

  static String prendaSuelta(String prendaId, [int colorIndice = 0]) {
    final id = normalizarId(prendaId);
    final ci = colorIndice.clamp(0, 2);
    return 'assets/prendas/sueltas/${id}_c$ci.webp';
  }

  // 3 · Los 39 iconos
  static String iconoSvg(String iconId) {
    final id = iconId.startsWith('i-') ? iconId : 'i-$iconId';
    return 'assets/iconos/$id.svg';
  }

  // 4 · Escena del probador
  static const String fondoProbador3x = 'assets/escena/fondo-probador@3x.webp';
  static const String pisoEstudio3x = 'assets/escena/piso@3x.webp';
  static const String estudioLucesHdr = 'assets/escena/estudio-luces.hdr';
  static const String lucesConfigJson = 'assets/escena/luces-config.json';

  // 5 · 6 Animaciones Lottie + WebP de respaldo + PNG estático (prefers-reduced-motion)
  static const String lotEscaneo = 'assets/lottie/escaneo_generacion.json';
  static const String lotCuatroPasos = 'assets/lottie/cuatro_pasos.json';
  static const String lotCheck = 'assets/lottie/check_confirmacion.json';
  static const String lotEtapasPedido = 'assets/lottie/etapas_pedido.json';
  static const String lotBolsaVacia = 'assets/lottie/bolsa_vacia.json';
  static const String lotGuiaCamara = 'assets/lottie/guia_camara.json';

  static String lottieWebpBackup(String jsonPath) =>
      jsonPath.replaceAll('.json', '.webp');

  static String lottiePngStatic(String jsonPath) =>
      jsonPath.replaceAll('.json', '.png');

  // 6 · Giro 3D (24 fotogramas cada 15°) y caída de prenda (12 WebP animados)
  static const int giroFotogramas = 24;

  static String giroFrame(int indice, [String tono = 'medio']) {
    final i = ((indice % giroFotogramas) + giroFotogramas) % giroFotogramas;
    return 'assets/giro/giro_${tono}_${i.toString().padLeft(2, '0')}.webp';
  }

  static String caidaPrenda(String prendaId) =>
      'assets/caida/caida_${normalizarId(prendaId)}.webp';
}
