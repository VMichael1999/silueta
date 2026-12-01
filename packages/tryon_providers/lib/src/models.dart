import 'dart:typed_data';

import 'package:equatable/equatable.dart';

/// Proporción pedida al modelo. `auto` deja decidir al proveedor.
enum Ratio {
  auto('auto'),
  square('1:1'),
  portrait23('2:3'),
  landscape32('3:2'),
  portrait916('9:16'),
  landscape169('16:9');

  const Ratio(this.value);
  final String value;
}

/// Protocolo de envío para los relays compatibles con OpenAI.
///
/// Algunos aceptan `multipart/form-data` en `/images/edits` y otros solo JSON
/// en `/images/generations`. No hay forma de saberlo sin probar, así que es
/// un ajuste del usuario, no una deducción.
enum WireProtocol { multipart, json }

/// Una imagen de referencia: la foto de la persona, la prenda, una pose.
class RefImage extends Equatable {
  const RefImage({
    required this.bytes,
    this.mimeType = 'image/jpeg',
    this.name = 'ref.jpg',
  });

  final Uint8List bytes;
  final String mimeType;
  final String name;

  @override
  List<Object?> get props => [bytes.length, mimeType, name];
}

/// Credenciales y preferencias de un proveedor.
///
/// La clave nunca se escribe en un log ni viaja en un mensaje de error: todo
/// texto que sale de este paquete pasa por [redactKey].
class ProviderSettings extends Equatable {
  const ProviderSettings({
    required this.providerId,
    required this.apiKey,
    this.baseUrl,
    this.model,
    this.protocol = WireProtocol.multipart,
    this.imageField = 'image[]',
    this.proxyUrl,
  });

  final String providerId;
  final String apiKey;

  /// Solo para relays propios. Los oficiales traen su base en el registro.
  final String? baseUrl;
  final String? model;

  /// Solo aplica a OpenAI y a los relays compatibles.
  final WireProtocol protocol;

  /// Nombre del campo de imagen en multipart. Unos esperan `image[]` y otros
  /// `image`; si el servidor rechaza uno, el proveedor reintenta con el otro.
  final String imageField;

  /// Si se define, las peticiones salen hacia este reenviador en lugar de ir
  /// directo al proveedor. Es como se evita exponer la clave desde el cliente.
  final String? proxyUrl;

  ProviderSettings copyWith({String? model, String? imageField}) =>
      ProviderSettings(
        providerId: providerId,
        apiKey: apiKey,
        baseUrl: baseUrl,
        model: model ?? this.model,
        protocol: protocol,
        imageField: imageField ?? this.imageField,
        proxyUrl: proxyUrl,
      );

  @override
  List<Object?> get props =>
      [providerId, baseUrl, model, protocol, imageField, proxyUrl];
}

/// Un encargo de generación.
class TryOnJob extends Equatable {
  const TryOnJob({
    required this.settings,
    required this.prompt,
    this.images = const [],
    this.ratio = Ratio.auto,
    this.model,
  });

  final ProviderSettings settings;
  final String prompt;
  final List<RefImage> images;
  final Ratio ratio;

  /// Pisa el modelo de [settings] para este encargo.
  final String? model;

  String get resolvedModel =>
      model ?? settings.model ?? '';

  @override
  List<Object?> get props => [settings, prompt, images, ratio, model];
}

/// El resultado. [warning] trae lo que hubo que ceder para obtenerlo: por
/// ejemplo que se enviaron solo las primeras cinco referencias, o que el
/// proveedor rechazó las imágenes y se generó solo desde el texto.
class TryOnResult extends Equatable {
  const TryOnResult({
    required this.bytes,
    required this.mimeType,
    this.warning,
    this.sentPrompt,
  });

  final Uint8List bytes;
  final String mimeType;
  final String? warning;

  /// Lo que realmente se envió, por si el proveedor lo transformó.
  final String? sentPrompt;

  @override
  List<Object?> get props => [bytes.length, mimeType, warning];
}
