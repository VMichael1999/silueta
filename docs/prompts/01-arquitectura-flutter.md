# Silueta — prompt de arquitectura Flutter

Eres un desarrollador Flutter senior. Vas a construir **Silueta**, una tienda de ropa con
probador virtual, a partir del prototipo HTML adjunto (`silueta-prototipo.html`).

El prototipo es la fuente de verdad del diseño y de la interacción. Ábrelo, recórrelo pantalla
por pantalla con los botones de la barra lateral y reprodúcelo **100 % idéntico**: mismos
espaciados, mismos tamaños de tipografía, mismo orden de los elementos, mismas animaciones y
mismos textos en español. No "interpretes" el diseño ni lo acerques a Material por comodidad.

---

## 1 · Qué es la app

Una tienda de ropa donde el catálogo no es el centro: **el centro es el modelo del usuario**.
El usuario sube una foto de cuerpo entero una sola vez, de ahí se deriva una figura, y toda la
tienda se prueba sobre esa figura. Elige una prenda, se genera cómo le queda, compara antes y
después, arma un look completo con varias prendas y lo pide entero.

- **El arranque es: splash → bienvenida → iniciar sesión.** Quien abre la app normalmente ya
  tiene cuenta; crear una está a un toque, debajo del formulario de ingreso.
- Idioma: **español (Perú)**.
- Moneda: **dólares (USD)**, formato `$240.00`.
- Tema: **oscuro por defecto**, sin tema claro en la v1.
- Usuario de demostración: **Michael Dev — michaeldev@gmail.com**.

---

## 2 · Lenguaje visual (tokens)

Sácalos del `:root` del prototipo; aquí van para que no haya duda:

| Token | Valor | Uso |
|---|---|---|
| `bg` | `#0B0B0C` | fondo de la app |
| `surf` | `#141416` | tarjetas, cajas, hojas |
| `surf2` | `#1B1B1E` | campos, botones secundarios |
| `surf3` | `#232327` | estados elevados, toast |
| `ink` | `#EDE7DF` | texto principal (hueso, no blanco puro) |
| `ink2` | `#9A958E` | texto secundario |
| `ink3` | `#5E5A55` | texto terciario, iconos apagados |
| `line` / `line2` | `#26262A` / `#1E1E22` | bordes de 1 px |
| `ac` | `#4B5BFF` | **cobalto: solo el probador** |
| `ac2` / `acs` / `acl` | cobalto claro / fondo / borde | avisos de generación |
| `ok` | `#3FBF86` | guía de cámara validada, pedido entregado |
| `mal` | rojo | acciones destructivas |

Reglas que no se negocian:

1. **El cobalto está reservado.** Aparece en el probador, en la generación, en la guía de la
   cámara y en los avisos que explican que un resultado es generado. El comercio —catálogo,
   ficha, bolsa, pago— es monocromo: hueso sobre negro.
2. **Una sola tipografía: Archivo** (`@fontsource/archivo`, pesos 300–700). Títulos en
   versalita con `letter-spacing: -.035em` y mayúsculas; etiquetas en mayúsculas con
   `letter-spacing: .3em`.
3. **Esquinas redondeadas, con una escala de cuatro pasos.** Define estos tokens y no uses
   ningún otro valor:

   | Token | Valor | Dónde |
   |---|---|---|
   | `r1` | 12 px | miniaturas, etiquetas chicas |
   | `r2` | 16 px | campos de texto, tallas, avisos, toast |
   | `r3` | 22 px | tarjetas de producto, cajas de filas, ranuras, opciones |
   | `r4` | 30 px | escena del probador, foto de la ficha, hojas inferiores |
   | píldora | `StadiumBorder` | botones, chips, contadores, etiquetas de estado |

   Los botones primarios y secundarios son **píldoras**, los botones de icono y los
   selectores de color son **círculos**, y las fotos de producto llevan `r3`. Nada en la app
   tiene esquina viva.
4. **Sin sombras difusas.** La profundidad se hace con `inset 0 0 0 1px var(--line)`.
5. Las animaciones son las del prototipo y nada más: entrada de tarjetas (12 px + opacidad,
   45 ms escalonado), barrido de luz del splash, línea de escaneo de la generación, trazo del
   check de confirmación. **Sin efectos de hover ni transiciones decorativas.**

