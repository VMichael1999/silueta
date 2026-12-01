## 0.1.0

- Primera versión. Cinco proveedores: OpenAI, Gemini, Doubao Seedream, xAI y
  relay propio compatible con OpenAI.
- Censurado de la API key en todo mensaje de error.
- `SafetyBlocked` como tipo propio, con categorías y origen del bloqueo.
- Reintento con el nombre de campo de imagen alternativo.
- Repliegue a solo texto cuando el proveedor rechaza las referencias.
- Soporte de reenviador vía `x-target-url`.
