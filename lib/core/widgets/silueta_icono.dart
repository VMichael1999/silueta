import 'package:flutter/material.dart';
import 'package:path_parsing/path_parsing.dart';
import 'package:silueta/core/tema/colores.dart';

Path _p(String d) {
  final path = Path();
  writeSvgPathDataToPath(d, _IconPathProxy(path));
  return path;
}

class _IconPathProxy extends PathProxy {
  _IconPathProxy(this.path);
  final Path path;

  @override
  void close() => path.close();

  @override
  void cubicTo(double x1, double y1, double x2, double y2, double x3, double y3) =>
      path.cubicTo(x1, y1, x2, y2, x3, y3);

  @override
  void lineTo(double x, double y) => path.lineTo(x, y);

  @override
  void moveTo(double x, double y) => path.moveTo(x, y);
}

/// Los 39 iconos lineales de `silueta-prototipo.html` en grilla de 24×24,
/// trazo uniforme (1.6 px por defecto) y terminaciones redondeadas.
class SiluetaIcono extends StatelessWidget {
  const SiluetaIcono(
    this.nombre, {
    super.key,
    this.size = 22,
    this.color = SiluetaColores.ink,
    this.strokeWidth = 1.6,
    this.relleno = false,
  });

  final String nombre;
  final double size;
  final Color color;
  final double strokeWidth;
  final bool relleno;

  @override
  Widget build(BuildContext context) {
    final limpio = nombre.startsWith('i-') ? nombre : 'i-$nombre';
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _SiluetaIconoPainter(
          id: limpio,
          color: color,
          strokeWidth: strokeWidth,
          relleno: relleno,
        ),
      ),
    );
  }
}

class _SiluetaIconoPainter extends CustomPainter {
  const _SiluetaIconoPainter({
    required this.id,
    required this.color,
    required this.strokeWidth,
    required this.relleno,
  });

