# Silueta — prompt para Antigravity: diseños y assets realistas

Este prompt es **aparte** del de arquitectura. Aquí no se programa la app: aquí se reemplaza
todo lo que en el prototipo está dibujado con código por material visual de verdad.

Entrada: `silueta-prototipo.html` (un solo archivo, 23 pantallas, tema oscuro).

En el prototipo la figura humana, las prendas, los iconos y la escena del probador son SVG
dibujados a mano. Sirven para validar la interacción, no para vender ropa. Tu trabajo es
producir los assets definitivos y entregarlos listos para pegar en Flutter.

---

## 0 · Antes de empezar: qué es 3D y qué no

Para que no se pierda tiempo:

- **Lottie es vector 2D animado.** Sirve para microanimaciones de interfaz: el escaneo de la
  generación, el check de confirmación, las etapas del pedido, el estado vacío. **No existe
  un "Lottie 3D".**
- Si quieres **3D de verdad** —un maniquí que gire, una prenda con caída real— el formato es
  **glTF/`.glb`** y en Flutter se ve con un visor (`model_viewer_plus`, `flutter_scene` o una
  vista nativa). Es más pesado y más caro de mantener.
- La tercera vía, y la que recomiendo para la v1: **secuencias pre-renderizadas**. Renderizas
  el giro o la caída en Blender y entregas un *sprite sheet* o un WebP animado. Se ve como 3D,
  pesa poco y no necesita motor.

Entrega las tres cosas donde corresponde, no 3D en todas partes. Abajo digo cuál en cada caso.

---

## 1 · La figura (lo más importante)

El maniquí del prototipo es un cuerpo estilizado de ocho cabezas, `viewBox 0 0 260 620`, con
puntos de referencia fijos: hombro 104, axila 140, cintura 200, cadera 268, entrepierna 306,
rodilla 425, tobillo 565.

**Qué hacer:** un maniquí realista de estudio, de cuerpo entero, de frente, iluminación suave
de tres puntos sobre fondo transparente.

- **Sin rostro.** Cabeza lisa, de maniquí de vitrina, o rostro completamente neutro y sin
  rasgos. No generes caras: la app trabaja con fotos reales de los usuarios y un rostro
  inventado puesto en su lugar es engañoso.
- Cuatro variantes de tono, con los mismos nombres y los mismos hex de referencia:
  `claro #E8C9A8`, `medio #C89A6E`, `oliva #A87A4E`, `oscuro #6E4A2E`.
- Cuatro variantes de complexión (delgada, media, atlética, amplia) para que las medidas del
  usuario tengan efecto visible. Nada de una sola silueta "ideal".
- Ropa interior neutra gris, como en el prototipo: el maniquí sin prendas nunca se ve desnudo.
- **Alineación obligatoria:** todas las variantes comparten el mismo encuadre y los mismos
  puntos de referencia en píxeles, para que cualquier prenda calce en cualquier cuerpo sin
  retocar nada. Entrega una imagen de guía con las líneas marcadas.

**Formato:** PNG transparente a 2× y 3× del tamaño de uso (ancho base 286 px), más un `.glb`
del maniquí si vas a hacer el giro del paso 6.

---

## 2 · Las prendas (12 productos × 3 colores = 36 piezas)

Están en el prototipo con nombre, marca, tipo, colores y descripción. Las marcas son
inventadas y propias de la tienda —**Silueta Básicos**, **Taller Norte**, **Caldera**—, así
que el logotipo y la etiqueta los diseñas tú. **No pongas marcas reales ni sus logotipos en
ninguna prenda.**

| Producto | Tipo | Lo que tiene que leerse en la textura |
|---|---|---|
| Camiseta Ceniza | camiseta | algodón peinado 220 g, hombro caído, cuello reforzado |
| Camisa Lino | camisa | lino lavado a la piedra, arrugas naturales, botón de nácar |
| Hoodie Felpa | hoodie | felpa francesa 400 g sin perchar, capucha de dos paneles, puño acanalado |
| Pantalón Recto | pantalón | gabardina de algodón con caída, pierna recta, sin pinzas |
| Jean Noventa | jean | denim rígido 13 oz, tiro alto, pierna ancha, costura contrastada |
| Falda Plisada | falda | plisado permanente sobre tejido técnico, media pierna |
| Abrigo Paño | abrigo | paño de lana, forro de viscosa, solapa de muesca, largo a la rodilla |
| Saco Estructurado | saco | hombro construido, dos botones |
| Vestido Columna | vestido | punto de viscosa, caída recta, manga corta |
| Vestido Camisero | vestido | popelina de algodón, botonadura completa, cinturón del mismo tejido |
| Zapatilla Lona | zapatilla | lona de algodón, suela vulcanizada, puntera reforzada |
| Borceguí Cuero | bota | cuero vacuno curtido al vegetal, suela de goma cosida |

**Cada prenda se entrega en dos formas:**

1. **Puesta sobre el maniquí** — una por cuerpo × tono × color, con sombra de contacto y
   pliegues reales donde el cuerpo los produce (axila, codo interno, cintura, rodilla). Es lo
   que se ve en el probador y en la ficha.
2. **Suelta sobre fondo transparente** (*flat lay* colgada) — para la bolsa, el seguimiento y
   los correos.

**Lo que hace que una prenda se vea puesta y no pegada encima** (esto es lo que suele fallar):

- Sombra de contacto **oscura** bajo el borde de la prenda, no un halo claro.
- La prenda recorta el cuerpo: la manga tapa el brazo, el cuello tapa el nacimiento del
  hombro. Nada de prendas flotando con el cuerpo visible debajo.
