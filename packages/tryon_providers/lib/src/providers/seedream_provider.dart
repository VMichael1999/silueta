import 'dart:convert';

import 'package:dio/dio.dart';

import '../failures.dart';
import '../models.dart';
import '../provider.dart';

/// Doubao Seedream. Usa `/images/generations` con `b64_json`, y la familia 4
/// necesita `sequential_image_generation: disabled` o devuelve una serie.
///
/// Cuando rechaza las imágenes de referencia, reintenta **solo con el texto** y
/// avisa: es mejor entregar algo aproximado con la advertencia puesta que
/// fallar del todo, pero el usuario tiene que enterarse de que su foto no entró.
class SeedreamProvider extends TryOnProvider {
  SeedreamProvider({super.dio});

  @override
  String get id => 'seedream';
  @override
  String get label => 'Doubao Seedream';
  @override
  String get defaultBase => 'https://ark.cn-beijing.volces.com/api/v3';
  @override
  List<String> get models => const [
        'doubao-seedream-5-5-261028',
        'doubao-seedream-5-0-flash-260915',
        'doubao-seedream-4-5-251128',
        'doubao-seedream-4-0-250828',
      ];

  static const _sizes = {
    Ratio.auto: '2048x2048',
    Ratio.square: '2048x2048',
    Ratio.portrait23: '1664x2496',
    Ratio.landscape32: '2496x1664',
    Ratio.portrait916: '1440x2560',
    Ratio.landscape169: '2560x1440',
  };

  static const _avisoSoloTexto =
      'El proveedor no aceptó las imágenes de referencia, así que se generó '
      'solo desde el texto. El resultado no parte de tu foto.';

  @override
  Future<TryOnResult> generate(TryOnJob job, {CancelToken? cancelToken}) async {
    try {
      return await _pedir(job, job.images, cancelToken: cancelToken);
    } catch (e) {
      if (job.images.isEmpty || !_rechazoDeImagen(e)) rethrow;
      final r = await _pedir(job, const [], cancelToken: cancelToken);
      return TryOnResult(
        bytes: r.bytes,
        mimeType: r.mimeType,
        warning: _avisoSoloTexto,
        sentPrompt: r.sentPrompt,
      );
    }
  }

  bool _rechazoDeImagen(Object e) {
    if (e is SafetyBlocked || e is Cancelled || e is AuthFailure) return false;
    if (e is! ServerFailure || e.status != 400) return false;
    return RegExp(r'image|参考', caseSensitive: false).hasMatch(e.message);
  }

  Future<TryOnResult> _pedir(TryOnJob job, List<RefImage> images,
      {CancelToken? cancelToken}) async {
    final s = job.settings;
    final body = <String, dynamic>{
      'model': job.resolvedModel,
      'prompt': job.prompt,
      'n': 1,
      'size': _sizes[job.ratio] ?? _sizes[Ratio.auto],
      'response_format': 'b64_json',
      'watermark': false,
      if (RegExp(r'seedream-4').hasMatch(job.resolvedModel))
        'sequential_image_generation': 'disabled',
      if (images.isNotEmpty)
        'image': [
          for (final i in images) 'data:${i.mimeType};base64,${base64Encode(i.bytes)}',
        ],
    };
    final r = route(s, '/images/generations');
    try {
      final res = await dio.post<Map<String, dynamic>>(
        r.url,
        data: body,
        options: Options(headers: {...r.headers, 'content-type': 'application/json'}),
        cancelToken: cancelToken,
      );
      return resultFromOpenAiShape(res.data!, job, cancelToken: cancelToken);
    } catch (e) {
      raise(e, s);
    }
  }

  @override
  Future<String> testConnection(TryOnJob probe, {CancelToken? cancelToken}) async {
    final s = probe.settings;
    final r = route(s, '/models');
    try {
      await dio.get<Map<String, dynamic>>(r.url,
          options: Options(headers: r.headers), cancelToken: cancelToken);
      return 'Conectado.';
    } catch (e) {
      raise(e, s);
    }
  }
}
