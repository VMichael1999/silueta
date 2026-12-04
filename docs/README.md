# Material de origen

Lo que hay aquí es de dónde salió la app: el prototipo que definió el diseño y la
interacción, y los tres prompts con los que se construyó.

## El prototipo

[`silueta-prototipo.html`](silueta-prototipo.html) — un solo archivo, sin dependencias.
Ábrelo en el navegador: la barra lateral salta a cualquiera de las **23 pantallas** y a las
hojas y confirmaciones.

Es la fuente de verdad del diseño. Ante cualquier duda sobre un espaciado, un texto, el
orden de los elementos o el tiempo de una animación, manda el prototipo.

Lo que define, y que hay que respetar en la app:

- **El probador es el inicio.** Las cuatro ranuras —arriba, abajo, abrigo, calzado— son el
  estado del look; el aspa quita la prenda y el más abre la tienda ya filtrada.
- **La figura es una sola.** Mismo cuerpo de `viewBox 0 0 260 620` y mismos puntos de
  referencia en splash, tarjetas, ficha, resultado, bolsa y pedidos, con una capa por prenda
  y el orden de pintado fijo: `bottom → entero → top → outer → pies`.
- **Se entra por iniciar sesión**, no por crear cuenta.
- **El cobalto `#4B5BFF` está reservado** al probador y a lo que genera el modelo. El
  comercio es monocromo.
- **Probar cuesta tiempo**: cuatro pasos nombrados, no un cambio instantáneo, porque en
  producción eso es una llamada a un modelo.
- **El resultado avisa que es una aproximación** y que manda la foto real del producto.
- Cada pantalla resuelve lo suyo con un gesto distinto, a propósito. Ningún patrón se repite.

## Los prompts

| | Para qué |
|---|---|
| [`01-arquitectura-flutter.md`](prompts/01-arquitectura-flutter.md) | La app: arquitectura limpia, BLoC, rutas, dominio, tokens de diseño, las 23 pantallas y los nueve requisitos de privacidad |
| [`02-assets-antigravity.md`](prompts/02-assets-antigravity.md) | Los assets: maniquí, 36 piezas de ropa, iconos, escena, Lottie y dónde sí vale la pena el 3D |
| [`03-tryon-providers.md`](prompts/03-tryon-providers.md) | La integración de [`packages/tryon_providers`](../packages/tryon_providers): cómo se engancha, el armado del encargo y las siete reglas que no se negocian |

## Capturas

En [`screenshots/`](screenshots), las de la app ya construida.
