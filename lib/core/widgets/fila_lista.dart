import 'package:flutter/material.dart';
import 'package:silueta/core/tema/colores.dart';
import 'package:silueta/core/tema/dimensiones.dart';
import 'package:silueta/core/tema/tipografia.dart';
import 'package:silueta/core/widgets/silueta_icono.dart';

/// `.grp` — grupo con título en versalita (`h4`, 10px `.3em` color `ink3`) y caja de radio `r3` (22 px).
class GrupoCajaLista extends StatelessWidget {
  const GrupoCajaLista({
    super.key,
    this.titulo,
    required this.filas,
    this.padding = const EdgeInsets.fromLTRB(20, 22, 20, 0),
    this.fondoCaja = SiluetaColores.surf,
  });

  final String? titulo;
  final List<Widget> filas;
  final EdgeInsetsGeometry padding;
  final Color fondoCaja;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (titulo != null) ...[
            Text(
              titulo!.toUpperCase(),
              style: SiluetaTipografia.seccion(color: SiluetaColores.ink3),
            ),
            const SizedBox(height: 10),
          ],
          Container(
            decoration: BoxDecoration(
              color: fondoCaja,
              borderRadius: SiluetaDimensiones.br3,
              border: Border.all(color: SiluetaColores.line, width: 1),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < filas.length; i++) ...[
                  filas[i],
                  if (i < filas.length - 1)
                    const Divider(
                      height: 1,
                      thickness: 1,
                      color: SiluetaColores.line2,
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// `.rw` — fila dentro de una `.caja` (`padding: 15px 14px`, icono circular 36×36, texto, tag y chevron).
class FilaLista extends StatelessWidget {
  const FilaLista({
    super.key,
    this.icono,
    this.leadingWidget,
    required this.titulo,
    this.subtitulo,
    this.tag,
    this.mostrarChevron = false,
    this.colorTitulo = SiluetaColores.ink,
    this.puntoNuevo = false,
    this.fondoDestacadoCobalto = false,
    this.alinearArriba = false,
    this.onTap,
  });

  final String? icono;
  final Widget? leadingWidget;
  final String titulo;
  final String? subtitulo;
  final String? tag;
  final bool mostrarChevron;
  final Color colorTitulo;
  final bool puntoNuevo;
  final bool fondoDestacadoCobalto;
  final bool alinearArriba;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final rowContent = Container(
      constraints: const BoxConstraints(
        minHeight: SiluetaDimensiones.minTouchTarget,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
      decoration: fondoDestacadoCobalto
          ? const BoxDecoration(
              gradient: LinearGradient(
                colors: [SiluetaColores.acs, Colors.transparent],
                stops: [0.0, 0.7],
              ),
            )
          : null,
      child: Row(
        crossAxisAlignment:
            alinearArriba ? CrossAxisAlignment.start : CrossAxisAlignment.center,
        children: [
          if (leadingWidget != null) ...[
            leadingWidget!,
            const SizedBox(width: 13),
          ] else if (icono != null) ...[
            Container(
              width: 36,
              height: 36,
              decoration: const BoxDecoration(
                color: SiluetaColores.surf2,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: SiluetaIcono(
                icono!,
                size: 17,
                color: SiluetaColores.ink2,
              ),
            ),
            const SizedBox(width: 13),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        titulo,
                        style: SiluetaTipografia.archivo(
                          size: 14,
                          weight: subtitulo != null
                              ? FontWeight.w500
                              : FontWeight.w400,
                          color: colorTitulo,
                        ),
                      ),
                    ),
                    if (puntoNuevo) ...[
                      const SizedBox(width: 7),
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: SiluetaColores.ac,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ],
                ),
                if (subtitulo != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitulo!,
                    style: SiluetaTipografia.archivo(
                      size: 12,
                      color: SiluetaColores.ink2,
                      height: 1.5,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (tag != null) ...[
            const SizedBox(width: 10),
            Text(
              tag!,
              style: SiluetaTipografia.archivo(
                size: 12,
                color: SiluetaColores.ink2,
              ),
            ),
          ],
          if (mostrarChevron) ...[
            const SizedBox(width: 8),
            const SiluetaIcono(
              'i-chev',
              size: 16,
              color: SiluetaColores.ink3,
            ),
          ],
        ],
      ),
    );

    if (onTap == null) return rowContent;

    return Semantics(
      button: true,
      label: titulo,
      child: InkWell(
        onTap: onTap,
        child: rowContent,
      ),
    );
  }
}
