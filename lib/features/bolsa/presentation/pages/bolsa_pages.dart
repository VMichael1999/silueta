import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:silueta/core/figura/figura_svg.dart';
import 'package:silueta/core/rutas/nombres_ruta.dart';
import 'package:silueta/core/tema/colores.dart';
import 'package:silueta/core/tema/dimensiones.dart';
import 'package:silueta/core/tema/tipografia.dart';
import 'package:silueta/core/widgets/aviso_flotante.dart';
import 'package:silueta/core/widgets/barra_pestanas.dart';
import 'package:silueta/core/widgets/boton_primario.dart';
import 'package:silueta/core/widgets/boton_suave.dart';
import 'package:silueta/core/widgets/estado_vacio.dart';
import 'package:silueta/core/widgets/etiqueta_ceja.dart';
import 'package:silueta/core/widgets/fila_lista.dart';
import 'package:silueta/core/widgets/fila_opcion.dart';
import 'package:silueta/core/widgets/hoja_inferior.dart';
import 'package:silueta/core/widgets/silueta_icono.dart';
import 'package:silueta/features/bolsa/domain/entities/pedido.dart';
import 'package:silueta/features/probador/domain/entities/look.dart';
import 'package:silueta/features/probador/presentation/bloc/silueta_app_cubit.dart';