---

## 3 · Arquitectura

Clean architecture por features, BLoC para el estado, `Either<Failure, T>` para los errores.

```
lib/
  core/
    error/            failures.dart, excepciones.dart
    network/          dio_cliente.dart, interceptores/
    usecase/          usecase.dart  (abstract class UseCase<T, P>)
    di/               inyeccion.dart (get_it + injectable)
    rutas/            rutas.dart (go_router), nombres_ruta.dart
    tema/             colores.dart, tipografia.dart, tema_oscuro.dart, dimensiones.dart
    widgets/          boton_primario.dart, boton_suave.dart, boton_linea.dart,
                      campo_texto.dart, fila_opcion.dart, fila_lista.dart,
                      hoja_inferior.dart, aviso_flotante.dart, barra_pestanas.dart,
                      estado_vacio.dart, chip_filtro.dart, etiqueta_ceja.dart
    figura/           figura_svg.dart  (el renderizador de la figura y las capas)
  features/
    autenticacion/
    modelo/           la figura del usuario, la cámara, las medidas, la privacidad
    catalogo/         tienda, búsqueda, ficha
    probador/         probar, resultado, comparar, looks
    bolsa/            bolsa, pago, pedidos, seguimiento
    cuenta/           perfil, avisos
  main.dart
```

Cada feature con `data/` (modelos, datasources, repositorio implementado), `domain/`
(entidades, contratos, casos de uso) y `presentation/` (bloc, páginas, widgets).

### Paquetes

```yaml
flutter_bloc: ^8.1.6        dartz: ^0.10.1
get_it: ^7.7.0              injectable: ^2.4.4
go_router: ^14.2.7          dio: ^5.7.0
drift: ^2.20.0              sqlite3_flutter_libs: ^0.5.24
flutter_secure_storage: ^9.2.2
cached_network_image: ^3.4.1
image_picker: ^1.1.2        image: ^4.2.0
camera: ^0.11.0
permission_handler: ^11.3.1
freezed_annotation: ^2.4.4  json_annotation: ^4.9.0
equatable: ^2.0.5           intl: ^0.19.0
flutter_svg: ^2.0.10
local_auth: ^2.3.0
```

Dev: `build_runner`, `freezed`, `json_serializable`, `injectable_generator`, `drift_dev`,
`bloc_test`, `mocktail`.

### Capa de proveedores de try-on

Usa el paquete **`tryon_providers`** que ya tienes (el port a Dart de la capa de proveedores
de PoseWear, con `TryOnProvider`, `OpenAiProvider`, `GeminiProvider`, `SeedreamProvider`,
`XaiProvider`, `CustomRelayProvider`, el registry, `detectSafetyBlock` y `redactKey`).

`ProbadorRepositoryImpl` depende de `TryOnProvider`, no de un proveedor concreto: el registry
decide cuál se usa y eso se configura desde el backend, nunca en el binario.

---

## 4 · La figura y las capas (lo que hay que portar con más cuidado)

La figura del prototipo es un SVG de `viewBox="0 0 260 620"` compuesto por:

1. `cuerpo(tono)` — cabeza, cuello, brazos, torso y piernas, **sin rostro**, en uno de cuatro
   tonos de piel (`claro #E8C9A8`, `medio #C89A6E`, `oliva #A87A4E`, `oscuro #6E4A2E`).
2. `base()` — ropa interior neutra, para que la figura sin prendas nunca se vea desnuda.
3. Una capa por prenda, pintada en este orden fijo: `bottom → entero → top → outer → pies`.

Puntos de referencia del cuerpo, que todas las prendas comparten: hombro 104, axila 140,
cintura 200, cadera 268, entrepierna 306, rodilla 425, tobillo 565.

Cada tipo de prenda ocupa una **ranura**:

```dart
enum Ranura { top, bottom, outer, entero, pies }

const ranuraDe = {
  'camiseta': Ranura.top,    'camisa': Ranura.top,     'hoodie': Ranura.top,
  'pantalon': Ranura.bottom, 'jean': Ranura.bottom,    'falda': Ranura.bottom,
  'abrigo': Ranura.outer,    'saco': Ranura.outer,
  'vestido': Ranura.entero,
  'zapatilla': Ranura.pies,  'bota': Ranura.pies,
};
```

