import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import 'failures.dart';
import 'models.dart';

/// Contrato único: cada proveedor traduce un [TryOnJob] a su propio protocolo
/// y devuelve una imagen o lanza un [TryOnFailure].
abstract class TryOnProvider {
  TryOnProvider({Dio? dio}) : dio = dio ?? Dio();

  final Dio dio;

  /// Identificador estable, el mismo que en el registro.
  String get id;

  /// Nombre para mostrar.
  String get label;

  /// Base oficial. Los relays propios la traen en [ProviderSettings.baseUrl].
  String get defaultBase;

  /// Modelos conocidos. La lista no es cerrada: un relay puede servir otros.
  List<String> get models;

  /// Genera la imagen. Lanza [TryOnFailure], nunca [DioException] crudo.
  Future<TryOnResult> generate(TryOnJob job, {CancelToken? cancelToken});

  /// Comprueba que la clave sirve y que el modelo está disponible.
  Future<String> testConnection(TryOnJob probe, {CancelToken? cancelToken});

  // -------------------------------------------------------------------------
  // Utilidades compartidas
  // -------------------------------------------------------------------------

  String baseOf(ProviderSettings s) {
    final b = (s.baseUrl?.trim().isNotEmpty ?? false) ? s.baseUrl!.trim() : defaultBase;
    return b.endsWith('/') ? b.substring(0, b.length - 1) : b;
  }

  /// Cabeceras de autenticación. Gemini usa una propia.
  Map<String, String> authHeaders(ProviderSettings s) =>
      {'authorization': 'Bearer ${s.apiKey}'};

  /// Arma la URL final. Con [ProviderSettings.proxyUrl] la petición se manda al
  /// reenviador con el destino en `x-target-url`, que es el patrón del
  /// proyecto original y lo que permite no exponer la clave en el cliente.
  ({String url, Map<String, String> headers}) route(
    ProviderSettings s,
    String path, {
    bool isImageDownload = false,
  }) {
    final target = '${baseOf(s)}$path';
    final headers = <String, String>{...authHeaders(s)};
    if (s.proxyUrl == null) return (url: target, headers: headers);
    headers['x-target-url'] = target;
    if (id == 'custom') headers['x-proxy-custom'] = '1';
    if (isImageDownload) headers['x-proxy-kind'] = 'image';
    return (url: s.proxyUrl!, headers: headers);
  }

  /// Convierte lo que devolvió Dio en un [TryOnFailure] con sentido, siempre
  /// con la clave censurada.
  Never raise(Object error, ProviderSettings s) {
    final key = s.apiKey;

    if (error is TryOnFailure) throw error;

    if (error is DioException) {
      if (error.type == DioExceptionType.cancel) throw const Cancelled();
      if (error.type == DioExceptionType.connectionError ||
          error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.sendTimeout ||
          error.type == DioExceptionType.receiveTimeout) {
        throw NetworkFailure(redactKey(
          'No se pudo conectar con el proveedor. Revisa la red.',
          key,
        ));
      }

      final status = error.response?.statusCode ?? 0;
      final data = error.response?.data;
      final raw = _stringify(data);
      final message = _extractMessage(data) ?? raw;
      final requestId = error.response?.headers.value('x-request-id');

      final blocked = detectSafetyBlock(
        message: message,
        apiKey: key,
        extra: raw,
        requestId: requestId,
      );
      if (blocked != null) throw blocked;

      final clean = redactKey(message, key);

      if (RegExp(
        r'API_KEY_INVALID|API key not valid|invalid api key|Incorrect API key'
        r'|AuthenticationError|InvalidApiKey|Unauthorized',
        caseSensitive: false,
      ).hasMatch('$message $raw') || status == 401 || status == 403) {
        throw AuthFailure(
          'La clave no es válida o no tiene permiso sobre este modelo.',
        );
      }

      if (status == 429) {
        final ra = error.response?.headers.value('retry-after');
        throw RateLimited(
          'Demasiadas peticiones. Espera un momento y vuelve a intentar.',
          retryAfter: ra == null ? null : Duration(seconds: int.tryParse(ra) ?? 0),
        );
      }

      final unsupported =
          RegExp(r'Argument not supported:\s*(\w+)', caseSensitive: false)
              .firstMatch('$message $raw');
      if (unsupported != null) {
        throw UnsupportedParameter(
          'Este proveedor no acepta el parámetro ${unsupported.group(1)}. '
          'Revisa el protocolo configurado.',
          parameter: unsupported.group(1)!,
        );
      }

      throw ServerFailure(
        clean.trim().isEmpty ? 'La petición falló (HTTP $status).' : clean,
        status: status,
      );
    }

    throw ServerFailure(redactKey(error.toString(), key), status: 0);
  }

