import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:silueta/core/assets/silueta_assets.dart';
import 'package:silueta/core/figura/figura_svg.dart';
import 'package:silueta/core/rutas/nombres_ruta.dart';
import 'package:silueta/core/tema/colores.dart';
import 'package:silueta/core/tema/dimensiones.dart';
import 'package:silueta/core/tema/tipografia.dart';
import 'package:silueta/core/widgets/aviso_flotante.dart';
import 'package:silueta/core/widgets/giro_maniqui_3d.dart';
import 'package:silueta/core/widgets/silueta_icono.dart';
import 'package:silueta/features/modelo/domain/entities/modelo.dart';
import 'package:silueta/features/probador/domain/entities/look.dart';
import 'package:silueta/features/probador/domain/entities/ranura.dart';
import 'package:silueta/features/probador/presentation/bloc/silueta_app_cubit.dart';

/// `.escena` — escena de estudio del probador (`height: 470` o `430`, radio `r4 = 30px`),
/// rejilla vertical de 44 px, resplandor radial cobalto (`#4B5BFF`) en el piso,
/// selector vertical de 4 tonos de piel a la derecha y figura central.
class EscenaProbadorWidget extends StatelessWidget {
  const EscenaProbadorWidget({
    super.key,
    required this.look,
    this.alto = 470,
    this.permitirGiro3D = false,
  });

  final Look look;
  final double alto;
  final bool permitirGiro3D;

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<SiluetaAppCubit>();
    final modelo = cubit.state.modelo;

