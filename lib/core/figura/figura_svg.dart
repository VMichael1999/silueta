import 'package:flutter/material.dart';
import 'package:path_parsing/path_parsing.dart';
import 'package:silueta/core/assets/silueta_assets.dart';
import 'package:silueta/core/tema/colores.dart';
import 'package:silueta/features/modelo/domain/entities/modelo.dart';
import 'package:silueta/features/probador/domain/entities/look.dart';
import 'package:silueta/features/probador/domain/entities/ranura.dart';

/// Convierte un atributo SVG `d="..."` en un [Path] nativo de Flutter.
Path _svgPath(String d) {
  final path = Path();
  writeSvgPathDataToPath(d, _FlutterPathProxy(path));
  return path;
}

class _FlutterPathProxy extends PathProxy {
  _FlutterPathProxy(this.path);
  final Path path;

  @override
  void close() => path.close();

  @override
  void cubicTo(
    double x1,
    double y1,
    double x2,
    double y2,
    double x3,
    double y3,
  ) =>
      path.cubicTo(x1, y1, x2, y2, x3, y3);

  @override
  void lineTo(double x, double y) => path.lineTo(x, y);

  @override
  void moveTo(double x, double y) => path.moveTo(x, y);
}

/// Generador determinista del SVG y `CustomPainter` de la figura de ocho cabezas (`viewBox 0 0 260 620`).
/// Puntos de referencia fijos:
/// hombro 104, axila 140, cintura 200, cadera 268, entrepierna 306, rodilla 425, tobillo 565.
/// Orden fijo de pintado de capas: `bottom → entero → top → outer → pies`.
abstract final class FiguraSvgBuilder {
  static const double viewBoxWidth = 260.0;
  static const double viewBoxHeight = 620.0;

  static const double refHombro = 104.0;
  static const double refAxila = 140.0;
  static const double refCintura = 200.0;
  static const double refCadera = 268.0;
  static const double refEntrepierna = 306.0;
  static const double refRodilla = 425.0;
  static const double refTobillo = 565.0;

  /// Firma determinista única para `(look, tono, complexion)`.
  static String firmaDibujo(
    Look look,
    TonoPiel tono, {
    Complexion complexion = Complexion.media,
  }) {
    final buffer = StringBuffer('tono:${tono.clave}|comp:${complexion.clave}');
    for (final ranura in ordenCapasPintado) {
      final prenda = look.capas[ranura];
      if (prenda != null) {
        buffer.write(
          '|${ranura.clave}:${prenda.tipo}:${prenda.colorHex.toUpperCase()}',
        );
      }
    }
    return buffer.toString();
  }
}

/// Widget de la figura del usuario con sus capas de ropa superpuestas en orden fijo:
/// `bottom → entero → top → outer → pies`.
/// Es 100 % determinista, no cuesta red y reproduce píxel a píxel el SVG de `silueta-prototipo.html`.
class FiguraWidget extends StatelessWidget {
  const FiguraWidget({
    super.key,
    required this.look,
    required this.tono,
    this.alto,
    this.complexion = Complexion.media,
    this.enfocarPies = false,
    this.opacidad = 1.0,
  });

  final Look look;
  final TonoPiel tono;
  final double? alto;
  final Complexion complexion;
  final bool enfocarPies;
  final double opacidad;

  String get firma => FiguraSvgBuilder.firmaDibujo(
        look,
        tono,
        complexion: complexion,
      );

