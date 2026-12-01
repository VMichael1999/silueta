import 'package:flutter/material.dart';
import 'package:silueta/core/tema/colores.dart';
import 'package:silueta/core/tema/dimensiones.dart';
import 'package:silueta/core/tema/tipografia.dart';
import 'package:silueta/core/widgets/silueta_icono.dart';

/// `.btn` y `.btn.ac` — botón primario en píldora (`height: 54`, `StadiumBorder`).
class BotonPrimario extends StatelessWidget {
  const BotonPrimario({
    super.key,
    required this.texto,
    required this.onPressed,
    this.icono,
    this.cobalto = false,
    this.chico = false,
    this.habilitado = true,
  });

  final String texto;
  final VoidCallback? onPressed;
  final String? icono;
  final bool cobalto;
  final bool chico;
  final bool habilitado;

  @override
  Widget build(BuildContext context) {
    final bgColor = cobalto ? SiluetaColores.ac : SiluetaColores.ink;
    final fgColor = cobalto ? Colors.white : SiluetaColores.bg;
    final activo = habilitado && onPressed != null;

    final child = Opacity(
      opacity: activo ? 1.0 : 0.35,
      child: Material(
        color: bgColor,
        shape: SiluetaDimensiones.pildoraShape,
        child: InkWell(
          customBorder: SiluetaDimensiones.pildoraShape,
          onTap: activo ? onPressed : null,
          child: Container(
            height: 54,
            width: chico ? null : double.infinity,
            padding: EdgeInsets.symmetric(horizontal: chico ? 22 : 18),
            alignment: Alignment.center,
            child: Row(
              mainAxisSize: chico ? MainAxisSize.min : MainAxisSize.max,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icono != null) ...[
                  SiluetaIcono(
                    icono!,
                    size: 17,
                    strokeWidth: 2.0,
                    color: fgColor,
                  ),
                  const SizedBox(width: 9),
                ],
                Flexible(
                  child: Text(
                    texto.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: SiluetaTipografia.boton(color: fgColor),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    return Semantics(
      button: true,
      enabled: activo,
      label: texto,
      child: child,
    );
  }
}
