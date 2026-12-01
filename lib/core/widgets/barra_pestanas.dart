import 'package:flutter/material.dart';
import 'package:silueta/core/tema/colores.dart';
import 'package:silueta/core/tema/dimensiones.dart';
import 'package:silueta/core/tema/tipografia.dart';
import 'package:silueta/core/widgets/boton_suave.dart';
import 'package:silueta/core/widgets/silueta_icono.dart';

/// `.tabs` — barra de 4 pestañas (`probador`, `tienda`, `looks`, `bolsa`).
/// La pestaña activa se marca con un trazo de 2 px cobalto (`#4B5BFF`, ancho 18 px)
/// **encima** del icono, nunca con un relleno.
class BarraPestanas extends StatelessWidget {
  const BarraPestanas({
    super.key,
    required this.indiceActual,
    required this.onTap,
    this.cantidadBolsa = 0,
  });

  final int indiceActual;
  final ValueChanged<int> onTap;
  final int cantidadBolsa;

  static const List<(String id, String icono, String nombre)> pestanas = [
    ('probador', 'i-figura', 'Probador'),
    ('tienda', 'i-percha', 'Tienda'),
    ('looks', 'i-marcador', 'Looks'),
    ('bolsa', 'i-bolsa', 'Bolsa'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 86,
      padding: const EdgeInsets.fromLTRB(10, 0, 10, 22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [
            SiluetaColores.bg,
            SiluetaColores.bg.withValues(alpha: 0.86),
          ],
          stops: const [0.62, 1.0],
        ),
      ),
      child: Row(
        children: [
          for (var i = 0; i < pestanas.length; i++)
            Expanded(
              child: _BotonPestana(
                icono: pestanas[i].$2,
                etiqueta: pestanas[i].$3,
                activa: indiceActual == i,
                contador: i == 3 ? cantidadBolsa : 0,
                onTap: () => onTap(i),
              ),
            ),
        ],
      ),
    );
  }
}

class _BotonPestana extends StatelessWidget {
  const _BotonPestana({
    required this.icono,
    required this.etiqueta,
    required this.activa,
    required this.contador,
    required this.onTap,
  });

  final String icono;
  final String etiqueta;
  final bool activa;
  final int contador;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = activa ? SiluetaColores.ink : SiluetaColores.ink3;

    return Semantics(
      button: true,
      selected: activa,
      label: etiqueta,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          height: 56,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Trazo de 2 px cobalto encima del icono cuando está activa
              if (activa)
                Positioned(
                  top: 0,
                  child: Container(
                    width: 18,
                    height: 2,
                    decoration: const BoxDecoration(
                      color: SiluetaColores.ac,
                      borderRadius: SiluetaDimensiones.brPildora,
                    ),
                  ),
                ),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SiluetaIcono(
                    icono,
                    size: 21,
                    color: color,
                  ),
                  const SizedBox(height: 5),
                  Text(
                    etiqueta.toUpperCase(),
                    style: SiluetaTipografia.archivo(
                      size: 9,
                      weight: FontWeight.w600,
                      color: color,
                      letterSpacing: 9 * 0.16,
                    ),
                  ),
                ],
              ),
              if (contador > 0)
                Positioned(
                  top: 4,
                  right: 20,
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      color: SiluetaColores.ac,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '$contador',
                      style: SiluetaTipografia.archivo(
                        size: 9.5,
                        weight: FontWeight.w600,
                        color: Colors.white,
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

/// `.nav` — cabecera superior de navegación con botón circular atrás opcional,
/// título centrado en versalita (`10px`, `.3em`, `ink2`) y acción derecha o `.hueco` de 40 px.
class BarraNavegacionSuperior extends StatelessWidget {
  const BarraNavegacionSuperior({
    super.key,
    required this.titulo,
    this.onAtras,
    this.accionDerecha,
  });

  final String titulo;
  final VoidCallback? onAtras;
  final Widget? accionDerecha;

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.paddingOf(context).top;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, topPad > 24 ? topPad + 12 : 42, 20, 0),
      child: Row(
        children: [
          if (onAtras != null)
            BotonRedondoIcono(
              icono: 'i-back',
              semanticLabel: 'Atrás',
              onPressed: onAtras,
            )
          else
            const SizedBox(width: 44, height: 44),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              titulo.toUpperCase(),
              textAlign: TextAlign.center,
              style: SiluetaTipografia.seccion(color: SiluetaColores.ink2),
            ),
          ),
          const SizedBox(width: 10),
          if (accionDerecha != null)
            accionDerecha!
          else
            const SizedBox(width: 44, height: 44),
        ],
      ),
    );
  }
}