  @override
  Widget build(BuildContext context) {
    Widget figure = AspectRatio(
      aspectRatio: FiguraSvgBuilder.viewBoxWidth / FiguraSvgBuilder.viewBoxHeight,
      child: ValueListenableBuilder<bool>(
        valueListenable: SiluetaAssets.usarArteRealista,
        builder: (context, usarRealista, _) {
          final vectorPainter = CustomPaint(
            key: ValueKey<String>(firma),
            painter: FiguraCustomPainter(
              look: look,
              tono: tono,
              complexion: complexion,
            ),
          );

          if (!usarRealista) {
            return vectorPainter;
          }

          return Stack(
            key: ValueKey<String>(firma),
            fit: StackFit.expand,
            children: [
              // 1. Maniquí realista de estudio (tono × complexión) con respaldo vectorial
              Image.asset(
                SiluetaAssets.maniqui(tono.clave, complexion.clave),
                fit: BoxFit.contain,
                gaplessPlayback: true,
                filterQuality: FilterQuality.medium,
                errorBuilder: (_, __, ___) => vectorPainter,
              ),

              // 2. Capas realistas de prendas en orden fijo: bottom → entero → top → outer → pies
              for (final ranura in ordenCapasPintado)
                if (look.capas.containsKey(ranura))
                  Image.asset(
                    SiluetaAssets.prendaCapa(
                      look.capas[ranura]!.prendaId,
                      look.capas[ranura]!.colorIndice,
                      complexion.clave,
                    ),
                    fit: BoxFit.contain,
                    gaplessPlayback: true,
                    filterQuality: FilterQuality.medium,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  ),
            ],
          );
        },
      ),
    );

    if (opacidad < 1.0) {
      figure = Opacity(opacity: opacidad, child: figure);
    }

    if (enfocarPies) {
      // `.pr .ph.pies .fig{height:250%;align-self:end;margin-bottom:-5%}`
      return LayoutBuilder(
        builder: (context, constraints) {
          final h = constraints.maxHeight.isFinite
              ? constraints.maxHeight
              : (alto ?? 220.0);
          return ClipRect(
            child: Align(
              alignment: const Alignment(0, 1.12),
              child: SizedBox(
                height: h * 2.45,
                child: figure,
              ),
            ),
          );
        },
      );
    }

    if (alto != null) {
      return SizedBox(
        height: alto,
        child: figure,
      );
    }

    return figure;
  }
}

/// Pintor vectorial exacto de `cuerpo(piel)`, `base()` y `PRENDA[tipo](color)` de `silueta-prototipo.html`.
class FiguraCustomPainter extends CustomPainter {
  FiguraCustomPainter({
    required this.look,
    required this.tono,
    this.complexion = Complexion.media,
  });

  final Look look;
  final TonoPiel tono;
  final Complexion complexion;

  static const Color _sombraCuerpo = Color(0x2E000000); // rgba(0,0,0,.18)
  static const Color _sombraPrenda = Color(0x33000000); // rgba(0,0,0,.20)
  static const Color _luzPrenda = Color(0x24FFFFFF); // rgba(255,255,255,.14)

  // Paths pre-compilados idénticos al prototipo HTML
  static final Path _pCuello = _svgPath('M118 74 h24 v18 c-4 4 -20 4 -24 0 z');
  static final Path _pCuelloSombra =
      _svgPath('M118 74 h24 v8 c-4 4 -20 4 -24 0 z');
  static final Path _pBrazoIzq = _svgPath(
    'M56 116 C42 144 35 182 33 222 C31 252 33 282 37 302 L53 302 '
    'C51 280 51 250 53 222 C55 184 61 148 72 120 Z',
  );
  static final Path _pBrazoDer = _svgPath(
    'M204 116 C218 144 225 182 227 222 C229 252 227 282 223 302 L207 302 '
    'C209 280 209 250 207 222 C205 184 199 148 188 120 Z',
  );
  static final Path _pTorso = _svgPath(
    'M102 84 C82 88 64 96 57 112 C54 138 62 172 86 200 '
    'C78 220 74 244 75 268 C76 290 84 303 94 307 '
    'L166 307 C176 303 184 290 185 268 C186 244 182 220 174 200 '
    'C198 172 206 138 203 112 C196 96 178 88 158 84 Z',
  );
  static final Path _pPiernaIzq = _svgPath(
    'M96 306 C90 350 88 400 90 440 C92 490 96 540 98 562 L120 562 '
    'C120 538 122 490 124 440 C126 400 128 350 128 306 Z',
  );
  static final Path _pPiernaDer = _svgPath(
    'M132 306 C132 350 134 400 136 440 C138 490 140 538 140 562 L162 562 '
    'C164 540 168 490 170 440 C172 400 170 350 164 306 Z',
  );
  static final Path _pDefIzq = _svgPath(
    'M57 112 C54 138 62 172 86 200 L80 203 C58 174 50 138 53 114 Z',
  );
  static final Path _pDefDer = _svgPath(
    'M203 112 C206 138 198 172 174 200 L180 203 C202 174 210 138 207 114 Z',
  );
  static final Path _pDefEntrePiernas = _svgPath('M128 306 h4 v256 h-4 z');

