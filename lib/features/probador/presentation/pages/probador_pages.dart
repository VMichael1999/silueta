import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:silueta/core/di/inyeccion.dart';
import 'package:silueta/core/figura/figura_svg.dart';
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
import 'package:silueta/core/widgets/estado_vacio.dart';
import 'package:silueta/core/widgets/etiqueta_ceja.dart';
import 'package:silueta/core/widgets/fila_lista.dart';
import 'package:silueta/core/widgets/hoja_inferior.dart';
import 'package:silueta/core/widgets/silueta_icono.dart';
import 'package:silueta/features/catalogo/presentation/widgets/tarjeta_prenda.dart';
import 'package:silueta/features/probador/domain/entities/look.dart';
import 'package:silueta/features/probador/domain/entities/ranura.dart';
import 'package:silueta/features/probador/presentation/bloc/probar_prenda_bloc.dart';
import 'package:silueta/features/probador/presentation/bloc/silueta_app_cubit.dart';
import 'package:silueta/features/probador/presentation/widgets/escena_probador.dart';

/// 5 · Pantalla `/probador` — Probador (inicio) (`#s-probador` en `silueta-prototipo.html`).
class ProbadorPage extends StatelessWidget {
  const ProbadorPage({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<SiluetaAppCubit>();
    final state = cubit.state;
    final n = state.look.cantidadPrendas;
    final total = state.precioTotalLook(state.look);
    final sugerencias = state.sugerenciasProbador;
    final topPad = MediaQuery.paddingOf(context).top;

    return Scaffold(
      backgroundColor: SiluetaColores.bg,
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 110),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cabecera (.pb-hd)
            Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                topPad > 24 ? topPad + 12 : 42,
                20,
                0,
              ),
              child: Row(
                children: [
                  Semantics(
                    button: true,
                    label: 'Perfil',
                    child: GestureDetector(
                      onTap: () => context.push(NombresRuta.perfil),
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: SiluetaColores.surf2,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: SiluetaColores.line,
                            width: 1,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          state.usuario.iniciales,
                          style: SiluetaTipografia.archivo(
                            size: 13,
                            weight: FontWeight.w600,
                            color: SiluetaColores.ink,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const EtiquetaCeja('Tu probador'),
                        const SizedBox(height: 2),
                        Text(
                          state.usuario.nombre.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: SiluetaTipografia.archivo(
                            size: 18,
                            weight: FontWeight.w600,
                            color: SiluetaColores.ink,
                            letterSpacing: -18 * 0.025,
                          ),
                        ),
                      ],
                    ),
                  ),
                  BotonRedondoIcono(
                    icono: 'i-campana',
                    semanticLabel: 'Avisos',
                    onPressed: () => context.push(NombresRuta.avisos),
                  ),
                  const SizedBox(width: 8),
                  BotonRedondoIcono(
                    icono: 'i-bolsa',
                    semanticLabel: 'Bolsa',
                    contador: state.totalesBolsa.cantidadItems,
                    onPressed: () => context.go(NombresRuta.bolsa),
                  ),
                ],
              ),
            ),

            // Escena de estudio + 4 ranuras
            EscenaProbadorWidget(look: state.look),
            const RanurasLookWidget(),

