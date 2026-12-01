# Silueta — Mapeo de Assets del Prototipo HTML a Flutter

Este documento detalla qué asset de `assets/` reemplaza a cada elemento, `id` o clase CSS original de `silueta-prototipo.html`.

## 1 · La figura (`assets/figura/`)

| Selector / Función en `silueta-prototipo.html` | Asset en Flutter | Widget / Clase en Dart |
|---|---|---|
| `function cuerpo(piel)` + `function base()` (`.fg-piel`, `.fg-base`) | `assets/figura/maniqui_{tono}_{complexion}@2x.png`, `@3x.png` y `.webp` (`claro`, `medio`, `oliva`, `oscuro` × `delgada`, `media`, `atletica`, `amplia`) | `FiguraWidget` (`lib/core/figura/figura_svg.dart`) + `SiluetaAssets.maniqui(...)` |
| Puntos de referencia `viewBox="0 0 260 620"` (hombro 104, axila 140, cintura 200, cadera 268, entrepierna 306, rodilla 425, tobillo 565) | `assets/figura/guia-puntos.png` | `SiluetaAssets.guiaPuntos` |
| Malla 3D del maniquí sin rostro | `assets/figura/maniqui.glb` | `SiluetaAssets.maniquiGlb` |
| Hoja de contacto de control de calidad | `assets/figura/hoja-contacto.webp` | `SiluetaAssets.hojaContacto` |

## 2 · Las prendas (`assets/prendas/puestas/` y `assets/prendas/sueltas/`)

Orden fijo de capas (`CAPAS = ['bottom', 'entero', 'top', 'outer', 'pies']`):

| ID en `CAT` | Tipo (`PRENDA[tipo]`) | Ranura | Puesta sobre el maniquí (`.fg-capa[data-ranura]`) | Suelta (*flat lay* para bolsa y seguimiento) |
|---|---|---|---|---|
| `ceniza` | `camiseta` | `top` | `assets/prendas/puestas/ceniza_c{0..2}_{tono}_{complexion}.webp` | `assets/prendas/sueltas/ceniza_c{0..2}.webp` |
| `lino` | `camisa` | `top` | `assets/prendas/puestas/lino_c{0..2}_{tono}_{complexion}.webp` | `assets/prendas/sueltas/lino_c{0..2}.webp` |
| `felpa` | `hoodie` | `top` | `assets/prendas/puestas/felpa_c{0..2}_{tono}_{complexion}.webp` | `assets/prendas/sueltas/felpa_c{0..2}.webp` |
| `recto` | `pantalon` | `bottom` | `assets/prendas/puestas/recto_c{0..2}_{tono}_{complexion}.webp` | `assets/prendas/sueltas/recto_c{0..2}.webp` |
| `denim` | `jean` | `bottom` | `assets/prendas/puestas/denim_c{0..2}_{tono}_{complexion}.webp` | `assets/prendas/sueltas/denim_c{0..2}.webp` |
| `plisada` | `falda` | `bottom` | `assets/prendas/puestas/plisada_c{0..2}_{tono}_{complexion}.webp` | `assets/prendas/sueltas/plisada_c{0..2}.webp` |
| `paño` (`pano`) | `abrigo` | `outer` | `assets/prendas/puestas/pano_c{0..2}_{tono}_{complexion}.webp` | `assets/prendas/sueltas/pano_c{0..2}.webp` |
| `saco` | `saco` | `outer` | `assets/prendas/puestas/saco_c{0..2}_{tono}_{complexion}.webp` | `assets/prendas/sueltas/saco_c{0..2}.webp` |
| `columna` | `vestido` | `entero` | `assets/prendas/puestas/columna_c{0..2}_{tono}_{complexion}.webp` | `assets/prendas/sueltas/columna_c{0..2}.webp` |
| `camisero` | `vestido` | `entero` | `assets/prendas/puestas/camisero_c{0..2}_{tono}_{complexion}.webp` | `assets/prendas/sueltas/camisero_c{0..2}.webp` |
| `lona` | `zapatilla` | `pies` | `assets/prendas/puestas/lona_c{0..2}_{tono}_{complexion}.webp` | `assets/prendas/sueltas/lona_c{0..2}.webp` |
| `borcego` | `bota` | `pies` | `assets/prendas/puestas/borcego_c{0..2}_{tono}_{complexion}.webp` | `assets/prendas/sueltas/borcego_c{0..2}.webp` |