    return Container(
      height: alto,
      margin: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      decoration: const BoxDecoration(
        color: SiluetaColores.surf,
        borderRadius: SiluetaDimensiones.br4,
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Escena realista de estudio con piso de cemento pulido y luz cenital cobalto
          ValueListenableBuilder<bool>(
            valueListenable: SiluetaAssets.usarArteRealista,
            builder: (context, usarRealista, _) {
              if (!usarRealista) return const SizedBox.shrink();
              return Image.asset(
                SiluetaAssets.fondoProbador3x,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              );
            },
          ),

          // Rejilla vertical cada 44 px (.escena .rej)
          const CustomPaint(painter: _RejillaEstudioPainter()),

          // Piso con rebote radial cobalto (.escena .piso)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 160,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment.bottomCenter,
                  radius: 0.85,
                  colors: [
                    SiluetaColores.ac.withValues(alpha: 0.16),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.72],
                ),
              ),
            ),
          ),

          // Figura vestida o visor 3D arrastrable en Resultado
          Positioned(
            left: 0,
            right: 0,
            top: 16,
            bottom: 18,
            child: Center(
              child: permitirGiro3D
                  ? GiroManiqui3DWidget(
                      look: look,
                      tono: modelo.tono,
                      complexion: modelo.complexion,
                    )
                  : FiguraWidget(
                      look: look,
                      tono: modelo.tono,
                      complexion: modelo.complexion,
                    ),
            ),
          ),

          // Selector vertical de los 4 tonos de piel a la derecha (.cambia-piel)
          Positioned(
            right: 10,
            top: 10,
            child: Column(
              children: [
                for (final t in TonoPiel.values)
                  Semantics(
                    button: true,
                    selected: modelo.tono == t,
                    label: 'Tono ${t.clave}',
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => cubit.cambiarTonoPiel(t),
                      child: SizedBox(
                        width: 44,
                        height: 36,
                        child: Center(
                          child: Container(
                            width: 26,
                            height: 26,
                            decoration: BoxDecoration(
                              color: t.color,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: modelo.tono == t
                                    ? SiluetaColores.ac
                                    : Colors.white.withValues(alpha: 0.20),
                                width: modelo.tono == t ? 2.5 : 1.0,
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
        ],
      ),
    );
  }
}

class _RejillaEstudioPainter extends CustomPainter {
  const _RejillaEstudioPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = SiluetaColores.line2.withValues(alpha: 0.5)
      ..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 44) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// `.ranuras` — las 4 ranuras del probador (`Arriba`, `Abajo`, `Abrigo`, `Calzado`).
/// Si hay un vestido (`entero`), se muestra en la primera ranura como `"Vestido"`.
class RanurasLookWidget extends StatelessWidget {
  const RanurasLookWidget({super.key});

  static const List<(Ranura ranura, String etiqueta)> _ranurasVisibles = [
    (Ranura.top, 'Arriba'),
    (Ranura.bottom, 'Abajo'),
    (Ranura.outer, 'Abrigo'),
    (Ranura.pies, 'Calzado'),
  ];

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<SiluetaAppCubit>();
    final look = cubit.state.look;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Row(
        children: [
          for (var i = 0; i < _ranurasVisibles.length; i++) ...[
            Expanded(
              child: _RanuraCard(
                ranuraBase: _ranurasVisibles[i].$1,
                etiquetaBase: _ranurasVisibles[i].$2,
                look: look,
              ),
            ),
            if (i < _ranurasVisibles.length - 1) const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }
}

class _RanuraCard extends StatelessWidget {
  const _RanuraCard({
    required this.ranuraBase,
    required this.etiquetaBase,
    required this.look,
  });

  final Ranura ranuraBase;
  final String etiquetaBase;
  final Look look;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SiluetaAppCubit>();
    final bool esEnteroEnTop = ranuraBase == Ranura.top &&
        !look.capas.containsKey(Ranura.top) &&
        look.capas.containsKey(Ranura.entero);
    final ranuraEfectiva = esEnteroEnTop ? Ranura.entero : ranuraBase;
    final puesta = look.capas[ranuraEfectiva];
    final etiqueta = esEnteroEnTop ? 'Vestido' : etiquetaBase;

    if (puesta == null) {
      return Semantics(
        button: true,
        label: 'Ranura $etiqueta vacía, abrir tienda',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            cubit.seleccionarFamiliaDesdeRanura(ranuraBase);
            context.go(NombresRuta.tienda);
          },
          child: Container(
            height: 76,
            decoration: BoxDecoration(
              color: SiluetaColores.surf,
              borderRadius: SiluetaDimensiones.br3,
              border: Border.all(color: SiluetaColores.line, width: 1),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SiluetaIcono(
                  'i-plus',
                  size: 19,
                  color: SiluetaColores.ink3,
                ),
                const SizedBox(height: 6),
                Text(
                  etiqueta.toUpperCase(),
                  style: SiluetaTipografia.archivo(
                    size: 8.5,
                    weight: FontWeight.w600,
                    color: SiluetaColores.ink3,
                    letterSpacing: 8.5 * 0.16,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final prenda = cubit.state.prendaPorId(puesta.prendaId);
    final nombrePrenda = prenda?.nombre ?? etiqueta;

    return Semantics(
      button: true,
      label: 'Ranura $etiqueta: $nombrePrenda',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => context.push(NombresRuta.producto(puesta.prendaId)),
        child: Container(
          height: 76,
          decoration: BoxDecoration(
            color: SiluetaColores.surf2,
            borderRadius: SiluetaDimensiones.br3,
            border: Border.all(color: SiluetaColores.acl, width: 1),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: SiluetaColores.desdeHex(puesta.colorHex),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.18),
                        width: 1,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    etiqueta.toUpperCase(),
                    style: SiluetaTipografia.archivo(
                      size: 8.5,
                      weight: FontWeight.w600,
                      color: SiluetaColores.ink,
                      letterSpacing: 8.5 * 0.16,
                    ),
                  ),
                ],
              ),
              Positioned(
                top: 0,
                right: 0,
                child: Semantics(
                  button: true,
                  label: 'Quitar $nombrePrenda',
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () async {
                      final quitada =
                          await cubit.quitarDeRanura(ranuraEfectiva);
                      if (!context.mounted) return;
                      AvisoFlotante.mostrar(
                        context,
                        quitada != null
                            ? '${quitada.nombre} fuera del look'
                            : 'Prenda quitada',
                      );
                    },
                    child: SizedBox(
                      width: 34,
                      height: 34,
                      child: Align(
                        alignment: Alignment.topRight,
                        child: Container(
                          margin: const EdgeInsets.only(top: 6, right: 6),
                          width: 19,
                          height: 19,
                          decoration: const BoxDecoration(
                            color: SiluetaColores.surf3,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: const SiluetaIcono(
                            'i-close',
                            size: 11,
                            strokeWidth: 2.4,
                            color: SiluetaColores.ink2,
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
    );
  }
}