            // Resumen de prendas + guardar look + compartir
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '$n ${n == 1 ? 'prenda' : 'prendas'} · ${SiluetaDimensiones.usd(total)}',
                      style: SiluetaTipografia.lbl(),
                    ),
                  ),
                  BotonRedondoIcono(
                    icono: 'i-marcador',
                    semanticLabel: 'Guardar look',
                    onPressed: () async {
                      final nombre = await HojaInferior.mostrarGuardarLook(context);
                      if (nombre == null || !context.mounted) return;
                      await cubit.guardarLookActual(nombre);
                      if (!context.mounted) return;
                      AvisoFlotante.mostrar(context, '“$nombre” guardado');
                    },
                  ),
                  const SizedBox(width: 8),
                  BotonRedondoIcono(
                    icono: 'i-compartir',
                    semanticLabel: 'Compartir',
                    onPressed: () => AvisoFlotante.mostrar(
                      context,
                      'Compartir: pendiente en el prototipo',
                    ),
                  ),
                ],
              ),
            ),

            // Botones Tienda y Pedir el look
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: Row(
                children: [
                  BotonSuave(
                    texto: 'Tienda',
                    icono: 'i-percha',
                    chico: true,
                    onPressed: () => context.go(NombresRuta.tienda),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: BotonPrimario(
                      texto: 'Pedir el look · ${SiluetaDimensiones.usd(total)}',
                      onPressed: () async {
                        await cubit.pedirLookCompleto();
                        if (!context.mounted) return;
                        AvisoFlotante.mostrar(
                          context,
                          'Look agregado a tu bolsa',
                        );
                        context.go(NombresRuta.bolsa);
                      },
                    ),
                  ),
                ],
              ),
            ),

            // Sección Pruébate algo más
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 30, 20, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'PRUÉBATE ALGO MÁS',
                      style: SiluetaTipografia.seccion(),
                    ),
                  ),
                  Semantics(
                    button: true,
                    label: 'Ver todo',
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => context.go(NombresRuta.tienda),
                      child: Row(
                        children: [
                          Text(
                            'VER TODO',
                            style: SiluetaTipografia.archivo(
                              size: 10,
                              weight: FontWeight.w600,
                              color: SiluetaColores.ink,
                              letterSpacing: 10 * 0.16,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const SiluetaIcono(
                            'i-chev',
                            size: 13,
                            color: SiluetaColores.ink,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < sugerencias.length; i++) ...[
                    TarjetaPrenda(
                      prenda: sugerencias[i],
                      indice: i,
                      anchoFijo: 168,
                    ),
                    if (i < sugerencias.length - 1) const SizedBox(width: 12),
                  ],
                ],
              ),
            ),

            // Sección Tu modelo
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 30, 20, 0),
              child: Text(
                'TU MODELO',
                style: SiluetaTipografia.seccion(),
              ),
            ),
            GrupoCajaLista(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              filas: [
                FilaLista(
                  icono: 'i-regla',
                  titulo: 'Mis medidas',
                  tag: '${state.modelo.alturaCm} cm · ${state.modelo.pesoKg} kg',
                  mostrarChevron: true,
                  onTap: () => context.push(NombresRuta.modeloMedidas),
                ),
                FilaLista(
                  icono: 'i-camara',
                  titulo: 'Rehacer mi modelo',
                  mostrarChevron: true,
                  onTap: () => context.push(NombresRuta.modelo),
                ),
                FilaLista(
                  icono: 'i-escudo',
                  titulo: 'Privacidad de mi foto',
                  mostrarChevron: true,
                  onTap: () => context.push(NombresRuta.modeloPrivacidad),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// 13 · Pantalla `/probando` — Generando (`#s-probando` en `silueta-prototipo.html`).
class ProbandoPage extends StatefulWidget {
  const ProbandoPage({super.key});

  @override
  State<ProbandoPage> createState() => _ProbandoPageState();
}

class _ProbandoPageState extends State<ProbandoPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _scanCtrl;

  @override
  void initState() {
    super.initState();
    _scanCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat();

    // Si se abrió /probando directamente sin iniciar el bloc, arranca con la prenda activa
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final bloc = context.read<ProbarPrendaBloc>();
      if (bloc.state is ProbarPrendaInicial) {
        final appState = context.read<SiluetaAppCubit>().state;
        final prenda = appState.prendaEnPrueba ??
            appState.prendaPorId('paño') ??
            appState.catalogo.first;
        bloc.add(
          IniciarPruebaEvent(
            modelo: appState.modelo,
            lookActual: appState.lookAntesDeProbar ?? appState.look,
            prenda: prenda,
            colorIndice: appState.colorEnPruebaIndice,
            talla: appState.tallaEnPrueba ?? prenda.tallaSugerida,
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _scanCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disableAnim = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final cubit = context.watch<SiluetaAppCubit>();
    final appState = cubit.state;
    final prendaDefault = appState.prendaEnPrueba ??
        appState.prendaPorId('paño') ??
        appState.catalogo.first;
    final lookAntesDefault = appState.lookAntesDeProbar ?? appState.look;

    return BlocConsumer<ProbarPrendaBloc, ProbarPrendaState>(
      listener: (context, state) async {
        if (state is ProbarPrendaExito) {
          await cubit.aplicarResultadoProbado(state.resultado);
          if (!context.mounted) return;
          context.pushReplacement(NombresRuta.resultado);
        } else if (state is ProbarPrendaCancelado) {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go(NombresRuta.probador);
          }
        }
      },
      builder: (context, state) {
        String pasoTexto = '${pasosGeneracionProbador.first}…';
        double progreso = 0.25;
        String nombrePrenda = prendaDefault.nombre;
        Look lookFigura = lookAntesDefault;
        String? errorMensaje;
        bool mostrarReintento = false;
        bool esSinConexion = false;

        if (state is ProbarPrendaEnProgreso) {
          pasoTexto = '${state.nombrePaso}…';
          progreso = state.progreso;
          nombrePrenda = state.prenda.nombre;
          lookFigura = state.lookAntes;
        } else if (state is ProbarPrendaBloqueoSeguridad) {
          errorMensaje = state.mensaje;
          lookFigura = state.lookSinCambios;
        } else if (state is ProbarPrendaLimiteUso) {
          errorMensaje = state.mensaje;
          lookFigura = state.lookSinCambios;
          mostrarReintento = true;
        } else if (state is ProbarPrendaErrorServidor) {
          errorMensaje = state.mensaje;
          lookFigura = state.lookSinCambios;
          mostrarReintento = true;
        } else if (state is ProbarPrendaSinConexion) {
          errorMensaje = state.mensaje;
          lookFigura = state.lookDibujadoRespaldo;
          esSinConexion = true;
          mostrarReintento = true;
        }

        return Scaffold(
          backgroundColor: SiluetaColores.bgSplash,
          body: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Figura atenuada + línea de escaneo cobalto (.gen-fig + .scan)
                  SizedBox(
                    width: 178,
                    height: 380,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned.fill(
                          child: FiguraWidget(
                            look: lookFigura,
                            tono: appState.modelo.tono,
                            complexion: appState.modelo.complexion,
                            opacidad: esSinConexion ? 1.0 : 0.30,
                          ),
                        ),
                        if (errorMensaje == null)
                          AnimatedBuilder(
                            animation: _scanCtrl,
                            builder: (context, _) {
                              final t = disableAnim ? 0.5 : _scanCtrl.value;
                              final y = 8 + (364 * t);
                              return Positioned(
                                left: -10,
                                right: -10,
                                top: y,
                                child: Container(
                                  height: 3,
                                  decoration: BoxDecoration(
                                    color: SiluetaColores.ac,
                                    boxShadow: [
                                      BoxShadow(
                                        color: SiluetaColores.ac
                                            .withValues(alpha: 0.6),
                                        blurRadius: 18,
                                        spreadRadius: 4,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 34),
                  const EtiquetaCeja('Probando', cobalto: true),
                  const SizedBox(height: 10),
                  Text(
                    nombrePrenda.toUpperCase(),
                    textAlign: TextAlign.center,
                    style: SiluetaTipografia.archivo(
                      size: 20,
                      weight: FontWeight.w600,
                      color: SiluetaColores.ink,
                      letterSpacing: -20 * 0.02,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    errorMensaje ?? pasoTexto,
                    textAlign: TextAlign.center,
                    style: SiluetaTipografia.archivo(
                      size: 13,
                      color: errorMensaje != null
                          ? SiluetaColores.ac2
                          : SiluetaColores.ink2,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 26),
                  // Barra de progreso de 160 × 3 px (.gen-bar)
                  Container(
                    width: 160,
                    height: 3,
                    decoration: const BoxDecoration(
                      color: SiluetaColores.line,
                      borderRadius: SiluetaDimensiones.brPildora,
                    ),
                    alignment: Alignment.centerLeft,
                    child: AnimatedFractionallySizedBox(
                      duration: const Duration(milliseconds: 300),
                      widthFactor: progreso.clamp(0.0, 1.0),
                      child: Container(
                        height: 3,
                        decoration: const BoxDecoration(
                          color: SiluetaColores.ac,
                          borderRadius: SiluetaDimensiones.brPildora,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  if (mostrarReintento) ...[
                    BotonPrimario(
                      texto: 'Reintentar',
                      cobalto: true,
                      chico: true,
                      onPressed: () => context
                          .read<ProbarPrendaBloc>()
                          .add(const ReintentarPruebaEvent()),
                    ),
                    const SizedBox(height: 12),
                  ],
                  BotonLinea(
                    texto: 'Cancelar',
                    chico: true,
                    onPressed: () => context
                        .read<ProbarPrendaBloc>()
                        .add(const CancelarPruebaEvent()),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// 14 · Pantalla `/resultado` — Así te queda (`#s-resultado` en `silueta-prototipo.html`).
class ResultadoPage extends StatefulWidget {
  const ResultadoPage({super.key});

  @override
  State<ResultadoPage> createState() => _ResultadoPageState();
}

class _ResultadoPageState extends State<ResultadoPage> {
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

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<SiluetaAppCubit>();
    final state = cubit.state;
    final prenda = state.prendaEnPrueba ??
        state.prendaPorId('paño') ??
        state.catalogo.first;
    final ran = ranuraDe[prenda.tipo] ?? Ranura.top;
    final puesta = state.look.capas[ran];
    final talla = puesta?.talla ?? state.tallaEnPrueba ?? prenda.tallaSugerida;
    final ci = puesta?.colorIndice ?? state.colorEnPruebaIndice;
    final colorNombre = prenda.colorNombreEn(ci);

    final combinables = state.catalogo
        .where((x) => ranuraDe[x.tipo] != ran)
        .take(5)
        .toList();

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
                  titulo: 'Así te queda',
                  onAtras: () => context.canPop()
                      ? context.pop()
                      : context.go(NombresRuta.probador),
                  accionDerecha: BotonRedondoIcono(
                    icono: 'i-compartir',
                    semanticLabel: 'Compartir',
                    onPressed: () => AvisoFlotante.mostrar(
                      context,
                      'Compartir: pendiente en el prototipo',
                    ),
                  ),
                ),

                // Escena de 430 px con giro 3D arrastrable
                EscenaProbadorWidget(
                  look: state.look,
                  alto: 430,
                  permitirGiro3D: true,
                ),

                // Aviso obligatorio de aproximación (.res-aviso)
                Container(
                  margin: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 15,
                    vertical: 13,
                  ),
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
                          'i-alerta',
                          size: 15,
                          color: SiluetaColores.ac2,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Es una aproximación generada a partir de tu modelo. '
                          'La foto real del producto está en la ficha y es la que manda.',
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

                // Advertencia de repliegue del proveedor (TryOnResult.warning — Regla 6)
                if (state.ultimoResultado?.warning != null &&
                    state.ultimoResultado!.warning!.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 13,
                    ),
                    decoration: BoxDecoration(
                      color: SiluetaColores.surf2,
                      borderRadius: SiluetaDimensiones.br2,
                      border: Border.all(color: SiluetaColores.line, width: 1),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 1),
                          child: SiluetaIcono(
                            'i-alerta',
                            size: 15,
                            color: SiluetaColores.ambar,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            state.ultimoResultado!.warning!,
                            style: SiluetaTipografia.archivo(
                              size: 12,
                              color: SiluetaColores.ink,
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                // Título y metadatos de la prenda probada
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        prenda.nombre.toUpperCase(),
                        style: SiluetaTipografia.ttl(size: 22),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${prenda.marca} · $talla · $colorNombre · ${SiluetaDimensiones.usd(prenda.precio)}',
                        style: SiluetaTipografia.lbl(),
                      ),
                    ],
                  ),
                ),

                // Botones Comparar y Otra vez
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                  child: Row(
                    children: [
                      BotonSuave(
                        texto: 'Comparar',
                        icono: 'i-comparar',
                        chico: true,
                        onPressed: () => context.push(NombresRuta.comparar),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: BotonSuave(
                          texto: 'Otra vez',
                          icono: 'i-volver',
                          onPressed: () {
                            context.read<ProbarPrendaBloc>().add(
                                  IniciarPruebaEvent(
                                    modelo: state.modelo,
                                    lookActual:
                                        state.lookAntesDeProbar ?? state.look,
                                    prenda: prenda,
                                    colorIndice: ci,
                                    talla: talla,
                                  ),
                                );
                            context.pushReplacement(NombresRuta.probando);
                          },
                        ),
                      ),
                    ],
                  ),
                ),

                // Combínalo
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 30, 20, 0),
                  child: Text(
                    'COMBÍNALO',
                    style: SiluetaTipografia.seccion(),
                  ),
                ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 30),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var i = 0; i < combinables.length; i++) ...[
                        TarjetaPrenda(
                          prenda: combinables[i],
                          indice: i,
                          anchoFijo: 168,
                        ),
                        if (i < combinables.length - 1)
                          const SizedBox(width: 12),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Dock inferior: Ver ficha + A la bolsa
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
                  BotonLinea(
                    texto: 'Ver ficha',
                    chico: true,
                    onPressed: () =>
                        context.push(NombresRuta.producto(prenda.id)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: BotonPrimario(
                      texto:
                          'A la bolsa · ${SiluetaDimensiones.usd(prenda.precio)}',
                      onPressed: () async {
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

/// 15 · Pantalla `/comparar` — Antes y después con barra arrastrable (`#s-comparar`).
class CompararPage extends StatefulWidget {
  const CompararPage({super.key});

  @override
  State<CompararPage> createState() => _CompararPageState();
}

class _CompararPageState extends State<CompararPage> {
  double _division = 0.50;

  void _actualizarDivision(double localX, double width) {
    if (width <= 0) return;
    setState(() {
      _division = (localX / width).clamp(0.05, 0.95);
    });
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<SiluetaAppCubit>();
    final state = cubit.state;
    final prenda = state.prendaEnPrueba ??
        state.prendaPorId('paño') ??
        state.catalogo.first;
    final lookAntes = state.lookAntesDeProbar ?? Look.inicialDemo;
    final lookDespues = state.look;

    return Scaffold(
      backgroundColor: SiluetaColores.bg,
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BarraNavegacionSuperior(
              titulo: 'Antes y después',
              onAtras: () =>
                  context.canPop() ? context.pop() : context.go(NombresRuta.resultado),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Text(
                'Arrastra la barra para comparar.',
                style: SiluetaTipografia.lbl(),
              ),
            ),

            // Área interactiva de comparación con clip-path (.cmp)
            Container(
              height: 430,
              margin: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              decoration: const BoxDecoration(
                color: SiluetaColores.surf,
                borderRadius: SiluetaDimensiones.br4,
              ),
              clipBehavior: Clip.antiAlias,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final w = constraints.maxWidth;
                  final xBarra = w * _division;

                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (d) =>
                        _actualizarDivision(d.localPosition.dx, w),
                    onHorizontalDragUpdate: (d) =>
                        _actualizarDivision(d.localPosition.dx, w),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        // Lado A: Antes (0 .. _division)
                        ClipRect(
                          clipper: _LadoClipper(
                            desdeFraccion: 0.0,
                            hastaFraccion: _division,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            child: Center(
                              child: FiguraWidget(
                                look: lookAntes,
                                tono: state.modelo.tono,
                                complexion: state.modelo.complexion,
                              ),
                            ),
                          ),
                        ),

                        // Lado B: Con <prenda> (_division .. 1.0)
                        ClipRect(
                          clipper: _LadoClipper(
                            desdeFraccion: _division,
                            hastaFraccion: 1.0,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            child: Center(
                              child: FiguraWidget(
                                look: lookDespues,
                                tono: state.modelo.tono,
                                complexion: state.modelo.complexion,
                              ),
                            ),
                          ),
                        ),

                        // Barra vertical + tirador circular de 38×38 px (.barra)
                        Positioned(
                          left: xBarra - 19,
                          top: 0,
                          bottom: 0,
                          width: 38,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Container(
                                width: 2,
                                color: SiluetaColores.ink,
                              ),
                              Container(
                                width: 38,
                                height: 38,
                                decoration: const BoxDecoration(
                                  color: SiluetaColores.ink,
                                  shape: BoxShape.circle,
                                ),
                                alignment: Alignment.center,
                                child: const SiluetaIcono(
                                  'i-comparar',
                                  size: 16,
                                  color: SiluetaColores.bg,
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Etiquetas Antes / Con <prenda> (.et.l y .et.r)
                        const Positioned(
                          left: 12,
                          bottom: 12,
                          child: _EtiquetaComparar('Antes'),
                        ),
                        Positioned(
                          right: 12,
                          bottom: 12,
                          child: _EtiquetaComparar('Con ${prenda.nombre}'),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

            // Resumen (.sumr)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
              child: Column(
                children: [
                  _FilaResumenComparar(
                    etiqueta: 'Lo que tenías',
                    valor: '${lookAntes.cantidadPrendas} prendas',
                  ),
                  _FilaResumenComparar(
                    etiqueta: 'Lo que cambia',
                    valor: prenda.nombre,
                  ),
                  Container(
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
                          'Suma al look',
                          style: SiluetaTipografia.archivo(
                            size: 14,
                            color: SiluetaColores.ink2,
                          ),
                        ),
                        Text(
                          SiluetaDimensiones.usd(prenda.precio),
                          style: SiluetaTipografia.archivo(
                            size: 24,
                            weight: FontWeight.w600,
                            color: SiluetaColores.ink,
                            letterSpacing: -24 * 0.03,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Botones Quitármelo y Me lo llevo
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
              child: Row(
                children: [
                  BotonLinea(
                    texto: 'Quitármelo',
                    chico: true,
                    onPressed: () async {
                      await cubit.deshacerPruebaComparar();
                      if (!context.mounted) return;
                      AvisoFlotante.mostrar(context, 'Quitado del look');
                      context.go(NombresRuta.probador);
                    },
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: BotonPrimario(
                      texto: 'Me lo llevo',
                      onPressed: () async {
                        final talla =
                            state.tallaEnPrueba ?? prenda.tallaSugerida;
                        await cubit.agregarPrendaABolsa(
                          prenda: prenda,
                          colorIndice: state.colorEnPruebaIndice,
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
          ],
        ),
      ),
    );
  }
}

class _LadoClipper extends CustomClipper<Rect> {
  const _LadoClipper({
    required this.desdeFraccion,
    required this.hastaFraccion,
  });

  final double desdeFraccion;
  final double hastaFraccion;

  @override
  Rect getClip(Size size) {
    return Rect.fromLTRB(
      size.width * desdeFraccion,
      0,
      size.width * hastaFraccion,
      size.height,
    );
  }

  @override
  bool shouldReclip(covariant _LadoClipper oldClipper) {
    return oldClipper.desdeFraccion != desdeFraccion ||
        oldClipper.hastaFraccion != hastaFraccion;
  }
}

class _EtiquetaComparar extends StatelessWidget {
  const _EtiquetaComparar(this.texto);
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: SiluetaColores.bg.withValues(alpha: 0.72),
        borderRadius: SiluetaDimensiones.brPildora,
      ),
      child: Text(
        texto.toUpperCase(),
        style: SiluetaTipografia.archivo(
          size: 9,
          weight: FontWeight.w600,
          color: SiluetaColores.ink,
          letterSpacing: 9 * 0.20,
        ),
      ),
    );
  }
}

class _FilaResumenComparar extends StatelessWidget {
  const _FilaResumenComparar({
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
          Text(
            valor,
            style: SiluetaTipografia.archivo(
              size: 13.5,
              weight: FontWeight.w600,
              color: SiluetaColores.ink,
            ),
          ),
        ],
      ),
    );
  }
}

/// 16 · Pantalla `/looks` — Mis looks (`#s-looks` en `silueta-prototipo.html`).
class LooksPage extends StatelessWidget {
  const LooksPage({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<SiluetaAppCubit>();
    final state = cubit.state;
    final looks = state.looksGuardados;
    final favoritos = state.prendasFavoritas;

    return Scaffold(
      backgroundColor: SiluetaColores.bg,
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 110),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BarraNavegacionSuperior(
              titulo: 'Mis looks',
              onAtras: () =>
                  context.canPop() ? context.pop() : context.go(NombresRuta.probador),
              accionDerecha: BotonRedondoIcono(
                icono: 'i-plus',
                semanticLabel: 'Guardar el actual',
                onPressed: () async {
                  final nombre = await HojaInferior.mostrarGuardarLook(context);
                  if (nombre == null || !context.mounted) return;
                  await cubit.guardarLookActual(nombre);
                  if (!context.mounted) return;
                  AvisoFlotante.mostrar(context, '“$nombre” guardado');
                },
              ),
            ),
            if (looks.isEmpty)
              EstadoVacio(
                icono: 'i-marcador',
                titulo: 'Sin looks todavía',
                descripcion:
                    'Arma una combinación en el probador y guárdala con nombre.',
                textoBoton: 'Ir al probador',
                onBotonTap: () => context.go(NombresRuta.probador),
              )
            else ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Text(
                  '${looks.length} ${looks.length == 1 ? 'look guardado' : 'looks guardados'}',
                  style: SiluetaTipografia.lbl(),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                child: _GrillaLooksGuardados(looks: looks),
              ),
            ],
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 30, 20, 0),
              child: Text(
                'GUARDADOS',
                style: SiluetaTipografia.seccion(),
              ),
            ),
            if (favoritos.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                child: _GrillaFavoritos(prendas: favoritos),
              ),
          ],
        ),
      ),
    );
  }
}

class _GrillaLooksGuardados extends StatelessWidget {
  const _GrillaLooksGuardados({required this.looks});
  final List<LookGuardado> looks;

  @override
  Widget build(BuildContext context) {
    final filas = <Widget>[];
    for (var i = 0; i < looks.length; i += 2) {
      final izq = looks[i];
      final der = i + 1 < looks.length ? looks[i + 1] : null;
      filas.add(
        Padding(
          padding: EdgeInsets.only(bottom: i + 2 < looks.length ? 16 : 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _TarjetaLookGuardado(guardado: izq)),
              const SizedBox(width: 12),
              Expanded(
                child: der != null
                    ? _TarjetaLookGuardado(guardado: der)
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

class _TarjetaLookGuardado extends StatelessWidget {
  const _TarjetaLookGuardado({required this.guardado});
  final LookGuardado guardado;

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<SiluetaAppCubit>();
    final total = cubit.state.precioTotalLook(guardado.look);

    return Semantics(
      button: true,
      label: 'Poner el look ${guardado.nombre}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () async {
          await cubit.aplicarLookGuardado(guardado);
          if (!context.mounted) return;
          AvisoFlotante.mostrar(context, '“${guardado.nombre}” puesto');
          context.go(NombresRuta.probador);
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 5 / 8,
              child: Container(
                decoration: const BoxDecoration(
                  color: SiluetaColores.surf,
                  borderRadius: SiluetaDimensiones.br3,
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: Center(
                        child: FiguraWidget(
                          look: guardado.look,
                          tono: cubit.state.modelo.tono,
                          complexion: cubit.state.modelo.complexion,
                        ),
                      ),
                    ),
                    Positioned(
                      top: 2,
                      right: 2,
                      child: Semantics(
                        button: true,
                        label: 'Borrar ${guardado.nombre}',
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () async {
                            final ok = await HojaInferior.confirmar(
                              context: context,
                              titulo: '¿Borrar este look?',
                              texto:
                                  'Se quita de tu lista. Las prendas siguen en la tienda.',
                              textoOk: 'Borrar',
                            );
                            if (!ok || !context.mounted) return;
                            await cubit.eliminarLookGuardado(guardado.id);
                            if (!context.mounted) return;
                            AvisoFlotante.mostrar(context, 'Look borrado');
                          },
                          child: SizedBox(
                            width: 44,
                            height: 44,
                            child: Center(
                              child: Container(
                                width: 30,
                                height: 30,
                                decoration: BoxDecoration(
                                  color: SiluetaColores.bg
                                      .withValues(alpha: 0.55),
                                  shape: BoxShape.circle,
                                ),
                                alignment: Alignment.center,
                                child: const SiluetaIcono(
                                  'i-basura',
                                  size: 15,
                                  color: SiluetaColores.ink,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 9),
            Text(
              guardado.nombre,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: SiluetaTipografia.archivo(
                size: 13.5,
                weight: FontWeight.w500,
                color: SiluetaColores.ink,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '${guardado.look.cantidadPrendas} prendas',
              style: SiluetaTipografia.archivo(
                size: 11,
                color: SiluetaColores.ink2,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              SiluetaDimensiones.usd0(total),
              style: SiluetaTipografia.archivo(
                size: 14,
                weight: FontWeight.w600,
                color: SiluetaColores.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GrillaFavoritos extends StatelessWidget {
  const _GrillaFavoritos({required this.prendas});
  final List<dynamic> prendas;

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
