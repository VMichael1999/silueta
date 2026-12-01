import 'dart:convert';

import 'package:dio/dio.dart';

import '../failures.dart';
import '../models.dart';
import '../provider.dart';

/// Gemini. No usa el protocolo de OpenAI: las imágenes van como `inline_data`
/// dentro de `parts`, y hay que pedirle explícitamente que pueda responder con
/// imagen (`responseModalities`). Si no se lo pides, responde solo texto.
class GeminiProvider extends TryOnProvider {
  GeminiProvider({super.dio});

  @override
  String get id => 'gemini';
  @override
  String get label => 'Gemini';
  @override
  String get defaultBase => 'https://generativelanguage.googleapis.com/v1beta';
  @override
  List<String> get models => const [
        'gemini-2.5-flash-image',
        'gemini-3-pro-image-preview',
        'gemini-3.1-flash-image',
      ];

  /// Gemini autentica con su propia cabecera, no con Bearer.
  @override
  Map<String, String> authHeaders(ProviderSettings s) =>
      {'x-goog-api-key': s.apiKey};

  @override
  Future<TryOnResult> generate(TryOnJob job, {CancelToken? cancelToken}) async {
    final s = job.settings;
    final parts = <Map<String, dynamic>>[
      {'text': job.prompt},
      for (final i in job.images)
        {
          'inline_data': {
            'mime_type': i.mimeType,
            'data': base64Encode(i.bytes),
          }
        },
    ];

    final generationConfig = <String, dynamic>{
      'responseModalities': ['TEXT', 'IMAGE'],
      if (job.ratio != Ratio.auto)
        'imageConfig': {'aspectRatio': job.ratio.value},
    };

    final path = '/models/${Uri.encodeComponent(job.resolvedModel)}:generateContent';
    final r = route(s, path);

    Map<String, dynamic> data;
    try {
      final res = await dio.post<Map<String, dynamic>>(
        r.url,
        data: {
          'contents': [
            {'role': 'user', 'parts': parts}
          ],
          'generationConfig': generationConfig,
        },
        options: Options(headers: {...r.headers, 'content-type': 'application/json'}),
        cancelToken: cancelToken,
      );
      data = res.data ?? const {};
    } catch (e) {
      raise(e, s);
    }

    final candidates = (data['candidates'] as List?) ?? const [];
    final salida = <Map<dynamic, dynamic>>[
      for (final c in candidates.whereType<Map<dynamic, dynamic>>())
        ...((c['content'] as Map?)?['parts'] as List? ?? const [])
            .whereType<Map<dynamic, dynamic>>(),
    ];

    for (final p in salida) {
      final img = (p['inlineData'] ?? p['inline_data']) as Map?;
      final b64 = img?['data'];
      if (b64 is String && b64.isNotEmpty) {
        return TryOnResult(
          bytes: TryOnProvider.decodeB64(b64),
          mimeType: '${img!['mimeType'] ?? img['mime_type'] ?? 'image/png'}',
          sentPrompt: job.prompt,
        );
      }
    }

    // Sin imagen: puede ser moderación o puede ser que el modelo contestó texto.
    final primero = candidates.isEmpty ? null : candidates.first as Map?;
    final motivo = (data['promptFeedback'] as Map?)?['blockReason'] ??
        primero?['finishReason'];

    if (motivo != null) {
      final ratings = ((primero?['safetyRatings'] as List?) ?? const [])
          .whereType<Map<dynamic, dynamic>>()
          .where((x) =>
              x['blocked'] == true ||
              RegExp(r'HIGH|MEDIUM').hasMatch('${x['probability']}'))
          .map((x) => '${x['category']}')
          .join(' ');
      final detalle = [motivo, ratings, primero?['finishMessage']]
          .where((x) => x != null && '$x'.isNotEmpty)
          .join(' ');
      final blocked = detectSafetyBlock(
        message: detalle,
        apiKey: s.apiKey,
        requestId: '${data['responseId'] ?? ''}',
      );
      if (blocked != null) throw blocked;
    }

    final texto = redactKey(
      salida.map((p) => p['text']).whereType<String>().join(' ').trim(),
      s.apiKey,
    );
    throw NoImageReturned(
      'El modelo no devolvió imagen'
      '${motivo != null ? ' ($motivo, pudo ser su política de contenido)' : ''}.',
      providerReply: texto.isEmpty
          ? null
          : texto.substring(0, texto.length < 300 ? texto.length : 300),
    );
  }

  @override
  Future<String> testConnection(TryOnJob probe, {CancelToken? cancelToken}) async {
    final s = probe.settings;
    final r = route(s, '/models/${Uri.encodeComponent(probe.resolvedModel)}');
    try {
      final res = await dio.get<Map<String, dynamic>>(
        r.url,
        options: Options(headers: r.headers),
        cancelToken: cancelToken,
      );
      final n = res.data?['displayName'] ?? res.data?['name'] ?? probe.resolvedModel;
      return 'Conectado. El modelo $n está disponible.';
    } catch (e) {
      raise(e, s);
    }
  }
}