  // Ropa interior neutra (`base()`)
  static final Path _pBaseAbajo1 = _svgPath(
    'M86 200 C78 220 74 244 75 268 C76 290 84 303 94 307 L166 307 '
    'C176 303 184 290 185 268 C186 244 182 220 174 200 '
    'C150 212 110 212 86 200 Z',
  );
  static final Path _pBaseAbajo2 = _svgPath(
    'M94 307 L126 307 C126 330 122 348 118 362 L96 362 C92 344 92 322 94 307 Z '
    'M134 307 L166 307 C168 322 168 344 164 362 L142 362 C138 348 134 330 134 307 Z',
  );
  static final Path _pBaseCinturaSombra = _svgPath(
    'M86 200 C110 212 150 212 174 200 L176 210 C150 222 110 222 84 210 Z',
  );
  static final Path _pBaseArriba = _svgPath(
    'M90 134 C104 142 156 142 170 134 C172 152 168 166 160 172 '
    'C148 178 112 178 100 172 C92 166 88 152 90 134 Z',
  );

  // Prendas (`PRENDA`)
  static final Path _pCamisetaBase = _svgPath(
    'M52 104 C60 98 76 94 92 94 C100 106 160 106 168 94 C184 94 200 98 208 104 '
    'C216 120 220 140 222 158 L196 166 C194 150 190 136 186 126 '
    'C188 160 190 200 190 232 C160 240 100 240 70 232 '
    'C70 200 72 160 74 126 C70 136 66 150 64 166 L38 158 '
    'C40 140 44 120 52 104 Z',
  );
  static final Path _pCamisetaCuello = _svgPath(
    'M92 94 C100 106 160 106 168 94 C162 112 98 112 92 94 Z',
  );
  static final Path _pCamisetaLuz = _svgPath(
    'M74 126 C72 160 70 200 70 232 C86 236 96 237 104 238 C100 200 100 158 102 118 Z',
  );

  static final Path _pCamisaBase = _svgPath(
    'M52 104 C60 98 76 94 92 94 L112 110 L148 110 L168 94 C184 94 200 98 208 104 '
    'C218 126 224 160 226 196 L198 204 C196 178 192 150 186 130 '
    'C188 168 190 212 190 244 C160 252 100 252 70 244 '
    'C70 212 72 168 74 130 C68 150 64 178 62 204 L34 196 '
    'C36 160 42 126 52 104 Z',
  );
  static final Path _pCamisaCuello = _svgPath(
    'M92 94 L112 110 L126 110 L108 96 Z M168 94 L148 110 L134 110 L152 96 Z',
  );
  static final Path _pCamisaCartera = _svgPath('M128 110 h4 v134 h-4 z');

  static final Path _pHoodieBase = _svgPath(
    'M48 106 C58 98 76 92 94 92 C100 108 160 108 166 92 C184 92 202 98 212 106 '
    'C222 130 228 166 230 204 L200 212 C198 184 194 156 188 134 '
    'C190 176 192 220 192 252 C160 262 100 262 68 252 '
    'C68 220 70 176 72 134 C66 156 62 184 60 212 L30 204 '
    'C32 166 38 130 48 106 Z',
  );
  static final Path _pHoodieCapucha = _svgPath(
    'M94 92 C104 118 156 118 166 92 C178 100 182 116 176 128 '
    'C156 140 104 140 84 128 C78 116 82 100 94 92 Z',
  );
  static final Path _pHoodieBolsillo = _svgPath(
    'M104 206 h52 v26 a8 8 0 0 1-8 8 h-36 a8 8 0 0 1-8-8 z',
  );
  static final Path _pHoodiePretina = _svgPath(
    'M68 244 C100 254 160 254 192 244 L192 252 C160 262 100 262 68 252 Z',
  );

  static final Path _pAbrigoIzq = _svgPath(
    'M46 104 C58 96 78 90 96 90 L116 112 L116 470 L58 470 '
    'C48 406 40 300 38 204 C36 162 40 128 46 104 Z',
  );
  static final Path _pAbrigoDer = _svgPath(
    'M214 104 C202 96 182 90 164 90 L144 112 L144 470 L202 470 '
    'C212 406 220 300 222 204 C224 162 220 128 214 104 Z',
  );
  static final Path _pAbrigoSolapa = _svgPath(
    'M96 90 L116 112 L104 118 L86 98 Z M164 90 L144 112 L156 118 L174 98 Z',
  );
  static final Path _pAbrigoLuz = _svgPath(
    'M46 104 C40 128 36 162 38 204 C40 300 48 406 58 470 L76 470 '
    'C68 404 62 300 60 206 C58 164 60 130 64 110 Z',
  );