- El orden de capas es fijo y hay que respetarlo: `bottom → entero → top → outer → pies`.
  Un abrigo abierto deja ver la camiseta y el pantalón que lleva debajo: necesitas una
  variante de abrigo con el interior recortado, o entregarlo con canal alfa separado.
- Los zapatos se apoyan en el piso, con su propia sombra, y asoman por debajo del pantalón.

---

## 3 · Los iconos (39)

Están en `icons.svg` como trazos de 1.6 px. Rehazlos como una familia coherente: trazo
uniforme, terminaciones redondeadas, grilla de 24, un solo peso. Nada de iconos rellenos
mezclados con lineales. Entrega el set en SVG optimizado y en un `.ttf` de iconos si prefieres
servirlos como fuente.

Los que tienen que quedar inconfundibles, porque cargan significado: `i-figura` (el probador),
`i-percha` (la tienda), `i-marcador` (los looks), `i-bolsa`, `i-comparar`, `i-regla` (las
medidas), `i-escudo` (la privacidad), `i-chispa` (lo generado).

---

## 4 · La escena del probador

Hoy es una rejilla CSS y un resplandor radial cobalto. Rehazla como un **set de estudio**:

- Piso de cemento pulido con un reflejo tenue del maniquí.
- Fondo degradado del negro de la app (`#0B0B0C`) a un gris muy oscuro.
- Una luz cenital cobalto (`#4B5BFF`) rebotando en el piso, suave, como en el prototipo.
- La rejilla vertical se queda, pero como parte del set, no como una textura encima.

Entrega el fondo como una imagen a 3× y, si haces el giro, un HDRI o la configuración de luces
del render para que todas las prendas se vean iluminadas igual.

---

## 5 · Animaciones Lottie (2D, las de interfaz)

Seis, exportadas como JSON, cada una con su versión de respaldo en WebP animado, en el cobalto
de la app o en hueso:

1. **Escaneo de la generación** — la línea que recorre la figura de arriba abajo, 1.8 s, en
   bucle. Reemplaza el `.scan` del prototipo.
2. **Los cuatro pasos** — un indicador que avanza por los pasos nombrados, sin números.
3. **Check de confirmación** — el trazo que se dibuja, 0.6 s, una sola vez.
4. **Etapas del pedido** — los cuatro puntos conectándose, que se puede detener en cualquiera.
5. **Bolsa vacía** — una percha o una bolsa que se mece una vez y se queda quieta.
6. **Guía de la cámara** — la silueta punteada que pasa de cobalto a verde (`#3FBF86`) cuando
   el encuadre está bien.

Todas con `prefers-reduced-motion` resuelto: un fotograma estático equivalente.

---

## 6 · Lo que sí vale la pena hacer en 3D

Dos cosas, y solo dos:

1. **El giro del maniquí en la pantalla de resultado.** El usuario quiere verse de lado. Hazlo
   como secuencia pre-renderizada de 24 o 36 fotogramas (cada 10° o 15°) por combinación de
   cuerpo y tono, arrastrable con el dedo. Pesa poco y se ve como 3D de verdad. Si prefieres
   `.glb`, entrégalo también, pero la secuencia es la que entra en la v1.
2. **La caída de la prenda al ponerse.** Un render corto —medio segundo— de la prenda
   asentándose sobre el cuerpo, como WebP animado, para cerrar la generación. Nada de rebotes
   ni de elásticos: una tela que cae y se queda.

Presupuesto: ningún asset individual por encima de 400 KB, y el paquete completo por debajo de
25 MB. Lo que no entre, va por descarga diferida desde el backend.

---

## 7 · Lo que no hay que tocar

- **La estructura y los flujos del prototipo.** No muevas pantallas, no cambies el orden de
  los pasos, no reemplaces un gesto por otro. Los patrones de interacción son distintos en
  cada pantalla a propósito.
- **La paleta, la tipografía y las esquinas.** Archivo, hueso sobre negro, cobalto reservado
  al probador, y la escala de redondeos de 12 / 16 / 22 / 30 px con los botones en píldora.
  Si un render necesita otro color, está mal el render.
- **El aviso de que el resultado es una aproximación.** Se queda, visible, en la pantalla de
  resultado. Ningún asset lo tapa ni lo suaviza.
- **El maniquí sin rostro.** No generes caras ni las pongas en los assets.
- **Las marcas.** Las tres de la tienda son inventadas; diseña sus etiquetas. No incluyas
  logotipos de marcas reales en ninguna prenda, etiqueta, caja o fondo.

---

## 8 · Entrega

```
assets/
  figura/      maniquí: 4 tonos × 4 complexiones, 2× y 3×, + guia-puntos.png, + maniqui.glb
  prendas/
    puestas/   12 productos × 3 colores × (4 tonos × 4 complexiones)
    sueltas/   12 productos × 3 colores, flat lay transparente
  iconos/      39 SVG optimizados + silueta-iconos.ttf
  escena/      fondo-probador@3x.webp, piso, luces/HDRI
  lottie/      6 JSON + 6 WebP de respaldo + 6 PNG estáticos
  giro/        secuencias de 24–36 fotogramas por cuerpo y tono
  caida/       12 WebP animados, uno por tipo de prenda
```

Más, en la raíz:

- `MAPEO.md`: qué asset reemplaza a qué parte del prototipo, nombrando el `id` o la clase CSS
  original. Sin esto, integrar cuesta más que rehacer.
- `pubspec-assets.yaml`: el bloque `assets:` listo para pegar.
- `CONTACTO.md`: hoja de contacto con todas las prendas sobre el maniquí medio, tono medio, en
  una sola imagen, para revisar de un vistazo que ninguna se ve pegada encima.
