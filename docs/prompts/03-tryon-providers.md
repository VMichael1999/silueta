# Silueta — prompt para integrar `tryon_providers`

Va junto con el archivo `tryon_providers.zip`. Es el tercer insumo del proyecto Silueta,
además del prototipo HTML y del prompt de arquitectura Flutter.

---

## Qué es este paquete

`tryon_providers` es un paquete Dart **ya escrito** que resuelve la parte de red del probador
virtual: hablar con los modelos de IA que generan la imagen de la persona con la prenda
puesta.

Sin él, el botón "Pruébatelo" no genera nada. La figura dibujada del prototipo es el
marcador de posición; este paquete es lo que trae la imagen de verdad.

Está portado a Dart desde la capa de proveedores de **PoseWear**
(https://github.com/atuizz/posewear, MIT), con la atribución incluida en `ATTRIBUTION.md`.
Esa lógica ya está peleada contra producción: **no la reescribas**.

### Lo que hace y por qué importa

- **Un solo contrato para cinco proveedores.** `TryOnProvider` es la interfaz; detrás puede
  estar OpenAI, Gemini, Doubao Seedream, xAI o un relay propio compatible con OpenAI. Cambiar
  de proveedor es cambiar un `providerId`, no reescribir la capa de red. Importa porque el
  precio y la calidad de estos modelos se mueven cada pocos meses.
- **Cada proveedor habla distinto** y el paquete ya lo absorbe: Gemini manda la imagen como
  `inline_data` dentro de `parts` y hay que pedirle explícitamente que pueda responder con
  imagen; OpenAI usa multipart en `/images/edits` pero el nombre del campo cambia entre
  servidores; Seedream devuelve una serie si no se le pasa `sequential_image_generation`;
  xAI acepta cinco referencias y ni una más.
- **Censura la clave.** Varios proveedores devuelven la API key dentro del mensaje de error.
  `redactKey` la tapa en todo texto que sale del paquete, antes de que llegue a un log, a
  Crashlytics o a una captura de soporte.
- **Separa el bloqueo de moderación del fallo técnico.** `SafetyBlocked` es su propio tipo,
  con la categoría detectada y si fue por la entrada o por la salida.
- **Repliega avisando, no fallando**: recorta a cinco referencias en xAI, cae a solo texto si
  el proveedor rechaza las imágenes, reintenta **una vez** con el otro nombre de campo cuando
  el servidor rechaza `image[]` y espera `image`. Lo cedido viaja en `TryOnResult.warning`.

---

## Lo primero que tienes que hacer

El paquete se escribió sin un SDK de Dart a mano, así que **está sin compilar**. Antes de
integrarlo:

```bash
cd tryon_providers
dart pub get
dart analyze
dart test
```

Espera un par de ajustes de tipos. **Corrígelos** —son errores de compilación, no de
diseño— y no cambies el comportamiento: los nombres públicos, los tipos de error y las
reglas de reintento se quedan como están. Si algo te parece mal diseñado, dilo en el
informe, no lo cambies por tu cuenta.

---

## Cómo se engancha al proyecto

En el `pubspec.yaml` de la app:

```yaml
dependencies:
  tryon_providers:
    path: ../tryon_providers     # o la ruta donde lo descomprimas
```

Un solo import:

```dart
import 'package:tryon_providers/tryon_providers.dart';
```

### La superficie pública que vas a usar

```dart
// registro
final registry = TryOnRegistry();        // byId('openai' | 'gemini' | 'seedream' | 'xai' | 'custom')

// configuración
ProviderSettings({
  required String providerId,
  required String apiKey,                // viene del backend, NUNCA del binario
  String? baseUrl, String? model,
  WireProtocol protocol = WireProtocol.multipart,
  String imageField = 'image[]',
  String? proxyUrl,                      // si se define, todo sale por tu relay
});

// encargo
TryOnJob({
  required ProviderSettings settings,
  required String prompt,
  List<RefImage> images = const [],      // RefImage(bytes:, mimeType:, name:)
  Ratio ratio = Ratio.auto,              // portrait23 para cuerpo entero
  String? model,
});

// llamada
Future<TryOnResult> generate(TryOnJob job, {CancelToken? cancelToken});
Future<String> testConnection(TryOnJob probe, {CancelToken? cancelToken});

// resultado
TryOnResult(Uint8List bytes, String mimeType, String? warning, String? sentPrompt);

// errores: sealed class TryOnFailure
//   SafetyBlocked · AuthFailure · RateLimited · UnsupportedParameter
//   NoImageReturned · NetworkFailure · ServerFailure · Cancelled
// utilidades: redactKey(texto, clave) · detectSafetyBlock(...) · explicarBloqueo(bloqueo)
```

### Dónde va en la arquitectura

El paquete es **datasource**, no dominio. No lo importes desde la capa de presentación.

```
features/probador/
  data/datasources/probador_remote_datasource.dart   ← aquí, y solo aquí, vive el import
  data/repositories/probador_repository_impl.dart
  domain/repositories/probador_repository.dart       ← Either<Failure, ResultadoProbado>
  domain/usecases/probar_prenda.dart
  presentation/bloc/probar_prenda_bloc.dart
```

`ProbadorRepositoryImpl` depende de `TryOnProvider`, **nunca de un proveedor concreto**. El
registry y el `providerId` se resuelven en `get_it`, leyendo la configuración del backend.
Las excepciones `TryOnFailure` del paquete se traducen a los `Failure` del dominio en el
repositorio, no más arriba.

```dart
@LazySingleton(as: ProbadorRepository)
class ProbadorRepositoryImpl implements ProbadorRepository {
  ProbadorRepositoryImpl(this._remoto, this._cache);
  ...
  @override
  Future<Either<Failure, ResultadoProbado>> probar({...}) async {
    final enCache = await _cache.buscar(clave);
    if (enCache != null) return Right(enCache);
    try {
      final r = await _remoto.generar(job, cancelToken: token);
      final res = ResultadoProbado(...);
      await _cache.guardar(clave, res);
      return Right(res);
    } on SafetyBlocked catch (e) {
      return Left(ModeracionFailure(explicarBloqueo(e)));
    } on RateLimited {
      return Left(CuotaFailure());
    } on Cancelled {
      return Left(CanceladoFailure());
    } on TryOnFailure catch (e) {
      return Left(GeneracionFailure(e.message));   // ya viene censurada
    }
  }
}
```

---

## El armado del encargo

### El prompt que se le manda al modelo

Se construye en el datasource, en español o inglés según el proveedor, con esta forma:

> La misma persona de la fotografía de referencia, de cuerpo entero y de frente, vistiendo
> `<prenda>` en color `<color>`. Conserva el cuerpo, la postura, la proporción y el tono de
> piel de la persona sin alterarlos. Mantén el resto del atuendo: `<lo que ya lleva puesto>`.
> Fondo de estudio gris muy oscuro, luz suave de tres puntos, sin texto ni marcas de agua.

Lo que ya lleva puesto sale del `Look` actual, con la regla de ranuras del prototipo
(`bottom → entero → top → outer → pies`; un vestido quita arriba y abajo).

### Las referencias

1. La figura o la última foto derivada del modelo del usuario.
2. La imagen de la prenda en el color elegido.

`Ratio.portrait23`, porque es una figura de cuerpo entero.

### La cancelación

El `CancelToken` que recibe `generate` es el mismo que aborta el botón "Cancelar" de la
pantalla de generación. Al cancelar, el look queda **exactamente como estaba**.

---

## Reglas que no se negocian

1. **Ninguna llave en el binario.** Todas las llamadas salen por tu backend: se define
   `proxyUrl` y el relay inyecta la clave y aplica cuota por usuario. El
   `CustomRelayProvider` existe precisamente para eso. Si encuentras una clave en el
   repositorio o en un `.env` que se empaqueta, deténte y repórtalo.
2. **`SafetyBlocked` no se reintenta. Nunca.** Reintentar un bloqueo de moderación gasta
   cuota y, en bucle, marca la cuenta. Se le muestra al usuario el texto de
   `explicarBloqueo`, sin jerga del proveedor, y se le sugiere otra foto.
3. **No registres cuerpos de petición ni imágenes.** Nada del cuerpo del usuario va a un log
   ni a Crashlytics. `redactKey` ya tapa la clave; el resto es decisión tuya y la decisión
   es no registrarlo.
4. **La foto se procesa y se descarta.** No la guardes en disco, ni en la caché de
   `image_picker`, ni la subas a tu almacenamiento. Lo único que persiste es la figura
   derivada.
5. **Lo que se cachea es el resultado**, con clave
   `modeloId + prendaId + colorIndice + talla + hash(look)`, en drift, con caducidad de 30
   días o al rehacer el modelo. Si el usuario vuelve a probarse lo mismo, **no se vuelve a
   generar**: cada llamada cuesta dinero.
6. **`TryOnResult.warning` se muestra**, no se descarta. Si hubo que ceder algo para obtener
   la imagen, el usuario tiene que poder saberlo.
7. **El resultado siempre lleva el aviso de que es una aproximación** y de que manda la foto
   real del producto, tal como está en la pantalla de resultado del prototipo.

---

## Lo que tienes que entregar

1. El paquete compilando: `dart analyze` sin errores y `dart test` en verde.
2. El datasource, el repositorio, el caso de uso y el bloc del probador cableados contra
   `TryOnProvider`, con los cuatro pasos nombrados de la pantalla de generación como estados
   reales del bloc.
3. Un **proveedor simulado** (`FakeTryOnProvider` registrado con
   `registry.register(...)`) que devuelva una imagen de prueba, para que la app corra de
   punta a punta sin gastar cuota. Es lo que se usa en desarrollo y en los tests.
4. `bloc_test` cubriendo: éxito, `SafetyBlocked`, `RateLimited`, error de red, cancelación y
   acierto de caché.
5. Una nota en el README del proyecto con lo que falta del backend: endpoint del relay,
   inyección de la clave, cuota por usuario y firma de URLs de vida corta.
6. Un informe corto de lo que tuviste que corregir del paquete para que compilara.