  static final Path _pSacoIzq = _svgPath(
    'M50 104 C60 96 78 92 96 92 L120 118 L120 330 L62 330 '
    'C52 280 46 200 44 150 C43 128 46 114 50 104 Z',
  );
  static final Path _pSacoDer = _svgPath(
    'M210 104 C200 96 182 92 164 92 L140 118 L140 330 L198 330 '
    'C208 280 214 200 216 150 C217 128 214 114 210 104 Z',
  );
  static final Path _pSacoSolapa = _svgPath(
    'M96 92 L120 118 L106 126 L84 100 Z M164 92 L140 118 L154 126 L176 100 Z',
  );
  static final Path _pSacoLuz = _svgPath(
    'M50 104 C46 114 43 128 44 150 C46 200 52 280 62 330 L78 330 '
    'C70 278 64 200 62 152 C61 130 64 116 68 108 Z',
  );

  static final Path _pPantalonBase = _svgPath(
    'M66 228 C64 250 66 275 70 300 C74 350 76 420 78 480 C80 520 82 548 84 566 '
    'L122 566 C122 540 124 490 126 430 C127 380 128 340 130 310 '
    'C132 340 133 380 134 430 C136 490 138 540 138 566 '
    'L176 566 C178 548 180 520 182 480 C184 420 186 350 190 300 '
    'C194 275 196 250 194 228 Z',
  );
  static final Path _pPantalonLuz = _svgPath(
    'M66 228 C64 250 66 275 70 300 C74 350 76 420 78 480 C80 520 82 548 84 566 '
    'L96 566 C94 544 92 512 90 474 C88 414 86 346 84 298 C82 272 82 248 84 230 Z',
  );
  static final Path _pPantalonSombra = _svgPath(
    'M66 228 C98 238 162 238 194 228 L195 244 C162 254 98 254 65 244 Z',
  );

  static final Path _pJeanBase = _svgPath(
    'M64 226 C62 250 64 276 68 302 C72 352 74 422 76 482 C78 522 80 550 82 568 '
    'L124 568 C124 542 126 492 128 432 C129 382 130 342 130 312 '
    'C130 342 131 382 132 432 C134 492 136 542 136 568 '
    'L178 568 C180 550 182 522 184 482 C186 422 188 352 192 302 '
    'C196 276 198 250 196 226 Z',
  );
  static final Path _pJeanSombra = _svgPath(
    'M64 226 C96 236 164 236 196 226 L197 242 C164 252 96 252 63 242 Z',
  );
  static final Path _pJeanCosturaIzq =
      _svgPath('M86 246 C82 320 80 440 84 560');
  static final Path _pJeanCosturaDer =
      _svgPath('M174 246 C178 320 180 440 176 560');
  static final Path _pJeanPliegue =
      _svgPath('M110 244 C106 300 104 400 106 520');

  static final Path _pFaldaBase = _svgPath(
    'M70 226 C68 246 66 262 62 282 C54 318 44 356 36 384 '
    'C70 400 190 400 224 384 C216 356 206 318 198 282 '
    'C194 262 192 246 190 226 Z',
  );
  static final Path _pFaldaLuz = _svgPath(
    'M70 226 C68 246 66 262 62 282 C54 318 44 356 36 384 C50 390 62 393 74 395 '
    'C78 356 82 300 86 230 Z',
  );
  static final Path _pFaldaSombra = _svgPath(
    'M70 226 C100 236 160 236 190 226 L191 240 C160 250 100 250 69 240 Z',
  );

