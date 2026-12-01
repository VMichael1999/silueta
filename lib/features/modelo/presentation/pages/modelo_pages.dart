import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:path_parsing/path_parsing.dart';
import 'package:silueta/core/di/inyeccion.dart';
import 'package:silueta/core/privacy/privacidad_guard.dart';
import 'package:silueta/core/rutas/nombres_ruta.dart';
import 'package:silueta/core/tema/colores.dart';
import 'package:silueta/core/tema/dimensiones.dart';
import 'package:silueta/core/tema/tipografia.dart';
import 'package:silueta/core/widgets/aviso_flotante.dart';
import 'package:silueta/core/widgets/barra_pestanas.dart';
import 'package:silueta/core/widgets/boton_linea.dart';
import 'package:silueta/core/widgets/boton_primario.dart';
import 'package:silueta/core/widgets/boton_suave.dart';
import 'package:silueta/core/widgets/chip_filtro.dart';
import 'package:silueta/core/widgets/fila_lista.dart';
import 'package:silueta/core/widgets/hoja_inferior.dart';
import 'package:silueta/core/widgets/silueta_icono.dart';
import 'package:silueta/features/probador/presentation/bloc/silueta_app_cubit.dart';

/// 6 · Pantalla `/modelo` — Tu modelo (`#s-modelo` en `silueta-prototipo.html`).
class ModeloPage extends StatefulWidget {
  const ModeloPage({super.key});

  @override
  State<ModeloPage> createState() => _ModeloPageState();
}

class _ModeloPageState extends State<ModeloPage> {
  // Requisito 1 y 5 (Sección 8): sin casilla premarcada para consentimiento ni edad
  bool _consentimientoExplicito = false;
  bool _mayorDe18 = false;

  @override
  void initState() {
    super.initState();
    getIt<PrivacidadGuard>().configurarFlagSecure(true);
  }

  @override
  void dispose() {
    getIt<PrivacidadGuard>().configurarFlagSecure(false);
    super.dispose();
  }

  static const List<(String icono, String titulo, String subtitulo)> _consejos = [
    ('i-lupa', 'Luz de frente', 'Una ventana al frente, nunca a la espalda'),
    ('i-figura', 'De cuerpo entero', 'Desde la cabeza hasta los pies, de frente'),
    ('i-percha', 'Ropa ajustada', 'Para que la silueta se lea bien'),
    ('i-alerta', 'Fondo liso', 'Una pared clara y sin cosas detrás'),
  ];

