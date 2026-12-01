import 'dart:convert';

import 'package:dio/dio.dart';

import '../failures.dart';
import '../models.dart';
import '../provider.dart';

/// OpenAI y cualquier relay que hable su protocolo.
///
/// Dos caminos: multipart contra `/images/edits` cuando hay imágenes de
/// referencia, y JSON contra `/images/generations` cuando no. El nombre del
/// campo de imagen varía entre servidores y no hay manera de saberlo de
/// antemano, así que si el servidor lo rechaza se reintenta **una vez** con
/// el otro nombre. Solo ante un 400 que mencione la imagen: cualquier otro
/// error se reporta tal cual, sin cambiar de protocolo ni tirar las
/// referencias en silencio.
class OpenAiProvider extends TryOnProvider {
  OpenAiProvider({super.dio});

  @override
  String get id => 'openai';
  @override
  String get label => 'OpenAI';
  @override
  String get defaultBase => 'https://api.openai.com/v1';
  @override
  List<String> get models =>
      const ['gpt-image-1', 'gpt-image-1-mini', 'gpt-image-2', 'dall-e-2'];

  static const _sizes = {
    Ratio.square: '1024x1024',
    Ratio.portrait23: '1024x1536',
    Ratio.landscape32: '1536x1024',
    Ratio.portrait916: '1024x1536',
    Ratio.landscape169: '1536x1024',
  };

  String _size(TryOnJob job) =>
      _sizes[job.ratio] ??
      (job.resolvedModel.startsWith('gpt-image') ? 'auto' : '1024x1024');

  @override
  Future<TryOnResult> generate(TryOnJob job, {CancelToken? cancelToken}) async {
    final s = job.settings;
    final size = _size(job);

    if (s.protocol == WireProtocol.json || job.images.isEmpty) {
      return _generations(job, size, cancelToken: cancelToken);
    }

    try {
      return await _edits(job, size, s.imageField, cancelToken: cancelToken);
    } catch (e) {
      if (!_esCampoDeImagen(e)) rethrow;
      final otro = s.imageField == 'image[]' ? 'image' : 'image[]';
      final r = await _edits(job, size, otro, cancelToken: cancelToken);
      return TryOnResult(
        bytes: r.bytes,
        mimeType: r.mimeType,
        warning: 'Se reintentó con el campo de imagen «$otro» y funcionó. '
            'Guárdalo en los ajustes para no repetir el intento.',
        sentPrompt: r.sentPrompt,
      );
    }
  }

  /// Solo el caso conocido de «el nombre del campo no es el que espero».
  /// Un bloqueo de moderación nunca entra acá: reintentarlo gasta cuota.
  bool _esCampoDeImagen(Object e) {
    if (e is SafetyBlocked || e is Cancelled || e is AuthFailure) return false;
    if (e is! ServerFailure || e.status != 400) return false;
    final m = e.message.toLowerCase();
    if (RegExp(r'safety|moderation|reject').hasMatch(m)) return false;
    return m.contains('image');
  }

  Future<TryOnResult> _generations(TryOnJob job, String size,
      {CancelToken? cancelToken}) async {
    final s = job.settings;
    final r = route(s, '/images/generations');
    final body = <String, dynamic>{
      'model': job.resolvedModel,
      'prompt': job.prompt,
      'n': 1,
      'size': size,
      if (job.images.isNotEmpty)
        'image': [
          for (final i in job.images) 'data:${i.mimeType};base64,${_b64(i)}',
        ],
    };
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

  Future<TryOnResult> _edits(TryOnJob job, String size, String field,
      {CancelToken? cancelToken}) async {
    final s = job.settings;
    final unaSola = job.resolvedModel == 'dall-e-2';
    final imgs = unaSola ? job.images.take(1).toList() : job.images;

    final form = FormData();
    form.fields
      ..add(MapEntry('model', job.resolvedModel))
      ..add(MapEntry('prompt', job.prompt))
      ..add(const MapEntry('n', '1'))
      ..add(MapEntry('size', unaSola && size == 'auto' ? '1024x1024' : size));
    for (var i = 0; i < imgs.length; i++) {
      form.files.add(MapEntry(
        field,
        MultipartFile.fromBytes(imgs[i].bytes, filename: 'ref-${i + 1}.jpg'),
      ));
    }

    final r = route(s, '/images/edits');
    try {
      final res = await dio.post<Map<String, dynamic>>(
        r.url,
        data: form,
        options: Options(headers: r.headers),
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
      final res = await dio.get<Map<String, dynamic>>(
        r.url,
        options: Options(headers: r.headers),
        cancelToken: cancelToken,
      );
      final data = res.data?['data'];
      final ids = data is List
          ? data.whereType<Map<dynamic, dynamic>>().map((m) => '${m['id']}').toList()
          : const <String>[];
      if (ids.isEmpty) return 'Conectado. El servidor no lista modelos.';
      return ids.contains(probe.resolvedModel)
          ? 'Conectado. ${probe.resolvedModel} está disponible.'
          : 'Conectado, pero ${probe.resolvedModel} no aparece en la lista. '
              'Los relays a veces no la publican; puedes probar igual.';
    } catch (e) {
      raise(e, s);
    }
  }

  static String _b64(RefImage i) => base64Encode(i.bytes);
}