/// 17 · Pantalla `/bolsa` — Tu bolsa (`#s-bolsa` en `silueta-prototipo.html`).
class BolsaPage extends StatelessWidget {
  const BolsaPage({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<SiluetaAppCubit>();
    final state = cubit.state;
    final lineas = state.bolsa;
    final hay = lineas.isNotEmpty;

    final subtotal = state.totalesBolsa.subtotal;
    final envioGratis = subtotal >= 150.0;
    final envio = hay ? (envioGratis ? 0.0 : 9.0) : 0.0;
    final total = subtotal + envio;

    return Scaffold(
      backgroundColor: SiluetaColores.bg,
      body: Stack(
        fit: StackFit.expand,
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 200),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BarraNavegacionSuperior(
                  titulo: 'Tu bolsa',
                  onAtras: () => context.canPop()
                      ? context.pop()
                      : context.go(NombresRuta.probador),
                  accionDerecha: hay
                      ? BotonRedondoIcono(
                          icono: 'i-basura',
                          semanticLabel: 'Vaciar',
                          onPressed: () async {
                            final ok = await HojaInferior.confirmar(
                              context: context,
                              titulo: '¿Vaciar la bolsa?',
                              texto:
                                  'Se quitan las ${state.totalesBolsa.cantidadItems} prendas que tienes elegidas.',
                              textoOk: 'Vaciar',
                            );
                            if (!ok || !context.mounted) return;
                            await cubit.vaciarTodaLaBolsa();
                            if (!context.mounted) return;
                            AvisoFlotante.mostrar(context, 'Bolsa vacía');
                          },
                        )
                      : null,
                ),
                if (!hay)
                  EstadoVacio(
                    icono: 'i-bolsa',
                    titulo: 'La bolsa está vacía',
                    descripcion:
                        'Pruébate algo en el probador y agrégalo desde ahí.',
                    textoBoton: 'Ver la tienda',
                    onBotonTap: () => context.go(NombresRuta.tienda),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var i = 0; i < lineas.length; i++)
                          _ItemBolsaWidget(indice: i),
                        const SizedBox(height: 20),
                        _FilaResumenBolsa(
                          etiqueta: 'Subtotal',
                          valor: SiluetaDimensiones.usd(subtotal),
                        ),
                        _FilaResumenBolsa(
                          etiqueta: 'Envío',
                          valor: envioGratis
                              ? 'Gratis'
                              : SiluetaDimensiones.usd(9),
                        ),
                        _FilaTotalBolsa(
                          etiqueta: 'Total',
                          valor: SiluetaDimensiones.usd(total),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Devolución gratis dentro de 30 días. Si la talla no te queda, te mandamos la otra sin costo.',
                          style: SiluetaTipografia.lbl(height: 1.6),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          if (hay)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 104),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [
                      SiluetaColores.bg,
                      SiluetaColores.bg.withValues(alpha: 0.86),
                      Colors.transparent,
                    ],
                    stops: const [0.52, 0.80, 1.0],
                  ),
                ),
                child: BotonPrimario(
                  texto: 'Pagar · ${SiluetaDimensiones.usd(total)}',
                  onPressed: () => context.push(NombresRuta.pago),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ItemBolsaWidget extends StatelessWidget {
  const _ItemBolsaWidget({required this.indice});
  final int indice;

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<SiluetaAppCubit>();
    final state = cubit.state;
    final linea = state.bolsa[indice];
    final prenda =
        state.prendaPorId(linea.prendaId) ?? state.catalogo.first;
    final look = Look.paraTarjetaCatalogo(
      prenda,
      colorIndice: linea.colorIndice,
    );

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: SiluetaColores.line2, width: 1),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 74,
            height: 112,
            decoration: const BoxDecoration(
              color: SiluetaColores.surf,
              borderRadius: SiluetaDimensiones.br2,
            ),
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Center(
              child: FiguraWidget(
                look: look,
                tono: state.modelo.tono,
                complexion: state.modelo.complexion,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  prenda.nombre,
                  style: SiluetaTipografia.archivo(
                    size: 14.5,
                    weight: FontWeight.w500,
                    color: SiluetaColores.ink,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${prenda.marca} · ${prenda.colorNombreEn(linea.colorIndice)} · talla ${linea.talla}',
                  style: SiluetaTipografia.archivo(
                    size: 11.5,
                    color: SiluetaColores.ink2,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  SiluetaDimensiones.usd(prenda.precio * linea.cantidad),
                  style: SiluetaTipografia.archivo(
                    size: 14,
                    weight: FontWeight.w600,
                    color: SiluetaColores.ink,
                  ),
                ),
              ],
            ),
          ),
          // Contador .qty en píldora
          Container(
            height: 32,
            decoration: BoxDecoration(
              color: SiluetaColores.surf2,
              borderRadius: SiluetaDimensiones.brPildora,
              border: Border.all(color: SiluetaColores.line, width: 1),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Semantics(
                  button: true,
                  label: 'Quitar uno de ${prenda.nombre}',
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => cubit.modificarCantidadBolsa(indice, -1),
                    child: const SizedBox(
                      width: 34,
                      height: 32,
                      child: Center(
                        child: SiluetaIcono(
                          'i-minus',
                          size: 13,
                          strokeWidth: 2.4,
                          color: SiluetaColores.ink,
                        ),
                      ),
                    ),
                  ),
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 20),
                  child: Text(
                    '${linea.cantidad}',
                    textAlign: TextAlign.center,
                    style: SiluetaTipografia.archivo(
                      size: 12.5,
                      weight: FontWeight.w600,
                      color: SiluetaColores.ink,
                    ),
                  ),
                ),
                Semantics(
                  button: true,
                  label: 'Agregar uno de ${prenda.nombre}',
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => cubit.modificarCantidadBolsa(indice, 1),
                    child: const SizedBox(
                      width: 34,
                      height: 32,
                      child: Center(
                        child: SiluetaIcono(
                          'i-plus',
                          size: 13,
                          strokeWidth: 2.4,
                          color: SiluetaColores.ink,
                        ),
                      ),
                    ),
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

/// 18 · Pantalla `/pago` — Pago (`#s-pago` en `silueta-prototipo.html`).
class PagoPage extends StatelessWidget {
  const PagoPage({super.key});

  static const List<(String id, String nombre, String dir, String icono)>
      direcciones = [
    ('casa', 'Casa', '1420 Rosewood Ave, apto 5B', 'i-pin'),
    ('ofi', 'Oficina', '88 Harbour St, piso 9', 'i-caja'),
  ];

  static const List<(String id, String nombre, String desc, double costo)>
      envios = [
    ('std', 'Estándar', '3 a 5 días hábiles', 9.0),
    ('exp', 'Exprés', 'Mañana antes de las 7 p.m.', 22.0),
  ];

  static const List<(String id, String nombre, String desc, String icono)>
      metodos = [
    ('visa', 'Visa ·· 4417', 'Vence 08/29', 'i-tarjeta'),
    ('mc', 'Mastercard ·· 9032', 'Vence 02/28', 'i-tarjeta'),
    ('apple', 'Apple Pay', 'Toca y paga', 'i-apple'),
  ];

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<SiluetaAppCubit>();
    final state = cubit.state;
    final totales = state.totalesBolsa;

    final dirActual = direcciones.firstWhere(
      (d) => d.$1 == state.direccionId,
      orElse: () => direcciones.first,
    );
    final envioActual = envios.firstWhere(
      (e) => e.$1 == state.envioId,
      orElse: () => envios.first,
    );

    return Scaffold(
      backgroundColor: SiluetaColores.bg,
      body: Stack(
        fit: StackFit.expand,
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 130),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BarraNavegacionSuperior(
                  titulo: 'Pago',
                  onAtras: () => context.canPop()
                      ? context.pop()
                      : context.go(NombresRuta.bolsa),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ENTREGAR EN',
                        style: SiluetaTipografia.seccion(
                          color: SiluetaColores.ink3,
                        ),
                      ),
                      const SizedBox(height: 10),
                      for (final d in direcciones)
                        FilaOpcion(
                          icono: d.$4,
                          titulo: d.$2,
                          subtitulo: d.$3,
                          seleccionado: state.direccionId == d.$1,
                          onTap: () => cubit.seleccionarDireccionPago(d.$1),
                        ),
                      const SizedBox(height: 14),
                      Text(
                        'ENVÍO',
                        style: SiluetaTipografia.seccion(
                          color: SiluetaColores.ink3,
                        ),
                      ),
                      const SizedBox(height: 10),
                      for (final e in envios)
                        FilaOpcion(
                          icono: 'i-camion',
                          titulo: e.$2,
                          subtitulo:
                              '${e.$3} · ${SiluetaDimensiones.usd(e.$4)}',
                          seleccionado: state.envioId == e.$1,
                          onTap: () => cubit.seleccionarEnvioPago(e.$1),
                        ),
                      const SizedBox(height: 14),
                      Text(
                        'PAGAR CON',
                        style: SiluetaTipografia.seccion(
                          color: SiluetaColores.ink3,
                        ),
                      ),
                      const SizedBox(height: 10),
                      for (final m in metodos)
                        FilaOpcion(
                          icono: m.$4,
                          titulo: m.$2,
                          subtitulo: m.$3,
                          seleccionado: state.metodoPagoId == m.$1,
                          onTap: () => cubit.seleccionarMetodoPago(m.$1),
                        ),
                      const SizedBox(height: 16),
                      _FilaResumenBolsa(
                        etiqueta: 'Subtotal (${totales.cantidadItems})',
                        valor: SiluetaDimensiones.usd(totales.subtotal),
                      ),
                      _FilaResumenBolsa(
                        etiqueta: 'Envío',
                        valor: totales.costoEnvio > 0
                            ? SiluetaDimensiones.usd(totales.costoEnvio)
                            : 'Gratis',
                      ),
                      _FilaTotalBolsa(
                        etiqueta: 'Total',
                        valor: SiluetaDimensiones.usd(totales.total),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    SiluetaColores.bg,
                    SiluetaColores.bg.withValues(alpha: 0.86),
                    Colors.transparent,
                  ],
                  stops: const [0.52, 0.80, 1.0],
                ),
              ),
              child: BotonPrimario(
                texto: 'Pagar ${SiluetaDimensiones.usd(totales.total)}',
                onPressed: () async {
                  await cubit.confirmarPago(
                    direccionTexto: dirActual.$3,
                    envioNombre: envioActual.$2,
                  );
                  if (!context.mounted) return;
                  context.go(NombresRuta.confirmado);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 19 · Pantalla `/confirmado` — Confirmado (`#s-confirmado` en `silueta-prototipo.html`).
class ConfirmadoPage extends StatefulWidget {
  const ConfirmadoPage({super.key});

  @override
  State<ConfirmadoPage> createState() => _ConfirmadoPageState();
}

class _ConfirmadoPageState extends State<ConfirmadoPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _checkCtrl;

  @override
  void initState() {
    super.initState();
    _checkCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..forward();
  }

  @override
  void dispose() {
    _checkCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disableAnim = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final state = context.watch<SiluetaAppCubit>().state;
    final pedido = state.pedidoActivo ?? Pedido.demoEntregado();

    return Scaffold(
      backgroundColor: SiluetaColores.bg,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 36),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Trazo animado del check (.okmark)
              SizedBox(
                width: 76,
                height: 76,
                child: AnimatedBuilder(
                  animation: _checkCtrl,
                  builder: (context, _) {
                    final t = disableAnim
                        ? 1.0
                        : Curves.easeOutCubic.transform(_checkCtrl.value);
                    return CustomPaint(
                      painter: _OkMarkPainter(progreso: t),
                    );
                  },
                ),
              ),
              const SizedBox(height: 26),
              EtiquetaCeja('Pedido ${pedido.id}', cobalto: true),
              const SizedBox(height: 12),
              Text(
                'GRACIAS POR\nTU COMPRA',
                textAlign: TextAlign.center,
                style: SiluetaTipografia.archivo(
                  size: 22,
                  weight: FontWeight.w600,
                  color: SiluetaColores.ink,
                  letterSpacing: -22 * 0.025,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Te avisamos apenas salga del almacén.\n${pedido.direccion}',
                textAlign: TextAlign.center,
                style: SiluetaTipografia.archivo(
                  size: 13.5,
                  color: SiluetaColores.ink2,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 36),
              BotonPrimario(
                texto: 'Seguir mi pedido',
                onPressed: () =>
                    context.push(NombresRuta.seguimientoPedido(pedido.id)),
              ),
              const SizedBox(height: 10),
              BotonSuave(
                texto: 'Volver al probador',
                onPressed: () => context.go(NombresRuta.probador),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OkMarkPainter extends CustomPainter {
  const _OkMarkPainter({required this.progreso});
  final double progreso;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 76.0, size.height / 76.0);
    final path = Path()
      ..moveTo(16, 40)
      ..lineTo(31, 55)
      ..lineTo(60, 22);

    final paint = Paint()
      ..color = SiluetaColores.ok
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    for (final metric in path.computeMetrics()) {
      final extract = metric.extractPath(0, metric.length * progreso);
      canvas.drawPath(extract, paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _OkMarkPainter oldDelegate) =>
      oldDelegate.progreso != progreso;
}

/// 20 · Pantalla `/pedido/:id` — Seguimiento (`#s-seguir` en `silueta-prototipo.html`).
class SeguimientoPage extends StatelessWidget {
  const SeguimientoPage({
    super.key,
    required this.pedidoId,
  });

  final String pedidoId;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<SiluetaAppCubit>().state;
    final pedido = state.pedidos.firstWhere(
      (p) => p.id == pedidoId,
      orElse: () => state.pedidoActivo ?? Pedido.demoEntregado(),
    );
    final e = pedido.etapa.clamp(0, 3);

    final titulos = [
      'Pedido confirmado',
      'Preparando tu pedido',
      'Va en camino',
      'Entregado',
    ];
    final descripciones = [
      'Lo recibimos y ya está en cola.',
      'Estamos empacando tus prendas en el almacén.',
      'Sale hoy. Llega en ${pedido.envio == 'Exprés' ? '24 horas' : '3 a 5 días'}.',
      'Entregado el ${pedido.fechaEtiqueta}. Tienes 30 días para devolverlo.',
    ];

    return Scaffold(
      backgroundColor: SiluetaColores.bg,
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BarraNavegacionSuperior(
              titulo: 'Pedido ${pedido.id}',
              onAtras: () => context.canPop()
                  ? context.pop()
                  : context.go(NombresRuta.pedidos),
            ),

            // Cuatro etapas conectadas (.pasos)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 26, 20, 0),
              child: Row(
                children: [
                  for (var i = 0; i < Pedido.nombresEtapas.length; i++)
                    Expanded(
                      child: _EtapaNodo(
                        etiqueta: Pedido.nombresEtapas[i],
                        completada: i <= e,
                        esPrimera: i == 0,
                        esUltima: i == Pedido.nombresEtapas.length - 1,
                        siguienteCompletada: i + 1 <= e,
                      ),
                    ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(20, 30, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titulos[e].toUpperCase(),
                    style: SiluetaTipografia.ttl(size: 24),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    descripciones[e],
                    style: SiluetaTipografia.desc(),
                  ),
                ],
              ),
            ),

            if (e == 3)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: BotonSuave(
                  texto: 'Devolver o cambiar talla',
                  icono: 'i-volver',
                  onPressed: () => HojaInferior.mostrarDevolverOCambiar(context),
                ),
              ),

            GrupoCajaLista(
              titulo: 'Lo que pediste',
              filas: [
                for (final l in pedido.lineas)
                  Builder(
                    builder: (context) {
                      final prenda = state.prendaPorId(l.prendaId) ??
                          state.catalogo.first;
                      final look = Look.paraTarjetaCatalogo(
                        prenda,
                        colorIndice: l.colorIndice,
                      );
                      return FilaLista(
                        leadingWidget: Container(
                          width: 44,
                          height: 58,
                          decoration: const BoxDecoration(
                            color: SiluetaColores.surf2,
                            borderRadius: SiluetaDimensiones.br1,
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Center(
                            child: FiguraWidget(
                              look: look,
                              tono: state.modelo.tono,
                            ),
                          ),
                        ),
                        titulo: prenda.nombre,
                        subtitulo:
                            '${prenda.colorNombreEn(l.colorIndice)} · ${l.talla} · ×${l.cantidad}',
                        tag: SiluetaDimensiones.usd(
                          prenda.precio * l.cantidad,
                        ),
                      );
                    },
                  ),
              ],
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              child: Column(
                children: [
                  _FilaResumenBolsa(
                    etiqueta: 'Envío',
                    valor: pedido.envio,
                  ),
                  _FilaResumenBolsa(
                    etiqueta: 'Dirección',
                    valor: pedido.direccion,
                  ),
                  _FilaTotalBolsa(
                    etiqueta: 'Total pagado',
                    valor: SiluetaDimensiones.usd(pedido.total),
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

class _EtapaNodo extends StatelessWidget {
  const _EtapaNodo({
    required this.etiqueta,
    required this.completada,
    required this.esPrimera,
    required this.esUltima,
    required this.siguienteCompletada,
  });

  final String etiqueta;
  final bool completada;
  final bool esPrimera;
  final bool esUltima;
  final bool siguienteCompletada;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 14,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 1,
                      color: esPrimera
                          ? Colors.transparent
                          : (completada
                              ? SiluetaColores.ink
                              : SiluetaColores.line),
                    ),
                  ),
                  Expanded(
                    child: Container(
                      height: 1,
                      color: esUltima
                          ? Colors.transparent
                          : (siguienteCompletada
                              ? SiluetaColores.ink
                              : SiluetaColores.line),
                    ),
                  ),
                ],
              ),
              Container(
                width: 13,
                height: 13,
                decoration: BoxDecoration(
                  color: completada ? SiluetaColores.ink : SiluetaColores.bg,
                  shape: BoxShape.circle,
                  border: completada
                      ? null
                      : Border.all(color: SiluetaColores.line, width: 1.5),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          etiqueta.toUpperCase(),
          textAlign: TextAlign.center,
          style: SiluetaTipografia.archivo(
            size: 8.5,
            weight: FontWeight.w600,
            color: completada ? SiluetaColores.ink : SiluetaColores.ink3,
            letterSpacing: 8.5 * 0.14,
          ),
        ),
      ],
    );
  }
}

/// 21 · Pantalla `/pedidos` — Mis pedidos (`#s-pedidos` en `silueta-prototipo.html`).
class PedidosPage extends StatelessWidget {
  const PedidosPage({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<SiluetaAppCubit>();
    final state = cubit.state;
    final lista = state.pedidos.isNotEmpty
        ? state.pedidos
        : [Pedido.demoEntregado()];

    return Scaffold(
      backgroundColor: SiluetaColores.bg,
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BarraNavegacionSuperior(
              titulo: 'Mis pedidos',
              onAtras: () =>
                  context.canPop() ? context.pop() : context.go(NombresRuta.perfil),
            ),
            const SizedBox(height: 16),
            for (final o in lista)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: Semantics(
                  button: true,
                  label: 'Pedido ${o.id}, ${o.nombreEtapa}',
                  child: InkWell(
                    borderRadius: SiluetaDimensiones.br3,
                    onTap: () async {
                      await cubit.seleccionarPedidoParaSeguimiento(o.id);
                      if (!context.mounted) return;
                      context.push(NombresRuta.seguimientoPedido(o.id));
                    },
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: SiluetaColores.surf,
                        borderRadius: SiluetaDimensiones.br3,
                        border:
                            Border.all(color: SiluetaColores.line, width: 1),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const SiluetaIcono(
                                'i-caja',
                                size: 18,
                                color: SiluetaColores.ink2,
                              ),
                              const SizedBox(width: 9),
                              Text(
                                o.id,
                                style: SiluetaTipografia.archivo(
                                  size: 12,
                                  weight: FontWeight.w600,
                                  color: SiluetaColores.ink,
                                  letterSpacing: 12 * 0.06,
                                ),
                              ),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: o.etapa == 3
                                      ? SiluetaColores.ok
                                          .withValues(alpha: 0.14)
                                      : SiluetaColores.surf3,
                                  borderRadius: SiluetaDimensiones.brPildora,
                                ),
                                child: Text(
                                  o.nombreEtapa.toUpperCase(),
                                  style: SiluetaTipografia.archivo(
                                    size: 8.5,
                                    weight: FontWeight.w600,
                                    color: o.etapa == 3
                                        ? SiluetaColores.ok
                                        : SiluetaColores.ink,
                                    letterSpacing: 8.5 * 0.16,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              for (final l in o.lineas.take(3)) ...[
                                Builder(
                                  builder: (context) {
                                    final p = state.prendaPorId(l.prendaId) ??
                                        state.catalogo.first;
                                    return Container(
                                      width: 52,
                                      height: 70,
                                      margin: const EdgeInsets.only(right: 10),
                                      decoration: const BoxDecoration(
                                        color: SiluetaColores.surf2,
                                        borderRadius: SiluetaDimensiones.br1,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 2,
                                      ),
                                      child: Center(
                                        child: FiguraWidget(
                                          look: Look.paraTarjetaCatalogo(
                                            p,
                                            colorIndice: l.colorIndice,
                                          ),
                                          tono: state.modelo.tono,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ],
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      o.lineas
                                          .map(
                                            (l) =>
                                                state
                                                    .prendaPorId(l.prendaId)
                                                    ?.nombre ??
                                                l.prendaId,
                                          )
                                          .join(', '),
                                      style: SiluetaTipografia.archivo(
                                        size: 13.5,
                                        weight: FontWeight.w500,
                                        color: SiluetaColores.ink,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      o.fechaEtiqueta,
                                      style: SiluetaTipografia.archivo(
                                        size: 11.5,
                                        color: SiluetaColores.ink2,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          Container(
                            margin: const EdgeInsets.only(top: 14),
                            padding: const EdgeInsets.only(top: 14),
                            decoration: const BoxDecoration(
                              border: Border(
                                top: BorderSide(
                                  color: SiluetaColores.line2,
                                  width: 1,
                                ),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '${o.totalPrendas} prendas',
                                  style: SiluetaTipografia.archivo(
                                    size: 12,
                                    color: SiluetaColores.ink2,
                                  ),
                                ),
                                Text(
                                  SiluetaDimensiones.usd(o.total),
                                  style: SiluetaTipografia.archivo(
                                    size: 17,
                                    weight: FontWeight.w600,
                                    color: SiluetaColores.ink,
                                    letterSpacing: -17 * 0.02,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FilaResumenBolsa extends StatelessWidget {
  const _FilaResumenBolsa({
    required this.etiqueta,
    required this.valor,
  });

  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            etiqueta,
            style: SiluetaTipografia.archivo(
              size: 13.5,
              color: SiluetaColores.ink2,
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              valor,
              textAlign: TextAlign.right,
              style: SiluetaTipografia.archivo(
                size: 13.5,
                weight: FontWeight.w600,
                color: SiluetaColores.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilaTotalBolsa extends StatelessWidget {
  const _FilaTotalBolsa({
    required this.etiqueta,
    required this.valor,
  });

  final String etiqueta;
  final String valor;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.only(top: 15),
      decoration: const BoxDecoration(
        border: Border(
          top: BorderSide(color: SiluetaColores.line, width: 1),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            etiqueta,
            style: SiluetaTipografia.archivo(
              size: 14,
              color: SiluetaColores.ink2,
            ),
          ),
          Text(
            valor,
            style: SiluetaTipografia.archivo(
              size: 24,
              weight: FontWeight.w600,
              color: SiluetaColores.ink,
              letterSpacing: -24 * 0.03,
            ),
          ),
        ],
      ),
    );
  }
}
