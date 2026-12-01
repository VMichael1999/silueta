import 'package:equatable/equatable.dart';

/// Jerarquía de fallos del dominio (`Either<Failure, T>`) con mensajes en español para el usuario.
abstract class Failure extends Equatable {
  const Failure(this.mensaje);
  final String mensaje;

  @override
  List<Object?> get props => [mensaje];
}

/// Bloqueo de moderación/seguridad del proveedor: lleva el texto de `explicarBloqueo(e)`
/// sin jerga técnica y nunca se reintenta en bucle.
class SafetyBlockedFailure extends Failure {
  const SafetyBlockedFailure([
    super.mensaje =
        'El proveedor bloqueó esta imagen por su política de contenido. Revisa la foto que subiste.',
  ]);
}

/// Límite de cuota/tráfico alcanzado (`RateLimited`).
class RateLimitedFailure extends Failure {
  const RateLimitedFailure([
    super.mensaje = 'Hay mucha gente probándose ropa ahora mismo',
    this.reintentarEnSegundos = 15,
  ]);

  final int reintentarEnSegundos;

  @override
  List<Object?> get props => [mensaje, reintentarEnSegundos];
}

/// Fallo de autenticación contra el relay (`AuthFailure`).
class DominioAuthFailure extends Failure {
  const DominioAuthFailure([super.mensaje = 'No pudimos generar la prueba']);
}

/// Fallo del servidor / relay o generación (`ServerFailure` / `TryOnFailure`).
class DominioServerFailure extends Failure {
  const DominioServerFailure([super.mensaje = 'No pudimos generar la prueba']);
}

/// Sin conexión (`NetworkFailure`): se muestra la figura dibujada y se avisa que el resultado real llega cuando haya red.
class OfflineFailure extends Failure {
  const OfflineFailure([
    super.mensaje =
        'Sin conexión. Mostramos tu figura dibujada; el resultado real llega cuando haya red.',
  ]);
}

/// Cancelado por el usuario (`Cancelled` / `CancelToken`).
class CancelledFailure extends Failure {
  const CancelledFailure([super.mensaje = 'Generación cancelada']);
}

/// Fallo de almacenamiento o caché local.
class CacheFailure extends Failure {
  const CacheFailure([super.mensaje = 'No se pudo leer el caché local']);
}

/// Fallo de validación (ej. menor de 18 años, sin consentimiento, producto no encontrado).
class ValidationFailure extends Failure {
  const ValidationFailure(super.mensaje);
}