  static final Path _pVestidoBase = _svgPath(
    'M52 104 C60 98 76 94 92 94 C100 106 160 106 168 94 C184 94 200 98 208 104 '
    'C216 120 220 140 222 158 L196 166 C194 150 190 136 186 126 '
    'C188 156 190 184 190 206 C196 250 204 320 210 400 '
    'C176 416 84 416 50 400 C56 320 64 250 70 206 '
    'C70 184 72 156 74 126 C70 136 66 150 64 166 L38 158 '
    'C40 140 44 120 52 104 Z',
  );
  static final Path _pVestidoCintura = _svgPath(
    'M70 206 C100 216 160 216 190 206 C190 212 190 216 190 220 '
    'C160 230 100 230 70 220 Z',
  );
  static final Path _pVestidoLuz = _svgPath(
    'M74 126 C72 156 70 184 70 206 C64 250 56 320 50 400 C62 406 72 409 82 411 '
    'C86 330 92 254 98 206 C98 180 100 150 102 118 Z',
  );

  static final Path _pZapatillaIzq = _svgPath(
    'M88 560 C86 572 88 582 98 584 L124 584 C130 582 130 572 126 562 '
    'C116 566 98 566 88 560 Z',
  );
  static final Path _pZapatillaDer = _svgPath(
    'M134 562 C130 572 130 582 136 584 L162 584 C172 582 174 572 172 560 '
    'C162 566 144 566 134 562 Z',
  );
  static final Path _pZapatillaSuela =
      _svgPath('M86 578 h44 v7 h-44 z M130 578 h44 v7 h-44 z');

  static final Path _pBotaIzq = _svgPath(
    'M90 520 C86 548 86 572 96 580 L124 580 C130 576 130 556 128 522 Z',
  );
  static final Path _pBotaDer = _svgPath(
    'M132 522 C130 556 130 576 136 580 L164 580 C174 572 174 548 170 520 Z',
  );
  static final Path _pBotaSuela =
      _svgPath('M88 572 h44 v9 h-44 z M128 572 h44 v9 h-44 z');

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    final sx = size.width / FiguraSvgBuilder.viewBoxWidth;
    final sy = size.height / FiguraSvgBuilder.viewBoxHeight;
    canvas.scale(sx, sy);

    if (complexion != Complexion.media) {
      canvas.translate(130, 0);
      canvas.scale(complexion.factorAncho, 1.0);
      canvas.translate(-130, 0);
    }