Regla de desplazamiento, idéntica a la del prototipo: una prenda nueva reemplaza a la que
ocupaba su ranura; un `entero` (vestido) quita `top` y `bottom`; un `top` o un `bottom` quita
el `entero`.

**Cómo portarla.** En la v1 la figura se dibuja en el cliente, igual que en el prototipo:
`CustomPainter` o `flutter_svg` con los paths como constantes y el color inyectado por
prenda. Un `FiguraWidget(look, tono, {alto})` que recibe el mapa de ranuras y pinta las capas
en orden. Es determinista, no cuesta red y sirve de *placeholder* mientras el resultado real
se genera. Cuando el backend devuelve la imagen generada, esa imagen reemplaza a la figura en
la pantalla de resultado, nunca en las tarjetas del catálogo.

En las tarjetas del catálogo la prenda se muestra sobre un conjunto neutro (camiseta hueso +
pantalón oscuro), porque una prenda sola sobre el cuerpo se lee a medio vestir. Las tarjetas
de calzado se acercan a los pies.

---

## 5 · Pantallas (23) y navegación

`go_router` con `ShellRoute` para las cuatro pestañas y rutas normales para el resto.

**Pestañas:** `probador` · `tienda` · `looks` · `bolsa`. La pestaña activa se marca con un
trazo de 2 px cobalto **encima** del icono, no con un relleno.

| # | Ruta | Pantalla | Lo que hay que respetar |
|---|---|---|---|
| 1 | `/` | Splash | figura vestida, barrido de luz una vez, "SILUETA" con `letter-spacing` que se cierra de .6em a .34em, barra de carga de 2 s |
| 2 | `/bienvenida` | Onboarding, 3 pasos | cada paso cambia el look de la figura; los puntos son líneas, no círculos. **Termina en Ingresar**, no en crear cuenta, y "Saltar" va al mismo sitio |
| 3 | `/ingresar` | **Ingresar** | es donde termina el onboarding; precargado con michaeldev@gmail.com y con "¿Primera vez? Crea tu cuenta" debajo |
| 4 | `/crear` | Crear cuenta | se llega desde Ingresar; campos tipo caja con etiqueta encima en versalita, ojo para la contraseña, Apple y Google |
| 5 | `/probador` | **Probador (inicio)** | cabecera con avatar, escena con rejilla y resplandor cobalto en el piso, selector de tono de piel vertical a la derecha, cuatro ranuras, "Pedir el look", riel de sugerencias, accesos al modelo |
| 6 | `/modelo` | Tu modelo | cuatro consejos antes de disparar + aviso de que la foto no se guarda |
| 7 | `/modelo/camara` | Cámara | guía de silueta punteada en cobalto, tres validaciones que se van marcando, **el obturador está deshabilitado hasta que las tres se cumplen** y la guía se pone verde |
| 8 | `/modelo/medidas` | Medidas | chips de altura y peso, tallas habituales, explicación de para qué sirve |
| 9 | `/modelo/privacidad` | Privacidad | qué se hace con la foto y el borrado total |
| 10 | `/tienda` | Tienda | chips de familia, grilla de 2, contador de prendas |
| 11 | `/buscar` | Buscar | búsquedas recientes cuando está vacío, estado vacío con sugerencias |
| 12 | `/producto/:id` | Ficha | foto = figura con la prenda sobre el look actual, colores, tallas con la sugerida marcada y las agotadas tachadas, dock con "Pruébatelo" (cobalto) y "A la bolsa" |
| 13 | `/probando` | Generando | figura atenuada + línea de escaneo, cuatro pasos con nombre, barra, cancelar |
| 14 | `/resultado` | Así te queda | escena con el resultado + **aviso de que es una aproximación y que manda la foto real**, comparar, otra vez, combínalo |
| 15 | `/comparar` | Antes y después | barra arrastrable con `clip-path`, etiquetas Antes / Con <prenda> |
| 16 | `/looks` | Mis looks | grilla de looks guardados + guardados (favoritos) |
| 17 | `/bolsa` | Bolsa | líneas con miniatura, cantidades, subtotal, envío gratis desde $150, nota de devolución |
| 18 | `/pago` | Pago | dirección, envío (estándar / exprés), método, resumen |
| 19 | `/confirmado` | Confirmado | check trazado, número de pedido |
| 20 | `/pedido/:id` | Seguimiento | cuatro etapas, lo que pediste, totales, devolver si está entregado |
| 21 | `/pedidos` | Mis pedidos | tarjetas con miniaturas y estado |
| 22 | `/perfil` | Perfil | mi modelo, compras, cerrar sesión |
| 23 | `/avisos` | Avisos | los nuevos con fondo cobalto y punto |

