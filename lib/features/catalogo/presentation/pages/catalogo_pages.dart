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
import 'package:silueta/core/widgets/campo_texto.dart';
import 'package:silueta/core/widgets/chip_filtro.dart';
import 'package:silueta/core/widgets/estado_vacio.dart';
import 'package:silueta/core/widgets/fila_lista.dart';
import 'package:silueta/core/widgets/hoja_inferior.dart';
import 'package:silueta/core/widgets/silueta_icono.dart';
import 'package:silueta/features/catalogo/domain/entities/prenda.dart';
import 'package:silueta/features/catalogo/presentation/widgets/tarjeta_prenda.dart';
import 'package:silueta/features/probador/domain/entities/look.dart';
import 'package:silueta/features/probador/presentation/bloc/probar_prenda_bloc.dart';
import 'package:silueta/features/probador/presentation/bloc/silueta_app_cubit.dart';

/// 10 · Pantalla `/tienda` — Tienda (`#s-tienda` en `silueta-prototipo.html`).
class TiendaPage extends StatelessWidget {
  const TiendaPage({super.key});

  static const List<(String id, String nombre)> familias = [
    ('todo', 'Todo'),
    ('tops', 'Tops'),
    ('bottoms', 'Pantalones'),
    ('outer', 'Abrigos'),
    ('vestidos', 'Vestidos'),
    ('calzado', 'Calzado'),
  ];

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<SiluetaAppCubit>();
    final state = cubit.state;
    final prendas = state.prendasFiltradasTienda;

    return Scaffold(
      backgroundColor: SiluetaColores.bg,
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 110),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BarraNavegacionSuperior(
              titulo: 'Tienda',
              onAtras: () =>
                  context.canPop() ? context.pop() : context.go(NombresRuta.probador),
              accionDerecha: BotonRedondoIcono(
                icono: 'i-lupa',
                semanticLabel: 'Buscar',
                onPressed: () => context.push(NombresRuta.buscar),
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 2),
              child: Row(
                children: [
                  for (var i = 0; i < familias.length; i++) ...[
                    ChipFiltro(
                      etiqueta: familias[i].$2,
                      seleccionado: state.familiaActiva == familias[i].$1,
                      onTap: () => cubit.seleccionarFamilia(familias[i].$1),
                    ),
                    if (i < familias.length - 1) const SizedBox(width: 7),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Text(
                '${prendas.length} ${prendas.length == 1 ? 'prenda' : 'prendas'}',
                style: SiluetaTipografia.lbl(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: _GrillaDosColumnas(prendas: prendas),
            ),
          ],
        ),
      ),
    );
  }
}

/// 11 · Pantalla `/buscar` — Buscar (`#s-buscar` en `silueta-prototipo.html`).
class BuscarPage extends StatefulWidget {
  const BuscarPage({super.key});

  @override
  State<BuscarPage> createState() => _BuscarPageState();
}

class _BuscarPageState extends State<BuscarPage> {
  late final TextEditingController _ctrl;

  static const List<String> _recientes = [
    'abrigo',
    'lino',
    'vestido',
    'zapatilla blanca',
  ];

