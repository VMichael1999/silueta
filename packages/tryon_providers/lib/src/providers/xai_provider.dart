import 'dart:convert';

import 'package:dio/dio.dart';

import '../models.dart';
import '../provider.dart';

/// xAI. Manda las referencias como objetos `{url}` con data URI, y acepta
/// **cinco como máximo**: si llegan más, se envían las cinco primeras y se
/// avisa, en lugar de fallar o recortar en silencio.
class XaiProvider extends TryOnProvider {
  XaiProvider({super.dio});

  static const maxRefs = 5;

  @override
  String get id => 'xai';
  @override
  String get label => 'xAI';
  @override
  String get defaultBase => 'https://api.x.ai/v1';
  @override
  List<String> get models => const ['grok-imagine-image-2.0'];

  @override
  Future<TryOnResult> generate(TryOnJob job, {CancelToken? cancelToken}) async {
    final s = job.settings;
    final usadas = job.images.take(maxRefs).toList();
    final urls = [
      for (final i in usadas) 'data:${i.mimeType};base64,${base64Encode(i.bytes)}',
    ];

    final body = <String, dynamic>{
      'model': job.resolvedModel,
      'prompt': job.prompt,
      'n': 1,
      'response_format': 'b64_json',
      if (job.ratio != Ratio.auto) 'aspect_ratio': job.ratio.value,
      if (urls.length == 1) 'image': {'url': urls.first},
      if (urls.length > 1)
        'images': [for (final u in urls) <String, dynamic>{'url': u}],
    };

    final path = urls.isEmpty ? '/images/generations' : '/images/edits';
    final r = route(s, path);
    try {
      final res = await dio.post<Map<String, dynamic>>(
        r.url,
        data: body,
        options: Options(headers: {...r.headers, 'content-type': 'application/json'}),
        cancelToken: cancelToken,
      );
      return resultFromOpenAiShape(
        res.data!,
        job,
        warning: job.images.length > maxRefs
            ? 'xAI acepta $maxRefs imágenes de referencia; se enviaron las $maxRefs primeras.'
            : null,
        cancelToken: cancelToken,
      );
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