## 3 · Los 39 iconos (`assets/iconos/`)

Cada `<symbol id="i-*" viewBox="0 0 24 24">` del `<svg><defs>` del prototipo se mapea a `assets/iconos/i-*.svg` (trazo uniforme de `1.6 px`, terminaciones redondeadas, grilla de `24×24`) y a la fuente `assets/iconos/silueta-iconos.ttf`:

- Navegación y acciones: `i-back.svg`, `i-chev.svg`, `i-left.svg`, `i-down.svg`, `i-close.svg`, `i-plus.svg`, `i-minus.svg`, `i-check.svg`
- Pestañas e identidad: `i-figura.svg` (Probador), `i-percha.svg` (Tienda), `i-marcador.svg` (Looks), `i-bolsa.svg` (Bolsa)
- Modelo y probador: `i-camara.svg`, `i-chispa.svg`, `i-regla.svg`, `i-comparar.svg`, `i-escudo.svg`, `i-alerta.svg`
- Catálogo y cuenta: `i-lupa.svg`, `i-filtro.svg`, `i-user.svg`, `i-mail.svg`, `i-lock.svg`, `i-eye.svg`, `i-eyeoff.svg`, `i-pin.svg`, `i-tarjeta.svg`, `i-caja.svg`, `i-camion.svg`, `i-volver.svg`, `i-campana.svg`, `i-basura.svg`, `i-editar.svg`, `i-salir.svg`, `i-estrella.svg`, `i-corazon.svg`, `i-compartir.svg`, `i-apple.svg`, `i-google.svg`

## 4 · Escena del probador (`assets/escena/`)

| Selector CSS en `silueta-prototipo.html` | Asset en Flutter |
|---|---|
| `.escena` + `.escena .rej` | `assets/escena/fondo-probador@3x.webp` |
| `.escena .piso` (resplandor radial cobalto `#4B5BFF`) | `assets/escena/piso@3x.webp` |
| Configuración de iluminación de estudio de 3 puntos | `assets/escena/estudio-luces.hdr` + `assets/escena/luces-config.json` |

## 5 · Animaciones Lottie 2D y respaldos (`assets/lottie/`)

| Selector / Pantalla en `silueta-prototipo.html` | Lottie JSON | Respaldo WebP animado | Fotograma estático (`prefers-reduced-motion`) |
|---|---|---|---|
| `.gen-fig .scan` en `#s-probando` | `assets/lottie/escaneo_generacion.json` | `assets/lottie/escaneo_generacion.webp` | `assets/lottie/escaneo_generacion.png` |
| `#gn-paso` / `.gen-bar` en `#s-probando` | `assets/lottie/cuatro_pasos.json` | `assets/lottie/cuatro_pasos.webp` | `assets/lottie/cuatro_pasos.png` |
| `.okmark` en `#s-confirmado` | `assets/lottie/check_confirmacion.json` | `assets/lottie/check_confirmacion.webp` | `assets/lottie/check_confirmacion.png` |
| `.pasos` en `#s-seguir` | `assets/lottie/etapas_pedido.json` | `assets/lottie/etapas_pedido.webp` | `assets/lottie/etapas_pedido.png` |
| `.vacio` en `#s-bolsa` | `assets/lottie/bolsa_vacia.json` | `assets/lottie/bolsa_vacia.webp` | `assets/lottie/bolsa_vacia.png` |
| `#cp-guia` (`.cam-guia` / `.cam-guia.ok`) en `#s-captura` | `assets/lottie/guia_camara.json` | `assets/lottie/guia_camara.webp` | `assets/lottie/guia_camara.png` |

## 6 · Giro 3D pre-renderizado y caída de prenda (`assets/giro/` y `assets/caida/`)

| Interacción | Asset en Flutter | Widget |
|---|---|---|
| Giro interactivo de 360° en `#s-resultado` (24 fotogramas cada 15°) | `assets/giro/giro_{tono}_{00..23}.webp` y `assets/giro/giro_{00..23}.webp` | `GiroManiqui3DWidget` |
| Asentamiento de tela (0.5 s) al cerrar la generación | `assets/caida/caida_{productoId}.webp` (12 WebP animados) | `SiluetaAssets.caidaPrenda(id)` |