    // 0. Sombra en el piso: <ellipse cx="130" cy="600" rx="86" ry="11" fill="#000" opacity=".3"/>
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(130, 600), width: 172, height: 22),
      Paint()..color = const Color(0x4D000000),
    );

    // 1. Cuerpo sin rostro (`cuerpo(piel)`)
    final pPiel = Paint()..color = tono.color;
    final pSombra = Paint()..color = _sombraCuerpo;

    canvas.drawOval(
      Rect.fromCenter(center: const Offset(130, 50), width: 52, height: 64),
      pPiel,
    );
    canvas.drawPath(_pCuello, pPiel);
    canvas.drawPath(_pCuelloSombra, pSombra);
    canvas.drawPath(_pBrazoIzq, pPiel);
    canvas.drawPath(_pBrazoDer, pPiel);
    canvas.drawPath(_pTorso, pPiel);
    canvas.drawPath(_pPiernaIzq, pPiel);
    canvas.drawPath(_pPiernaDer, pPiel);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(107, 571), width: 34, height: 20),
      pPiel,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(153, 571), width: 34, height: 20),
      pPiel,
    );
    canvas.drawPath(_pDefIzq, pSombra);
    canvas.drawPath(_pDefDer, pSombra);
    canvas.drawPath(_pDefEntrePiernas, pSombra);

    // 2. Ropa interior neutra (`base()`)
    final pBase = Paint()..color = SiluetaColores.baseInterior;
    canvas.drawPath(_pBaseAbajo1, pBase);
    canvas.drawPath(_pBaseAbajo2, pBase);
    canvas.drawPath(_pBaseCinturaSombra, pSombra);
    canvas.drawPath(_pBaseArriba, pBase);

    // 3. Capas de prendas en orden fijo: bottom → entero → top → outer → pies
    for (final ranura in ordenCapasPintado) {
      final prenda = look.capas[ranura];
      if (prenda == null) continue;
      _pintarPrenda(canvas, prenda.tipo, SiluetaColores.desdeHex(prenda.colorHex));
    }

    canvas.restore();
  }

  void _pintarPrenda(Canvas canvas, String tipo, Color color) {
    final pColor = Paint()..color = color;
    final pSombra = Paint()..color = _sombraPrenda;
    final pLuz = Paint()..color = _luzPrenda;

    switch (tipo) {
      case 'camiseta':
        canvas.drawPath(_pCamisetaBase, pColor);
        canvas.drawPath(_pCamisetaCuello, pSombra);
        canvas.drawPath(_pCamisetaLuz, pLuz);
      case 'camisa':
        canvas.drawPath(_pCamisaBase, pColor);
        canvas.drawPath(_pCamisaCuello, pSombra);
        canvas.drawPath(_pCamisaCartera, pSombra);
        final pBoton = Paint()..color = const Color(0x73FFFFFF);
        canvas.drawCircle(const Offset(130, 140), 2.4, pBoton);
        canvas.drawCircle(const Offset(130, 172), 2.4, pBoton);
        canvas.drawCircle(const Offset(130, 204), 2.4, pBoton);
      case 'hoodie':
        canvas.drawPath(_pHoodieBase, pColor);
        canvas.drawPath(_pHoodieCapucha, pSombra);
        canvas.drawPath(_pHoodieBolsillo, pSombra);
        canvas.drawPath(_pHoodiePretina, pSombra);
      case 'abrigo':
        canvas.drawPath(_pAbrigoIzq, pColor);
        canvas.drawPath(_pAbrigoDer, pColor);
        canvas.drawPath(_pAbrigoSolapa, pSombra);
        canvas.drawPath(_pAbrigoLuz, pLuz);
        final pBotonOsc = Paint()..color = const Color(0x4D000000);
        canvas.drawCircle(const Offset(122, 188), 3.2, pBotonOsc);
        canvas.drawCircle(const Offset(122, 254), 3.2, pBotonOsc);
        canvas.drawCircle(const Offset(122, 320), 3.2, pBotonOsc);
      case 'saco':
        canvas.drawPath(_pSacoIzq, pColor);
        canvas.drawPath(_pSacoDer, pColor);
        canvas.drawPath(_pSacoSolapa, pSombra);
        canvas.drawPath(_pSacoLuz, pLuz);
      case 'pantalon':
        canvas.drawPath(_pPantalonBase, pColor);
        canvas.drawPath(_pPantalonLuz, pLuz);
        canvas.drawPath(_pPantalonSombra, pSombra);
      case 'jean':
        canvas.drawPath(_pJeanBase, pColor);
        canvas.drawPath(_pJeanSombra, pSombra);
        final pCostura = Paint()
          ..color = const Color(0x4DFFFFFF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4;
        _drawDashed(canvas, _pJeanCosturaIzq, pCostura, 4, 4);
        _drawDashed(canvas, _pJeanCosturaDer, pCostura, 4, 4);
        canvas.drawPath(
          _pJeanPliegue,
          Paint()
            ..color = const Color(0x40000000)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0,
        );
      case 'falda':
        canvas.drawPath(_pFaldaBase, pColor);
        canvas.drawPath(_pFaldaLuz, pLuz);
        canvas.drawPath(_pFaldaSombra, pSombra);
      case 'vestido':
        canvas.drawPath(_pVestidoBase, pColor);
        canvas.drawPath(_pCamisetaCuello, pSombra);
        canvas.drawPath(_pVestidoCintura, pSombra);
        canvas.drawPath(_pVestidoLuz, pLuz);
      case 'zapatilla':
        canvas.drawPath(_pZapatillaIzq, pColor);
        canvas.drawPath(_pZapatillaDer, pColor);
        canvas.drawPath(
          _pZapatillaSuela,
          Paint()..color = const Color(0x80FFFFFF),
        );
      case 'bota':
        canvas.drawPath(_pBotaIzq, pColor);
        canvas.drawPath(_pBotaDer, pColor);
        canvas.drawPath(
          _pBotaSuela,
          Paint()..color = const Color(0x66000000),
        );
    }
  }

  void _drawDashed(
    Canvas canvas,
    Path path,
    Paint paint,
    double dash,
    double gap,
  ) {
    for (final metric in path.computeMetrics()) {
      var dist = 0.0;
      while (dist < metric.length) {
        final next = (dist + dash).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(dist, next), paint);
        dist += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant FiguraCustomPainter oldDelegate) {
    return oldDelegate.look != look ||
        oldDelegate.tono != tono ||
        oldDelegate.complexion != complexion;
  }
}
