import 'package:dio/dio.dart';
import 'package:silueta/core/error/excepciones.dart';

/// Interceptor de seguridad (Requisito 6 y 8):
/// - Nunca registra cuerpos de petición ni imágenes del cuerpo del usuario.
/// - Censura cualquier posible llave o token en mensajes de error.
class RedaccionInterceptor extends Interceptor {
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final safeMsg =
        err.message != null ? censurarClaveTexto(err.message!) : null;
    handler.next(
      err.copyWith(
        message: safeMsg,
      ),
    );
  }
}