  final String id;
  final Color color;
  final double strokeWidth;
  final bool relleno;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24.0, size.height / 24.0);

    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    switch (id) {
      case 'i-back':
        canvas.drawPath(_p('M15 19l-7-7 7-7'), stroke);
      case 'i-chev':
        canvas.drawPath(_p('M9 18l6-6-6-6'), stroke);
      case 'i-left':
        canvas.drawPath(_p('M15 18l-6-6 6-6'), stroke);
      case 'i-down':
        canvas.drawPath(_p('M6 9l6 6 6-6'), stroke);
      case 'i-close':
        canvas.drawPath(_p('M18 6L6 18M6 6l12 12'), stroke);
      case 'i-plus':
        canvas.drawPath(_p('M12 5v14M5 12h14'), stroke);
      case 'i-minus':
        canvas.drawPath(_p('M5 12h14'), stroke);
      case 'i-check':
        canvas.drawPath(_p('M20 6L9 17l-5-5'), stroke);
      case 'i-figura':
        canvas.drawCircle(const Offset(12, 4.6), 2.6, stroke);
        canvas.drawPath(
          _p('M8 9.4h8l1.2 6.2h-2.4L14 22h-4l-.8-6.4H6.8z'),
          stroke,
        );
      case 'i-percha':
        canvas.drawPath(
          _p('M12 3a2.4 2.4 0 0 0-1.4 4.3V9L3 14.2A1.6 1.6 0 0 0 3.9 17h16.2a1.6 1.6 0 0 0 .9-2.8L13.4 9V7.3'),
          stroke,
        );
      case 'i-marcador':
        final p = _p('M6 3.5h12a1 1 0 0 1 1 1V21l-7-4-7 4V4.5a1 1 0 0 1 1-1z');
        if (relleno) canvas.drawPath(p, fill);
        canvas.drawPath(p, stroke);
      case 'i-bolsa':
        canvas.drawPath(
          _p('M5 8h14l-1 12H6zM9 8V6a3 3 0 0 1 6 0v2'),
          stroke,
        );
      case 'i-user':
        canvas.drawCircle(const Offset(12, 8), 4, stroke);
        canvas.drawPath(_p('M4.5 20a7.5 7.5 0 0 1 15 0'), stroke);
      case 'i-camara':
        canvas.drawPath(
          _p('M3.5 7.5h3.2l1.4-2.2h7.8l1.4 2.2h3.2v12h-17z'),
          stroke,
        );
        canvas.drawCircle(const Offset(12, 13.2), 3.8, stroke);
      case 'i-chispa':
        canvas.drawPath(
          _p('M12 2.5l1.9 5.6 5.6 1.9-5.6 1.9L12 17.5l-1.9-5.6-5.6-1.9 5.6-1.9z'),
          stroke,
        );
        canvas.drawPath(
          _p('M19 16.5l.8 2.2 2.2.8-2.2.8-.8 2.2-.8-2.2-2.2-.8 2.2-.8z'),
          stroke,
        );
      case 'i-regla':
        canvas.drawPath(_p('M2.6 8.4h18.8v7.2H2.6z'), stroke);
        canvas.drawPath(
          _p('M6.4 8.4v3M10 8.4v2M13.6 8.4v3M17.2 8.4v2'),
          stroke,
        );
      case 'i-lupa':
        canvas.drawCircle(const Offset(11, 11), 7, stroke);
        canvas.drawPath(_p('M20 20l-3.5-3.5'), stroke);
      case 'i-filtro':
        canvas.drawPath(_p('M3 6h18M6.5 12h11M10 18h4'), stroke);
      case 'i-comparar':
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(3, 4, 18, 16),
            const Radius.circular(2.5),
          ),
          stroke,
        );
        canvas.drawPath(_p('M12 4v16'), stroke);
        canvas.drawPath(
          _p('M12 12l-3-2.4v4.8zM12 12l3-2.4v4.8z'),
          fill,
        );
      case 'i-mail':
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(3, 5, 18, 14),
            const Radius.circular(2.5),
          ),
          stroke,
        );
        canvas.drawPath(_p('M3.5 7l8.5 6 8.5-6'), stroke);
      case 'i-lock':
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(4.5, 10.5, 15, 10),
            const Radius.circular(2.5),
          ),
          stroke,
        );
        canvas.drawPath(_p('M8 10.5V7.5a4 4 0 0 1 8 0v3'), stroke);
      case 'i-eye':
        canvas.drawPath(
          _p('M2.5 12S6 5.8 12 5.8 21.5 12 21.5 12 18 18.2 12 18.2 2.5 12 2.5 12z'),
          stroke,
        );
        canvas.drawCircle(const Offset(12, 12), 3, stroke);
      case 'i-eyeoff':
        canvas.drawPath(
          _p('M10.6 6.1A8.5 8.5 0 0 1 12 6c6 0 9.5 6 9.5 6a16 16 0 0 1-3.3 3.9M6.4 7.6A16 16 0 0 0 2.5 12S6 18 12 18a8.9 8.9 0 0 0 3.6-.7'),
          stroke,
        );
        canvas.drawPath(_p('M3 3l18 18'), stroke);
      case 'i-pin':
        canvas.drawPath(
          _p('M12 21s7-6.2 7-11a7 7 0 1 0-14 0c0 4.8 7 11 7 11z'),
          stroke,
        );
        canvas.drawCircle(const Offset(12, 10), 2.6, stroke);
      case 'i-tarjeta':
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(2.5, 5.5, 19, 13),
            const Radius.circular(2.6),
          ),
          stroke,
        );
        canvas.drawPath(_p('M2.5 10h19'), stroke);
      case 'i-caja':
        canvas.drawPath(
          _p('M3 8.2L12 4l9 4.2V17L12 21l-9-4z'),
          stroke,
        );
        canvas.drawPath(_p('M3 8.2L12 12l9-3.8M12 12v9'), stroke);
      case 'i-camion':
        canvas.drawPath(_p('M2.5 6.5h11v9h-11z'), stroke);
        canvas.drawPath(_p('M13.5 9.5h4l3 3v3h-7z'), stroke);
        canvas.drawCircle(const Offset(6.5, 17.5), 2, stroke);
        canvas.drawCircle(const Offset(17, 17.5), 2, stroke);
      case 'i-volver':
        canvas.drawPath(
          _p('M3.5 12a8.5 8.5 0 1 0 2.5-6L3.5 8.5'),
          stroke,
        );
        canvas.drawPath(_p('M3.5 3.5v5h5'), stroke);
      case 'i-campana':
        canvas.drawPath(
          _p('M6 10a6 6 0 0 1 12 0c0 4 1.6 6 1.6 6H4.4S6 14 6 10z'),
          stroke,
        );
        canvas.drawPath(_p('M10 19.5a2.2 2.2 0 0 0 4 0'), stroke);
      case 'i-escudo':
        canvas.drawPath(
          _p('M12 3l8 3v6c0 5-3.4 8-8 9-4.6-1-8-4-8-9V6z'),
          stroke,
        );
        canvas.drawPath(_p('M9 12l2.2 2.2L15.5 10'), stroke);
      case 'i-basura':
        canvas.drawPath(
          _p('M4 7h16M9.5 7V5h5v2M6.5 7l1 13h9l1-13'),
          stroke,
        );
      case 'i-editar':
        canvas.drawPath(
          _p('M4 20h4L19 9a2.4 2.4 0 0 0-3.4-3.4L4.6 16.6z'),
          stroke,
        );
      case 'i-salir':
        canvas.drawPath(
          _p('M15 17l5-5-5-5M20 12H9M11 4H6a2 2 0 0 0-2 2v12a2 2 0 0 0 2 2h5'),
          stroke,
        );
      case 'i-estrella':
        final p = _p(
          'M12 3.6l2.5 5.2 5.6.8-4 4 .9 5.6-5-2.7-5 2.7.9-5.6-4-4 5.6-.8z',
        );
        if (relleno) canvas.drawPath(p, fill);
        canvas.drawPath(p, stroke);
      case 'i-corazon':
        final p = _p(
          'M12 20s-7-4.4-7-9.3A4.2 4.2 0 0 1 12 7.8a4.2 4.2 0 0 1 7 2.9C19 15.6 12 20 12 20z',
        );
        if (relleno) canvas.drawPath(p, fill);
        canvas.drawPath(p, stroke);
      case 'i-compartir':
        canvas.drawPath(_p('M12 15.5V3.5M8 7l4-3.5L16 7'), stroke);
        canvas.drawPath(_p('M5 13v7.5h14V13'), stroke);
      case 'i-alerta':
        canvas.drawCircle(const Offset(12, 12), 9, stroke);
        canvas.drawPath(_p('M12 7.5v5.5M12 16.3v.2'), stroke);
      case 'i-apple':
        canvas.drawPath(
          _p('M16.3 12.6c0-2.4 2-3.6 2.1-3.6-1.1-1.7-2.9-1.9-3.5-1.9-1.5-.2-2.9.9-3.6.9s-1.9-.9-3.1-.8c-1.6 0-3.1.9-3.9 2.3-1.7 2.9-.4 7.2 1.2 9.5.8 1.1 1.8 2.4 3 2.4 1.2 0 1.7-.8 3.1-.8s1.9.8 3.1.7c1.3 0 2.1-1.2 2.9-2.3.9-1.3 1.3-2.6 1.3-2.7-.1 0-2.6-1-2.6-3.7z'),
          fill,
        );
        canvas.drawPath(
          _p('M14.2 5.4c.7-.8 1.1-1.9 1-3-1 0-2.2.7-2.9 1.5-.6.7-1.1 1.8-1 2.9 1.1.1 2.2-.6 2.9-1.4z'),
          fill,
        );
      case 'i-google':
        canvas.drawPath(
          _p('M21.6 12.2c0-.7-.1-1.3-.2-1.9H12v3.7h5.4a4.6 4.6 0 0 1-2 3v2.5h3.2c1.9-1.7 3-4.3 3-7.3z'),
          fill,
        );
        canvas.drawPath(
          _p('M12 22c2.7 0 5-.9 6.6-2.5l-3.2-2.5a6 6 0 0 1-9-3.1H3.1v2.6A10 10 0 0 0 12 22z'),
          Paint()..color = color.withValues(alpha: 0.75),
        );
        canvas.drawPath(
          _p('M6.4 13.9a6 6 0 0 1 0-3.8V7.5H3.1a10 10 0 0 0 0 9z'),
          Paint()..color = color.withValues(alpha: 0.5),
        );
        canvas.drawPath(
          _p('M12 5.9c1.5 0 2.8.5 3.8 1.5l2.8-2.8A10 10 0 0 0 3.1 7.5l3.3 2.6A6 6 0 0 1 12 5.9z'),
          Paint()..color = color.withValues(alpha: 0.9),
        );
      default:
        canvas.drawCircle(const Offset(12, 12), 5, stroke);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SiluetaIconoPainter oldDelegate) {
    return oldDelegate.id != id ||
        oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.relleno != relleno;
  }
}
