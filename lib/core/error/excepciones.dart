/// Censura cualquier patrón de clave de API en textos de infraestructura.
String censurarClaveTexto(String input, [String claveExplicita = '']) {
  var result = claveExplicita.isEmpty
      ? input
      : input.replaceAll(claveExplicita, '***');
  result = result.replaceAllMapped(
    RegExp(
      r'(sk-[A-Za-z0-9_\-]{4,}|AIza[0-9A-Za-z_\-]{8,}|xai-[A-Za-z0-9_\-]{4,})',
    ),
    (_) => '***',
  );
  return result;
}

/// Excepciones de infraestructura y dominio en Silueta.
class ServerException implements Exception {
  const ServerException([this.mensaje = 'No pudimos generar la prueba']);
  final String mensaje;

  @override
  String toString() => 'ServerException: ${censurarClaveTexto(mensaje)}';
}

class AuthException implements Exception {
  const AuthException([this.mensaje = 'No pudimos generar la prueba']);
  final String mensaje;

  @override
  String toString() => 'AuthException: ${censurarClaveTexto(mensaje)}';
}

class CacheException implements Exception {
  const CacheException([
    this.mensaje = 'Error al acceder al almacenamiento local',
  ]);
  final String mensaje;
}

class AgeGateException implements Exception {
  const AgeGateException([
    this.mensaje = 'La creación de modelo está reservada a mayores de 18 años.',
  ]);
  final String mensaje;
}

class ConsentRequiredException implements Exception {
  const ConsentRequiredException([
    this.mensaje =
        'Debes otorgar consentimiento explícito para procesar tu fotografía.',
  ]);
  final String mensaje;
}
