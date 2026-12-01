# tryon_providers

Una sola interfaz para generar y editar imágenes con **OpenAI**, **Gemini**,
**Doubao Seedream**, **xAI** o un relay propio compatible con OpenAI.

Los cuatro hablan protocolos distintos y fallan de maneras distintas. Este
paquete los normaliza y, sobre todo, **resuelve los errores raros** que solo
aparecen en producción.

## Por qué existe

Cambiar de proveedor no es cambiar la URL. Gemini manda las imágenes como
`inline_data` dentro de `parts` y necesita que le pidas explícitamente poder
responder con imagen. OpenAI usa multipart en `/images/edits`, pero el nombre
del campo cambia entre servidores. Seedream necesita `sequential_image_generation`
o te devuelve una serie. xAI acepta cinco referencias y ni una más.

Y encima: cada uno reporta los bloqueos de moderación con un formato propio, y
varios **devuelven tu API key dentro del mensaje de error**.

## Lo que hace por ti

- **Censura la clave** en todo texto que sale del paquete. Es lo primero, porque
  ese mensaje acaba en un log, en Crashlytics o en una captura de soporte.
- **Separa el bloqueo de moderación del fallo técnico.** `SafetyBlocked` es su
  propio tipo, con las categorías detectadas y si fue por la entrada o por la
  salida. **No se reintenta**: reintentar un bloqueo solo gasta cuota y, en
  bucle, te marcan la cuenta.
- **Reintenta una sola vez con el otro nombre de campo** cuando el servidor
  rechaza `image[]` y espera `image`, y solo ante ese caso conocido.
- **Repliega a solo texto** si el proveedor rechaza las referencias, y **te
  avisa** en `TryOnResult.warning` en lugar de callárselo.
- **Recorta a cinco referencias** en xAI avisando, en vez de fallar.
- **Descarga el resultado** cuando el proveedor devuelve una URL en vez de
  base64.

## Uso

```dart
final registry = TryOnRegistry();

final settings = ProviderSettings(
  providerId: 'gemini',
  apiKey: claveDelBackend,          // nunca una clave embebida en el APK
  model: 'gemini-2.5-flash-image',
  proxyUrl: 'https://tu-backend/api/proxy',
);

final job = TryOnJob(
  settings: settings,
  prompt: 'La misma persona de la foto, con esta prenda puesta, ...',
  images: [
    RefImage(bytes: fotoPersona, mimeType: 'image/jpeg'),
    RefImage(bytes: fotoPrenda,  mimeType: 'image/png'),
  ],
  ratio: Ratio.portrait23,
);

try {
  final r = await registry.byId('gemini').generate(job, cancelToken: token);
  mostrar(r.bytes);
  if (r.warning != null) avisar(r.warning!);
} on SafetyBlocked catch (e) {
  mostrarAviso(explicarBloqueo(e));     // texto para el usuario, sin jerga
} on AuthFailure {
  irAConfiguracion();
} on RateLimited catch (e) {
  reintentarEn(e.retryAfter ?? const Duration(seconds: 30));
} on TryOnFailure catch (e) {
  mostrarError(e.message);              // ya viene sin la clave
}
```

## La clave no va en el cliente

`proxyUrl` existe por eso. Si pones la clave en el binario, se extrae en
minutos. Las dos formas válidas son:

1. **Tu backend guarda la clave**, mide el consumo por usuario y reenvía. El
   paquete apunta `proxyUrl` ahí y manda el destino en `x-target-url`.
2. **Cada usuario trae la suya.** Válido para una herramienta de nicho,
   inviable para una app de tienda.

El reenviador debería, como mínimo: aceptar solo peticiones de tu app, tener
lista blanca de hosts de destino, bloquear direcciones internas, limitar por
usuario y reenviar solo las cabeceras necesarias. El proxy de PoseWear
(`functions/api/proxy.js`) es un buen punto de partida.

## Estado

Escrito pero **sin compilar todavía**: se desarrolló en un entorno sin el SDK de
Dart. Antes de usarlo corre `dart analyze` y `dart test`; espera un par de
ajustes de tipos.

## Atribución

Reescritura en Dart de `image-providers.js` de
[衣姿 PoseWear](https://github.com/atuizz/posewear), MIT. Ver `ATTRIBUTION.md`.
Ninguna imagen de ese proyecto viene incluida: no están bajo la MIT.
