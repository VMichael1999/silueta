import 'package:flutter/material.dart';
import 'package:silueta/core/assets/silueta_assets.dart';
import 'package:silueta/core/figura/figura_svg.dart';
import 'package:silueta/features/modelo/domain/entities/modelo.dart';
import 'package:silueta/features/probador/domain/entities/look.dart';

/// Visor interactivo de giro 3D pre-renderizado (24 fotogramas, cada 15°) para la
/// pantalla de Resultado (`#s-resultado`). Arrastrable horizontalmente con el dedo.
class GiroManiqui3DWidget extends StatefulWidget {
  const GiroManiqui3DWidget({
    super.key,
    required this.look,
    required this.tono,
    this.complexion = Complexion.media,
  });

  final Look look;
  final TonoPiel tono;
  final Complexion complexion;

  @override
  State<GiroManiqui3DWidget> createState() => _GiroManiqui3DWidgetState();
}

class _GiroManiqui3DWidgetState extends State<GiroManiqui3DWidget> {
  int _fotograma = 0;
  double _acumuladoDx = 0.0;

  void _alArrastrar(DragUpdateDetails details) {
    _acumuladoDx += details.delta.dx;
    const pxPorFotograma = 8.0;
    if (_acumuladoDx.abs() >= pxPorFotograma) {
      final pasos = (_acumuladoDx / pxPorFotograma).truncate();
      _acumuladoDx -= pasos * pxPorFotograma;
      setState(() {
        _fotograma = ((_fotograma + pasos) % SiluetaAssets.giroFotogramas +
                SiluetaAssets.giroFotogramas) %
            SiluetaAssets.giroFotogramas;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final angulo = _fotograma * 15;
    final norm = (angulo <= 180 ? angulo : angulo - 360) / 180.0;
    final escalaHorizontal = (1.0 - norm.abs() * 0.22).clamp(0.76, 1.0);

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragUpdate: _alArrastrar,
      child: Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()..scale(escalaHorizontal, 1.0),
        child: FiguraWidget(
          look: widget.look,
          tono: widget.tono,
          complexion: widget.complexion,
        ),
      ),
    );
  }
}
