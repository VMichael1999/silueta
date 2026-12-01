import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:silueta/core/figura/figura_svg.dart';
import 'package:silueta/core/rutas/nombres_ruta.dart';
import 'package:silueta/core/tema/colores.dart';
import 'package:silueta/core/tema/dimensiones.dart';
import 'package:silueta/core/tema/tipografia.dart';
import 'package:silueta/core/widgets/aviso_flotante.dart';
import 'package:silueta/core/widgets/silueta_icono.dart';
import 'package:silueta/features/catalogo/domain/entities/prenda.dart';
import 'package:silueta/features/probador/domain/entities/look.dart';
import 'package:silueta/features/probador/presentation/bloc/silueta_app_cubit.dart';

/// `.pr` — tarjeta de producto del catálogo con la prenda vestida sobre el conjunto neutro,
/// acercamiento a los pies para calzado (`.ph.pies`), etiqueta `Rebaja`, botón de favorito
/// y animación de entrada escalonada de 45 ms.
class TarjetaPrenda extends StatefulWidget {
  const TarjetaPrenda({
    super.key,
    required this.prenda,
    this.indice = 0,
    this.anchoFijo,
  });

  final Prenda prenda;
  final int indice;
  final double? anchoFijo;

  @override
  State<TarjetaPrenda> createState() => _TarjetaPrendaState();
}

class _TarjetaPrendaState extends State<TarjetaPrenda>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
    final delay = Duration(milliseconds: (widget.indice.clamp(0, 8)) * 45);
    Future<void>.delayed(delay, () {
      if (mounted) _ctrl.forward();
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disableAnim = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final cubit = context.watch<SiluetaAppCubit>();
    final tono = cubit.state.modelo.tono;
    final complexion = cubit.state.modelo.complexion;
    final esFav = cubit.state.favoritosIds.contains(widget.prenda.id);
    final lookTarjeta = Look.paraTarjetaCatalogo(widget.prenda);
    final esCalzado = widget.prenda.familia == 'calzado';

    final Widget card = Semantics(
      button: true,
      label:
          'Ver ${widget.prenda.nombre}, ${widget.prenda.marca}, ${SiluetaDimensiones.usd0(widget.prenda.precio)}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => context.push(NombresRuta.producto(widget.prenda.id)),
        child: SizedBox(
          width: widget.anchoFijo,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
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
                        padding: EdgeInsets.all(esCalzado ? 0 : 8),
                        child: Center(
                          child: FiguraWidget(
                            look: lookTarjeta,
                            tono: tono,
                            complexion: complexion,
                            enfocarPies: esCalzado,
                          ),
                        ),
                      ),
                      if (widget.prenda.precioAntes != null)
                        Positioned(
                          top: 9,
                          left: 9,
                          child: Container(
                            height: 21,
                            padding: const EdgeInsets.symmetric(horizontal: 9),
                            decoration: const BoxDecoration(
                              color: SiluetaColores.ink,
                              borderRadius: SiluetaDimensiones.brPildora,
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              'REBAJA',
                              style: SiluetaTipografia.archivo(
                                size: 8.5,
                                weight: FontWeight.w600,
                                color: SiluetaColores.bg,
                                letterSpacing: 8.5 * 0.14,
                              ),
                            ),
                          ),
                        ),
                      Positioned(
                        top: 2,
                        right: 2,
                        child: Semantics(
                          button: true,
                          label: 'Guardar ${widget.prenda.nombre}',
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              final guardado =
                                  cubit.alternarFavorito(widget.prenda.id);
                              AvisoFlotante.mostrar(
                                context,
                                '${widget.prenda.nombre} ${guardado ? 'guardada' : 'quitada'}',
                              );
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
                                  child: SiluetaIcono(
                                    'i-corazon',
                                    size: 15,
                                    color: esFav
                                        ? SiluetaColores.ac2
                                        : SiluetaColores.ink,
                                    relleno: esFav,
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
                widget.prenda.nombre,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: SiluetaTipografia.archivo(
                  size: 13.5,
                  weight: FontWeight.w500,
                  color: SiluetaColores.ink,
                  letterSpacing: -13.5 * 0.01,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                widget.prenda.marca,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: SiluetaTipografia.archivo(
                  size: 11,
                  color: SiluetaColores.ink2,
                ),
              ),
              const SizedBox(height: 5),
              Row(
                children: [
                  Text(
                    SiluetaDimensiones.usd0(widget.prenda.precio),
                    style: SiluetaTipografia.archivo(
                      size: 14,
                      weight: FontWeight.w600,
                      color: SiluetaColores.ink,
                      letterSpacing: -14 * 0.01,
                    ),
                  ),
                  if (widget.prenda.precioAntes != null) ...[
                    const SizedBox(width: 6),
                    Text(
                      SiluetaDimensiones.usd0(widget.prenda.precioAntes!),
                      style: SiluetaTipografia.archivo(
                        size: 11,
                        color: SiluetaColores.ink2,
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (disableAnim) return card;

    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, child) {
        final t = Curves.easeOutCubic.transform(_ctrl.value);
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, 12 * (1 - t)),
            child: child,
          ),
        );
      },
      child: card,
    );
  }
}
