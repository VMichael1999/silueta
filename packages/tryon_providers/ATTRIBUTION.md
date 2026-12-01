# Atribución

Este paquete es una reescritura en Dart de `src/image-providers.js` del proyecto
**衣姿 PoseWear** — https://github.com/atuizz/posewear

De ahí vienen el contrato por proveedor, el mapeo de cada protocolo, la
detección de bloqueos de moderación con sus categorías, el censurado de la clave
en los mensajes de error, el reintento con el otro nombre de campo de imagen, el
repliegue a solo texto cuando el proveedor rechaza las referencias y el patrón
del reenviador con `x-target-url`.

El código original está bajo licencia MIT, y se reproduce su aviso:

```
MIT License

Copyright (c) 2026 PoseWear contributors

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

**Lo que NO viene de ahí:** ninguna imagen. Las poses, la ropa y los retratos de
PoseWear son de su autor original y no están cubiertos por la licencia MIT del
código. Este paquete no incluye ni descarga ningún recurso gráfico.