  @override
  void initState() {
    super.initState();
    final q = context.read<SiluetaAppCubit>().state.consultaBusqueda;
    _ctrl = TextEditingController(text: q);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _aplicarConsulta(String q) {
    _ctrl.text = q;
    _ctrl.selection = TextSelection.collapsed(offset: q.length);
    context.read<SiluetaAppCubit>().actualizarBusqueda(q);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<SiluetaAppCubit>();
    final q = cubit.state.consultaBusqueda.trim();
    final resultados = cubit.state.resultadosBusqueda;

    return Scaffold(
      backgroundColor: SiluetaColores.bg,
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BarraNavegacionSuperior(
              titulo: 'Buscar',
              onAtras: () =>
                  context.canPop() ? context.pop() : context.go(NombresRuta.tienda),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: CampoTexto(
                icono: 'i-lupa',
                controller: _ctrl,
                placeholder: 'Prenda, marca o color',
                onChanged: cubit.actualizarBusqueda,
                accionDerecha: q.isNotEmpty
                    ? Semantics(
                        button: true,
                        label: 'Limpiar',
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _aplicarConsulta(''),
                          child: const SizedBox(
                            width: 44,
                            height: 44,
                            child: Center(
                              child: SiluetaIcono(
                                'i-close',
                                size: 18,
                                color: SiluetaColores.ink3,
                              ),
                            ),
                          ),
                        ),
                      )
                    : null,
              ),
            ),
            if (q.isEmpty)
              GrupoCajaLista(
                titulo: 'Búsquedas recientes',
                filas: [
                  for (final rec in _recientes)
                    FilaLista(
                      icono: 'i-volver',
                      titulo: rec,
                      mostrarChevron: true,
                      onTap: () => _aplicarConsulta(rec),
                    ),
                ],
              )
            else if (resultados.isEmpty)
              const EstadoVacio(
                icono: 'i-lupa',
                titulo: 'Nada con ese nombre',
                descripcion:
                    'Prueba con “lino”, “abrigo” o el nombre de una marca.',
              )
            else ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                child: Text(
                  '${resultados.length} ${resultados.length == 1 ? 'resultado' : 'resultados'}',
                  style: SiluetaTipografia.lbl(),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                child: _GrillaDosColumnas(prendas: resultados),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// 12 · Pantalla `/producto/:id` — Ficha de producto (`#s-producto` en `silueta-prototipo.html`).
class FichaProductoPage extends StatefulWidget {
  const FichaProductoPage({
    super.key,
    required this.prendaId,
  });

  final String prendaId;

  @override
  State<FichaProductoPage> createState() => _FichaProductoPageState();
}

class _FichaProductoPageState extends State<FichaProductoPage> {
  int _colorIndice = 0;
  String? _tallaSeleccionada;

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<SiluetaAppCubit>();
    final state = cubit.state;
    final prenda =
        state.prendaPorId(widget.prendaId) ?? state.catalogo.first;
    final ci = _colorIndice.clamp(0, prenda.colores.length - 1);
    final colorActual = prenda.colores[ci];
    final esFav = state.favoritosIds.contains(prenda.id);

    // En la ficha, la foto es la figura con la prenda puesta sobre el look actual
    final lookPrevisualizado = state.look.conPrenda(
      PrendaPuesta(
        prendaId: prenda.id,
        tipo: prenda.tipo,
        talla: _tallaSeleccionada ?? prenda.tallaSugerida,
        colorIndice: ci,
        colorHex: colorActual.hex,
      ),
    );

    final topPad = MediaQuery.paddingOf(context).top;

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
                // Cabecera visual con la figura vestida (.pd-ph, height 446, r4 inferior)
                Container(
                  height: 446,
                  decoration: const BoxDecoration(
                    color: SiluetaColores.surf,
                    borderRadius: BorderRadius.vertical(
                      bottom: Radius.circular(SiluetaDimensiones.r4),
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(0, 34, 0, 18),
                        child: Center(
                          child: FiguraWidget(
                            look: lookPrevisualizado,
                            tono: state.modelo.tono,
                            complexion: state.modelo.complexion,
                          ),
                        ),
                      ),
                      Positioned(
                        left: 20,
                        right: 20,
                        top: topPad > 24 ? topPad + 12 : 42,
                        child: Row(
                          children: [
                            BotonRedondoIcono(
                              icono: 'i-back',
                              semanticLabel: 'Atrás',
                              onPressed: () => context.canPop()
                                  ? context.pop()
                                  : context.go(NombresRuta.tienda),
                            ),
                            const Spacer(),
                            BotonRedondoIcono(
                              icono: 'i-corazon',
                              semanticLabel: 'Guardar',
                              activo: esFav,
                              onPressed: () {
                                final guardado =
                                    cubit.alternarFavorito(prenda.id);
                                AvisoFlotante.mostrar(
                                  context,
                                  '${prenda.nombre} ${guardado ? 'guardada' : 'quitada'}',
                                );
                              },
                            ),
                            const SizedBox(width: 10),
                            BotonRedondoIcono(
                              icono: 'i-bolsa',
                              semanticLabel: 'Bolsa',
                              contador: state.totalesBolsa.cantidadItems,
                              onPressed: () => context.go(NombresRuta.bolsa),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Cuerpo de la ficha (.pd-body)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        prenda.nombre.toUpperCase(),
                        style: SiluetaTipografia.archivo(
                          size: 24,
                          weight: FontWeight.w600,
                          color: SiluetaColores.ink,
                          letterSpacing: -24 * 0.03,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${prenda.marca} · ${prenda.genero == 'mujer' ? 'Mujer' : 'Unisex'}',
                        style: SiluetaTipografia.archivo(
                          size: 12,
                          color: SiluetaColores.ink2,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            SiluetaDimensiones.usd(prenda.precio),
                            style: SiluetaTipografia.archivo(
                              size: 26,
                              weight: FontWeight.w600,
                              color: SiluetaColores.ink,
                              letterSpacing: -26 * 0.03,
                            ),
                          ),
                          if (prenda.precioAntes != null) ...[
                            const SizedBox(width: 10),
                            Text(
                              SiluetaDimensiones.usd(prenda.precioAntes!),
                              style: SiluetaTipografia.archivo(
                                size: 14,
                                color: SiluetaColores.ink3,
                                decoration: TextDecoration.lineThrough,
                              ),
                            ),
                          ],
                        ],
                      ),

                      // Bloque Color
                      const SizedBox(height: 26),
                      Text(
                        'COLOR · ${colorActual.nombre}'.toUpperCase(),
                        style: SiluetaTipografia.seccion(),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          for (var i = 0; i < prenda.colores.length; i++) ...[
                            Semantics(
                              button: true,
                              selected: ci == i,
                              label: prenda.colores[i].nombre,
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => setState(() => _colorIndice = i),
                                child: SizedBox(
                                  width: 44,
                                  height: 44,
                                  child: Center(
                                    child: Container(
                                      width: 38,
                                      height: 38,
                                      decoration: BoxDecoration(
                                        color: SiluetaColores.desdeHex(
                                          prenda.colores[i].hex,
                                        ),
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: ci == i
                                              ? SiluetaColores.ink
                                              : Colors.white
                                                  .withValues(alpha: 0.14),
                                          width: ci == i ? 2.5 : 1.0,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            if (i < prenda.colores.length - 1)
                              const SizedBox(width: 6),
                          ],
                        ],
                      ),

                      // Bloque Talla
                      const SizedBox(height: 26),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'TALLA',
                              style: SiluetaTipografia.seccion(),
                            ),
                          ),
                          Semantics(
                            button: true,
                            label: 'Guía de tallas',
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => HojaInferior.mostrarGuiaTallas(
                                context,
                                prenda: prenda,
                              ),
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 4),
                                child: Text(
                                  'GUÍA DE TALLAS',
                                  style: SiluetaTipografia.archivo(
                                    size: 10,
                                    weight: FontWeight.w600,
                                    color: SiluetaColores.ac2,
                                    letterSpacing: 10 * 0.14,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final t in prenda.tallas)
                            _BotonTalla(
                              talla: t,
                              seleccionada: _tallaSeleccionada == t,
                              sugerida: t == prenda.tallaSugerida,
                              agotada: prenda.sinStock.contains(t),
                              onTap: () =>
                                  setState(() => _tallaSeleccionada = t),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          const SiluetaIcono(
                            'i-chispa',
                            size: 15,
                            color: SiluetaColores.ink2,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: RichText(
                              text: TextSpan(
                                style: SiluetaTipografia.lbl(),
                                children: [
                                  const TextSpan(
                                    text: 'Por tus medidas te sugerimos la ',
                                  ),
                                  TextSpan(
                                    text: prenda.tallaSugerida,
                                    style: SiluetaTipografia.archivo(
                                      size: 11.5,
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

                      // Bloque La prenda
                      const SizedBox(height: 26),
                      Text(
                        'LA PRENDA',
                        style: SiluetaTipografia.seccion(),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        prenda.descripcion,
                        style: SiluetaTipografia.desc(),
                      ),

                      // Grupo Envío y Cómo calza
                      GrupoCajaLista(
                        padding: const EdgeInsets.only(top: 26),
                        filas: [
                          FilaLista(
                            icono: 'i-camion',
                            titulo: 'Envío y devoluciones',
                            mostrarChevron: true,
                            onTap: () =>
                                HojaInferior.mostrarEnvioYDevoluciones(context),
                          ),
                          FilaLista(
                            icono: 'i-regla',
                            titulo: 'Cómo calza',
                            mostrarChevron: true,
                            onTap: () => HojaInferior.mostrarGuiaTallas(
                              context,
                              prenda: prenda,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Dock inferior fijo con "Pruébatelo" (cobalto) y "A la bolsa"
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
              child: Row(
                children: [
                  Expanded(
                    flex: 13,
                    child: BotonPrimario(
                      texto: 'Pruébatelo',
                      icono: 'i-chispa',
                      cobalto: true,
                      onPressed: () {
                        final talla =
                            _tallaSeleccionada ?? prenda.tallaSugerida;
                        cubit.prepararPrueba(
                          prenda: prenda,
                          colorIndice: ci,
                          talla: talla,
                        );
                        context.read<ProbarPrendaBloc>().add(
                              IniciarPruebaEvent(
                                modelo: state.modelo,
                                lookActual: state.look,
                                prenda: prenda,
                                colorIndice: ci,
                                talla: talla,
                              ),
                            );
                        context.push(NombresRuta.probando);
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 10,
                    child: BotonPrimario(
                      texto: 'A la bolsa',
                      onPressed: () async {
                        final talla =
                            _tallaSeleccionada ?? prenda.tallaSugerida;
                        await cubit.agregarPrendaABolsa(
                          prenda: prenda,
                          colorIndice: ci,
                          talla: talla,
                        );
                        if (!context.mounted) return;
                        AvisoFlotante.mostrar(
                          context,
                          '${prenda.nombre}, talla $talla, en tu bolsa',
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BotonTalla extends StatelessWidget {
  const _BotonTalla({
    required this.talla,
    required this.seleccionada,
    required this.sugerida,
    required this.agotada,
    required this.onTap,
  });

  final String talla;
  final bool seleccionada;
  final bool sugerida;
  final bool agotada;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bg = seleccionada ? SiluetaColores.ink : SiluetaColores.surf2;
    final fg = agotada
        ? SiluetaColores.ink3
        : (seleccionada ? SiluetaColores.bg : SiluetaColores.ink);
    final border = seleccionada
        ? null
        : Border.all(
            color: sugerida ? SiluetaColores.acl : SiluetaColores.line,
            width: sugerida ? 1.5 : 1.0,
          );

    return Semantics(
      button: true,
      enabled: !agotada,
      selected: seleccionada,
      label: 'Talla $talla${sugerida ? ', sugerida' : ''}${agotada ? ', agotada' : ''}',
      child: Opacity(
        opacity: agotada ? 0.45 : 1.0,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: agotada ? null : onTap,
          child: Container(
            width: 50,
            height: 46,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: SiluetaDimensiones.br2,
              border: border,
            ),
            alignment: Alignment.center,
            child: Text(
              talla,
              style: SiluetaTipografia.archivo(
                size: 12,
                weight: FontWeight.w600,
                color: fg,
                letterSpacing: 12 * 0.08,
                decoration: agotada ? TextDecoration.lineThrough : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GrillaDosColumnas extends StatelessWidget {
  const _GrillaDosColumnas({required this.prendas});

  final List<Prenda> prendas;

  @override
  Widget build(BuildContext context) {
    final filas = <Widget>[];
    for (var i = 0; i < prendas.length; i += 2) {
      final izq = prendas[i];
      final der = i + 1 < prendas.length ? prendas[i + 1] : null;
      filas.add(
        Padding(
          padding: EdgeInsets.only(bottom: i + 2 < prendas.length ? 16 : 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: TarjetaPrenda(prenda: izq, indice: i)),
              const SizedBox(width: 12),
              Expanded(
                child: der != null
                    ? TarjetaPrenda(prenda: der, indice: i + 1)
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      );
    }
    return Column(children: filas);
  }
}