**Hojas inferiores:** guía de tallas, envío y devoluciones, devolver o cambiar, guardar el
look, direcciones, métodos de pago, y dos confirmaciones destructivas (vaciar la bolsa,
borrar mi modelo). Todas con el mismo panel: tirador, título en versalita, aspa.

**Avisos flotantes (toast):** a 116 px del borde inferior, 2.4 s, y cuando hay una hoja
abierta se van arriba para no tapar el botón principal.

### Patrones de interacción que no se repiten

Cada pantalla resuelve lo suyo con un gesto distinto, a propósito: el probador con ranuras,
la cámara con un obturador condicionado, la generación con pasos nombrados, la comparación
con una barra arrastrable, la bolsa con contadores, el pago con opciones de selección única,
el seguimiento con etapas. **No sustituyas ninguno por un patrón genérico ni reutilices el
mismo en dos pantallas.**

---

## 6 · Dominio

```dart
class Prenda {                 // producto del catálogo
  final String id, nombre, marca, tipo, familia, genero, descripcion;
  final double precio;
  final double? precioAntes;
  final List<ColorPrenda> colores;   // (nombre, hex)
  final List<String> tallas, sinStock;
  final String tallaSugerida;
}

class Modelo {                 // la figura del usuario
  final bool listo;
  final TonoPiel tono;
  final int alturaCm, pesoKg;
  final String tallaArriba, tallaAbajo, tallaCalzado;
}

class PrendaPuesta { final String prendaId, tipo, talla; final int colorIndice; final String colorHex; }
class Look { final Map<Ranura, PrendaPuesta> capas; }
class LookGuardado { final String id, nombre; final Look look; }
class LineaBolsa { final String prendaId, talla; final int colorIndice, cantidad; }
class Pedido { final String id; final List<LineaBolsa> lineas; final double total;
               final int etapa; final String direccion, envio; final DateTime fecha; }
class ResultadoProbado { final String id; final Uint8List? imagen; final String? url;
                         final Look look; final DateTime generado; }
```

Casos de uso, uno por archivo, todos `UseCase<Tipo, Params>`:

`ObtenerCatalogo` · `BuscarPrendas` · `ObtenerPrenda` · `SugerirTalla` ·
`CrearModeloDesdeFoto` · `ActualizarMedidas` · `BorrarModelo` ·
`ProbarPrenda` · `PonerLook` · `QuitarPrenda` · `GuardarLook` · `BorrarLook` ·
`AgregarALaBolsa` · `CambiarCantidad` · `VaciarBolsa` · `CalcularTotales` ·
`CrearPedido` · `ObtenerPedidos` · `SeguirPedido` · `SolicitarDevolucion` ·
`IniciarSesion` · `CrearCuenta` · `CerrarSesion`.

---

## 7 · El probador por dentro

```dart
abstract class ProbadorRepository {
  Future<Either<Failure, ResultadoProbado>> probar({
    required Modelo modelo,
    required Look lookActual,
    required Prenda prenda,
    required int colorIndice,
    required String talla,
    CancelToken? cancelar,
  });
}
```

`ProbarPrendaBloc` emite, en este orden y con estos nombres visibles al usuario:

1. `Leyendo tu modelo`
2. `Ajustando la prenda a tu silueta`
3. `Resolviendo la caída y las sombras`
4. `Afinando el color`

Los pasos son estados reales del bloc (no un temporizador decorativo): si la llamada
responde antes, se salta al resultado; si falla, se vuelve con el error. Cancelar aborta el
`CancelToken` y regresa a la ficha sin tocar el look.

**Errores que hay que tratar por separado**, porque el usuario necesita saber cuál le pasó:

- `SafetyBlocked` → el mensaje de `explicarBloqueo`, sin jerga del proveedor, con la
  sugerencia de probar con otra foto.
