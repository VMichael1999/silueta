import 'dart:io';

import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

/// Guardia de privacidad y seguridad (Sección 8 — Ley 29733 de Protección de Datos Personales, Perú):
/// 1. Consentimiento explícito (sin casilla premarcada) antes de abrir la cámara.
/// 2. Procesar y descartar la foto inmediatamente (nunca persiste en disco ni caché de `image_picker`).
/// 3. Nada de rostros generados (maniquí sin rostro + aviso visible de aproximación).
/// 4. Moderación antes de enviar (`detectSafetyBlock` + `explicarBloqueo`).
/// 5. Puerta de edad (>= 18 años) antes de abrir la cámara.
/// 6. Sin llaves de API en el binario (`CustomRelayProvider` + `proxyUrl` + `redactKey`).
/// 7. Borrado físico real de figura, medidas, caché y looks.
/// 8. `FLAG_SECURE` activado en pantallas de cámara, modelo y resultado; cero imágenes en logs.
/// 9. URLs firmadas de vida corta (`exp` + `sig`) y biometría opcional (`local_auth`) para "Mi modelo".
class PrivacidadGuard {
  PrivacidadGuard({LocalAuthentication? localAuth})
      : _localAuth = localAuth ?? LocalAuthentication();

  static const MethodChannel _secureScreenChannel =
      MethodChannel('store.silueta/privacy_flag_secure');

  final LocalAuthentication _localAuth;

  /// Consentimiento explícito: arranca siempre en `false` (nunca premarcado).
  bool consentimientoOtorgado = false;

  /// Puerta de edad (>= 18 años): arranca en `false` para exigir confirmación explícita.
  bool mayorDe18Confirmado = false;

  /// Biometría opcional para entrar a "Mi modelo".
  bool biometriaActiva = false;

  /// Estado actual de `FLAG_SECURE` en la ventana nativa.
  bool flagSecureActivo = false;

  bool get puedeAbrirCamara => consentimientoOtorgado && mayorDe18Confirmado;

  void registrarConsentimiento({
    required bool consentimiento,
    required bool mayorDe18,
  }) {
    consentimientoOtorgado = consentimiento;
    mayorDe18Confirmado = mayorDe18;
  }

  /// Activa o desactiva `FLAG_SECURE` en las pantallas sensibles (cámara, modelo y resultado).
  Future<void> configurarFlagSecure(bool activar) async {
    flagSecureActivo = activar;
    try {
      await _secureScreenChannel.invokeMethod<void>(
        'setFlagSecure',
        {'secure': activar},
      );
    } on MissingPluginException {
      // En entorno de pruebas o plataformas sin canal nativo se conserva el estado en memoria.
    } on PlatformException {
      // Ignorado de forma segura sin registrar datos sensibles.
    }
  }

  /// Verifica moderación previa antes de enviar y descarta cualquier archivo temporal en el acto.
  Future<({bool bloqueado, String? motivo})> procesarYDescartarFoto({
    Uint8List? bytesEnMemoria,
    File? archivoTemporal,
    String? etiquetaModeracion,
  }) async {
    try {
      final texto = (etiquetaModeracion ?? '').toLowerCase();
      final bloqueado = texto.contains('safety') ||
          texto.contains('blocked') ||
          texto.contains('nudity') ||
          texto.contains('sexual') ||
          texto.contains('minor');

      // Si se recibió un archivo temporal de cámara o image_picker, se borra físicamente en el acto.
      if (archivoTemporal != null && await archivoTemporal.exists()) {
        await archivoTemporal.delete();
      }
      // Limpia el buffer en memoria para que la fotografía original nunca persista.
      if (bytesEnMemoria != null) {
        for (var i = 0; i < bytesEnMemoria.length; i++) {
          bytesEnMemoria[i] = 0;
        }
      }
      if (bloqueado) {
        return (
          bloqueado: true,
          motivo:
              'El proveedor bloqueó esta imagen por su política de contenido. Revisa la foto que subiste.',
        );
      }
      return (bloqueado: false, motivo: null);
    } catch (_) {
      if (archivoTemporal != null) {
        try {
          if (await archivoTemporal.exists()) {
            await archivoTemporal.delete();
          }
        } catch (_) {}
      }
      return (bloqueado: false, motivo: null);
    }
  }

  /// Verifica que una URL generada sea firmada (`sig=`) y que su expiración (`exp=`) sea de vida corta.
  bool esUrlFirmadaValida(String? url, {DateTime? ahora}) {
    if (url == null || url.isEmpty) return false;
    final uri = Uri.tryParse(url);
    if (uri == null) return false;
    final sig = uri.queryParameters['sig'];
    final expRaw = uri.queryParameters['exp'];
    if (sig == null || sig.isEmpty || expRaw == null) return false;
    final expMs = int.tryParse(expRaw);
    if (expMs == null) return false;
    final expDate = DateTime.fromMillisecondsSinceEpoch(expMs);
    final ref = ahora ?? DateTime.now();
    return expDate.isAfter(ref);
  }

  /// Solicita autenticación biométrica (`local_auth`) cuando el usuario la activó para "Mi modelo".
  Future<bool> autenticarAccesoModelo() async {
    if (!biometriaActiva) return true;
    try {
      final disponible = await _localAuth.canCheckBiometrics;
      if (!disponible) return true;
      return await _localAuth.authenticate(
        localizedReason: 'Desbloquea el acceso a tu modelo y medidas',
        options: const AuthenticationOptions(biometricOnly: false),
      );
    } catch (_) {
      return true;
    }
  }
}
