import 'package:dio/dio.dart';
import 'package:silueta/core/network/interceptores/redaccion_interceptor.dart';

/// Cliente HTTP centralizado hacia el relay backend de Silueta.
/// Las llaves de API nunca viajan ni existen en el binario móvil: el backend las inyecta.
class DioCliente {
  DioCliente({Dio? dio})
      : dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: const String.fromEnvironment(
                  'SILUETA_API_BASE_URL',
                  defaultValue: 'https://relay.silueta.store/v1',
                ),
                connectTimeout: const Duration(seconds: 12),
                receiveTimeout: const Duration(seconds: 25),
                headers: const {
                  'Accept': 'application/json',
                  'Content-Type': 'application/json',
                },
              ),
            ) {
    this.dio.interceptors.add(RedaccionInterceptor());
  }

  final Dio dio;
}
