import 'package:equatable/equatable.dart';

/// Quita la clave de cualquier texto antes de mostrarlo o registrarlo.
///
/// Los proveedores devuelven la clave dentro del mensaje de error con más
/// frecuencia de la que uno creería, y ese mensaje termina en un log, en un
/// reporte de fallos o en una captura que el usuario manda por soporte.
String redactKey(String text, String key) =>
    key.isEmpty ? text : text.replaceAll(key, '***');

/// Categorías que reporta la moderación de los proveedores.
enum SafetyCategory {
  menores,
  sexual,
  violencia,
  autolesion,
  odio,
  acoso,
  peligroso,
  datosPersonales,
  derechosDeAutor,
  otra,
}

/// Dónde se detectó el problema.
enum SafetyWhere { entrada, salida, indeterminado }

sealed class TryOnFailure extends Equatable implements Exception {
  const TryOnFailure(this.message);
  final String message;

  @override
  List<Object?> get props => [message];

  @override
  String toString() => '$runtimeType: $message';
}

/// La moderación del proveedor bloqueó la petición o el resultado.
///
/// Va separada del resto a propósito: no es un fallo técnico y **no se
/// reintenta**. Reintentar un bloqueo de moderación solo gasta cuota y, si lo
/// haces en bucle, el proveedor te marca la cuenta.
class SafetyBlocked extends TryOnFailure {
  const SafetyBlocked({
    required String message,
    this.categories = const [],
    this.where = SafetyWhere.indeterminado,
    this.requestId,
    this.raw,
  }) : super(message);

  final List<SafetyCategory> categories;
  final SafetyWhere where;
  final String? requestId;

  /// El texto original del proveedor, ya censurado. Útil para soporte.
  final String? raw;

  @override
  List<Object?> get props => [message, categories, where, requestId];
}

/// Clave ausente, inválida o sin permisos sobre el modelo.
class AuthFailure extends TryOnFailure {
  const AuthFailure(super.message);
}

/// Límite de peticiones o de cuota.
class RateLimited extends TryOnFailure {
  const RateLimited(super.message, {this.retryAfter});
  final Duration? retryAfter;

  @override
  List<Object?> get props => [message, retryAfter];
}

/// El proveedor no acepta un parámetro que se le mandó.
class UnsupportedParameter extends TryOnFailure {
  const UnsupportedParameter(super.message, {required this.parameter});
  final String parameter;

  @override
  List<Object?> get props => [message, parameter];
}

/// Respondió bien pero sin imagen, o con algo que no se puede decodificar.
class NoImageReturned extends TryOnFailure {
  const NoImageReturned(super.message, {this.providerReply});

  /// Lo que dijo el modelo en texto, cuando dijo algo.
  final String? providerReply;

  @override
  List<Object?> get props => [message, providerReply];
}

/// Red, DNS, TLS, el reenviador caído.
class NetworkFailure extends TryOnFailure {
  const NetworkFailure(super.message);
}

/// Cualquier otro error con su código HTTP.
class ServerFailure extends TryOnFailure {
  const ServerFailure(super.message, {required this.status});
  final int status;

  @override
  List<Object?> get props => [message, status];
}

/// El usuario canceló.
class Cancelled extends TryOnFailure {
  const Cancelled() : super('Cancelado');
}

// ---------------------------------------------------------------------------
// Detección de bloqueos de moderación
// ---------------------------------------------------------------------------

final _safetyReason = RegExp(
  r'safety system|safety_violations|moderation_blocked|content_policy_violation'
  r'|content policy|SensitiveContent|sensitive content|PROHIBITED_CONTENT'
  r'|IMAGE_SAFETY|\bSAFETY\b|BLOCKLIST|SPII|blocked by',
  caseSensitive: false,
);

final _categoryPatterns = <RegExp, SafetyCategory>{
  RegExp(r'minor|child|CSAM', caseSensitive: false): SafetyCategory.menores,
  RegExp(r'sexual|SEXUALLY_EXPLICIT|nudity|porn', caseSensitive: false):
      SafetyCategory.sexual,
  RegExp(r'violen|gore', caseSensitive: false): SafetyCategory.violencia,
  RegExp(r'self-?harm', caseSensitive: false): SafetyCategory.autolesion,
  RegExp(r'hate|HATE_SPEECH', caseSensitive: false): SafetyCategory.odio,
  RegExp(r'harass', caseSensitive: false): SafetyCategory.acoso,
  RegExp(r'illicit|DANGEROUS', caseSensitive: false): SafetyCategory.peligroso,
  RegExp(r'SPII|personal', caseSensitive: false): SafetyCategory.datosPersonales,
  RegExp(r'copyright|RECITATION|trademark', caseSensitive: false):
      SafetyCategory.derechosDeAutor,
};

final _requestId = RegExp(r'req_[A-Za-z0-9]+');

/// Devuelve un [SafetyBlocked] si el texto del proveedor corresponde a un
/// bloqueo de moderación, y `null` si es otra cosa.
SafetyBlocked? detectSafetyBlock({
  required String message,
  required String apiKey,
  String? extra,
  String? requestId,
}) {
  final text = '$message ${extra ?? ''}';
  if (!_safetyReason.hasMatch(text)) return null;

  final cats = <SafetyCategory>[
    for (final e in _categoryPatterns.entries)
      if (e.key.hasMatch(text)) e.value,
  ];

  final where = RegExp(r'InputImage|input image', caseSensitive: false)
          .hasMatch(text)
      ? SafetyWhere.entrada
      : RegExp(r'OutputImage|output', caseSensitive: false).hasMatch(text)
          ? SafetyWhere.salida
          : SafetyWhere.indeterminado;

  final rid = requestId ?? _requestId.firstMatch(text)?.group(0);

  return SafetyBlocked(
    message: redactKey(
      message.trim().isEmpty ? 'La moderación del proveedor lo bloqueó' : message.trim(),
      apiKey,
    ),
    categories: cats.isEmpty ? const [SafetyCategory.otra] : cats,
    where: where,
    requestId: rid == null ? null : redactKey(rid, apiKey),
    raw: redactKey(text.trim(), apiKey).characters(600),
  );
}

extension on String {
  String characters(int max) => length <= max ? this : '${substring(0, max)}…';
}

/// Texto para el usuario, sin jerga del proveedor.
String explicarBloqueo(SafetyBlocked b) {
  final nombres = <SafetyCategory, String>{
    SafetyCategory.menores: 'personas menores de edad',
    SafetyCategory.sexual: 'contenido sexual o muy revelador',
    SafetyCategory.violencia: 'violencia',
    SafetyCategory.autolesion: 'autolesiones',
    SafetyCategory.odio: 'discurso de odio',
    SafetyCategory.acoso: 'acoso',
    SafetyCategory.peligroso: 'contenido peligroso o ilegal',
    SafetyCategory.datosPersonales: 'datos personales',
    SafetyCategory.derechosDeAutor: 'contenido con derechos de autor',
    SafetyCategory.otra: 'su política de contenido',
  };
  final cats = b.categories.map((c) => nombres[c]!).join(', ');
  final donde = switch (b.where) {
    SafetyWhere.entrada => ' Revisa la foto que subiste.',
    SafetyWhere.salida => ' Fue el resultado, no tu foto.',
    SafetyWhere.indeterminado => '',
  };
  return 'El proveedor bloqueó esta imagen por $cats.$donde';
}
