<div align="center">

# Silueta

**Tienda de ropa con probador virtual** — toda la tienda se prueba sobre tu propio modelo.

![Flutter](https://img.shields.io/badge/Flutter-3.29-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-%5E3.7-0175C2?logo=dart&logoColor=white)
![State](https://img.shields.io/badge/state-BLoC-1F9E8B)
![Architecture](https://img.shields.io/badge/arquitectura-limpia-6C63FF)
![Routing](https://img.shields.io/badge/routing-go__router-F4735E)
![DB](https://img.shields.io/badge/db-Drift-4B8BBE)
![Theme](https://img.shields.io/badge/tema-oscuro-0B0B0C)
![Platforms](https://img.shields.io/badge/platforms-iOS%20%7C%20Android-lightgrey?logo=apple&logoColor=white)
![Locale](https://img.shields.io/badge/idioma-es__PE-yellow)
![Tests](https://img.shields.io/badge/tests-bloc__test%20%2B%20mocktail-success)
![Version](https://img.shields.io/badge/version-1.0.0-blue)

</div>

---

Aplicación móvil en **Flutter** (Android e iOS) construida a partir del prototipo `silueta-prototipo.html` con **Arquitectura Limpia**, **BLoC**, **23 pantallas en español (`es_PE`)**, **moneda en dólares (`USD`, `$240.00`)**, **tema oscuro exclusivo (`#0B0B0C`)**, **tipografía única `Archivo`** y **motor determinista de figura de ocho cabezas + pipeline de assets de estudio**.

## Capturas

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/01-onboarding.png" width="200" /><br/><sub>Onboarding</sub></td>
    <td align="center"><img src="docs/screenshots/02-login.png" width="200" /><br/><sub>Inicio de sesión</sub></td>
    <td align="center"><img src="docs/screenshots/03-probador.png" width="200" /><br/><sub>Probador</sub></td>
    <td align="center"><img src="docs/screenshots/04-tienda.png" width="200" /><br/><sub>Tienda</sub></td>
  </tr>
</table>

## Usuario de demostración
- **Nombre:** `Michael Dev` (`MD`)
- **Correo:** `michaeldev@gmail.com`
- **Contraseña precargada:** `silueta2026`
- **Modelo inicial:** Tono `medio (#C89A6E)` · `176 cm` · `72 kg` · Tallas habituales: Arriba `M`, Abajo `32`, Calzado `41`

---

## De dónde sale esto

El diseño y la interacción están definidos en un prototipo HTML de un solo archivo, y la app
se construyó a partir de él y de tres prompts. Todo eso vive en [`docs/`](docs):

- **[`docs/silueta-prototipo.html`](docs/silueta-prototipo.html)** — las 23 pantallas
  navegables, sin dependencias. Es la fuente de verdad del diseño: ante cualquier duda sobre
  un espaciado, un texto o el tiempo de una animación, manda el prototipo.
- **[`docs/prompts/01-arquitectura-flutter.md`](docs/prompts/01-arquitectura-flutter.md)** — la arquitectura, las pantallas y los requisitos de privacidad.
- **[`docs/prompts/02-assets-antigravity.md`](docs/prompts/02-assets-antigravity.md)** — el maniquí, las 36 piezas de ropa, los iconos y las animaciones.
- **[`docs/prompts/03-tryon-providers.md`](docs/prompts/03-tryon-providers.md)** — cómo se engancha `packages/tryon_providers` y las reglas que no se negocian.

## Árbol de carpetas

```text
silueta/
├── CONTACTO.md                   # Hoja de contacto de las 36 prendas sobre maniquí medio
├── MAPEO.md                      # Mapeo 1:1 de selectores/funciones del prototipo HTML a Flutter
├── docs/
│   ├── silueta-prototipo.html    # El prototipo: 23 pantallas, un solo archivo, fuente de verdad del diseño
│   ├── prompts/                  # Los tres prompts: arquitectura, assets e integración de tryon_providers
│   └── screenshots/              # Capturas de la app construida
├── pubspec-assets.yaml           # Bloque de assets y fuentes listo para pegar
├── pubspec.yaml
├── packages/
│   └── tryon_providers/          # Paquete oficial portado desde PoseWear (MIT):
│       ├── ATTRIBUTION.md        # TryOnProvider, TryOnRegistry, ProviderSettings, TryOnJob,
│       ├── lib/                  # TryOnResult, OpenAiProvider, GeminiProvider, SeedreamProvider,
│       └── test/                 # XaiProvider, CustomRelayProvider, TryOnFailure, detectSafetyBlock, explicarBloqueo, redactKey
├── assets/
│   ├── figura/                   # 4 tonos × 4 complexiones (@2x, @3x, WebP), guia-puntos.png, maniqui.glb, hoja-contacto.webp
│   ├── prendas/
│   │   ├── puestas/              # 12 productos × 3 colores × (4 tonos × 4 complexiones)
│   │   └── sueltas/              # 12 productos × 3 colores flat-lay transparente
│   ├── iconos/                   # 39 SVG optimizados (24×24, trazo 1.6px) + silueta-iconos.ttf
│   ├── escena/                   # fondo-probador@3x.webp, piso@3x.webp, estudio-luces.hdr, luces-config.json
│   ├── lottie/                   # 6 JSON + 6 WebP animados de respaldo + 6 PNG estáticos (prefers-reduced-motion)
│   ├── giro/                     # Secuencias pre-renderizadas de 24 fotogramas (cada 15°) por tono
│   ├── caida/                    # 12 WebP animados (0.5 s) de asentamiento de cada prenda
│   └── fonts/                    # Tipografía Archivo (pesos 300, 400, 500, 600, 700)
├── lib/
│   ├── core/
│   │   ├── assets/               # silueta_assets.dart
│   │   ├── database/             # silueta_store.dart (caché 30 días, stale-while-revalidate, borrado físico)
│   │   ├── di/                   # inyeccion.dart (get_it)
│   │   ├── error/                # failures.dart, excepciones.dart
│   │   ├── figura/               # figura_svg.dart (FiguraWidget + FiguraCustomPainter determinista)
│   │   ├── network/              # dio_cliente.dart + interceptores/redaccion_interceptor.dart
│   │   ├── privacy/              # privacidad_guard.dart (Ley 29733 Perú, FLAG_SECURE, puerta de edad, biometría)
│   │   ├── rutas/                # rutas.dart (go_router + ShellRoute), nombres_ruta.dart
│   │   ├── tema/                 # colores.dart, tipografia.dart, dimensiones.dart, tema_oscuro.dart
│   │   ├── usecase/              # usecase.dart (UseCase<T, P>)
│   │   └── widgets/              # boton_primario.dart, boton_suave.dart, boton_linea.dart, campo_texto.dart,
│   │                             # fila_opcion.dart, fila_lista.dart, hoja_inferior.dart, aviso_flotante.dart,
│   │                             # barra_pestanas.dart, estado_vacio.dart, chip_filtro.dart, etiqueta_ceja.dart,
│   │                             # silueta_icono.dart, silueta_lottie.dart, giro_maniqui_3d.dart
│   ├── features/
│   │   ├── autenticacion/        # Splash (/), Bienvenida (/bienvenida), Ingresar (/ingresar), Crear (/crear)
│   │   ├── modelo/               # Tu modelo (/modelo), Cámara (/modelo/camara), Medidas (/modelo/medidas), Privacidad (/modelo/privacidad)
│   │   ├── catalogo/             # Tienda (/tienda), Buscar (/buscar), Ficha (/producto/:id)
│   │   ├── probador/             # Probador (/probador), Generando (/probando), Resultado (/resultado), Comparar (/comparar), Looks (/looks)
│   │   ├── bolsa/                # Bolsa (/bolsa), Pago (/pago), Confirmado (/confirmado), Seguimiento (/pedido/:id), Mis pedidos (/pedidos)
│   │   └── cuenta/               # Perfil (/perfil), Avisos (/avisos)
│   └── main.dart
└── test/
    ├── ranuras_y_casos_de_uso_test.dart
    ├── probar_prenda_bloc_test.dart
    └── widget_test.dart
```

---

## Cómo correr el proyecto, los generadores y las pruebas

```bash
cd silueta

# 1. Instalar dependencias y generar localizaciones (es_PE)
flutter pub get
flutter gen-l10n

# 2. (Opcional) Correr build_runner o regenerar los assets de estudio
dart run build_runner build --delete-conflicting-outputs
python3 tools/generate_silueta_assets.py

# 3. Análisis estático sin advertencias
flutter analyze

# 4. Ejecutar pruebas unitarias, bloc_test y widget tests
flutter test

# 5. Ejecutar la app (con proveedor simulado por defecto)
flutter run
```

---

## Configuración del Backend (Relay de Try-On, Cuota y Firma de URLs)

Las llaves de API de los proveedores de IA (`OpenAI`, `Gemini`, `Seedream`, `xAI`) **jamás van en el binario móvil**. Para apuntar la app al relay real en producción, pasa las variables de entorno en tiempo de compilación:

```bash
flutter run \
  --dart-define=SILUETA_TRYON_RELAY_URL=https://relay.silueta.store/v1/tryon \
  --dart-define=SILUETA_TRYON_PROVIDER=custom_relay
```

### Contrato que debe cumplir el Backend Relay (`proxyUrl`)

1. **Endpoint del Relay e inyección de la clave:**
   - El cliente configura `ProviderSettings(providerId: ..., apiKey: sessionToken, proxyUrl: 'https://relay.silueta.store/v1/tryon')`.
   - `TryOnProvider.route(...)` envía la petición al `proxyUrl` con la URL de destino real en la cabecera `x-target-url` (más `x-proxy-custom: 1` para relays propios y `x-proxy-kind: image` cuando `fetchResult` descarga una imagen desde el CDN del proveedor).
   - El backend valida la sesión del usuario, reemplaza la cabecera `authorization` / `x-goog-api-key` con la credencial real del proveedor en servidor y reenvía la llamada. Ninguna clave viaja ni se empaqueta en el binario móvil.
2. **Cuota por usuario y Rate Limiting:**
   - El backend aplica límite de generaciones por usuario autenticado.
   - Si se excede la cuota o capacidad, responde `HTTP 429 Too Many Requests` (con cabecera opcional `retry-after`), que `TryOnProvider.raise` traduce a `RateLimited` y `ProbadorRepositoryImpl` convierte a `RateLimitedFailure` (*"Hay mucha gente probándose ropa ahora mismo"*).
3. **Moderación y privacidad (Ley 29733 — Perú):**
   - La fotografía original para derivar la silueta se procesa en memoria y se descarta en el acto; no se persiste en disco ni en buckets.
   - Si el proveedor bloquea una generación por políticas de contenido, `detectSafetyBlock` devuelve un `SafetyBlocked` tipado con categoría (`SafetyCategory`) y origen (`SafetyWhere.entrada` / `salida`). `SafetyBlocked` **nunca se reintenta** y se traduce mediante `explicarBloqueo(e)` a un mensaje claro en español.
4. **Firma de URLs de vida corta:**
   - Los resultados almacenados temporalmente en CDN se sirven mediante URLs pre-firmadas con expiración corta (`15 minutos`, parámetros `exp` y `sig`).

---

## Informe de compilación de `tryon_providers`

Para que el paquete `tryon_providers` compilara en limpio con `dart analyze --fatal-infos` y pasara `dart test` sin alterar su diseño, nombres públicos ni reglas de reintento, se corrigieron únicamente dos detalles de tipos:

1. **`lib/src/failures.dart` (líneas 44–51):** `TryOnFailure(this.message)` define `message` como parámetro posicional, mientras que `SafetyBlocked` usaba `required super.message` (parámetro nombrado de superconstructor). Se ajustó a `required String message, ... : super(message)`.
2. **`lib/src/providers/gemini_provider.dart` (líneas 75–78, 100) y `lib/src/providers/openai_provider.dart` (línea 150):** El analizador con `strict-raw-types: true` reportaba `Map` sin argumentos genéricos en `.whereType<Map>()` y `final salida = <Map>[]`. Se tiparon explícitamente como `Map<dynamic, dynamic>`.
