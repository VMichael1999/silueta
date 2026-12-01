import 'openai_provider.dart';

/// Un relay propio compatible con OpenAI.
///
/// Hereda todo el comportamiento de [OpenAiProvider], incluido el reintento
/// con el otro nombre de campo, que es justo donde más fallan los relays.
/// La base y el modelo salen siempre de los ajustes; acá no hay nada oficial.
class CustomRelayProvider extends OpenAiProvider {
  CustomRelayProvider({super.dio});

  @override
  String get id => 'custom';
  @override
  String get label => 'Relay propio';
  @override
  String get defaultBase => '';
  @override
  List<String> get models => const [
        'gpt-image-1',
        'gpt-image-2',
        'grok-imagine-image-2.0',
        'gemini-2.5-flash-image',
        'flux-kontext-pro',
        'qwen-image-edit',
        'doubao-seedream-4-0-250828',
      ];
}
