import 'package:test/test.dart';
import 'package:tryon_providers/tryon_providers.dart';

void main() {
  group('redactKey', () {
    test('quita la clave del texto', () {
      expect(redactKey('fallo con sk-abc123 en la cabecera', 'sk-abc123'),
          'fallo con *** en la cabecera');
    });
    test('la quita todas las veces que aparezca', () {
      expect(redactKey('sk-1 y sk-1', 'sk-1'), '*** y ***');
    });
    test('con clave vacía devuelve el texto tal cual', () {
      expect(redactKey('hola', ''), 'hola');
    });
  });

  group('detectSafetyBlock', () {
    test('devuelve null si no es un bloqueo de moderación', () {
      expect(
        detectSafetyBlock(message: 'invalid size parameter', apiKey: 'k'),
        isNull,
      );
    });

    test('reconoce el bloqueo y clasifica la categoría', () {
      final b = detectSafetyBlock(
        message: 'Your request was rejected by the safety system: sexual content',
        apiKey: 'k',
      );
      expect(b, isNotNull);
      expect(b!.categories, contains(SafetyCategory.sexual));
    });

    test('distingue si fue la entrada o la salida', () {
      final entrada = detectSafetyBlock(
        message: 'IMAGE_SAFETY blocked by InputImage filter',
        apiKey: 'k',
      );
      expect(entrada!.where, SafetyWhere.entrada);

      final salida = detectSafetyBlock(
        message: 'IMAGE_SAFETY blocked by OutputImage filter',
        apiKey: 'k',
      );
      expect(salida!.where, SafetyWhere.salida);
    });

    test('nunca deja la clave en el mensaje ni en el id', () {
      final b = detectSafetyBlock(
        message: 'content_policy_violation con clave sk-secreta req_ABC123',
        apiKey: 'sk-secreta',
      );
      expect(b!.message, isNot(contains('sk-secreta')));
      expect(b.raw, isNot(contains('sk-secreta')));
      expect(b.requestId, 'req_ABC123');
    });

    test('sin categoría reconocible marca otra, no lista vacía', () {
      final b = detectSafetyBlock(message: 'blocked by policy', apiKey: 'k');
      expect(b!.categories, [SafetyCategory.otra]);
    });
  });

  group('explicarBloqueo', () {
    test('devuelve texto para el usuario, sin jerga del proveedor', () {
      final b = detectSafetyBlock(
        message: 'safety system: nudity detected in InputImage',
        apiKey: 'k',
      )!;
      final t = explicarBloqueo(b);
      expect(t, contains('sexual'));
      expect(t, contains('Revisa la foto'));
      expect(t, isNot(contains('safety system')));
    });
  });
}