- `RateLimited` → "Hay mucha gente probándose ropa ahora mismo", con reintento.
- `AuthFailure` / `ServerFailure` → "No pudimos generar la prueba", con reintento, y el
  look queda como estaba.
- Sin conexión → se muestra la figura dibujada y se avisa que el resultado real llega cuando
  haya red.

**Caché.** Cada resultado se guarda en drift con clave
`modeloId + prendaId + colorIndice + talla + hash(lookActual)`. Si el usuario vuelve a
probarse lo mismo, no se vuelve a generar: sale del caché al instante. El caché caduca a los
30 días o cuando el modelo se rehace.

---

## 8 · Privacidad y seguridad (requisitos, no recomendaciones)

La foto del rostro y del cuerpo del usuario es **dato personal sensible** (Ley 29733, Perú).
Implementa exactamente esto:

1. **Consentimiento explícito** antes de abrir la cámara, en una pantalla que explique qué se
   hace con la foto. Sin casilla premarcada.
2. **Procesar y descartar.** La fotografía se envía, se deriva la figura y se borra: no se
   guarda en el dispositivo (ni en caché de `image_picker`) ni en el servidor. Lo único que
   persiste es la figura derivada y las medidas.
3. **Nada de rostros generados.** La figura de la app es un maniquí sin rostro. Los
   resultados del probador se presentan siempre con el aviso de que son una aproximación, y
   la foto real del producto manda.
4. **Moderación antes de enviar.** Si la imagen no pasa la verificación del proveedor, se
   muestra el mensaje de `explicarBloqueo` y no se reintenta en bucle.
5. **Puerta de edad.** La creación de modelo está bloqueada para menores de 18; el flujo lo
   verifica antes de la cámara.
6. **Las llaves de API no van en el binario.** Todas las llamadas a proveedores pasan por tu
   backend, que inyecta la llave y aplica cuota por usuario. El `CustomRelayProvider` del
   paquete está hecho para eso. Si en algún log aparece una llave, `redactKey` ya la tapa;
   aun así no registres cuerpos de petición.
7. **Borrado real.** "Borrar mi modelo y todo lo generado" borra la figura, las medidas, los
   resultados en caché y los looks, y lo confirma. No es un borrado lógico.
8. **Sin imágenes del cuerpo en logs ni en Crashlytics**, y `FLAG_SECURE` en las pantallas de
   cámara, modelo y resultado.
9. **URLs firmadas y de vida corta** para cualquier imagen generada que sí se almacene, y
   biometría (`local_auth`) para entrar a "Mi modelo" si el usuario la activa.

---

## 9 · Datos y persistencia

- **drift** para catálogo en caché, bolsa, looks, pedidos y resultados generados.
- **flutter_secure_storage** para el token de sesión y, si el usuario lo acepta, el
  identificador del modelo.
- El catálogo se sincroniza con *stale-while-revalidate*: se pinta lo que hay en drift y se
  refresca por detrás. Sin pantallas de carga a pantalla completa fuera del splash y de la
  generación.

---

## 10 · Calidad

- `flutter analyze` sin advertencias, `very_good_analysis` o equivalente.
- Pruebas unitarias de todos los casos de uso y de la regla de ranuras (que un vestido quite
  top y bottom, que un top quite el vestido, que una prenda reemplace a la de su ranura).
- `bloc_test` para `ProbarPrendaBloc`: éxito, bloqueo de moderación, límite de uso, error de
  red, cancelación y acierto de caché.
- Pruebas de widget de la figura: mismo look y mismo tono dan siempre el mismo dibujo.
- Accesibilidad: objetivos de 44 px, `Semantics` en las ranuras y en las tarjetas, contraste
  AA sobre el fondo oscuro, y respeto de `MediaQuery.disableAnimations`.

---

## 11 · Entrega

1. Proyecto Flutter que compila en Android e iOS.
2. Las 23 pantallas navegables con datos de demostración (las 12 prendas del prototipo) y el
   usuario **Michael Dev / michaeldev@gmail.com**.
3. El probador funcionando contra `tryon_providers` con un proveedor simulado, listo para
   apuntar al relay real cambiando una variable de entorno.
4. `README.md` con el árbol de carpetas, cómo correr el generador de código y qué hace falta
   del backend (endpoint del relay, cuota, firma de URLs).