  void _abrirCamara() {
    getIt<PrivacidadGuard>().registrarConsentimiento(
      consentimiento: true,
      mayorDe18: true,
    );
    context.push(NombresRuta.modeloCamara);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SiluetaColores.bg,
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BarraNavegacionSuperior(
              titulo: 'Tu modelo',
              onAtras: () =>
                  context.canPop() ? context.pop() : context.go(NombresRuta.probador),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'UNA FOTO\nY LISTO',
                    style: SiluetaTipografia.ttl(),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Con una sola foto armamos tu modelo y lo reutilizamos en toda la tienda. '
                    'Cuanto mejor sea la foto, mejor se ve todo lo que te pruebes.',
                    style: SiluetaTipografia.desc(),
                  ),
                ],
              ),
            ),
            GrupoCajaLista(
              titulo: 'Antes de disparar',
              filas: [
                for (final c in _consejos)
                  FilaLista(
                    icono: c.$1,
                    titulo: c.$2,
                    subtitulo: c.$3,
                    alinearArriba: true,
                  ),
              ],
            ),

            // Consentimiento explícito y puerta de edad (Ley 29733 — Sección 8)
            GrupoCajaLista(
              titulo: 'Consentimiento y edad (Ley 29733)',
              filas: [
                FilaLista(
                  icono: _mayorDe18 ? 'i-check' : 'i-user',
                  titulo: 'Confirmo que soy mayor de 18 años',
                  subtitulo: 'La creación de modelo está reservada a mayores de edad',
                  onTap: () => setState(() => _mayorDe18 = !_mayorDe18),
                ),
                FilaLista(
                  icono: _consentimientoExplicito ? 'i-check' : 'i-escudo',
                  titulo: 'Autorizo procesar y descartar mi foto',
                  subtitulo: 'Se deriva la silueta y la fotografía se borra en el acto',
                  onTap: () => setState(
                    () => _consentimientoExplicito = !_consentimientoExplicito,
                  ),
                ),
              ],
            ),

            // Aviso cobalto de privacidad (.res-aviso)
            Container(
              margin: const EdgeInsets.fromLTRB(20, 22, 20, 0),
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
              decoration: BoxDecoration(
                color: SiluetaColores.acs,
                borderRadius: SiluetaDimensiones.br2,
                border: Border.all(color: SiluetaColores.acl, width: 1),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 1),
                    child: SiluetaIcono(
                      'i-escudo',
                      size: 15,
                      color: SiluetaColores.ac2,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: RichText(
                      text: TextSpan(
                        style: SiluetaTipografia.archivo(
                          size: 12,
                          color: SiluetaColores.ac2,
                          height: 1.5,
                        ),
                        children: [
                          const TextSpan(
                            text:
                                'Tu foto se usa solo para armar tu modelo y no se guarda en nuestros servidores. '
                                'Puedes borrarla cuando quieras desde ',
                          ),
                          TextSpan(
                            text: 'Privacidad de mi foto',
                            style: SiluetaTipografia.archivo(
                              size: 12,
                              weight: FontWeight.w600,
                              color: SiluetaColores.ac2,
                            ),
                          ),
                          const TextSpan(text: '.'),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
              child: Column(
                children: [
                  BotonPrimario(
                    texto: 'Tomar la foto',
                    icono: 'i-camara',
                    cobalto: true,
                    onPressed: _abrirCamara,
                  ),
                  const SizedBox(height: 10),
                  BotonLinea(
                    texto: 'Elegir de la galería',
                    onPressed: () => AvisoFlotante.mostrar(
                      context,
                      'Elegir de la galería: pendiente en el prototipo',
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 7 · Pantalla `/modelo/camara` — Cámara con guía y obturador condicionado (`#s-captura`).
/// El obturador está deshabilitado hasta que las tres validaciones se cumplen y la guía se pone verde.
class CamaraPage extends StatefulWidget {
  const CamaraPage({
    super.key,
    this.intervaloValidacion = const Duration(milliseconds: 900),
  });

  final Duration intervaloValidacion;

  @override
  State<CamaraPage> createState() => _CamaraPageState();
}

class _CamaraPageState extends State<CamaraPage> {
  static const List<String> _validaciones = [
    'Cuerpo completo en el marco',
    'Luz pareja, sin contraluz',
    'Fondo despejado',
  ];

  int _encaja = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    getIt<PrivacidadGuard>().configurarFlagSecure(true);
    _timer = Timer.periodic(widget.intervaloValidacion, (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_encaja < _validaciones.length) {
        setState(() => _encaja++);
      } else {
        t.cancel();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    getIt<PrivacidadGuard>().configurarFlagSecure(false);
    super.dispose();
  }

  bool get _listoParaDisparar => _encaja >= _validaciones.length;

  Future<void> _disparar() async {
    if (!_listoParaDisparar) return;
    _timer?.cancel();
    final cubit = context.read<SiluetaAppCubit>();
    await cubit.capturarNuevoModelo(
      consentimientoExplicito: true,
      mayorDe18: true,
    );
    if (!mounted) return;
    AvisoFlotante.mostrar(context, 'Modelo actualizado');
    context.go(NombresRuta.probador);
  }

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.paddingOf(context).top;

    return Scaffold(
      backgroundColor: SiluetaColores.bgCamara,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Fondo radial de cámara (.cam-vista)
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0, -0.16),
                radius: 0.78,
                colors: [
                  Color(0xFF20222A),
                  SiluetaColores.bgCamara,
                ],
              ),
            ),
          ),

          // Botón cerrar arriba a la izquierda
          Positioned(
            left: 20,
            top: topPad > 24 ? topPad + 12 : 42,
            child: BotonRedondoIcono(
              icono: 'i-close',
              semanticLabel: 'Cerrar',
              fondo: Colors.white.withValues(alpha: 0.10),
              onPressed: () =>
                  context.canPop() ? context.pop() : context.go(NombresRuta.modelo),
            ),
          ),

          // Ayuda superior (.cam-ayuda)
          Positioned(
            left: 24,
            right: 24,
            top: topPad > 24 ? topPad + 42 : 76,
            child: Column(
              children: [
                Text(
                  (_listoParaDisparar
                          ? 'Así está perfecto'
                          : 'Acomódate en la guía')
                      .toUpperCase(),
                  textAlign: TextAlign.center,
                  style: SiluetaTipografia.archivo(
                    size: 10,
                    weight: FontWeight.w600,
                    color: SiluetaColores.ac2,
                    letterSpacing: 10 * 0.26,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  _listoParaDisparar
                      ? 'No te muevas y toma la foto.'
                      : 'Da unos pasos atrás hasta que entres completo.',
                  textAlign: TextAlign.center,
                  style: SiluetaTipografia.archivo(
                    size: 14,
                    color: SiluetaColores.ink,
                  ),
                ),
              ],
            ),
          ),

          // Guía de silueta punteada que pasa de cobalto a verde (.cam-guia / .cam-guia.ok)
          Center(
            child: SizedBox(
              width: 220,
              height: 460,
              child: CustomPaint(
                painter: _GuiaCamaraPainter(validada: _listoParaDisparar),
              ),
            ),
          ),

          // Tres validaciones (.cam-lista)
          Positioned(
            left: 24,
            right: 24,
            bottom: 146,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < _validaciones.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 9),
                    child: Row(
                      children: [
                        SiluetaIcono(
                          'i-check',
                          size: 15,
                          color: i < _encaja
                              ? SiluetaColores.ok
                              : SiluetaColores.ink3,
                        ),
                        const SizedBox(width: 9),
                        Text(
                          _validaciones[i],
                          style: SiluetaTipografia.archivo(
                            size: 12.5,
                            color: i < _encaja
                                ? SiluetaColores.ink
                                : SiluetaColores.ink2,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),

          // Pie de cámara con obturador condicionado (.cam-pie / .obtura)
          Positioned(
            left: 0,
            right: 0,
            bottom: 38,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                BotonRedondoIcono(
                  icono: 'i-percha',
                  semanticLabel: 'Galería',
                  fondo: Colors.white.withValues(alpha: 0.10),
                  onPressed: () => AvisoFlotante.mostrar(
                    context,
                    'Galería: pendiente en el prototipo',
                  ),
                ),
                const SizedBox(width: 34),
                Semantics(
                  button: true,
                  enabled: _listoParaDisparar,
                  label: 'Tomar la foto',
                  child: GestureDetector(
                    onTap: _listoParaDisparar ? _disparar : null,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _listoParaDisparar
                            ? SiluetaColores.ink
                            : SiluetaColores.ink3,
                        border: Border.all(
                          color: SiluetaColores.bg,
                          width: 4,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: _listoParaDisparar
                                ? SiluetaColores.ink
                                : SiluetaColores.ink3,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 34),
                BotonRedondoIcono(
                  icono: 'i-volver',
                  semanticLabel: 'Girar',
                  fondo: Colors.white.withValues(alpha: 0.10),
                  onPressed: () => AvisoFlotante.mostrar(
                    context,
                    'Cámara frontal: pendiente en el prototipo',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GuiaCamaraPainter extends CustomPainter {
  const _GuiaCamaraPainter({required this.validada});
  final bool validada;

  static Path _buildPath(String d) {
    final p = Path();
    writeSvgPathDataToPath(d, _GuiaPathProxy(p));
    return p;
  }

  static final Path _torso = _buildPath(
    'M95 92 C72 98 54 110 48 128 C42 158 52 200 76 232 '
    'C68 256 64 284 66 312 C68 338 78 352 92 358 '
    'M158 358 C172 352 182 338 184 312 C186 284 182 256 174 232 '
    'C198 200 208 158 202 128 C196 110 178 98 155 92',
  );
  static final Path _piernas = _buildPath(
    'M92 358 C86 406 84 462 86 504 C88 532 92 548 94 556 '
    'M156 556 C158 548 162 532 164 504 C166 462 164 406 158 358',
  );

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 250.0, size.height / 560.0);

    final paint = Paint()
      ..color = validada
          ? SiluetaColores.ok
          : SiluetaColores.ac2.withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    final headPath = Path()
      ..addOval(
        Rect.fromCenter(center: const Offset(125, 48), width: 60, height: 74),
      );

    if (validada) {
      canvas.drawPath(headPath, paint);
      canvas.drawPath(_torso, paint);
      canvas.drawPath(_piernas, paint);
    } else {
      _drawDashed(canvas, headPath, paint);
      _drawDashed(canvas, _torso, paint);
      _drawDashed(canvas, _piernas, paint);
    }
    canvas.restore();
  }

  void _drawDashed(Canvas canvas, Path path, Paint paint) {
    for (final metric in path.computeMetrics()) {
      var dist = 0.0;
      while (dist < metric.length) {
        final next = (dist + 7.0).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(dist, next), paint);
        dist += 16.0;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _GuiaCamaraPainter oldDelegate) =>
      oldDelegate.validada != validada;
}

class _GuiaPathProxy extends PathProxy {
  _GuiaPathProxy(this.path);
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

/// 8 · Pantalla `/modelo/medidas` — Mis medidas (`#s-medidas` en `silueta-prototipo.html`).
class MedidasPage extends StatelessWidget {
  const MedidasPage({super.key});

  static const List<int> _alturas = [160, 164, 168, 172, 176, 180, 184, 188];
  static const List<int> _pesos = [56, 60, 64, 68, 72, 76, 82, 88];

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<SiluetaAppCubit>();
    final m = cubit.state.modelo;

    return Scaffold(
      backgroundColor: SiluetaColores.bg,
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BarraNavegacionSuperior(
              titulo: 'Mis medidas',
              onAtras: () =>
                  context.canPop() ? context.pop() : context.go(NombresRuta.probador),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'PARA ACERTAR\nLA TALLA',
                    style: SiluetaTipografia.ttl(),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Esto no cambia cómo te ves en el probador: sirve para recomendarte la talla, '
                    'que es lo que de verdad evita una devolución.',
                    style: SiluetaTipografia.desc(),
                  ),
                ],
              ),
            ),

            // Altura
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
              child: Text(
                'ALTURA',
                style: SiluetaTipografia.seccion(color: SiluetaColores.ink3),
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
              child: Row(
                children: [
                  for (var i = 0; i < _alturas.length; i++) ...[
                    ChipFiltro(
                      etiqueta: '${_alturas[i]} cm',
                      seleccionado: m.alturaCm == _alturas[i],
                      onTap: () => cubit.cambiarAltura(_alturas[i]),
                    ),
                    if (i < _alturas.length - 1) const SizedBox(width: 7),
                  ],
                ],
              ),
            ),

            // Peso
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
              child: Text(
                'PESO',
                style: SiluetaTipografia.seccion(color: SiluetaColores.ink3),
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
              child: Row(
                children: [
                  for (var i = 0; i < _pesos.length; i++) ...[
                    ChipFiltro(
                      etiqueta: '${_pesos[i]} kg',
                      seleccionado: m.pesoKg == _pesos[i],
                      onTap: () => cubit.cambiarPeso(_pesos[i]),
                    ),
                    if (i < _pesos.length - 1) const SizedBox(width: 7),
                  ],
                ],
              ),
            ),

            GrupoCajaLista(
              titulo: 'Tus tallas habituales',
              filas: [
                FilaLista(titulo: 'Arriba', tag: m.tallaArriba),
                FilaLista(titulo: 'Abajo', tag: m.tallaAbajo),
                FilaLista(titulo: 'Calzado', tag: m.tallaCalzado),
              ],
            ),

            Container(
              margin: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
              decoration: BoxDecoration(
                color: SiluetaColores.acs,
                borderRadius: SiluetaDimensiones.br2,
                border: Border.all(color: SiluetaColores.acl, width: 1),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 1),
                    child: SiluetaIcono(
                      'i-chispa',
                      size: 15,
                      color: SiluetaColores.ac2,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Con estas medidas te marcamos la talla sugerida en cada ficha, y te avisamos '
                      'cuando una prenda calza distinto de lo habitual.',
                      style: SiluetaTipografia.archivo(
                        size: 12,
                        color: SiluetaColores.ac2,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              child: BotonPrimario(
                texto: 'Guardar',
                onPressed: () {
                  AvisoFlotante.mostrar(context, 'Medidas guardadas');
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go(NombresRuta.probador);
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 9 · Pantalla `/modelo/privacidad` — Privacidad de mi foto (`#s-privacidad` en `silueta-prototipo.html`).
class PrivacidadPage extends StatelessWidget {
  const PrivacidadPage({super.key});

  static const List<(String titulo, String subtitulo)> _puntos = [
    (
      'La foto no se guarda',
      'Se procesa para armar tu modelo y se descarta en el acto',
    ),
    (
      'El modelo sí queda',
      'Guardamos solo la figura derivada, no tu fotografía',
    ),
    (
      'Nada se publica',
      'Ni tu modelo ni lo que te pruebas se comparte con nadie',
    ),
    (
      'Un proveedor externo',
      'El procesamiento lo hace un proveedor de IA que no conserva la imagen',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SiluetaColores.bg,
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BarraNavegacionSuperior(
              titulo: 'Privacidad',
              onAtras: () =>
                  context.canPop() ? context.pop() : context.go(NombresRuta.probador),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'TU FOTO\nES TUYA',
                    style: SiluetaTipografia.ttl(),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Una foto de tu rostro es un dato personal sensible, y la tratamos como tal. '
                    'Esto es exactamente lo que pasa con ella.',
                    style: SiluetaTipografia.desc(),
                  ),
                ],
              ),
            ),
            GrupoCajaLista(
              titulo: 'Qué hacemos',
              filas: [
                for (final p in _puntos)
                  FilaLista(
                    icono: 'i-check',
                    titulo: p.$1,
                    subtitulo: p.$2,
                    alinearArriba: true,
                  ),
              ],
            ),
            GrupoCajaLista(
              titulo: 'Lo que puedes hacer',
              filas: [
                FilaLista(
                  icono: 'i-caja',
                  titulo: 'Descargar mis datos',
                  mostrarChevron: true,
                  onTap: () => AvisoFlotante.mostrar(
                    context,
                    'Descargar mis datos: pendiente en el prototipo',
                  ),
                ),
                FilaLista(
                  icono: 'i-basura',
                  titulo: 'Borrar mi modelo y todo lo generado',
                  colorTitulo: SiluetaColores.mal,
                  onTap: () async {
                    final ok = await HojaInferior.confirmar(
                      context: context,
                      titulo: '¿Borrar tu modelo?',
                      texto:
                          'Se borra la figura y todo lo que te has probado. Tus pedidos no cambian. '
                          'Esto no se puede deshacer.',
                      textoOk: 'Borrar todo',
                    );
                    if (!ok || !context.mounted) return;
                    await context
                        .read<SiluetaAppCubit>()
                        .ejecutarBorradoTotalModelo();
                    if (!context.mounted) return;
                    AvisoFlotante.mostrar(context, 'Modelo borrado');
                    context.go(NombresRuta.modelo);
                  },
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
              child: Text(
                'Escríbenos a privacidad@silueta.store para cualquier consulta sobre tus datos.',
                style: SiluetaTipografia.lbl(height: 1.6),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