  static String _stringify(Object? data) {
    if (data == null) return '';
    if (data is String) return data;
    try {
      return jsonEncode(data);
    } catch (_) {
      return data.toString();
    }
  }

  static String? _extractMessage(Object? data) {
    if (data is Map) {
      final err = data['error'];
      if (err is Map && err['message'] is String) return err['message'] as String;
      if (err is String) return err;
      if (data['message'] is String) return data['message'] as String;
    }
    return null;
  }

  /// Decodifica base64 tolerando el prefijo `data:`.
  static Uint8List decodeB64(String value) {
    final comma = value.indexOf(',');
    final body = value.startsWith('data:') && comma > 0
        ? value.substring(comma + 1)
        : value;
    return base64Decode(body.replaceAll(RegExp(r'\s'), ''));
  }

  /// Descarga la imagen de resultado cuando el proveedor devuelve una URL.
  ///
  /// Pasa por el reenviador con `x-proxy-kind: image`, que en el proyecto
  /// original es lo que limita la descarga a los CDN de resultados conocidos.
  Future<({Uint8List bytes, String mimeType})> fetchResult(
    String url,
    ProviderSettings s, {
    CancelToken? cancelToken,
  }) async {
    try {
      final r = s.proxyUrl == null
          ? await dio.get<List<int>>(url,
              options: Options(responseType: ResponseType.bytes),
              cancelToken: cancelToken)
          : await dio.get<List<int>>(
              s.proxyUrl!,
              options: Options(
                responseType: ResponseType.bytes,
                headers: {'x-target-url': url, 'x-proxy-kind': 'image'},
              ),
              cancelToken: cancelToken,
            );
      final type = r.headers.value('content-type') ?? 'image/png';
      if (!type.startsWith('image/')) {
        throw const NoImageReturned('La descarga del resultado no es una imagen.');
      }
      return (bytes: Uint8List.fromList(r.data!), mimeType: type);
    } catch (e) {
      raise(e, s);
    }
  }

  /// Saca los bytes del primer resultado de una respuesta estilo OpenAI,
  /// venga como `b64_json` o como `url`.
  Future<TryOnResult> resultFromOpenAiShape(
    Map<String, dynamic> body,
    TryOnJob job, {
    String? warning,
    CancelToken? cancelToken,
  }) async {
    final list = body['data'];
    if (list is List && list.isNotEmpty) {
      final first = list.first;
      if (first is Map) {
        final b64 = first['b64_json'];
        if (b64 is String && b64.isNotEmpty) {
          return TryOnResult(
            bytes: decodeB64(b64),
            mimeType: 'image/png',
            warning: warning,
            sentPrompt: job.prompt,
          );
        }
        final url = first['url'];
        if (url is String && url.isNotEmpty) {
          final got = await fetchResult(url, job.settings, cancelToken: cancelToken);
          return TryOnResult(
            bytes: got.bytes,
            mimeType: got.mimeType,
            warning: warning,
            sentPrompt: job.prompt,
          );
        }
      }
    }
    throw NoImageReturned(
      'El proveedor respondió sin imagen.',
      providerReply: redactKey(_stringify(body), job.settings.apiKey),
    );
  }
}
